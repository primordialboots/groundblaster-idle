class_name MiningHitResult
extends RefCounted
## Outcome of one mining hit, produced by MiningService.

var damage: float = 0.0
var was_critical: bool = false
var broke_block: bool = false
## resource id (StringName) -> quantity (int). Only filled when broke_block.
var drops: Dictionary = {}
