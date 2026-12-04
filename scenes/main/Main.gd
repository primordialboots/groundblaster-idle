extends Node
## Composition root: builds the mining simulation, ticks it every frame and
## hands its signals to the presentation scenes.

## Pixel-art space is 640x360, shown at an integer x3 scale (1920x1080).
const PIXEL_SCALE := 3

@export var layers: Array[LayerData] = []
@export var resource_types: Array[ResourceTypeData] = []
@export var base_stats: MinerBaseStatsData
@export var upgrades: Array[UpgradeData] = []

@onready var _world: Node2D = $World
@onready var _shaft: ShaftView = $World/Shaft
@onready var _hud: HUD = $HUD
@onready var _debug: DebugPanel = $DebugPanel
@onready var _upgrades_panel: UpgradesPanel = $HUD/UpgradesPanel

var run: MiningRun
var stats: MinerStats
var upgrade_service: UpgradeService
## Runtime copy of base stats, so the debug panel can change it safely.
var _base: MinerBaseStatsData


func _ready() -> void:
	_load_save()
	_base = (base_stats if base_stats != null else MinerBaseStatsData.new()).duplicate()
	upgrade_service = UpgradeService.new(upgrades, GameState.mine)
	upgrade_service.upgrade_purchased.connect(_on_upgrade_purchased)
	stats = MinerStats.from_base(_base, upgrade_service.collect_modifiers())
	run = MiningRun.new(GameState.mine, stats, BlockSelector.new(layers), Rng.new())
	_world.scale = Vector2.ONE * PIXEL_SCALE
	_shaft.setup(run)
	_shaft.drops_shown.connect(_on_drops_shown)
	_hud.setup(resource_types, GameState.mine)
	_hud.bind_stats(stats)
	_hud.upgrades_pressed.connect(_upgrades_panel.toggle)
	_upgrades_panel.setup(upgrade_service, _base, stats, resource_types)
	EventBus.resource_changed.connect(_on_resource_changed)
	_update_badge()
	if is_instance_valid(_debug):
		_debug.setup(run, self)
	run.block_broken.connect(func(b: BlockData, d: Dictionary) -> void: EventBus.block_broken.emit(b, d))
	get_viewport().size_changed.connect(_center_world)
	_center_world()


func _process(delta: float) -> void:
	run.advance(delta)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_upgrades"):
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
	SaveManager.load_game()


func _recalculate_stats() -> void:
	StatCalculator.apply(_base, upgrade_service.collect_modifiers(), stats)


func _on_upgrade_purchased(upgrade: UpgradeData, _new_level: int) -> void:
	var stat := upgrade.get_stat_id()
	var before := stats.get_stat(stat)
	_recalculate_stats()
	var after := stats.get_stat(stat)
	var miner_pos := _shaft.get_global_transform_with_canvas() * (_shaft.miner.position + Vector2(0, -40))
	_hud.show_text(miner_pos, "%s %s -> %s" % [StatIds.display_name(stat), StatIds.format_value(stat, before), StatIds.format_value(stat, after)])
	_update_badge()
	SaveManager.save_game()


func _on_resource_changed(_id: StringName, _amount: int, _delta: int) -> void:
	_update_badge()


func _update_badge() -> void:
	_hud.set_upgrades_badge(upgrade_service.any_affordable())


func _center_world() -> void:
	var view_size := get_viewport().get_visible_rect().size
	var world_size := Vector2(ShaftView.VIEW_SIZE) * PIXEL_SCALE
	_world.position = ((view_size - world_size) / 2.0).floor()


func _on_drops_shown(local_position: Vector2, drops: Dictionary) -> void:
	var canvas_pos := _shaft.get_global_transform_with_canvas() * local_position
	_hud.show_drops(canvas_pos, drops)
