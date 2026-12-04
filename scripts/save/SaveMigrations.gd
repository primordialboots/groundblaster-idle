class_name SaveMigrations
extends RefCounted
## Explicit, step-by-step save migrations (TECHNICAL_DESIGN §10).
## To change the schema: bump SaveSchema.CURRENT_VERSION and add a
## `_from_N` step that turns version N into version N+1. Never silently
## reinterpret old fields.


## Returns the migrated dictionary, or an empty one if it cannot be migrated.
static func migrate(data: Dictionary) -> Dictionary:
	var version := int(data.get("version", -1))
	if version < 1 or version > SaveSchema.CURRENT_VERSION:
		return {}
	var result := data.duplicate(true)
	while int(result["version"]) < SaveSchema.CURRENT_VERSION:
		match int(result["version"]):
			1:
				result = _from_1(result)
			2:
				result = _from_2(result)
			_:
				return {}
	return result


## v1 -> v2 (Milestone 3): adds the player section and defeated bosses.
## v1 saves had no combat, so the miner starts at level 1 with full life.
static func _from_1(data: Dictionary) -> Dictionary:
	data["player"] = {"level": 1, "xp": 0, "talent_points": 0, "life": -1.0}
	data["bosses_defeated"] = []
	data["version"] = 2
	return data


## v2 -> v3 (Milestone 4b): adds the Tunnel Map route. An empty route makes
## the miner start a fresh pass of its current layer with a new world seed.
static func _from_2(data: Dictionary) -> Dictionary:
	data["route"] = {}
	data["version"] = 3
	return data
