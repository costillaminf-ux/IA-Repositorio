class_name AdvancedCrafting
extends Node

const QUALITY_TIERS = ["Crude", "Normal", "Fine", "Superior", "Flawless", "Masterwork", "Legendary", "Mythic"]
const QUALITY_MULTIPLIERS = [0.5, 1.0, 1.2, 1.5, 1.8, 2.2, 3.0, 5.0]
const DEGRADE_RATES = [0.02, 0.01, 0.005, 0.003, 0.002, 0.001, 0.0005, 0.0001]

signal item_crafted(item_id: String, quality: int, crafter: int)
signal item_degraded(item_id: String, old_quality: int, new_quality: int)
signal item_repaired(item_id: String, durability_restored: float)
signal enchant_applied(item_id: String, enchant: String, success: bool)
signal enchant_failed(item_id: String, destroyed: bool)

func craft_item(recipe_id: String, crafter_level: int, profession_level: int, ingredients: Array) -> Dictionary:
	var base_quality = 0
	var quality_bonus = 0
	
	# Quality based on crafter level vs recipe difficulty
	var recipe_difficulty = _get_recipe_difficulty(recipe_id)
	var level_ratio = float(crafter_level) / max(1, recipe_difficulty)
	quality_bonus += int(level_ratio * 2)
	
	# Quality based on profession level
	var prof_ratio = float(profession_level) / max(1, recipe_difficulty)
	quality_bonus += int(prof_ratio * 3)
	
	# Quality based on ingredient quality
	var avg_ingredient_quality = _average_ingredient_quality(ingredients)
	quality_bonus += avg_ingredient_quality
	
	# Random variance
	var rng = randi() % 3 - 1  # -1, 0, or 1
	quality_bonus += rng
	
	var final_quality = clamp(base_quality + quality_bonus, 0, QUALITY_TIERS.size() - 1)
	var stat_multiplier = QUALITY_MULTIPLIERS[final_quality]
	
	item_crafted.emit(recipe_id, final_quality, multiplayer.get_unique_id())
	
	return {
		item_id = recipe_id,
		quality = final_quality,
		quality_name = QUALITY_TIERS[final_quality],
		stat_multiplier = stat_multiplier,
		base_stats = _get_base_stats(recipe_id)
	}

func _get_recipe_difficulty(recipe_id: String) -> int:
	var difficulty_map = {
		copper_sword = 1, iron_sword = 5, steel_armor = 10,
		silver_weapon = 20, mithril_weapon = 35, legendary_forge = 50,
		minor_potion = 1, health_potion = 5, mana_potion = 10,
		elixir = 20, phoenix_draft = 35, transmutation = 50
	}
	return difficulty_map.get(recipe_id, 5)

func _average_ingredient_quality(ingredients: Array) -> int:
	if ingredients.is_empty():
		return 0
	var total = 0
	for ing in ingredients:
		total += ing.get("quality", 0)
	return total / ingredients.size()

func _get_base_stats(recipe_id: String) -> Dictionary:
	var stat_map = {
		copper_sword = { damage = 5, speed = 1.0 },
		iron_sword = { damage = 10, speed = 0.9 },
		steel_armor = { defense = 15 },
		silver_weapon = { damage = 20, magic_damage = 10 },
		mithril_weapon = { damage = 35, speed = 1.1 },
		health_potion = { heal = 50 },
		mana_potion = { mana = 50 },
		elixir = { heal = 200, mana = 200 }
	}
	return stat_map.get(recipe_id, { damage = 1 })

func degrade_item(current_quality: int, uses_since_repair: int) -> int:
	if current_quality <= 0:
		return 0
	
	var degrade_chance = DEGRADE_RATES[current_quality] * uses_since_repair
	if randf() < degrade_chance:
		var new_quality = current_quality - 1
		item_degraded.emit("", current_quality, new_quality)
		return new_quality
	
	return current_quality

func repair_cost(item_quality: int, durability_loss: float) -> int:
	var base_cost = 10 * (item_quality + 1)
	return int(base_cost * durability_loss)

func can_repair(item_data: Dictionary) -> bool:
	return item_data.get("durability", 100) < item_data.get("max_durability", 100)

func apply_enchant(item_data: Dictionary, enchant_id: String, crafter_level: int) -> Dictionary:
	var enchant_data = _get_enchant_data(enchant_id)
	if enchant_data.is_empty():
		return { success = false, reason = "Unknown enchant" }
	
	var success_chance = _enchant_success_chance(enchant_data.rarity, crafter_level)
	var destroy_chance = _enchant_destroy_chance(enchant_data.rarity)
	
	var roll = randf()
	if roll < success_chance:
		item_data.enchant = enchant_id
		item_data.enchant_level = item_data.get("enchant_level", 0) + 1
		enchant_applied.emit(item_data.get("id", ""), enchant_id, true)
		return { success = true, enchant = enchant_id, level = item_data.enchant_level }
	elif roll < success_chance + destroy_chance:
		enchant_failed.emit(item_data.get("id", ""), enchant_id, true)
		return { success = false, reason = "Item destroyed" }
	else:
		enchant_failed.emit(item_data.get("id", ""), enchant_id, false)
		return { success = false, reason = "Enchant failed" }

func _enchant_success_chance(rarity: int, crafter_level: int) -> float:
	var base = [0.9, 0.7, 0.5, 0.3, 0.15, 0.08, 0.03, 0.01]
	return min(base[clamp(rarity, 0, 7)] * (1.0 + crafter_level * 0.01), 0.99)

func _enchant_destroy_chance(rarity: int) -> float:
	var base = [0.01, 0.02, 0.05, 0.1, 0.2, 0.3, 0.4, 0.5]
	return base[clamp(rarity, 0, 7)]

func _get_enchant_data(enchant_id: String) -> Dictionary:
	var enchants = {
		sharpness = { name = "Sharpness", rarity = 0, stat = "damage", bonus = 5 },
		fortitude = { name = "Fortitude", rarity = 1, stat = "defense", bonus = 8 },
		mana_flow = { name = "Mana Flow", rarity = 2, stat = "mana_regen", bonus = 2 },
		fire_aspect = { name = "Fire Aspect", rarity = 3, stat = "fire_damage", bonus = 10 },
		ice_aspect = { name = "Ice Aspect", rarity = 4, stat = "ice_damage", bonus = 12 },
		life_steal = { name = "Life Steal", rarity = 5, stat = "lifesteal", bonus = 0.05 },
		arcane_power = { name = "Arcane Power", rarity = 6, stat = "magic_damage", bonus = 20 },
		mythic_essence = { name = "Mythic Essence", rarity = 7, stat = "all_stats", bonus = 0.15 }
	}
	return enchants.get(enchant_id, {})

func get_quality_name(quality: int) -> String:
	return QUALITY_TIERS[clamp(quality, 0, QUALITY_TIERS.size() - 1)]

func get_quality_multiplier(quality: int) -> float:
	return QUALITY_MULTIPLIERS[clamp(quality, 0, QUALITY_MULTIPLIERS.size() - 1)]
