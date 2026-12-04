class_name MinerView
extends Node2D
## The miner: a 32x32 sprite (idle frame plus a 4-frame swing sheet) with the
## pickaxe or weapon drawn procedurally on top, so tool tiers stay visible.
## The swing pose reads RunSimulation.swing_progress(), so it always matches
## the simulation's hit/attack timing but never drives it. Origin = feet.

const IDLE_TEXTURE: Texture2D = preload("res://assets/sprites/miner/miner_idle.png")
## Swing sheet, left to right: arms forward, raising, fully raised, strike.
const SWING_TEXTURE: Texture2D = preload("res://assets/sprites/miner/miner_swing.png")
const FRAME_SIZE := Vector2(32, 32)
## Top-left of the 32x32 frame relative to the feet (bottom row lands on y = -1).
const SPRITE_OFFSET := Vector2(-16, -29)
const IDLE_FRAME := -1
const STRIKE_FRAME := 3

## Pickaxe angles in radians: raised behind the head, and striking down.
const RAISED_ANGLE := -2.2
const STRIKE_ANGLE := 0.55
## In combat the miner swings sideways at the enemy.
const COMBAT_RAISED_ANGLE := -1.7
const COMBAT_STRIKE_ANGLE := 0.05
const RESTING_ANGLE := 1.2

var sim: RunSimulation
## Pickaxe look per tier (digging); null = default look.
var pickaxe_look: ToolLookData
var pickaxe_tier: int = 0:
	set(value):
		pickaxe_tier = value
		queue_redraw()
## Weapon look per tier (fighting); null = the pickaxe is used.
var weapon_look: ToolLookData
var weapon_tier: int = 0:
	set(value):
		weapon_tier = value
		queue_redraw()
var _fighting := false
var _angle: float = RAISED_ANGLE
var _frame: int = IDLE_FRAME
var _hurt: float = 0.0


func play_attack() -> void:
	pass  # The swing pose already follows the attack timer.


func play_hurt() -> void:
	_hurt = 1.0


func _process(delta: float) -> void:
	if sim == null:
		return
	var new_angle := RESTING_ANGLE
	var new_frame := IDLE_FRAME
	var t := sim.swing_progress()
	# A hit lands at t = 0 (strike pose); the pick rises over the interval.
	match sim.mode:
		RunSimulation.Mode.MINING:
			new_angle = lerpf(STRIKE_ANGLE, RAISED_ANGLE, smoothstep(0.0, 0.6, t))
			new_frame = swing_frame(t)
		RunSimulation.Mode.COMBAT:
			new_angle = lerpf(COMBAT_STRIKE_ANGLE, COMBAT_RAISED_ANGLE, smoothstep(0.0, 0.6, t))
			new_frame = swing_frame(t)
	if new_frame != _frame:
		_frame = new_frame
		queue_redraw()
	var fighting := sim.mode == RunSimulation.Mode.COMBAT
	if fighting != _fighting:
		_fighting = fighting
		queue_redraw()
	modulate.a = 0.55 if sim.mode == RunSimulation.Mode.RECOVERING else 1.0
	if _hurt > 0.0:
		_hurt = maxf(_hurt - delta * 5.0, 0.0)
		modulate = Color(1.0, 1.0 - _hurt * 0.6, 1.0 - _hurt * 0.6, modulate.a)
	elif modulate.r != 1.0 or modulate.g != 1.0:
		modulate = Color(1, 1, 1, modulate.a)
	if not is_equal_approx(new_angle, _angle):
		_angle = new_angle
		queue_redraw()


## Swing sheet frame for a swing progress t (0 = the hit just landed).
static func swing_frame(t: float) -> int:
	if t < 0.12:
		return STRIKE_FRAME
	if t < 0.3:
		return 0
	if t < 0.5:
		return 1
	return 2


func _draw() -> void:
	if _frame == IDLE_FRAME:
		draw_texture(IDLE_TEXTURE, SPRITE_OFFSET)
	else:
		var region := Rect2(Vector2(_frame * FRAME_SIZE.x, 0), FRAME_SIZE)
		draw_texture_rect_region(SWING_TEXTURE, Rect2(SPRITE_OFFSET, FRAME_SIZE), region)
	# Pickaxe: pivot at the shoulder.
	var shoulder := Vector2(2, -14)
	var dir := Vector2.RIGHT.rotated(_angle)
	var tip := shoulder + dir * 13.0
	if _fighting and weapon_look != null:
		_draw_blade(shoulder, dir)
		return
	var look := pickaxe_look if pickaxe_look != null else ToolLookData.new()
	draw_line(shoulder, tip, look.handle_color(pickaxe_tier), 2.0)
	var head_dir := dir.orthogonal()
	var half := look.head_half_length(pickaxe_tier)
	draw_line(tip - head_dir * half, tip + head_dir * half, look.head_color(pickaxe_tier), 2.0)
	var glint := look.glint_color(pickaxe_tier)
	if glint.a > 0.0:
		draw_rect(Rect2((tip + head_dir * half).floor() - Vector2(1, 1), Vector2(2, 2)), glint)
		draw_rect(Rect2((tip - head_dir * half).floor() - Vector2(1, 1), Vector2(2, 2)), glint)


## The weapon in combat: short grip, crossguard, then the blade.
func _draw_blade(shoulder: Vector2, dir: Vector2) -> void:
	var grip_end := shoulder + dir * 4.0
	draw_line(shoulder, grip_end, weapon_look.handle_color(weapon_tier), 2.0)
	var guard := dir.orthogonal() * 3.0
	draw_line(grip_end - guard, grip_end + guard, weapon_look.handle_color(weapon_tier), 2.0)
	var blade_tip := grip_end + dir * weapon_look.head_half_length(weapon_tier) * 1.6
	draw_line(grip_end, blade_tip, weapon_look.head_color(weapon_tier), 2.0)
	var glint := weapon_look.glint_color(weapon_tier)
	if glint.a > 0.0:
		draw_rect(Rect2(blade_tip.floor() - Vector2(1, 1), Vector2(2, 2)), glint)
