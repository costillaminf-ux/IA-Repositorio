extends Node

func _ready():
	var test_suite = load("res://scripts/core/test_suite.gd").new()
	add_child(test_suite)
	test_suite.run_all_tests()
	await test_suite.suite_completed
	var passed = test_suite.tests_passed
	var total = test_suite.tests_run
	print("Results: %d/%d passed" % [passed, total])
	get_tree().quit()
