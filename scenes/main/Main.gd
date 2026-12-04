extends Node
## Composition root: builds the run simulation (mining + combat), ticks it
## every frame and hands its signals to the presentation scenes.

## Pixel-art space is 640x360, shown at an integer x3 scale (1920x1080).
const PIXEL_SCALE := 3

@export var layers: Array[LayerData] = []
@export var resource_types: Array[ResourceTypeData] = []
@export var base_stats: MinerBaseStatsData
@export var upgrades: Array[UpgradeData] = []
@export var combat_balance: CombatBalanceData
@export var xp_curve: XpCurveData
@export var depth_scaling: DepthScalingData
@export var pickaxe_look: ToolLookData
@export var weapon_look: ToolLookData

@onready var _world: Node2D = $World
@onready var _shaft: ShaftView = $World/Shaft
@onready var _hud: HUD = $HUD
@onready var _debug: DebugPanel = $DebugPanel
@onready var _upgrades_panel: UpgradesPanel = $HUD/UpgradesPanel

var sim: RunSimulation
## The mining part of the simulation (sim.mining).
var run: MiningRun
var stats: MinerStats
var upgrade_service: UpgradeService
## Runtime copy of base stats, so the debug panel can change it safely.
var _base: MinerBaseStatsData
var _map_panel: MapPanel


func _ready() -> void:
	_load_save()
	_base = (base_stats if base_stats != null else MinerBaseStatsData.new()).duplicate()
	upgrade_service = UpgradeService.new(upgrades, GameState.mine)
	upgrade_service.upgrade_purchased.connect(_on_upgrade_purchased)
	stats = MinerStats.from_base(_base, upgrade_service.collect_modifiers())
	sim = RunSimulation.new(GameState.mine, stats, BlockSelector.new(layers, depth_scaling), Rng.new(),
		combat_balance if combat_balance != null else CombatBalanceData.new(),
		xp_curve if xp_curve != null else XpCurveData.new())
	run = sim.mining
	_world.scale = Vector2.ONE * PIXEL_SCALE
	_shaft.setup(sim)
	_shaft.miner.pickaxe_look = pickaxe_look
	_shaft.miner.pickaxe_tier = _tool_tier(pickaxe_look)
	_shaft.miner.weapon_look = weapon_look
	_shaft.miner.weapon_tier = _tool_tier(weapon_look)
	_shaft.drops_shown.connect(_on_drops_shown)
	_shaft.text_shown.connect(_on_text_shown)
	_hud.setup(resource_types, GameState.mine)
	_hud.bind_stats(stats)
	_hud.bind_sim(sim)
	_hud.upgrades_pressed.connect(_upgrades_panel.toggle)
	_hud.challenge_pressed.connect(_on_challenge_pressed)
	_map_panel = MapPanel.new()
	_hud.add_child(_map_panel)
	_map_panel.setup(sim)
	_hud.map_pressed.connect(_map_panel.toggle)
	sim.xp_gained.connect(_on_xp_gained)
	sim.boss_defeated.connect(_on_boss_defeated)
	sim.junction_passed.connect(_on_junction_passed)
	sim.pass_started.connect(_on_pass_started)
	_map_panel.travelled.connect(func() -> void: SaveManager.save_game())
	_upgrades_panel.setup(upgrade_service, _base, stats, resource_types)
	EventBus.resource_changed.connect(_on_resource_changed)
	_update_badge()
	if is_instance_valid(_debug):
		_debug.setup(run, self)
	run.block_broken.connect(func(b: BlockData, d: Dictionary) -> void: EventBus.block_broken.emit(b, d))
	get_viewport().size_changed.connect(_center_world)
	_center_world()


func _process(delta: float) -> void:
	sim.advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map"):
		_map_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("toggle_upgrades"):
		_upgrades_panel.toggle()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel") and _upgrades_panel.is_open():
		_upgrades_panel.set_open(false)
		get_viewport().set_input_as_handled()


## Debug only: change a base stat and recompute final stats.
func debug_set_base_stat(stat: StringName, value: float) -> void:
	_base.set(String(stat), value)
	_recalculate_stats()


func _load_save() -> void:
	var resource_ids: Array = []
	for t in resource_types:
		resource_ids.append(t.id)
	var upgrade_map := {}
	for u in upgrades:
		upgrade_map[u.id] = u
	SaveManager.known_resource_ids = resource_ids
	SaveManager.known_upgrades = upgrade_map
	var boss_ids: Array = []
	for layer in layers:
		if layer.boss != null:
			boss_ids.append(layer.boss.id)
	SaveManager.known_boss_ids = boss_ids
	var layer_ids: Array = []
	var trait_ids: Array = []
	for layer in layers:
		layer_ids.append(layer.id)
		for t in layer.allowed_traits:
			if t != null and not t.id in trait_ids:
				trait_ids.append(t.id)
	SaveManager.known_layer_ids = layer_ids
	SaveManager.known_trait_ids = trait_ids
	SaveManager.load_game()


func _recalculate_stats() -> void:
	StatCalculator.apply(_base, upgrade_service.collect_modifiers(), stats)
	sim.on_stats_changed()


func _on_challenge_pressed() -> void:
	sim.challenge_boss()


func _on_xp_gained(_amount: int, levels: int) -> void:
	if levels > 0:
		SaveManager.save_game()


func _on_boss_defeated(_boss: BossData, _layer: LayerData) -> void:
	SaveManager.save_game()


func _on_junction_passed(_row: int, from_lane: int, to_lane: int, route_trait: RouteTraitData) -> void:
	var step := "Straight on" if to_lane == from_lane else ("Left" if to_lane < from_lane else "Right")
	var text := "Junction: %s" % step
	if route_trait != null:
		text += "\n%s" % route_trait.display_name
	var miner_pos := _shaft.get_global_transform_with_canvas() * (_shaft.miner.position + Vector2(0, -40))
	_hud.show_text(miner_pos, text, route_trait.color if route_trait != null else UiStyle.ACCENT)


func _on_pass_started(layer: LayerData, pass_number: int, reason: RunSimulation.PassReason) -> void:
	var text := ""
	match reason:
		RunSimulation.PassReason.GATE_CLOSED:
			var boss_name := layer.boss.display_name if layer.boss != null else "boss"
			text = "Boss Gate closed: %s\nNew pass through %s" % [boss_name, layer.display_name]
		RunSimulation.PassReason.STAYED:
			text = "Staying in %s\nPass %d" % [layer.display_name, pass_number]
		RunSimulation.PassReason.LAST_BIOME:
			text = "No deeper biome yet\nNew pass through %s" % layer.display_name
		RunSimulation.PassReason.TRAVELLED:
			text = "Travelled to %s\nPass %d" % [layer.display_name, pass_number]
		_:
			text = "Entered %s" % layer.display_name
	var miner_pos := _shaft.get_global_transform_with_canvas() * (_shaft.miner.position + Vector2(0, -40))
	_hud.show_text(miner_pos, text)
	SaveManager.save_game()


func _on_upgrade_purchased(upgrade: UpgradeData, _new_level: int) -> void:
	var stat := upgrade.get_stat_id()
	var before := stats.get_stat(stat)
	var rate_before := _mining_rate()
	_recalculate_stats()
	var after := stats.get_stat(stat)
	var rate_after := _mining_rate()
	var text := "%s %s -> %s" % [StatIds.display_name(stat), StatIds.format_value(stat, before), StatIds.format_value(stat, after)]
	if rate_before > 0.0 and rate_after > rate_before * 1.005:
		text += "\nMining +%d%%" % roundi((rate_after / rate_before - 1.0) * 100.0)
	var tier := _tool_tier(pickaxe_look)
	if tier != _shaft.miner.pickaxe_tier:
		_shaft.miner.pickaxe_tier = tier
		text += "\nNew pickaxe: %s!" % pickaxe_look.tier_name(tier)
	var weapon_tier := _tool_tier(weapon_look)
	if weapon_tier != _shaft.miner.weapon_tier:
		_shaft.miner.weapon_tier = weapon_tier
		text += "\nNew weapon: %s!" % weapon_look.tier_name(weapon_tier)
	var miner_pos := _shaft.get_global_transform_with_canvas() * (_shaft.miner.position + Vector2(0, -40))
	_hud.show_text(miner_pos, text)
	_update_badge()
	SaveManager.save_game()


## Visual tier of a tool (pickaxe or weapon) from its upgrade level
## (GAME_DESIGN §10). Loot replaces this in Milestone 5.
func _tool_tier(look: ToolLookData) -> int:
	if look == null:
		return 0
	return look.tier_for_level(upgrade_service.get_level(look.upgrade_id))


## Expected dig damage per second: the "+X%" after a purchase compares this.
func _mining_rate() -> float:
	return stats.expected_damage_per_hit() * stats.dig_hits_per_second


func _on_resource_changed(_id: StringName, _amount: int, _delta: int) -> void:
	_update_badge()


func _update_badge() -> void:
	_hud.set_upgrades_badge(upgrade_service.any_affordable())


func _center_world() -> void:
	var view_size := get_viewport().get_visible_rect().size
	var world_size := Vector2(ShaftView.VIEW_SIZE) * PIXEL_SCALE
	_world.position = ((view_size - world_size) / 2.0).floor()


func _on_text_shown(local_position: Vector2, text: String, color: Color) -> void:
	_hud.show_text(_shaft.get_global_transform_with_canvas() * local_position, text, color)


func _on_drops_shown(local_position: Vector2, drops: Dictionary) -> void:
	var canvas_pos := _shaft.get_global_transform_with_canvas() * local_position
	_hud.show_drops(canvas_pos, drops)
