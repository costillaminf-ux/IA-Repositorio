class_name CraftingUI
extends Control
const Globals = preload("res://scripts/core/globals.gd")

@export var profession_list: VBoxContainer
@export var recipe_list: VBoxContainer
@export var recipe_detail: Panel
@export var recipe_name: Label
@export var recipe_description: Label
@export var recipe_requirements: RichTextLabel
@export var recipe_result: RichTextLabel
@export var craft_button: Button
@export var profession_level: Label
@export var profession_exp: ProgressBar

var profession_system: ProfessionSystem
var inventory: InventorySystem
var selected_profession: int = -1
var selected_recipe: String = ""
var is_open: bool = false

func _ready() -> void:
	hide()
	
	if craft_button:
		craft_button.pressed.connect(_on_craft)

func setup(prof_system: ProfessionSystem, inv: InventorySystem) -> void:
	profession_system = prof_system
	inventory = inv
	
	if profession_system:
		profession_system.profession_level_up.connect(_on_profession_level_up)
	
	_populate_professions()

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		refresh()

func refresh() -> void:
	_populate_professions()
	if selected_profession >= 0:
		_populate_recipes(selected_profession)

func _populate_professions() -> void:
	if not profession_list:
		return
	for child in profession_list.get_children():
		child.queue_free()
	
	if not profession_system:
		return
	
	for p in Globals.Profession.values():
		var data = profession_system.get_profession(p)
		if not data:
			continue
		
		var btn = Button.new()
		var name = Globals.Profession.keys()[p].capitalize()
		btn.text = "%s (Lv.%d)" % [name, data.level]
		btn.pressed.connect(_on_profession_selected.bind(p))
		profession_list.add_child(btn)

func _on_profession_selected(prof: int) -> void:
	selected_profession = prof
	_populate_recipes(prof)

func _populate_recipes(prof: int) -> void:
	if not recipe_list:
		return
	for child in recipe_list.get_children():
		child.queue_free()
	
	if not profession_system:
		return
	
	var data = profession_system.get_profession(prof)
	if not data:
		return
	
	if profession_level:
		profession_level.text = "Level %d" % data.level
	if profession_exp:
		profession_exp.max_value = data.exp_to_next()
		profession_exp.value = data.experience
	
	var has_recipes = false
	for recipe_id in data.recipes_unlocked:
		has_recipes = true
		var btn = Button.new()
		btn.text = recipe_id.capitalize()
		btn.pressed.connect(_on_recipe_selected.bind(recipe_id))
		recipe_list.add_child(btn)
	
	if not has_recipes:
		var label = Label.new()
		label.text = "No recipes unlocked yet"
		label.modulate = Color(0.5, 0.5, 0.5)
		recipe_list.add_child(label)

func _on_recipe_selected(recipe_id: String) -> void:
	selected_recipe = recipe_id
	_display_recipe_detail(recipe_id)

func _display_recipe_detail(recipe_id: String) -> void:
	if not recipe_detail:
		return
	
	recipe_detail.show()
	
	if recipe_name:
		recipe_name.text = recipe_id.capitalize()
	
	if recipe_description:
		recipe_description.text = "Craft a %s." % recipe_id.capitalize()
	
	if recipe_requirements:
		recipe_requirements.text = "[b]Requirements:[/b]\n"
		recipe_requirements.text += "- 5 Wood\n"
		recipe_requirements.text += "- 3 Iron Ore\n"
		recipe_requirements.text += "- Profession Level: %d" % 1
	
	if recipe_result:
		recipe_result.text = "[b]Result:[/b]\n"
		recipe_result.text += "1x %s (Quality varies by skill)" % recipe_id.capitalize()
	
	if craft_button:
		craft_button.disabled = false

func _on_craft() -> void:
	if selected_recipe == "" or selected_profession < 0:
		return
	
	if not profession_system or not inventory:
		return
	
	var success = profession_system.craft(selected_profession, selected_recipe, inventory)
	if success:
		var hud = get_node_or_null("/root/HUD")
		if hud and hud.has_method("show_notification"):
			hud.show_notification("Crafted: %s" % selected_recipe.capitalize(), "success")
		
		_populate_recipes(selected_profession)
	else:
		var hud = get_node_or_null("/root/HUD")
		if hud and hud.has_method("show_notification"):
			hud.show_notification("Failed to craft: %s" % selected_recipe.capitalize(), "error")

func _on_profession_level_up(prof: int, level: int) -> void:
	if is_open:
		_populate_recipes(selected_profession)
