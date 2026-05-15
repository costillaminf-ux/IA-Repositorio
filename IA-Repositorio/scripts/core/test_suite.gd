class_name TestSuite
extends Node
const Globals = preload("res://scripts/core/globals.gd")
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")
const InventorySystem = preload("res://scripts/items/inventory_system.gd")

class TestResult:
	var name: String
	var passed: bool
	var message: String
	var duration: float
	var category: String

var test_results: Array = []
var tests_run: int = 0
var tests_passed: int = 0
var tests_failed: int = 0
var suite_start_time: float = 0.0
var is_running: bool = false

signal test_completed(result: TestResult)
signal suite_completed(passed: int, failed: int, total: int)
signal suite_started()

func _ready() -> void:
	pass

func run_all_tests() -> void:
	suite_start_time = Time.get_ticks_msec() / 1000.0
	is_running = true
	tests_run = 0
	tests_passed = 0
	tests_failed = 0
	test_results.clear()
	suite_started.emit()
	
	_run_category("core", func(): return _test_core())
	_run_category("combat", func(): return _test_combat())
	_run_category("attributes", func(): return _test_attributes())
	_run_category("inventory", func(): return _test_inventory())
	_run_category("network", func(): return _test_network())
	_run_category("world", func(): return _test_world())
	
	_complete_suite()

func _run_category(category: String, test_func: Callable) -> void:
	var start = Time.get_ticks_msec() / 1000.0
	var results = test_func.call()
	var duration = Time.get_ticks_msec() / 1000.0 - start
	
	for result in results:
		result.category = category
		result.duration = duration / max(1, results.size())
		test_results.append(result)
		tests_run += 1
		if result.passed:
			tests_passed += 1
		else:
			tests_failed += 1
		test_completed.emit(result)

func _test_core() -> Array:
	var results = []
	
	# Test Globals constants
	results.append(_check("Globals.EXP_CURVE_BASE > 0", Globals.EXP_CURVE_BASE > 0, "EXP curve base should be positive"))
	results.append(_check("Globals.MAX_LEVEL == 999", Globals.MAX_LEVEL == 999, "Max level should be 999"))
	results.append(_check("Globals.enums defined", Globals.WeaponType.values().size() == 10, "Should have 10 weapon types"))
	
	# Test exp_for_level
	results.append(_check("exp_for_level returns positive", Globals.exp_for_level(1) == 100, "Level 1 should require 100 EXP"))
	results.append(_check("exp_for_level scales", Globals.exp_for_level(10) > Globals.exp_for_level(1), "Higher levels should require more EXP"))
	
	return results

func _test_combat() -> Array:
	var results = []
	
	# Test damage calculation
	var damage = Globals.damage_after_defense(100.0, 50.0)
	results.append(_check("damage after defense", damage > 0 and damage < 100, "Damage should be reduced but not zero"))
	
	# Test attribute bonus
	var bonus = Globals.attribute_bonus(50)
	results.append(_check("attribute bonus", abs(bonus - 1.0) < 0.01, "50 attribute points should give 1.0 bonus"))
	
	return results

func _test_attributes() -> Array:
	var results = []
	
	var attr = AttributeSystem.new()
	
	# Test initial state
	results.append(_check("initial level", attr.level == 1, "Starting level should be 1"))
	results.append(_check("initial exp", attr.experience == 0, "Starting EXP should be 0"))
	results.append(_check("initial attribute points", attr.attribute_points == 10, "Starting attribute points should be 10"))
	
	# Test attribute values
	results.append(_check("strength initial", attr.get_attribute("strength") == 10, "Initial strength should be 10"))
	results.append(_check("luck initial", attr.get_attribute("luck") == 10, "Initial luck should be 10"))
	
	# Test spending points
	var had_points = attr.attribute_points > 0
	if had_points:
		attr.spend_point("strength")
		results.append(_check("spend point", attr.get_attribute("strength") == 11, "Strength should increase after spending a point"))
		results.append(_check("points decreased", attr.attribute_points == 9, "Attribute points should decrease after spending"))
	
	# Test derived stats
	results.append(_check("max health > 0", attr.get_max_health() > 0, "Max health should be positive"))
	results.append(_check("max mana > 0", attr.get_max_mana() > 0, "Max mana should be positive"))
	results.append(_check("attack power > 0", attr.get_attack_power() > 0, "Attack power should be positive"))
	
	# Test mastery
	attr.add_mastery_exp("sword", 100)
	results.append(_check("mastery added", attr.get_mastery_level("sword") >= 1, "Sword mastery should be at least 1 after adding EXP"))
	
	# Test save/load
	var saved = attr.save()
	attr.load_data(saved)
	results.append(_check("save/load level", attr.level == 1, "Level should remain after save/load"))
	results.append(_check("save/load strength", attr.get_attribute("strength") == 11, "Strength should remain after save/load"))
	
	# Clean up
	attr.queue_free()
	
	return results

func _test_inventory() -> Array:
	var results = []
	
	var inv = InventorySystem.new()
	
	# Test initial state
	results.append(_check("inventory slots count", inv.slots.size() == 64, "Inventory should have 64 slots"))
	results.append(_check("initial gold", inv.gold == 0, "Initial gold should be 0"))
	
	# Test adding items
	var added = inv.add_item("health_potion", 5)
	results.append(_check("add item returns correct count", added == 5, "Should have added 5 potions"))
	results.append(_check("has_item after add", inv.has_item("health_potion", 5), "Should have 5 potions"))
	
	# Test gold
	inv.add_gold(100)
	results.append(_check("gold added", inv.gold == 100, "Gold should be 100"))
	results.append(_check("remove gold success", inv.remove_gold(50), "Should be able to remove 50 gold"))
	results.append(_check("gold after remove", inv.gold == 50, "Gold should be 50"))
	results.append(_check("remove too much fails", not inv.remove_gold(100), "Should fail to remove more gold than available"))
	
	# Test save/load
	var saved = inv.save()
	inv.load_data(saved)
	results.append(_check("save/load gold", inv.gold == 50, "Gold should remain after save/load"))
	results.append(_check("save/load items", inv.has_item("health_potion", 5), "Items should remain after save/load"))
	
	return results

func _test_network() -> Array:
	var results = []
	
	results.append(_check("max players constant", Globals.MAX_PLAYERS == 64, "Max players should be 64"))
	results.append(_check("tick rate constant", Globals.TICK_RATE == 20, "Tick rate should be 20"))
	
	return results

func _test_world() -> Array:
	var results = []
	
	results.append(_check("region types defined", Globals.RegionType.values().size() > 0, "Region types should be defined"))
	results.append(_check("weather types defined", Globals.Weather.values().size() > 0, "Weather types should be defined"))
	
	return results

func _check(name: String, condition: bool, message: String = "") -> TestResult:
	var result = TestResult.new()
	result.name = name
	result.passed = condition
	result.message = message if condition else "FAILED: " + message
	return result

func _complete_suite() -> void:
	is_running = false
	suite_completed.emit(tests_passed, tests_failed, tests_run)

func run_single_test(category: String, test_name: String) -> Dictionary:
	return {}

func get_results() -> Array:
	return test_results.duplicate()

func get_summary() -> Dictionary:
	return {
		total = tests_run,
		passed = tests_passed,
		failed = tests_failed,
		pass_rate = float(tests_passed) / max(1, tests_run) * 100.0,
		duration = Time.get_ticks_msec() / 1000.0 - suite_start_time
	}

func is_suite_running() -> bool:
	return is_running

func export_results(path: String = "user://test_results.json") -> void:
	var data = {
		summary = get_summary(),
		tests = []
	}
	
	for result in test_results:
		data.tests.append({
			name = result.name,
			passed = result.passed,
			message = result.message,
			category = result.category,
			duration = result.duration
		})
	
	var file = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_line(JSON.stringify(data))
		file.close()
