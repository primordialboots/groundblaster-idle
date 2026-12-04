class_name SaveSchema
extends RefCounted
## Converts run state to and from a versioned save dictionary
## (TECHNICAL_DESIGN §10). Pure: no file access, no autoloads.
##
## Version 3 layout (v1 had no "player" or "bosses_defeated"; v2 no "route"):
## {
##   "version": 3,
##   "saved_at": <unix seconds, int>,
##   "mine": { "depth": float, "max_depth": float, "blocks_broken": int },
##   "resources": { "<resource id>": int, ... },
##   "upgrades": { "<upgrade id>": int, ... },
##   "player": { "level": int, "xp": int, "talent_points": int, "life": float },
##   "bosses_defeated": [ "<boss id>", ... ],
##   "route": { "world_seed": int, "layer": "<layer id>", "pass": int,
##              "lane": int, "taken": [int, ...], "passes": { "<layer id>": int },
##              "policy": { "order": [ "<trait id>", ... ], "avoid_unstable": bool } },
##   "settings": {}
## }

const CURRENT_VERSION := 3


static func to_dict(state: MineState, saved_at: int) -> Dictionary:
	var resources := {}
	var balances := state.wallet.get_all()
	for id in balances:
		resources[String(id)] = int(balances[id])
	var upgrades := {}
	for id in state.upgrade_levels:
		upgrades[String(id)] = int(state.upgrade_levels[id])
	return {
		"version": CURRENT_VERSION,
		"saved_at": saved_at,
		"mine": {
			"depth": state.depth,
			"max_depth": state.max_depth,
			"blocks_broken": state.blocks_broken,
		},
		"resources": resources,
		"upgrades": upgrades,
		"player": {
			"level": state.level,
			"xp": state.xp,
			"talent_points": state.talent_points,
			"life": maxf(state.miner_life, 0.0),
		},
		"bosses_defeated": state.defeated_bosses.keys().map(func(id: StringName) -> String: return String(id)),
		"route": state.route.to_dict(),
		"settings": {},
	}


## Validates `data` (already migrated to CURRENT_VERSION) and writes it into
## `state`. Unknown ids are dropped with a warning; numbers are clamped.
## Returns an empty string on success, or the reason the data was rejected.
## Route data for unknown layers is dropped (the miner starts a fresh pass).
static func apply(data: Dictionary, state: MineState, known_resource_ids: Array, known_upgrades: Dictionary, known_boss_ids: Array = [], known_layer_ids: Array = [], known_trait_ids: Array = []) -> String:
	if int(data.get("version", -1)) != CURRENT_VERSION:
		return "unsupported version %s" % str(data.get("version"))
	var mine = data.get("mine")
	if not mine is Dictionary:
		return "missing mine section"
	var depth := _num(mine.get("depth"), 0.0)
	var max_depth := maxf(_num(mine.get("max_depth"), depth), depth)
	var blocks := maxi(int(_num(mine.get("blocks_broken"), 0.0)), 0)

	var balances := {}
	var resources = data.get("resources", {})
	if resources is Dictionary:
		for key in resources:
			var id := StringName(str(key))
			if id in known_resource_ids:
				balances[id] = maxi(int(_num(resources[key], 0.0)), 0)
			else:
				push_warning("Save: dropping unknown resource '%s'" % key)

	var levels := {}
	var upgrades = data.get("upgrades", {})
	if upgrades is Dictionary:
		for key in upgrades:
			var id := StringName(str(key))
			var def: UpgradeData = known_upgrades.get(id)
			if def == null:
				push_warning("Save: dropping unknown upgrade '%s'" % key)
				continue
			var level := maxi(int(_num(upgrades[key], 0.0)), 0)
			if def.max_level > 0:
				level = mini(level, def.max_level)
			if level > 0:
				levels[id] = level

	var player = data.get("player", {})
	if not player is Dictionary:
		player = {}
	var level := maxi(int(_num(player.get("level"), 1.0)), 1)
	var xp := maxi(int(_num(player.get("xp"), 0.0)), 0)
	var talent_points := maxi(int(_num(player.get("talent_points"), 0.0)), 0)
	var life := _num(player.get("life"), -1.0)

	var bosses := {}
	var boss_list = data.get("bosses_defeated", [])
	if boss_list is Array:
		for entry in boss_list:
			var id := StringName(str(entry))
			if id in known_boss_ids:
				bosses[id] = true
			else:
				push_warning("Save: dropping unknown boss '%s'" % entry)

	state.max_depth = max_depth
	state.depth = depth
	state.blocks_broken = blocks
	state.wallet.load_balances(balances)
	state.upgrade_levels = levels
	state.level = level
	state.xp = xp
	state.talent_points = talent_points
	state.miner_life = life
	state.defeated_bosses = bosses
	state.route = RouteState.from_dict(data.get("route"), known_layer_ids, known_trait_ids)
	return ""


static func _num(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		var f := float(value)
		if is_nan(f) or is_inf(f) or f < 0.0:
			return fallback
		return f
	return fallback
