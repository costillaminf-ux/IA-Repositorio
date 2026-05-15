class_name CharacterSheet
extends Control
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

@export var player_name_label: Label
@export var level_label: Label
@export var exp_progress: ProgressBar
@export var class_label: Label
	
@export var strength_value: Label
@export var dexterity_value: Label
@export var vitality_value: Label
@export var intelligence_value: Label
@export var spirit_value: Label
@export var wisdom_value: Label
@export var luck_value: Label
	
@export var attr_points_label: Label
@export var str_plus: Button
@export var dex_plus: Button
@export var vit_plus: Button
@export var int_plus: Button
@export var spi_plus: Button
@export var wis_plus: Button
@export var luk_plus: Button
	
@export var health_label: Label
@export var mana_label: Label
@export var attack_label: Label
@export var defense_label: Label
@export var magic_attack_label: Label
@export var crit_chance_label: Label
@export var crit_damage_label: Label
@export var dodge_label: Label
@export var attack_speed_label: Label
@export var cast_speed_label: Label
	
@export var mastery_container: VBoxContainer
@export var paperdoll_container: Panel
@export var equipment_slots: Dictionary = {}
	
var player_ref: PlayerEntity
var is_open: bool = false
var attribute_buttons: Dictionary = {}

func setup(player: PlayerEntity) -> void:
	player_ref = player
	if not player_ref:
		return
	
	player_ref.attribute_system.attribute_changed.connect(_on_attribute_changed)
	player_ref.attribute_system.level_up.connect(_on_level_up)
	player_ref.combat_system.health_changed.connect(_on_health_changed)
	
	_connect_buttons()
	_update_all()

func _connect_buttons() -> void:
	var attr_map = {
		"str": str_plus, "dex": dex_plus, "vit": vit_plus,
		"intel": int_plus, "spi": spi_plus, "wis": wis_plus, "luk": luk_plus
	}
	for key in attr_map:
		var btn = attr_map[key]
		if btn:
			btn.pressed.connect(_on_spend_point.bind(key))
			attribute_buttons[key] = btn

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		_update_all()

func _update_all() -> void:
	if not player_ref:
		return
	
	var attr = player_ref.attribute_system
	var combat = player_ref.combat_system
	
	if player_name_label: player_name_label.text = player_ref.player_name
	if level_label: level_label.text = "Level %d" % attr.level
	if exp_progress:
		exp_progress.max_value = attr.get_exp_to_next_level()
		exp_progress.value = attr.experience
	
	if strength_value: strength_value.text = str(attr.get_attribute("strength"))
	if dexterity_value: dexterity_value.text = str(attr.get_attribute("dexterity"))
	if vitality_value: vitality_value.text = str(attr.get_attribute("vitality"))
	if intelligence_value: intelligence_value.text = str(attr.get_attribute("intelligence"))
	if spirit_value: spirit_value.text = str(attr.get_attribute("spirit"))
	if wisdom_value: wisdom_value.text = str(attr.get_attribute("wisdom"))
	if luck_value: luck_value.text = str(attr.get_attribute("luck"))
	
	if attr_points_label: attr_points_label.text = "Points: %d" % attr.attribute_points
	
	# Derived stats
	if health_label: health_label.text = "HP: %d / %d" % [combat.current_health, combat.max_health]
	if mana_label: mana_label.text = "MP: %d / %d" % [combat.current_mana, combat.max_mana]
	if attack_label: attack_label.text = "Attack: %d" % attr.get_attack_power()
	if defense_label: defense_label.text = "Defense: %d" % attr.get_defense()
	if magic_attack_label: magic_attack_label.text = "Magic: %d" % attr.get_magic_power()
	if crit_chance_label: crit_chance_label.text = "Crit: %.1f%%" % (attr.get_crit_chance() * 100)
	if crit_damage_label: crit_damage_label.text = "Crit DMG: %.1fx" % attr.get_crit_damage()
	if dodge_label: dodge_label.text = "Dodge: %.1f%%" % (attr.get_dodge_chance() * 100)
	if attack_speed_label: attack_speed_label.text = "ASPD: %.2f" % attr.get_attack_speed()
	if cast_speed_label: cast_speed_label.text = "CSPD: %.2f" % attr.get_cast_speed()
	
	# Update button states
	for key in attribute_buttons:
		var btn = attribute_buttons[key]
		if btn:
			btn.disabled = attr.attribute_points <= 0
	
	_update_masteries()
	_update_paperdoll()

func _update_masteries() -> void:
	if not mastery_container:
		return
	for child in mastery_container.get_children():
		child.queue_free()
	
	var attr = player_ref.attribute_system
	for mastery_name in attr.masteries:
		var label = Label.new()
		label.text = "%s: Level %d" % [mastery_name.capitalize(), attr.get_mastery_level(mastery_name)]
		label.add_theme_font_size_override("font_size", 12)
		mastery_container.add_child(label)
	
	if attr.masteries.is_empty():
		var label = Label.new()
		label.text = "No masteries yet"
		label.modulate = Color(0.5, 0.5, 0.5)
		mastery_container.add_child(label)

func _update_paperdoll() -> void:
	# Paperdoll visualization would show equipped items visually
	pass

func _on_spend_point(attr_key: String) -> void:
	if not player_ref:
		return
	player_ref.attribute_system.spend_point(attr_key)

func _on_attribute_changed(attr: String, old_val: int, new_val: int) -> void:
	_update_all()

func _on_level_up(level: int) -> void:
	_update_all()

func _on_health_changed(old_hp: float, new_hp: float, max_hp: float) -> void:
	if is_open:
		_update_all()
