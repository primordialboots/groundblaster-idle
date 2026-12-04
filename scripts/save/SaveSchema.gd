class_name SaveSchema
extends RefCounted
## Converts run state to and from a versioned save dictionary
## (TECHNICAL_DESIGN §10). Pure: no file access, no autoloads.
##
## Version 1 layout:
## {
##   "version": 1,
##   "saved_at": <unix seconds, int>,
##   "mine": { "depth": float, "max_depth": float, "blocks_broken": int },
##   "resources": { "<resource id>": int, ... },
##   "upgrades": { "<upgrade id>": int, ... },
##   "settings": {}
## }

const CURRENT_VERSION := 1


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
		"settings": {},
	}


## Validates `data` (already migrated to CURRENT_VERSION) and writes it into
## `state`. Unknown ids are dropped with a warning; numbers are clamped.
## Returns an empty string on success, or the reason the data was rejected.
static func apply(data: Dictionary, state: MineState, known_resource_ids: Array, known_upgrades: Dictionary) -> String:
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

	state.max_depth = max_depth
	state.depth = depth
	state.blocks_broken = blocks
	state.wallet.load_balances(balances)
	state.upgrade_levels = levels
	return ""


static func _num(value: Variant, fallback: float) -> float:
	if value is float or value is int:
		var f := float(value)
		if is_nan(f) or is_inf(f) or f < 0.0:
			return fallback
		return f
	return fallback
