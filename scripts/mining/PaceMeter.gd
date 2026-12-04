class_name PaceMeter
extends RefCounted
## Measures mining pace (metres per minute) over a sliding time window.
## Used by the HUD feedback and the soak test (GAME_DESIGN §5, the sawtooth).
## Depth going down (knockback, teleport) restarts the window.

var window_seconds: float
var _samples: Array[Vector2] = []  # x = time, y = depth


func _init(p_window_seconds: float = 30.0) -> void:
	window_seconds = maxf(p_window_seconds, 1.0)


func record(time: float, depth: float) -> void:
	if not _samples.is_empty() and depth < _samples[-1].y:
		_samples.clear()
	_samples.append(Vector2(time, depth))
	while _samples.size() > 2 and time - _samples[1].x >= window_seconds:
		_samples.pop_front()


func reset() -> void:
	_samples.clear()


## Seconds covered by the samples.
func span() -> float:
	return _samples[-1].x - _samples[0].x if _samples.size() >= 2 else 0.0


## Metres per minute over the window. 0 until there are two samples.
func metres_per_minute() -> float:
	var t := span()
	if t <= 0.0:
		return 0.0
	return (_samples[-1].y - _samples[0].y) / t * 60.0
