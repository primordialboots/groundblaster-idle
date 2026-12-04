class_name MiningRun
extends RefCounted
## Drives automatic mining over time. Owns the hit timer, the current block
## and a short queue of upcoming blocks for the shaft view to show.
## advance() is the single entry point for time passing, so active play and
## the future offline simulator share the same rules.

signal block_hit(block: BlockState, result: MiningHitResult)
signal block_broken(block: BlockData, drops: Dictionary)
signal queue_changed

## Hard cap per advance() call so a huge delta can never stall a frame.
const MAX_HITS_PER_ADVANCE := 1000
## Blocks kept ready below the current one (for presentation).
const DEFAULT_LOOKAHEAD := 8
## Absorbs float rounding so e.g. 30 s at 10 hits/s gives exactly 300 hits.
const TIME_EPSILON := 0.000001

var state: MineState
var stats: MinerStats
var selector: BlockSelector
var rng: Rng
var lookahead: int

## Depth cannot go past this (a boss gate). Mining continues ("farming the
## layer") but depth stays at the cap. INF = no gate.
var depth_cap: float = INF
## While true, advance() does nothing (e.g. during combat).
var paused: bool = false

var current_block: BlockState
## Upcoming block definitions, nearest first (excludes current_block).
var upcoming: Array[BlockData] = []

var _hit_timer: float = 0.0
## Depth at which the last queued block starts; used to pick layers ahead.
var _queue_depth: float = 0.0


func _init(p_state: MineState, p_stats: MinerStats, p_selector: BlockSelector, p_rng: Rng, p_lookahead: int = DEFAULT_LOOKAHEAD) -> void:
	state = p_state
	stats = p_stats
	selector = p_selector
	rng = p_rng
	lookahead = maxi(p_lookahead, 0)
	_rebuild_queue()


## Advances the simulation by delta seconds. Returns the number of hits made.
func advance(delta: float) -> int:
	if delta <= 0.0 or current_block == null or paused:
		return 0
	_hit_timer += delta
	var interval := stats.seconds_per_hit()
	var hits := 0
	while _hit_timer + TIME_EPSILON >= interval and hits < MAX_HITS_PER_ADVANCE and not paused:
		_hit_timer = maxf(_hit_timer - interval, 0.0)
		_do_hit()
		hits += 1
	if hits >= MAX_HITS_PER_ADVANCE:
		# Drop the backlog instead of carrying a spike into the next frame.
		_hit_timer = minf(_hit_timer, interval)
	return hits


## Progress (0..1) towards the next hit, for presentation timing.
func hit_progress() -> float:
	return clampf(_hit_timer / stats.seconds_per_hit(), 0.0, 1.0)


## Debug/teleport: jump to a depth and regenerate the blocks ahead.
func set_depth(new_depth: float) -> void:
	state.depth = minf(new_depth, depth_cap)
	_hit_timer = 0.0
	_rebuild_queue()


## Regenerates the current and upcoming blocks from the current depth
## (e.g. after a boss gate opens).
func rebuild_queue() -> void:
	_rebuild_queue()


func is_at_cap() -> bool:
	return state.depth >= depth_cap - TIME_EPSILON


## Depth used to choose layers and blocks: stays inside the gated layer.
func _pick_depth(depth: float) -> float:
	if is_inf(depth_cap):
		return depth
	return minf(depth, depth_cap - 0.5)


func _do_hit() -> void:
	var block := current_block
	var result := MiningService.hit(block, stats, rng)
	if result.broke_block:
		result.drops = selector.scale_drops(result.drops, state.depth, rng)
	block_hit.emit(block, result)
	if not result.broke_block:
		return
	for resource_id in result.drops:
		state.wallet.add(resource_id, int(result.drops[resource_id]))
	state.blocks_broken += 1
	state.depth = minf(state.depth + block.data.depth_value, depth_cap)
	state.current_layer = selector.layer_for_depth(_pick_depth(state.depth))
	block_broken.emit(block.data, result.drops)
	_advance_queue()


func _rebuild_queue() -> void:
	upcoming.clear()
	state.current_layer = selector.layer_for_depth(_pick_depth(state.depth))
	var first := selector.pick_block(_pick_depth(state.depth), rng)
	current_block = _make_state(first) if first != null else null
	_queue_depth = state.depth + (first.depth_value if first != null else 0.0)
	_fill_queue()
	queue_changed.emit()


func _advance_queue() -> void:
	if upcoming.is_empty():
		_fill_queue()
	if upcoming.is_empty():
		current_block = null
		push_error("MiningRun: no block available at depth %s" % state.depth)
	else:
		current_block = _make_state(upcoming.pop_front())
		_fill_queue()
	queue_changed.emit()


## Runtime block at the current depth, with the depth factor on its health.
func _make_state(data: BlockData) -> BlockState:
	return BlockState.new(data, selector.health_multiplier(_pick_depth(state.depth)))


func _fill_queue() -> void:
	while upcoming.size() < lookahead:
		var next := selector.pick_block(_pick_depth(_queue_depth), rng)
		if next == null:
			return
		upcoming.append(next)
		_queue_depth += next.depth_value
