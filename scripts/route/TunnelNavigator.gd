class_name TunnelNavigator
extends RefCounted
## Runs the Tunnel Map for the simulation (GAME_DESIGN §6): which Trait
## applies at a depth, where the next Junction is, and which lane the miner
## takes there. Holds no scene references; the same rules serve active and
## offline play.

signal pass_started(layer: LayerData, pass_number: int)

const EPSILON := 0.0001

var state: MineState
var selector: BlockSelector
## How many rows ahead the chooser may look (the Lantern, from 4d).
var lookahead_rows: int = 1

var _map: LayerMap
var _layer: LayerData


func _init(p_state: MineState, p_selector: BlockSelector, rng: Rng) -> void:
	state = p_state
	selector = p_selector
	if state.route.world_seed == 0:
		state.route.world_seed = rng.randi_range(1, 2147483646)
	state.layer_changed.connect(sync)
	if state.current_layer != null:
		sync(state.current_layer)


## Called when the miner's layer changes: entering a different layer
## starts a new pass there with a freshly seeded map.
func sync(layer: LayerData) -> void:
	if layer == null:
		return
	var route := state.route
	if route.layer_id != layer.id or route.pass_number <= 0:
		start_pass(layer)
	elif _layer != layer or _map == null:
		route.lane = clampi(route.lane, 0, maxi(layer.lane_count, 1) - 1)
		_build(layer)


## Starts a new pass through `layer` with a freshly seeded map (also when
## the miner is already in that layer: a repeat pass from its top).
func start_pass(layer: LayerData) -> void:
	var route := state.route
	route.layer_id = layer.id
	route.pass_number = int(route.passes.get(layer.id, 0)) + 1
	route.passes[layer.id] = route.pass_number
	route.lane = _middle_lane(layer)
	route.taken.clear()
	route.planned_lane = -1
	_build(layer)
	var row := layer.row_for_depth(state.depth)
	while route.taken.size() <= row:
		route.taken.append(route.lane)
	pass_started.emit(layer, route.pass_number)


func current_map() -> LayerMap:
	return _map


func current_layer() -> LayerData:
	return _layer


## Trait of the section at `depth` on the current lane. null outside the
## current pass's layer or when the layer has no map.
func trait_at(depth: float) -> RouteTraitData:
	if _map == null or _layer == null or not _layer.has_map() or not _layer.contains_depth(depth):
		return null
	return _map.trait_at(_layer.row_for_depth(depth), state.route.lane)


## Trait the miner is in now.
func current_trait() -> RouteTraitData:
	return trait_at(state.depth)


## Depth of the first Junction strictly below `depth` (INF if none ahead in
## this layer). Junctions sit between sections, never at the Boss Gate.
func next_junction_depth(depth: float) -> float:
	if _layer == null or not _layer.has_map() or not _layer.contains_depth(depth):
		return INF
	var seg := float(_layer.segment_length_m)
	var k := floorf((depth - _layer.start_depth) / seg + EPSILON) + 1.0
	var junction := _layer.start_depth + k * seg
	if junction >= _layer.gate_depth() - EPSILON:
		return INF
	return junction


## True when `depth` sits on a Junction of the current layer.
func is_junction(depth: float) -> bool:
	if _layer == null or not _layer.has_map() or not _layer.contains_depth(depth):
		return false
	var offset := depth - _layer.start_depth
	if offset < EPSILON:
		return false
	var seg := float(_layer.segment_length_m)
	return absf(offset - roundf(offset / seg) * seg) < EPSILON


## Lanes the miner may take at the next Junction.
func options() -> Array[int]:
	if _map == null:
		return []
	return RouteChooser._options(_map, state.route.lane)


## Player choice for the next Junction. Returns false if not reachable.
func plan(lane: int) -> bool:
	if not lane in options():
		return false
	state.route.planned_lane = lane
	return true


## The lane the miner will take at the next Junction right now: the
## player's plan, else the Route Preference.
func upcoming_choice(depth: float) -> int:
	var route := state.route
	if _map == null:
		return route.lane
	if route.planned_lane >= 0 and route.planned_lane in options():
		return route.planned_lane
	var row := _layer.row_for_depth(next_junction_depth(depth) if not is_junction(depth) else depth)
	return RouteChooser.choose(_map, row, route.lane, route.policy, lookahead_rows)


## The choices at the next Junction below `depth`: one entry per reachable
## lane, left to right: { lane, trait, chosen }.
func junction_options(depth: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if _map == null:
		return result
	var junction := depth if is_junction(depth) else next_junction_depth(depth)
	if is_inf(junction):
		return result
	var row := _layer.row_for_depth(junction)
	var chosen := upcoming_choice(depth)
	for lane in options():
		result.append({"lane": lane, "trait": _map.trait_at(row, lane), "chosen": lane == chosen})
	return result


## Blocks to dig sideways when moving from one lane to another.
func lane_change_cost(from_lane: int, to_lane: int) -> int:
	if from_lane == to_lane or _layer == null:
		return 0
	return maxi(_layer.lane_change_blocks, 0)


## Takes the Junction at `depth`. Returns { from, to, row, trait }.
func resolve_junction(depth: float) -> Dictionary:
	var route := state.route
	var from := route.lane
	var to := upcoming_choice(depth)
	var row := _layer.row_for_depth(depth) if _layer != null else 0
	route.lane = to
	route.planned_lane = -1
	if route.taken.size() > row:
		route.taken.resize(row)
	while route.taken.size() < row:
		route.taken.append(from)
	route.taken.append(to)
	return {"from": from, "to": to, "row": row, "trait": trait_at(depth)}


func _build(layer: LayerData) -> void:
	_layer = layer
	if not layer.has_map():
		_map = null
		return
	var seed_value := LayerMapGenerator.pass_seed(state.route.world_seed, layer.id, state.route.pass_number)
	_map = LayerMapGenerator.generate(layer, seed_value)


static func _middle_lane(layer: LayerData) -> int:
	return maxi(layer.lane_count, 1) / 2
