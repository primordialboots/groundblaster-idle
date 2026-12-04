class_name RouteChooser
extends RefCounted
## Pure route choice (GAME_DESIGN §6 "Route Preference"): no randomness, no
## clock. Looks `lookahead_rows` rows ahead (the Lantern's reach, at least 1)
## and returns the lane to enter at `row`. Ties keep the current lane, then
## prefer the left-most lane, so behaviour is predictable.


static func choose(map: LayerMap, row: int, current_lane: int, policy: RoutePolicy, lookahead_rows: int = 1) -> int:
	var reach := maxi(lookahead_rows, 1)
	var best_lane := clampi(current_lane, 0, map.lanes - 1)
	var best_score := -INF
	for lane in _options(map, current_lane):
		var s := _best_path(map, row, lane, policy, reach)
		if s > best_score + 0.0001 or (absf(s - best_score) <= 0.0001 and lane == current_lane):
			best_score = s
			best_lane = lane
	return best_lane


## Best total score of a path that enters (row, lane) and continues
## `reach - 1` more rows.
static func _best_path(map: LayerMap, row: int, lane: int, policy: RoutePolicy, reach: int) -> float:
	if not map.in_bounds(row, lane):
		return 0.0
	var here := policy.score(map.trait_at(row, lane))
	if reach <= 1 or row + 1 >= map.rows:
		return here
	var best := -INF
	for next in _options(map, lane):
		best = maxf(best, _best_path(map, row + 1, next, policy, reach - 1))
	return here + best


## Lanes reachable from `lane` at a Junction, left to right.
static func _options(map: LayerMap, lane: int) -> Array[int]:
	var result: Array[int] = []
	for l in range(lane - 1, lane + 2):
		if l >= 0 and l < map.lanes:
			result.append(l)
	return result
