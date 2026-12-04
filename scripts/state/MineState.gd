class_name MineState
extends RefCounted
## Runtime state of the mining run. Plain data with change signals, so the
## simulation can be tested without autoloads or scenes.

signal depth_changed(new_depth: float)
signal layer_changed(layer: LayerData)

var depth: float = 0.0:
	set(value):
		depth = maxf(value, 0.0)
		max_depth = maxf(max_depth, depth)
		depth_changed.emit(depth)
## Deepest point ever reached; used for unlock conditions.
var max_depth: float = 0.0
## Total blocks broken; also used as the visual row index of the shaft.
var blocks_broken: int = 0
var current_layer: LayerData:
	set(value):
		if value == current_layer:
			return
		current_layer = value
		layer_changed.emit(value)
var wallet := Wallet.new()
## Upgrade id (StringName) -> owned level (int).
var upgrade_levels: Dictionary = {}

# Character
## Current life. Negative = not set yet (filled to max on start).
var miner_life: float = -1.0
var level: int = 1
## XP towards the next level.
var xp: int = 0
## Unspent talent points (spendable from Milestone 5).
var talent_points: int = 0
## Boss id (StringName) -> true.
var defeated_bosses: Dictionary = {}
## Tunnel Map progress: world seed, pass, lane, route taken, Route Preference.
var route := RouteState.new()


func is_boss_defeated(boss_id: StringName) -> bool:
	return defeated_bosses.has(boss_id)
