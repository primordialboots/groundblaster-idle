class_name XpService
extends RefCounted
## XP awards and level-ups (GAME_DESIGN §11). Each level grants talent points,
## which become spendable in Milestone 5.


## Adds XP and resolves level-ups. Returns the number of levels gained.
static func add_xp(state: MineState, amount: int, curve: XpCurveData) -> int:
	if amount <= 0:
		return 0
	state.xp += amount
	var gained := 0
	while (curve.max_level <= 0 or state.level < curve.max_level) and state.xp >= curve.xp_to_next(state.level):
		state.xp -= curve.xp_to_next(state.level)
		state.level += 1
		state.talent_points += curve.talent_points_per_level
		gained += 1
	if curve.max_level > 0 and state.level >= curve.max_level:
		state.xp = 0
	return gained
