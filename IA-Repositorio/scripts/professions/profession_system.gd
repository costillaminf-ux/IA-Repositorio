class_name ProfessionSystem
extends Node
const Globals = preload("res://scripts/core/globals.gd")

class ProfessionData:
	var profession: Globals.Profession
	var level: int = 0
	var experience: int = 0
	var recipes_unlocked: Array = []
	var specializations: Dictionary = {}
	
	func exp_to_next() -> int:
		return Globals.exp_for_level(level + 1)
	
	func add_exp(amount: int) -> bool:
		experience += amount
		var leveled = false
		while experience >= exp_to_next():
			experience -= exp_to_next()
			level += 1
			leveled = true
		return leveled

var professions: Dictionary = {}
var active_profession: Globals.Profession = Globals.Profession.MINING

signal profession_level_up(prof: Globals.Profession, level: int)
signal profession_exp_gained(prof: Globals.Profession, amount: int)
signal recipe_unlocked(prof: Globals.Profession, recipe_id: String)

func _ready() -> void:
	for p in Globals.Profession.values():
		var data = ProfessionData.new()
		data.profession = p
		professions[p] = data

func get_profession(prof: Globals.Profession) -> ProfessionData:
	return professions.get(prof)

func get_level(prof: Globals.Profession) -> int:
	var data = professions.get(prof)
	return data.level if data else 0

func add_experience(prof: Globals.Profession, amount: int) -> void:
	var data = professions.get(prof)
	if not data:
		return
	if data.add_exp(amount):
		profession_level_up.emit(prof, data.level)
		_check_new_recipes(prof, data.level)
	profession_exp_gained.emit(prof, amount)

func unlock_recipe(prof: Globals.Profession, recipe_id: String) -> void:
	var data = professions.get(prof)
	if not data:
		return
	if recipe_id in data.recipes_unlocked:
		return
	data.recipes_unlocked.append(recipe_id)
	recipe_unlocked.emit(prof, recipe_id)

func has_recipe(prof: Globals.Profession, recipe_id: String) -> bool:
	var data = professions.get(prof)
	return data and recipe_id in data.recipes_unlocked

func _check_new_recipes(prof: Globals.Profession, level: int) -> void:
	var recipe_map = {
		Globals.Profession.MINING: { 1: "copper_ore", 5: "iron_ore", 10: "silver_ore", 20: "gold_ore", 35: "mithril_ore", 50: "adamantite_ore" },
		Globals.Profession.BLACKSMITHING: { 1: "copper_sword", 5: "iron_sword", 10: "steel_armor", 20: "silver_weapon", 35: "mithril_weapon", 50: "legendary_forge" },
		Globals.Profession.ALCHEMY: { 1: "minor_potion", 5: "health_potion", 10: "mana_potion", 20: "elixir", 35: "phoenix_draft", 50: "transmutation" },
		Globals.Profession.WOODCUTTING: { 1: "wood_log", 5: "oak_wood", 10: "maple_wood", 20: "ebony_wood", 35: "magic_wood", 50: "world_tree_timber" },
		Globals.Profession.TAILORING: { 1: "cloth_armor", 5: "leather_armor", 10: "silk_robe", 20: "enchanted_fabric", 35: "shadow_weave", 50: "celestial_thread" },
		Globals.Profession.ENCHANTING: { 1: "minor_enchant", 5: "lesser_enchant", 10: "greater_enchant", 20: "rune_crafting", 35: "soul_binding", 50: "master_enchants" },
		Globals.Profession.COOKING: { 1: "bread", 5: "roasted_meat", 10: "hearty_stew", 20: "feast", 35: "ambrosia", 50: "divine_meal" },
		Globals.Profession.FARMING: { 1: "wheat", 5: "vegetables", 10: "herbs", 20: "magic_plants", 35: "rare_flowers", 50: "celestial_crops" }
	}
	var recipes = recipe_map.get(prof, {})
	for req_level in recipes:
		if level >= req_level and not has_recipe(prof, recipes[req_level]):
			unlock_recipe(prof, recipes[req_level])

func can_craft(prof: Globals.Profession, recipe_id: String, inventory: InventorySystem) -> bool:
	return has_recipe(prof, recipe_id)

func craft(prof: Globals.Profession, recipe_id: String, inventory: InventorySystem) -> bool:
	if not can_craft(prof, recipe_id, inventory):
		return false
	add_experience(prof, 10 + get_level(prof) * 2)
	return true

func set_active_profession(prof: Globals.Profession) -> void:
	active_profession = prof

func save() -> Dictionary:
	var data = {}
	for p in professions:
		var prof = professions[p]
		data[p] = {
			level = prof.level,
			experience = prof.experience,
			recipes = prof.recipes_unlocked
		}
	return data

func load_data(data: Dictionary) -> void:
	for p in data:
		var prof = professions.get(int(p))
		if prof:
			prof.level = data[p].get("level", 0)
			prof.experience = data[p].get("experience", 0)
			prof.recipes_unlocked = data[p].get("recipes", [])
