class_name SaveFile
extends RefCounted
## File I/O for saves, without autoloads so it can be tested headless.
## Writes go to "<path>.tmp" first; the previous file becomes "<path>.bak".


static func backup_path(path: String) -> String:
	return path + ".bak"


## Writes data as JSON. Returns true on success.
static func write_atomic(path: String, data: Dictionary) -> bool:
	var tmp_path := path + ".tmp"
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("SaveFile: cannot write %s (%s)" % [tmp_path, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(backup_path(path)):
			DirAccess.remove_absolute(backup_path(path))
		DirAccess.rename_absolute(path, backup_path(path))
	var err := DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("SaveFile: cannot move save into place (%s)" % error_string(err))
		return false
	return true


## Reads and migrates a save. Returns {} if missing, corrupt or unsupported.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		push_warning("SaveFile: %s is not valid JSON" % path)
		return {}
	var parsed: Dictionary = json.data
	var migrated := SaveMigrations.migrate(parsed)
	if migrated.is_empty():
		push_warning("SaveFile: %s has an unsupported version" % path)
	return migrated


static func delete_all(path: String) -> void:
	for p in [path, backup_path(path), path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
