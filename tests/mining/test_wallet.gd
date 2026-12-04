extends TestCase


func test_add_and_spend() -> void:
	var w := Wallet.new()
	w.add(&"gold", 10)
	assert_true(w.spend({&"gold": 4}))
	assert_eq(w.get_amount(&"gold"), 6)


func test_spend_is_all_or_nothing() -> void:
	var w := Wallet.new()
	w.add(&"gold", 10)
	w.add(&"copper", 1)
	assert_false(w.spend({&"gold": 5, &"copper": 2}))
	assert_eq(w.get_amount(&"gold"), 10)
	assert_eq(w.get_amount(&"copper"), 1)


func test_negative_amounts_rejected() -> void:
	var w := Wallet.new()
	w.add(&"gold", -5)
	assert_eq(w.get_amount(&"gold"), 0)
	assert_false(w.spend({&"gold": -5}))
