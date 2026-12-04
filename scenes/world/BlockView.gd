class_name BlockView
extends Node2D
## Draws one shaft-wide row of a block with placeholder pixel art.
## Pure presentation: it never changes block health or awards drops.

const CRACK_COLOR := Color(0.05, 0.03, 0.02, 0.85)
## How far an overlay may stick up into the row above. Only upwards: the row
## below is drawn later and would cover anything that hangs down.
const OVERLAY_OVERFLOW := 4

var tile_size: int = 16
var width_tiles: int = 3
var block: BlockData
## Stable per-row seed so speckles do not flicker.
var row_seed: int = 0
var damage_fraction: float = 0.0:
	set(value):
		damage_fraction = value
		queue_redraw()

## True when breaking this block will start an encounter.
var monster_marked: bool = false:
	set(value):
		if value != monster_marked:
			monster_marked = value
			queue_redraw()

var _shake: float = 0.0
var _shake_x: int = 0


func show_block(data: BlockData, seed_value: int) -> void:
	block = data
	row_seed = seed_value
	damage_fraction = 0.0
	_shake = 0.0
	_shake_x = 0
	visible = data != null
	queue_redraw()


func play_hit(critical: bool) -> void:
	_shake = 2.0 if critical else 1.0


func _process(delta: float) -> void:
	if _shake <= 0.0 and _shake_x == 0:
		return
	_shake = maxf(_shake - delta * 12.0, 0.0)
	var new_x := int(roundf(sin(Time.get_ticks_msec() * 0.09) * _shake))
	if new_x != _shake_x:
		_shake_x = new_x
		queue_redraw()


func _draw() -> void:
	if block == null:
		return
	draw_set_transform(Vector2(_shake_x, 0))
	if block.sprite != null:
		for i in width_tiles:
			draw_texture_rect(block.sprite, Rect2(i * tile_size, 0, tile_size, tile_size), false)
		_draw_overlays()
	else:
		_draw_placeholder()
	if monster_marked:
		_draw_monster_mark()
	_draw_cracks()


func _draw_placeholder() -> void:
	var w := width_tiles * tile_size
	draw_rect(Rect2(0, 0, w, tile_size), block.placeholder_color)
	# Top highlight and bottom shade give each row a readable edge.
	draw_rect(Rect2(0, 0, w, 1), block.placeholder_color.lightened(0.18))
	draw_rect(Rect2(0, tile_size - 1, w, 1), block.placeholder_color.darkened(0.35))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(row_seed)
	for i in 10:
		var p := Vector2(rng.randi_range(1, w - 2), rng.randi_range(2, tile_size - 3))
		draw_rect(Rect2(p, Vector2.ONE), block.placeholder_color.darkened(0.25))
	if block.placeholder_accent.a > 0.0:
		for i in 7:
			var p := Vector2(rng.randi_range(2, w - 4), rng.randi_range(3, tile_size - 5))
			draw_rect(Rect2(p, Vector2(2, 2)), block.placeholder_accent)
			draw_rect(Rect2(p, Vector2.ONE), block.placeholder_accent.lightened(0.4))


## Ore chunks and roots at stable random spots: one per slot across the row,
## sometimes mirrored, sometimes poking up past the top edge.
func _draw_overlays() -> void:
	if block.overlays.is_empty() or block.overlays_per_row <= 0:
		return
	var w := width_tiles * tile_size
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(row_seed * 17 + 3)
	var slot := float(w) / block.overlays_per_row
	for i in block.overlays_per_row:
		var tex: Texture2D = block.overlays[rng.randi_range(0, block.overlays.size() - 1)]
		var size := tex.get_size()
		var x := clampf(floorf(i * slot + rng.randf_range(0.0, slot - size.x)), 0.0, w - size.x)
		var y_max := tile_size - size.y
		var y := float(rng.randi_range(mini(-OVERLAY_OVERFLOW, int(y_max)), int(y_max)))
		if rng.randf() < 0.5:
			# Mirrored: flip around the overlay's own right edge.
			draw_set_transform(Vector2(_shake_x + x + size.x, y), 0.0, Vector2(-1, 1))
		else:
			draw_set_transform(Vector2(_shake_x + x, y))
		draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2(_shake_x, 0))


## A dark hollow on the tunnel side with two glowing eyes.
func _draw_monster_mark() -> void:
	var w := width_tiles * tile_size
	var hollow := Rect2(w - 14, 3, 12, tile_size - 6)
	draw_rect(hollow, Color(0.04, 0.03, 0.03))
	draw_rect(Rect2(hollow.position.x - 1, hollow.position.y + 2, 1, hollow.size.y - 4), Color(0.04, 0.03, 0.03))
	var eye := Color(1.0, 0.85, 0.3)
	draw_rect(Rect2(hollow.position.x + 3, hollow.position.y + 4, 2, 1), eye)
	draw_rect(Rect2(hollow.position.x + 7, hollow.position.y + 4, 2, 1), eye)


func _draw_cracks() -> void:
	if damage_fraction <= 0.0:
		return
	var w := width_tiles * tile_size
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(row_seed * 31 + 7)
	var cracks := int(ceil(damage_fraction * 6.0))
	for i in cracks:
		var x := float(rng.randi_range(2, w - 3))
		var y := 0.0
		var steps := 2 + int(damage_fraction * 4.0)
		for s in steps:
			var nx := clampf(x + rng.randi_range(-2, 2), 1.0, w - 2.0)
			var ny := minf(y + rng.randi_range(2, 4), tile_size - 1.0)
			draw_line(Vector2(x, y), Vector2(nx, ny), CRACK_COLOR, 1.0)
			x = nx
			y = ny
