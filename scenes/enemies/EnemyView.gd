class_name EnemyView
extends Node2D
## Placeholder enemy: a slime blob or a hulking boss, with a small life bar.
## Pure presentation of a CombatEncounter. Origin = feet, centred.

const OUTLINE := Color(0.05, 0.04, 0.04)
const EYE := Color(1.0, 0.9, 0.55)
const BAR_BG := Color(0.1, 0.05, 0.05)
const BAR_FILL := Color(0.85, 0.2, 0.2)

var enemy: EnemyData
var life_fraction: float = 1.0:
	set(value):
		life_fraction = clampf(value, 0.0, 1.0)
		queue_redraw()

var _flash: float = 0.0
var _lunge: float = 0.0
var _dying := false


func show_enemy(data: EnemyData) -> void:
	enemy = data
	life_fraction = 1.0
	# Slide in from inside the wall.
	var target := position
	position.x += data.placeholder_size.x + 8
	var tween := create_tween()
	tween.tween_property(self, "position", target, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func play_hit() -> void:
	_flash = 1.0


func play_attack() -> void:
	_lunge = 1.0


func play_death() -> void:
	_dying = true
	var tween := create_tween().set_parallel(true)
	tween.tween_property(self, "scale:y", 0.1, 0.3)
	tween.tween_property(self, "modulate:a", 0.0, 0.3)
	tween.chain().tween_callback(queue_free)


func play_retreat() -> void:
	_dying = true
	var tween := create_tween()
	tween.tween_property(self, "position:x", position.x + enemy.placeholder_size.x + 8, 0.4)
	tween.tween_callback(queue_free)


func _process(delta: float) -> void:
	if _flash > 0.0 or _lunge > 0.0:
		_flash = maxf(_flash - delta * 6.0, 0.0)
		_lunge = maxf(_lunge - delta * 5.0, 0.0)
		queue_redraw()


func _draw() -> void:
	if enemy == null:
		return
	var size := Vector2(enemy.placeholder_size)
	var offset := Vector2(-roundf(sin(_lunge * PI) * 4.0), 0)
	draw_set_transform(offset)
	var body := enemy.placeholder_color.lerp(Color.WHITE, _flash * 0.7)
	if enemy.sprite != null:
		draw_texture(enemy.sprite, Vector2(-size.x / 2.0, -size.y))
	elif enemy.is_boss():
		_draw_boss(size, body)
	else:
		_draw_slime(size, body)
	draw_set_transform(Vector2.ZERO)
	if not _dying:
		var w := maxf(size.x, 16.0)
		var top := -size.y - 5.0
		draw_rect(Rect2(-w / 2.0, top, w, 2), BAR_BG)
		draw_rect(Rect2(-w / 2.0, top, roundf(w * life_fraction), 2), BAR_FILL)


func _draw_slime(size: Vector2, body: Color) -> void:
	var x := -size.x / 2.0
	draw_rect(Rect2(x, -size.y + 2, size.x, size.y - 2), OUTLINE)
	draw_rect(Rect2(x + 2, -size.y, size.x - 4, 2), OUTLINE)
	draw_rect(Rect2(x + 1, -size.y + 2, size.x - 2, size.y - 3), body)
	draw_rect(Rect2(x + 3, -size.y + 1, size.x - 6, 1), body.lightened(0.25))
	draw_rect(Rect2(x + 3, -size.y + 4, 2, 2), OUTLINE)
	draw_rect(Rect2(x + 3, -size.y + 4, 1, 1), EYE)


func _draw_boss(size: Vector2, body: Color) -> void:
	var x := -size.x / 2.0
	# Legs
	draw_rect(Rect2(x + 4, -8, 7, 8), OUTLINE)
	draw_rect(Rect2(x + size.x - 11, -8, 7, 8), OUTLINE)
	# Torso
	draw_rect(Rect2(x, -size.y + 6, size.x, size.y - 12), OUTLINE)
	draw_rect(Rect2(x + 1, -size.y + 7, size.x - 2, size.y - 14), body)
	# Head
	draw_rect(Rect2(x + 7, -size.y, size.x - 14, 9), OUTLINE)
	draw_rect(Rect2(x + 8, -size.y + 1, size.x - 16, 7), body.darkened(0.15))
	draw_rect(Rect2(x + 9, -size.y + 3, 3, 2), EYE)
	draw_rect(Rect2(x + size.x - 16, -size.y + 3, 3, 2), EYE)
	# Arm reaching towards the miner, roots and stones on the body
	draw_rect(Rect2(x - 4, -size.y + 12, 6, 14), OUTLINE)
	draw_rect(Rect2(x - 3, -size.y + 13, 4, 12), body.darkened(0.1))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 9:
		var p := Vector2(rng.randi_range(int(x) + 3, int(x + size.x) - 4), rng.randi_range(int(-size.y) + 9, -10))
		draw_rect(Rect2(p, Vector2(2, 1)), body.darkened(0.35))
