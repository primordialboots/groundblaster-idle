class_name AttackResult
extends RefCounted
## One resolved attack, from the miner or from an enemy.

var damage: float = 0.0
var was_critical: bool = false
## True when this attack came from the miner.
var by_miner: bool = true
