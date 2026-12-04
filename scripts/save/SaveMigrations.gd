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
			# Example for the first schema change:
			# 1: result = _from_1(result)
			_:
				return {}
	return result
