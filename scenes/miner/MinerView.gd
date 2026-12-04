class_name MinerView
extends Node2D
## Placeholder miner: a neutral silhouette with a pickaxe swing.
## The swing pose reads MiningRun.hit_progress(), so it always matches the
## simulation's hit timing but never drives it. Origin = feet, centred.

const BODY_COLOR := Color(0.36, 0.33, 0.30)
const SKIN_COLOR := Color(0.78, 0.62, 0.48)
const HELMET_COLOR := Color(0.55, 0.45, 0.22)
const LAMP_COLOR := Color(1.0, 0.92, 0.6)
const HANDLE_COLOR := Color(0.45, 0.30, 0.18)
const PICK_COLOR := Color(0.70, 0.72, 0.75)
const OUTLINE := Color(0.06, 0.05, 0.05)

## Pickaxe angles in radians: raised behind the head, and striking down.
const RAISED_ANGLE := -2.2
const STRIKE_ANGLE := 0.55

var run: MiningRun
var _angle: float = RAISED_ANGLE


func _process(_delta: float) -> void:
	if run == null:
		return
	var t := run.hit_progress()
	# Hit happens at t = 0 (strike pose); the pick rises over the interval.
	var new_angle := lerpf(STRIKE_ANGLE, RAISED_ANGLE, smoothstep(0.0, 0.6, t))
	if not is_equal_approx(new_angle, _angle):
		_angle = new_angle
		queue_redraw()


func _draw() -> void:
	# Legs
	draw_rect(Rect2(-4, -6, 3, 6), OUTLINE)
	draw_rect(Rect2(1, -6, 3, 6), OUTLINE)
	# Body
	draw_rect(Rect2(-5, -16, 10, 11), OUTLINE)
	draw_rect(Rect2(-4, -15, 8, 9), BODY_COLOR)
	# Head
	draw_rect(Rect2(-4, -23, 8, 7), OUTLINE)
	draw_rect(Rect2(-3, -22, 6, 5), SKIN_COLOR)
	# Helmet and lamp
	draw_rect(Rect2(-5, -25, 10, 3), HELMET_COLOR)
	draw_rect(Rect2(3, -24, 2, 2), LAMP_COLOR)
	# Pickaxe: pivot at the shoulder.
	var shoulder := Vector2(2, -13)
	var dir := Vector2.RIGHT.rotated(_angle)
	var tip := shoulder + dir * 13.0
	draw_line(shoulder, tip, HANDLE_COLOR, 2.0)
	var head_dir := dir.orthogonal()
	draw_line(tip - head_dir * 5.0, tip + head_dir * 5.0, PICK_COLOR, 2.0)
