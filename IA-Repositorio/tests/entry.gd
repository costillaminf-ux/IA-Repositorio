extends SceneTree

func _initialize():
	var test_suite = load("res://scripts/core/test_suite.gd").new()
	root.add_child(test_suite)
	test_suite.suite_completed.connect(func(p, f, t):
		print("Tests: %d/%d passed, %d failed" % [p, t, f])
		quit()
	)
	test_suite.run_all_tests()
