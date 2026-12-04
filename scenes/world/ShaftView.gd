class_name ShaftView
extends Node2D
## Presents the mine shaft in a 640x360 pixel space: dug-out shaft above the
## miner, the current block under him, the upcoming blocks below, and enemies
## stepping out of a side tunnel. Listens to RunSimulation / MiningRun signals;
## never awards resources, advances depth or decides combat.

signal drops_shown(local_position: Vector2, drops: Dictionary)
signal text_shown(local_position: Vector2, text: String, color: Color)

const HIT_COLOR := Color(0.95, 0.92, 0.85)
const CRIT_COLOR := Color(1.0, 0.75, 0.2)
const HURT_COLOR := Color(1.0, 0.35, 0.3)
const INFO_COLOR := Color(0.95, 0.78, 0.25)

const VIEW_SIZE := Vector2i(640, 360)
const BlockViewScene := preload("res://scenes/world/BlockView.tscn")
const BreakBurstScene := preload("res://scenes/effects/BreakBurst.tscn")
const EnemyScene := preload("res://scenes/enemies/Enemy.tscn")

@export var tile_size: int = 16
@export var shaft_width_tiles: int = 3
## Y (pixels) of the top of the block currently being mined.
@export var floor_y: int = 224
@export var scroll_duration: float = 0.12

@onready var _blocks_root: Node2D = $Blocks
@onready var _effects_root: Node2D = $Effects
@onready var miner: MinerView = $Miner

var _run: MiningRun
var _sim: RunSimulation
var _enemy: EnemyView
## Side tunnel carved for the current enemy (empty when none).
var _alcove := Rect2()
var _block_views: Array[BlockView] = []
var _scroll_offset: float = 0.0
var _scroll_tween: Tween
## Lane shown as chosen on the route signs; redraw when it changes.
var _shown_choice: int = -2


func setup(sim: RunSimulation) -> void:
	_sim = sim
	_run = sim.mining
	_run.block_hit.connect(_on_block_hit)
	_run.block_broken.connect(_on_block_broken)
	_run.queue_changed.connect(_refresh_blocks)
	sim.encounter_started.connect(_on_encounter_started)
	sim.encounter_ended.connect(_on_encounter_ended)
	sim.xp_gained.connect(_on_xp_gained)
	sim.boss_defeated.connect(_on_boss_defeated)
	sim.mode_changed.connect(_on_mode_changed)
	miner.sim = sim
	_place_miner(false)
	_build_pool()
	_refresh_blocks()
	if sim.mode == RunSimulation.Mode.COMBAT and sim.encounter != null:
		_on_encounter_started(sim.encounter)


func _process(_delta: float) -> void:
	if _sim == null or is_inf(_run.junction_stop()):
		return
	var choice := _sim.navigator.upcoming_choice(_sim.state.depth)
	if choice != _shown_choice:
		_shown_choice = choice
		queue_redraw()


func _miner_center_x() -> float:
	return _shaft_left() + shaft_width_tiles * tile_size / 2.0


func _place_miner(fighting: bool) -> void:
	miner.position = Vector2(_shaft_left() + 12 if fighting else _miner_center_x(), floor_y)


func _text_anchor() -> Vector2:
	return Vector2(_miner_center_x(), floor_y - tile_size * 2)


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
	# Mark the block a monster hides behind (GAME_DESIGN §8: readable ahead).
	var marked := _sim.blocks_until_encounter() - 1 if _sim != null else -1
	for i in _block_views.size():
		_block_views[i].monster_marked = i == marked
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


func _on_encounter_started(encounter: CombatEncounter) -> void:
	if is_instance_valid(_enemy):
		_enemy.queue_free()
	_place_miner(true)
	var size := Vector2(encounter.enemy.placeholder_size)
	var right := float(_shaft_left() + shaft_width_tiles * tile_size)
	var center_x := roundf(right + size.x / 2.0 - 10.0)
	_alcove = Rect2(right, floor_y - size.y - 8, center_x + size.x / 2.0 + 5.0 - right, size.y + 8)
	_enemy = EnemyScene.instantiate()
	_enemy.position = Vector2(center_x, floor_y)
	_effects_root.add_child(_enemy)
	_enemy.show_enemy(encounter.enemy)
	encounter.miner_attacked.connect(_on_miner_attacked.bind(encounter))
	encounter.enemy_attacked.connect(_on_enemy_attacked)
	if encounter.is_boss():
		text_shown.emit(_text_anchor() + Vector2(0, -16), "%s!" % encounter.enemy.display_name, HURT_COLOR)
	queue_redraw()


func _on_miner_attacked(result: AttackResult, encounter: CombatEncounter) -> void:
	miner.play_attack()
	if not is_instance_valid(_enemy):
		return
	_enemy.play_hit()
	_enemy.life_fraction = encounter.enemy_life / encounter.enemy.max_life
	var text := "%d%s" % [int(ceilf(result.damage)), "!" if result.was_critical else ""]
	text_shown.emit(_enemy.position + Vector2(0, -encounter.enemy.placeholder_size.y - 10), text, CRIT_COLOR if result.was_critical else HIT_COLOR)


func _on_enemy_attacked(result: AttackResult) -> void:
	miner.play_hurt()
	if is_instance_valid(_enemy):
		_enemy.play_attack()
	text_shown.emit(miner.position + Vector2(0, -34), "-%d" % int(ceilf(result.damage)), HURT_COLOR)


func _on_encounter_ended(encounter: CombatEncounter, victory: bool, drops: Dictionary) -> void:
	if is_instance_valid(_enemy):
		if victory:
			_enemy.play_death()
			_enemy = null
		elif encounter.is_boss():
			_enemy.play_retreat()
			_enemy = null
	if victory:
		_alcove = Rect2()
		_place_miner(false)
		if not drops.is_empty():
			drops_shown.emit(_text_anchor(), drops)
	else:
		text_shown.emit(_text_anchor(), "Defeated! Recovering...", HURT_COLOR)
	queue_redraw()


func _on_mode_changed(mode: RunSimulation.Mode) -> void:
	if mode == RunSimulation.Mode.MINING and not is_instance_valid(_enemy):
		_alcove = Rect2()
		_place_miner(false)
		queue_redraw()


func _on_xp_gained(_amount: int, levels: int) -> void:
	if levels > 0:
		text_shown.emit(_text_anchor() + Vector2(0, -24), "LEVEL UP! Level %d" % _sim.state.level, INFO_COLOR)


func _on_boss_defeated(boss: BossData, unlocked: LayerData) -> void:
	var text := "%s defeated!" % boss.display_name
	if unlocked != null:
		text += " %s unlocked" % unlocked.display_name
	text_shown.emit(_text_anchor() + Vector2(0, -40), text, INFO_COLOR)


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
	_draw_route(left, right, offset, backdrop, wall)
	# Side tunnel for the current enemy.
	if _alcove.size != Vector2.ZERO:
		draw_rect(_alcove, backdrop)
		draw_rect(Rect2(_alcove.position.x, _alcove.position.y - 1, _alcove.size.x, 1), wall.darkened(0.5))
	# Shaft edge lines, tinted with the section's Trait colour.
	var route_trait := _sim.navigator.current_trait() if _sim != null else null
	var edge := route_trait.color.darkened(0.35) if route_trait != null else wall.darkened(0.5)
	var edge_bottom := _junction_y(offset) if _junction_y(offset) >= 0 else VIEW_SIZE.y
	draw_rect(Rect2(left - 1, 0, 1, edge_bottom), edge)
	if _alcove.size == Vector2.ZERO:
		draw_rect(Rect2(right, 0, 1, edge_bottom), edge)
	else:
		draw_rect(Rect2(right, 0, 1, _alcove.position.y), edge)
		draw_rect(Rect2(right, _alcove.end.y, 1, edge_bottom - _alcove.end.y), edge)


## Y of the Junction row (the first row past the queued blocks), or -1
## when no Junction is in view.
func _junction_y(offset: int) -> int:
	if _run == null or is_inf(_run.junction_stop()):
		return -1
	var rows := (1 if _run.current_block != null else 0) + _run.upcoming.size()
	var y := floor_y + rows * tile_size + offset
	return y if y < VIEW_SIZE.y else -1


## Tunnel Map in the side view (GAME_DESIGN §6): unknown rock below the
## Junction, a small chamber at it, openings to the reachable lanes and a
## route sign per option in its Trait colour. The chosen one is outlined.
func _draw_route(left: int, right: int, offset: int, backdrop: Color, wall: Color) -> void:
	var y := _junction_y(offset)
	if y < 0 or _sim == null:
		return
	var base_row := _run.state.blocks_broken
	var rows_below := int(ceil(float(VIEW_SIZE.y - y) / tile_size)) + 1
	for r in rows_below:
		for c in shaft_width_tiles:
			_draw_wall_tile(Vector2(left + c * tile_size, y + r * tile_size), wall, base_row + 1000 + r, c)
	var lane := _sim.state.route.lane
	for o in _sim.navigator.junction_options(_sim.state.depth):
		var t: RouteTraitData = o["trait"]
		var step: int = int(o["lane"]) - lane
		var color := t.color if t != null else Color(0.7, 0.7, 0.7)
		var sign_pos: Vector2
		if step == 0:
			draw_rect(Rect2(left, y, right - left, tile_size), backdrop)
			sign_pos = Vector2((left + right) / 2.0 - 4, y + tile_size + 2)
		else:
			var opening := Rect2(left - tile_size * 2, y, tile_size * 2, tile_size) if step < 0 else Rect2(right, y, tile_size * 2, tile_size)
			draw_rect(opening, backdrop)
			draw_rect(Rect2(left, y, right - left, tile_size), backdrop)
			sign_pos = Vector2(opening.position.x + (2 if step < 0 else opening.size.x - 10), y - 10)
		var plaque := Rect2(sign_pos, Vector2(8, 8))
		if bool(o["chosen"]):
			draw_rect(plaque.grow(1), Color(0.95, 0.95, 1.0))
		draw_rect(plaque, color.darkened(0.55))
		draw_rect(plaque.grow(-2), color)


func _draw_wall_tile(pos: Vector2, base: Color, world_row: int, col: int) -> void:
	var h := hash(Vector2i(world_row, col))
	var shade := float(h % 7) / 7.0 * 0.12
	var color := base.darkened(shade)
	draw_rect(Rect2(pos, Vector2(tile_size, tile_size)), color)
	draw_rect(Rect2(pos.x + (h >> 3) % (tile_size - 2), pos.y + (h >> 7) % (tile_size - 2), 1, 1), color.darkened(0.3))
	draw_rect(Rect2(pos.x + (h >> 11) % (tile_size - 2), pos.y + (h >> 15) % (tile_size - 2), 1, 1), color.lightened(0.1))
