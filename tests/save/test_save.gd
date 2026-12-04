extends TestCase
## Save schema, validation, migration and file fallback (TECHNICAL_DESIGN §10, §13).

const PATH := "user://test_save.json"


func _known_upgrades() -> Dictionary:
	var u := UpgradeData.new()
	u.id = &"power"
	u.max_level = 10
	return {&"power": u}


func _sample_state() -> MineState:
	var s := MineState.new()
	s.depth = 42.0
	s.blocks_broken = 42
	s.wallet.add(&"gold", 123)
	s.wallet.add(&"copper", 7)
	s.upgrade_levels[&"power"] = 3
	return s


func test_roundtrip_keeps_progress() -> void:
	var data := SaveSchema.to_dict(_sample_state(), 1700000000)
	var loaded := MineState.new()
	var err := SaveSchema.apply(JSON.parse_string(JSON.stringify(data)), loaded, [&"gold", &"copper"], _known_upgrades())
	assert_eq(err, "")
	assert_near(loaded.depth, 42.0)
	assert_near(loaded.max_depth, 42.0)
	assert_eq(loaded.blocks_broken, 42)
	assert_eq(loaded.wallet.get_amount(&"gold"), 123)
	assert_eq(loaded.wallet.get_amount(&"copper"), 7)
	assert_eq(int(loaded.upgrade_levels[&"power"]), 3)


func test_saved_at_is_unix_time() -> void:
	var data := SaveSchema.to_dict(_sample_state(), 1700000000)
	assert_eq(data["saved_at"], 1700000000)
	assert_eq(data["version"], SaveSchema.CURRENT_VERSION)


func test_invalid_values_are_clamped_or_dropped() -> void:
	var data := {
		"version": 1,
		"mine": {"depth": -5, "max_depth": "lots", "blocks_broken": -2},
		"resources": {"gold": -50, "copper": 9, "unobtainium": 99},
		"upgrades": {"power": 999, "ghost": 2},
	}
	var s := MineState.new()
	assert_eq(SaveSchema.apply(data, s, [&"gold", &"copper"], _known_upgrades()), "")
	assert_near(s.depth, 0.0)
	assert_eq(s.blocks_broken, 0)
	assert_eq(s.wallet.get_amount(&"gold"), 0)
	assert_eq(s.wallet.get_amount(&"copper"), 9)
	assert_eq(s.wallet.get_amount(&"unobtainium"), 0, "unknown resource dropped")
	assert_eq(int(s.upgrade_levels[&"power"]), 10, "clamped to max level")
	assert_false(s.upgrade_levels.has(&"ghost"), "unknown upgrade dropped")


func test_missing_mine_section_is_rejected() -> void:
	var s := MineState.new()
	assert_true(SaveSchema.apply({"version": 1}, s, [], {}) != "")


func test_future_or_missing_version_not_migrated() -> void:
	assert_true(SaveMigrations.migrate({"version": SaveSchema.CURRENT_VERSION + 1}).is_empty())
	assert_true(SaveMigrations.migrate({}).is_empty())
	assert_false(SaveMigrations.migrate({"version": SaveSchema.CURRENT_VERSION}).is_empty())


func test_file_write_and_read() -> void:
	SaveFile.delete_all(PATH)
	assert_true(SaveFile.write_atomic(PATH, SaveSchema.to_dict(_sample_state(), 1)))
	var data := SaveFile.read(PATH)
	assert_eq(int(data["mine"]["blocks_broken"]), 42)
	assert_false(FileAccess.file_exists(PATH + ".tmp"), "temp file cleaned up")
	SaveFile.delete_all(PATH)


func test_second_write_keeps_backup() -> void:
	SaveFile.delete_all(PATH)
	var s := _sample_state()
	SaveFile.write_atomic(PATH, SaveSchema.to_dict(s, 1))
	s.blocks_broken = 99
	SaveFile.write_atomic(PATH, SaveSchema.to_dict(s, 2))
	assert_eq(int(SaveFile.read(PATH)["mine"]["blocks_broken"]), 99)
	assert_eq(int(SaveFile.read(SaveFile.backup_path(PATH))["mine"]["blocks_broken"]), 42)
	SaveFile.delete_all(PATH)


func test_corrupt_file_reads_as_empty() -> void:
	SaveFile.delete_all(PATH)
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	f.store_string("{ not json")
	f.close()
	assert_true(SaveFile.read(PATH).is_empty())
	SaveFile.delete_all(PATH)


func test_missing_file_reads_as_empty() -> void:
	SaveFile.delete_all(PATH)
	assert_true(SaveFile.read(PATH).is_empty())
