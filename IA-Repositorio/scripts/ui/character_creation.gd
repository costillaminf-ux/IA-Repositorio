class_name CharacterCreation
extends Control
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")
const GameManager = preload("res://scripts/core/game_manager.gd")

@export var name_input: LineEdit
@export var class_preview: TextureRect
@export var strength_spin: SpinBox
@export var dexterity_spin: SpinBox
@export var vitality_spin: SpinBox
@export var intelligence_spin: SpinBox
@export var spirit_spin: SpinBox
@export var wisdom_spin: SpinBox
@export var luck_spin: SpinBox
@export var total_points_label: Label
@export var confirm_button: Button
@export var randomize_button: Button
@export var preview_sprite: Node

var total_points: int = 70
var used_points: int = 0
var base_attrs := { str = 10, dex = 10, vit = 10, intel = 10, spi = 10, wis = 10, luk = 5 }

func _ready() -> void:
	_connect_signals()
	_reset_attributes()

func _connect_signals() -> void:
	if confirm_button:
		confirm_button.pressed.connect(_on_confirm)
	if randomize_button:
		randomize_button.pressed.connect(_on_randomize)
	if name_input:
		name_input.text_changed.connect(_on_name_changed)

func _reset_attributes() -> void:
	if strength_spin: strength_spin.value = base_attrs.str
	if dexterity_spin: dexterity_spin.value = base_attrs.dex
	if vitality_spin: vitality_spin.value = base_attrs.vit
	if intelligence_spin: intelligence_spin.value = base_attrs.intel
	if spirit_spin: spirit_spin.value = base_attrs.spi
	if wisdom_spin: wisdom_spin.value = base_attrs.wis
	if luck_spin: luck_spin.value = base_attrs.luk
	_update_points()

func _update_points() -> void:
	used_points = 0
	for spin in [strength_spin, dexterity_spin, vitality_spin, intelligence_spin, spirit_spin, wisdom_spin, luck_spin]:
		if spin:
			used_points += spin.value
	
	var remaining = total_points - used_points
	if total_points_label:
		total_points_label.text = "Remaining: %d" % remaining
	
	var can_confirm = remaining >= 0 and name_input and name_input.text.strip_edges().length() >= 2
	if confirm_button:
		confirm_button.disabled = not can_confirm

func _on_confirm() -> void:
	var game_manager = get_node("/root/GameManager")
	if not game_manager:
		return
	
	var player_name = name_input.text.strip_edges()
	
	var attr_system = AttributeSystem.new()
	attr_system.attributes.strength = int(strength_spin.value)
	attr_system.attributes.dexterity = int(dexterity_spin.value)
	attr_system.attributes.vitality = int(vitality_spin.value)
	attr_system.attributes.intelligence = int(intelligence_spin.value)
	attr_system.attributes.spirit = int(spirit_spin.value)
	attr_system.attributes.wisdom = int(wisdom_spin.value)
	attr_system.attributes.luck = int(luck_spin.value)
	
	var world = preload("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	
	var player = preload("res://scenes/characters/player.tscn").instantiate()
	player.player_name = player_name
	
	var existing_attr = player.get_node_or_null("AttributeSystem")
	if existing_attr:
		existing_attr.attributes = attr_system.attributes.duplicate()
		existing_attr.level = 1
		existing_attr.attribute_points = 0
	
	world.get_node("Players").add_child(player)
	
	# Setup input handler
	var input_handler = get_node("/root/InputHandler")
	if input_handler:
		var camera = world.get_node("OrthoCamera")
		input_handler.setup(player, camera)
	
	# Setup HUD
	var hud = preload("res://scenes/ui/hud.tscn").instantiate()
	get_tree().root.add_child(hud)
	hud.setup(player)
	
	game_manager.change_state(GameManager.GameState.PLAYING)
	queue_free()

func _on_randomize() -> void:
	var names = ["Aldric", "Elena", "Cedric", "Lyra", "Magnus", "Seraphina", "Thorne", "Vex", "Zephyr", "Kael"]
	name_input.text = names[randi() % names.size()]
	
	var remaining = total_points
	var attr_order = [strength_spin, dexterity_spin, vitality_spin, intelligence_spin, spirit_spin, wisdom_spin, luck_spin]
	
	# Start with base values
	for i in range(attr_order.size()):
		if attr_order[i]:
			var base_key = ["str", "dex", "vit", "intel", "spi", "wis", "luk"][i]
			attr_order[i].value = base_attrs[base_key]
			used_points += attr_order[i].value
	
	# Distribute remaining
	remaining = total_points - used_points
	for _iter in range(remaining):
		var idx = randi() % attr_order.size()
		if attr_order[idx]:
			attr_order[idx].value += 1
	_update_points()

func _on_name_changed(new_text: String) -> void:
	_update_points()

func _on_spin_changed(value: float) -> void:
	_update_points()
