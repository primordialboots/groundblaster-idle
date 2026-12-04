extends Node
## Composition root: builds the mining simulation, ticks it every frame and
## hands its signals to the presentation scenes.

## Pixel-art space is 640x360, shown at an integer x3 scale (1920x1080).
const PIXEL_SCALE := 3

@export var layers: Array[LayerData] = []
@export var resource_types: Array[ResourceTypeData] = []
@export var base_stats: MinerBaseStatsData

@onready var _world: Node2D = $World
@onready var _shaft: ShaftView = $World/Shaft
@onready var _hud: HUD = $HUD
@onready var _debug: DebugPanel = $DebugPanel

var run: MiningRun


func _ready() -> void:
	var stats := MinerStats.from_base(base_stats if base_stats != null else MinerBaseStatsData.new())
	run = MiningRun.new(GameState.mine, stats, BlockSelector.new(layers), Rng.new())
	_world.scale = Vector2.ONE * PIXEL_SCALE
	_shaft.setup(run)
	_shaft.drops_shown.connect(_on_drops_shown)
	_hud.setup(resource_types, GameState.mine)
	if is_instance_valid(_debug):
		_debug.setup(run)
	run.block_broken.connect(func(b: BlockData, d: Dictionary) -> void: EventBus.block_broken.emit(b, d))
	get_viewport().size_changed.connect(_center_world)
	_center_world()


func _process(delta: float) -> void:
	run.advance(delta)


func _center_world() -> void:
	var view_size := get_viewport().get_visible_rect().size
	var world_size := Vector2(ShaftView.VIEW_SIZE) * PIXEL_SCALE
	_world.position = ((view_size - world_size) / 2.0).floor()


func _on_drops_shown(local_position: Vector2, drops: Dictionary) -> void:
	var canvas_pos := _shaft.get_global_transform_with_canvas() * local_position
	_hud.show_drops(canvas_pos, drops)
