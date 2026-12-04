class_name MineState
extends RefCounted
## Runtime state of the mining run. Plain data with change signals, so the
## simulation can be tested without autoloads or scenes.

signal depth_changed(new_depth: float)
signal layer_changed(layer: LayerData)

var depth: float = 0.0:
	set(value):
		depth = maxf(value, 0.0)
		depth_changed.emit(depth)
## Total blocks broken; also used as the visual row index of the shaft.
var blocks_broken: int = 0
var current_layer: LayerData:
	set(value):
		if value == current_layer:
			return
		current_layer = value
		layer_changed.emit(value)
var wallet := Wallet.new()
