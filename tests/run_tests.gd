extends SceneTree
## Headless test runner.
## Usage: godot --headless --path . -s tests/run_tests.gd
## Runs every method starting with "test_" in every tests/**/test_*.gd file.
## Exit code 0 = all passed, 1 = failures.

const TESTS_ROOT := "res://tests"


func _init() -> void:
	var files := _find_test_files(TESTS_ROOT)
	files.sort()
	var passed := 0
	var failed := 0
	for path in files:
		var script: GDScript = load(path)
		if script == null:
			printerr("FAIL  could not load %s" % path)
			failed += 1
			continue
		for method in script.get_script_method_list():
			var name: String = method["name"]
			if not name.begins_with("test_"):
				continue
			var instance: TestCase = script.new()
			instance._current_test = "%s::%s" % [path.get_file(), name]
			instance.call(name)
			if instance.failures.is_empty():
				passed += 1
				print("ok    %s" % instance._current_test)
			else:
				failed += 1
				for f in instance.failures:
					printerr("FAIL  %s" % f)
	print("\n%d passed, %d failed" % [passed, failed])
	quit(1 if failed > 0 else 0)


func _find_test_files(dir_path: String) -> Array[String]:
	var result: Array[String] = []
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return result
	for sub in dir.get_directories():
		result.append_array(_find_test_files(dir_path.path_join(sub)))
	for file in dir.get_files():
		if file.begins_with("test_") and file.ends_with(".gd"):
			result.append(dir_path.path_join(file))
	return result
