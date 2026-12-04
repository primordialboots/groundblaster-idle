extends Node
## Holds the current run state and relays its changes to EventBus.
## Coordinates state only; mining rules live in MiningService / MiningRun.

var mine: MineState


func _ready() -> void:
	reset()


## Starts a fresh run state (no saving until Milestone 2).
func reset() -> void:
	mine = MineState.new()
	mine.wallet.balance_changed.connect(
		func(id: StringName, amount: int, delta: int) -> void: EventBus.resource_changed.emit(id, amount, delta))
	mine.depth_changed.connect(func(d: float) -> void: EventBus.depth_changed.emit(d))
	mine.layer_changed.connect(func(l: LayerData) -> void: EventBus.layer_changed.emit(l))
