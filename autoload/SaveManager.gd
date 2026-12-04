extends Node
## Reads and writes the save file. Decides nothing about gameplay
## (TECHNICAL_DESIGN §5.5); SaveSchema does the conversion and validation.
##
## Writes go to a temp file first, the previous save is kept as a backup,
## and a broken save falls back to the backup, then to a fresh run.

signal saved
signal loaded(source: String)

const DEFAULT_PATH := "user://save.json"
const AUTOSAVE_SECONDS := 30.0

var save_path: String = DEFAULT_PATH
var autosave_enabled := true
## Set by Main once content is known, so loading can validate ids.
var known_resource_ids: Array = []
var known_upgrades: Dictionary = {}  # StringName -> UpgradeData
var known_boss_ids: Array = []
var known_layer_ids: Array = []
var known_trait_ids: Array = []

var _autosave_timer := 0.0
var _ready_to_save := false


func _ready() -> void:
	get_tree().auto_accept_quit = false


func _process(delta: float) -> void:
	if not autosave_enabled or not _ready_to_save:
		return
	_autosave_timer += delta / maxf(Engine.time_scale, 0.0001)
	if _autosave_timer >= AUTOSAVE_SECONDS:
		_autosave_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if _ready_to_save:
			save_game()
		get_tree().quit()


## Loads into GameState.mine. Returns "save", "backup" or "new".
func load_game() -> String:
	var source := "new"
	if _try_load(save_path):
		source = "save"
	elif _try_load(SaveFile.backup_path(save_path)):
		source = "backup"
		push_warning("SaveManager: main save unreadable, loaded backup")
	else:
		GameState.reset()
	_ready_to_save = true
	loaded.emit(source)
	return source


func save_game() -> bool:
	var data := SaveSchema.to_dict(GameState.mine, int(Time.get_unix_time_from_system()))
	if not SaveFile.write_atomic(save_path, data):
		return false
	saved.emit()
	return true


## Debug: delete save and backup, start a fresh run state.
func delete_save() -> void:
	SaveFile.delete_all(save_path)
	_ready_to_save = false
	GameState.reset()


func _try_load(path: String) -> bool:
	var data := SaveFile.read(path)
	if data.is_empty():
		return false
	var fresh := MineState.new()
	var error := SaveSchema.apply(data, fresh, known_resource_ids, known_upgrades, known_boss_ids, known_layer_ids, known_trait_ids)
	if error != "":
		push_warning("SaveManager: %s rejected: %s" % [path, error])
		return false
	GameState.reset()
	SaveSchema.apply(data, GameState.mine, known_resource_ids, known_upgrades, known_boss_ids, known_layer_ids, known_trait_ids)
	return true
