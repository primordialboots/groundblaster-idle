class_name XpCurveData
extends Resource
## XP needed per level (GAME_DESIGN §11). XP to go from level L to L+1:
##   round(base_xp * growth ^ (L - 1))

@export var base_xp: float = 20.0
@export var growth: float = 1.25
@export var talent_points_per_level: int = 1
## 0 = no level cap.
@export var max_level: int = 100


func xp_to_next(level: int) -> int:
	return maxi(int(roundf(base_xp * pow(growth, maxi(level, 1) - 1))), 1)
