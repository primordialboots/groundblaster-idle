class_name TestCase
extends RefCounted
## Minimal assertion base for tests/run_tests.gd (no plugin required).

var failures: Array[String] = []
var _current_test: String = ""


func _fail(message: String) -> void:
	failures.append("%s: %s" % [_current_test, message])


func assert_true(value: bool, message: String = "expected true") -> void:
	if not value:
		_fail(message)


func assert_false(value: bool, message: String = "expected false") -> void:
	if value:
		_fail(message)


func assert_eq(actual: Variant, expected: Variant, message: String = "") -> void:
	if actual != expected:
		_fail("expected %s, got %s %s" % [str(expected), str(actual), message])


func assert_near(actual: float, expected: float, tolerance: float = 0.0001, message: String = "") -> void:
	if absf(actual - expected) > tolerance:
		_fail("expected %s +/- %s, got %s %s" % [expected, tolerance, actual, message])
