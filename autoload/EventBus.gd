extends Node
## Global events only (TECHNICAL_DESIGN §5.4). Local scene communication uses
## direct signals; state changes have clear owners in GameState.

signal resource_changed(resource_id: StringName, new_amount: int, delta: int)
signal depth_changed(new_depth: float)
signal layer_changed(layer: LayerData)
signal block_broken(block: BlockData, drops: Dictionary)
