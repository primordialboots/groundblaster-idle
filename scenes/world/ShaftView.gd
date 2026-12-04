class_name ShaftView
extends Node2D
## Presents the mine shaft in a 640x360 pixel space: dug-out shaft above the
## miner, the current block under him and the upcoming blocks below.
## Listens to MiningRun signals; never awards resources or advances depth.

signal drops_shown(local_position: Vector2, drops: Dictionary)

const VIEW_SIZE := Vector2i(640, 360)
const BlockViewScene := preload("res://scenes/world/BlockView.tscn")
const BreakBurstScene := preload("res://scenes/effects/BreakBurst.tscn")

@export var tile_size: int = 16
@export var shaft_width_tiles: int = 3
## Y (pixels) of the top of the block currently being mined.
@export var floor_y: int = 224
@export var scroll_duration: float = 0.12

@onready var _blocks_root: Node2D = $Blocks
@onready var _effects_root: Node2D = $Effects
@onready var miner: MinerView = $Miner

var _run: MiningRun
var _block_views: Array[BlockView] = []
var _scroll_offset: float = 0.0
var _scroll_tween: Tween


func setup(run: MiningRun) -> void:
	_run = run
	run.block_hit.connect(_on_block_hit)
	run.block_broken.connect(_on_block_broken)
	run.queue_changed.connect(_refresh_blocks)
	miner.run = run
	miner.position = Vector2(_shaft_left() + shaft_width_tiles * tile_size / 2.0, floor_y)
	_build_pool()
	_refresh_blocks()


func _shaft_left() -> int:
	return VIEW_SIZE.x / 2 - (shaft_width_tiles * tile_size) / 2


func _build_pool() -> void:
	for view in _block_views:
		view.queue_free()
	_block_views.clear()
	for i in _run.lookahead + 1:
		var view: BlockView = BlockViewScene.instantiate()
		view.tile_size = tile_size
		view.width_tiles = shaft_width_tiles
		_blocks_root.add_child(view)
		_block_views.append(view)


func _refresh_blocks() -> void:
	if _run == null:
		return
	var base_row := _run.state.blocks_broken
	for i in _block_views.size():
		var view := _block_views[i]
		var data: BlockData = null
		if i == 0:
			data = _run.current_block.data if _run.current_block != null else null
		elif i - 1 < _run.upcoming.size():
			data = _run.upcoming[i - 1]
		view.show_block(data, base_row + i)
	if _run.current_block != null:
		_block_views[0].damage_fraction = _run.current_block.damage_fraction()
	_layout()
	queue_redraw()


func _layout() -> void:
	var offset := roundf(_scroll_offset)
	for i in _block_views.size():
		_block_views[i].position.y = floor_y + i * tile_size + offset
		_block_views[i].position.x = _shaft_left()


func _on_block_hit(block: BlockState, result: MiningHitResult) -> void:
	if result.broke_block:
		return
	_block_views[0].damage_fraction = block.damage_fraction()
	_block_views[0].play_hit(result.was_critical)


func _on_block_broken(block: BlockData, drops: Dictionary) -> void:
	var center := Vector2(_shaft_left() + shaft_width_tiles * tile_size / 2.0, floor_y + tile_size / 2.0)
	var burst: BreakBurst = BreakBurstScene.instantiate()
	burst.position = center
	_effects_root.add_child(burst)
	burst.burst(block.placeholder_accent if block.placeholder_accent.a > 0.0 else block.placeholder_color)
	if not drops.is_empty():
		drops_shown.emit(center + Vector2(0, -tile_size * 2), drops)
	# The next block slides up into place.
	if _scroll_tween != null and _scroll_tween.is_valid():
		_scroll_tween.kill()
	_scroll_offset = tile_size
	_scroll_tween = create_tween()
	_scroll_tween.tween_method(_set_scroll, float(tile_size), 0.0, scroll_duration)


func _set_scroll(value: float) -> void:
	_scroll_offset = value
	_layout()
	queue_redraw()


func _draw() -> void:
	if _run == null:
		return
	var layer := _run.state.current_layer
	var wall := layer.wall_color if layer != null else Color(0.25, 0.17, 0.11)
	var backdrop := layer.backdrop_color if layer != null else Color(0.08, 0.06, 0.05)
	var offset := int(roundf(_scroll_offset))
	var left := _shaft_left()
	var right := left + shaft_width_tiles * tile_size
	var base_row := _run.state.blocks_broken
	var first_row := -int(ceil(float(floor_y) / tile_size)) - 1
	var last_row := int(ceil(float(VIEW_SIZE.y - floor_y) / tile_size)) + 1
	# Dug-out shaft above the current block.
	draw_rect(Rect2(left, 0, right - left, floor_y + offset), backdrop)
	# Side walls, tile by tile, with stable per-tile variation.
	var cols := int(ceil(float(left) / tile_size)) + 1
	for row in range(first_row, last_row):
		var y := floor_y + row * tile_size + offset
		for c in cols:
			_draw_wall_tile(Vector2(left - (c + 1) * tile_size, y), wall, base_row + row, -c - 1)
			_draw_wall_tile(Vector2(right + c * tile_size, y), wall, base_row + row, c + 1)
	# Shaft edge lines.
	draw_rect(Rect2(left - 1, 0, 1, VIEW_SIZE.y), wall.darkened(0.5))
	draw_rect(Rect2(right, 0, 1, VIEW_SIZE.y), wall.darkened(0.5))


func _draw_wall_tile(pos: Vector2, base: Color, world_row: int, col: int) -> void:
	var h := hash(Vector2i(world_row, col))
	var shade := float(h % 7) / 7.0 * 0.12
	var color := base.darkened(shade)
	draw_rect(Rect2(pos, Vector2(tile_size, tile_size)), color)
	draw_rect(Rect2(pos.x + (h >> 3) % (tile_size - 2), pos.y + (h >> 7) % (tile_size - 2), 1, 1), color.darkened(0.3))
	draw_rect(Rect2(pos.x + (h >> 11) % (tile_size - 2), pos.y + (h >> 15) % (tile_size - 2), 1, 1), color.lightened(0.1))
