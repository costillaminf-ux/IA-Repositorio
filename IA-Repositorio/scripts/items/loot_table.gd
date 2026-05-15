class_name LootTable
extends Node
const Globals = preload("res://scripts/core/globals.gd")

class LootItem:
	var item_id: String
	var min_count: int = 1
	var max_count: int = 1
	var chance: float = 0.1  # 0.0 to 1.0
	var rarity_modifier: float = 1.0  # Multiplier based on enemy rarity
	var quality_range: Array = [0, 0]  # [min_quality, max_quality] for crafted items
	var is_quest_item: bool = false

var items: Array = []
var gold_min: int = 0
var gold_max: int = 0
var gold_chance: float = 0.5

func _ready() -> void:
	pass

func add_item(item_id: String, min_count: int = 1, max_count: int = 1, chance: float = 0.1, 
			  rarity_modifier: float = 1.0, quality_range: Array = [0, 0], is_quest_item: bool = false) -> void:
	var loot_item = LootItem.new()
	loot_item.item_id = item_id
	loot_item.min_count = min_count
	loot_item.max_count = max_count
	loot_item.chance = chance
	loot_item.rarity_modifier = rarity_modifier
	loot_item.quality_range = quality_range
	loot_item.is_quest_item = is_quest_item
	items.append(loot_item)

def set_gold_range(min_gold: int, max_gold: int, chance: float = 0.5) -> void:
	gold_min = min_gold
	gold_max = max_gold
	gold_chance = chance

func get_loot(enemy_rarity: Globals.Rarity = Globals.Rarity.COMMON) -> Array:
	var loot = Array()
	
	# Gold drop
	if randf() < gold_chance:
		var gold_amount = randi_range(gold_min, gold_max)
		if gold_amount > 0:
			loot.append({id = "gold", amount = gold_amount})
	
	# Item drops
	var rarity_mult = _rarity_multiplier(enemy_rarity)
	for loot_item in items:
		var final_chance = loot_item.chance * rarity_mult * loot_item.rarity_modifier
		if randf() < final_chance:
			var count = randi_range(loot_item.min_count, loot_item.max_count)
			if count > 0:
				var item_data = {
					id = loot_item.item_id,
					amount = count
				}
				if loot_item.quality_range[1] > loot_item.quality_range[0]:
					var quality = randi_range(loot_item.quality_range[0], loot_item.quality_range[1])
					item_data.quality = quality
				loot.append(item_data)
	
	return loot

func _rarity_multiplier(rarity: Globals.Rarity) -> float:
	match rarity:
		Globals.Rarity.UNCOMMON: return 1.2
		Globals.Rarity.RARE: return 1.5
		Globals.Rarity.EPIC: return 2.0
		Globals.Rarity.LEGENDARY: return 3.0
		Globals.Rarity.MYTHIC: return 5.0
		_: return 1.0

func save() -> Dictionary:
	var data = {
		items = [],
		gold_min = gold_min,
		gold_max = gold_max,
		gold_chance = gold_chance
	}
	for item in items:
		data.items.append({
			item_id = item.item_id,
			min_count = item.min_count,
			max_count = item.max_count,
			chance = item.chance,
			rarity_modifier = item.rarity_modifier,
			quality_range = item.quality_range,
			is_quest_item = item.is_quest_item
		})
	return data

func load_data(data: Dictionary) -> void:
	items.clear()
	gold_min = data.get("gold_min", 0)
	gold_max = data.get("gold_max", 0)
	gold_chance = data.get("gold_chance", 0.5)
	for item_data in data.get("items", []):
		var item = LootItem.new()
		item.item_id = item_data.get("item_id", "")
		item.min_count = item_data.get("min_count", 1)
		item.max_count = item_data.get("max_count", 1)
		item.chance = item_data.get("chance", 0.1)
		item.rarity_modifier = item_data.get("rarity_modifier", 1.0)
		item.quality_range = item_data.get("quality_range", [0, 0])
		item.is_quest_item = item_data.get("is_quest_item", False)
		items.append(item)
