class_name AttributeSystem
extends Node
const Globals = preload("res://scripts/core/globals.gd")

@export var level: int = 1
@export var experience: int = 0
@export var attribute_points: int = 10

var attributes := {
	strength = 10,
	dexterity = 10,
	vitality = 10,
	intelligence = 10,
	spirit = 10,
	wisdom = 10,
	luck = 10
}

var masteries := {}
var mastery_exp := {}

signal level_up(new_level: int)
signal attribute_changed(attr: String, old_value: int, new_value: int)
signal mastery_level_up(mastery: String, level: int)

func get_exp_to_next_level() -> int:
	return Globals.exp_for_level(level)

func add_experience(amount: int) -> void:
	experience += amount
	while experience >= get_exp_to_next_level():
		experience -= get_exp_to_next_level()
		level += 1
		attribute_points += Globals.LEVEL_STAT_BONUS
		level_up.emit(level)

func set_attribute(attr: String, value: int) -> void:
	if not attr in attributes:
		return
	var old = attributes[attr]
	attributes[attr] = clamp(value, 1, Globals.MAX_ATTRIBUTE_POINTS)
	attribute_changed.emit(attr, old, attributes[attr])

func spend_point(attr: String) -> bool:
	if attribute_points <= 0 or not attr in attributes:
		return false
	attribute_points -= 1
	set_attribute(attr, attributes[attr] + 1)
	return true

func get_attribute(attr: String) -> int:
	return attributes.get(attr, 1)

func get_max_health() -> int:
	return 100 + attributes.vitality * 10 + level * 5

func get_max_mana() -> int:
	return 50 + attributes.intelligence * 8 + attributes.spirit * 5

func get_attack_power() -> int:
	return attributes.strength * 2 + attributes.dexterity

func get_magic_power() -> int:
	return attributes.intelligence * 2 + attributes.spirit

func get_defense() -> int:
	return attributes.vitality * 2 + attributes.strength

func get_dodge_chance() -> float:
	return attributes.dexterity * 0.001 + attributes.luck * 0.0005

func get_crit_chance() -> float:
	return attributes.luck * 0.002 + attributes.dexterity * 0.0005

func get_crit_damage() -> float:
	return Globals.CRIT_MULTIPLIER_BASE + attributes.luck * 0.005

func get_attack_speed() -> float:
	return 1.0 + attributes.dexterity * 0.002

func get_cast_speed() -> float:
	return 1.0 + attributes.wisdom * 0.002

func add_mastery_exp(mastery_name: String, amount: int) -> void:
	if not mastery_exp.has(mastery_name):
		mastery_exp[mastery_name] = 0
		masteries[mastery_name] = 1
	mastery_exp[mastery_name] += amount
	var needed = Globals.exp_for_level(masteries[mastery_name])
	while mastery_exp[mastery_name] >= needed:
		mastery_exp[mastery_name] -= needed
		masteries[mastery_name] += 1
		mastery_level_up.emit(mastery_name, masteries[mastery_name])
		needed = Globals.exp_for_level(masteries[mastery_name])

func get_mastery_level(mastery_name: String) -> int:
	return masteries.get(mastery_name, 0)

func save() -> Dictionary:
	return {
		level = level,
		experience = experience,
		attribute_points = attribute_points,
		attributes = attributes.duplicate(),
		masteries = masteries.duplicate(),
		mastery_exp = mastery_exp.duplicate()
	}

func load_data(data: Dictionary) -> void:
	level = data.get("level", 1)
	experience = data.get("experience", 0)
	attribute_points = data.get("attribute_points", 10)
	for attr in data.get("attributes", {}):
		attributes[attr] = data.attributes[attr]
	masteries = data.get("masteries", {}).duplicate()
	mastery_exp = data.get("mastery_exp", {}).duplicate()
