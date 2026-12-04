class_name Rng
extends RefCounted
## Injectable, seedable random source (TECHNICAL_DESIGN §9, §13).
## All gameplay randomness goes through this so tests and the future offline
## simulator can reproduce results with a fixed seed.

var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	if seed_value == 0:
		_rng.randomize()
	else:
		_rng.seed = seed_value


## Uniform float in [0, 1).
func randf() -> float:
	return _rng.randf()


## Uniform int in [from, to], inclusive.
func randi_range(from: int, to: int) -> int:
	return _rng.randi_range(from, to)


## True with the given probability (0..1).
func chance(probability: float) -> bool:
	if probability <= 0.0:
		return false
	if probability >= 1.0:
		return true
	return _rng.randf() < probability


## Picks an index using non-negative weights. Returns -1 if all weights are 0.
func weighted_index(weights: Array[float]) -> int:
	var total := 0.0
	for w in weights:
		total += maxf(w, 0.0)
	if total <= 0.0:
		return -1
	var roll := _rng.randf() * total
	for i in weights.size():
		roll -= maxf(weights[i], 0.0)
		if roll < 0.0:
			return i
	return weights.size() - 1


func get_state() -> int:
	return _rng.state


func set_state(value: int) -> void:
	_rng.state = value
