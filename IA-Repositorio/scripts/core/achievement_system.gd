class_name AchievementSystem
extends Node

class Achievement:
	var id: String
	var name: String
	var description: String
	var icon: String = ""
	var category: String = "general"  # combat, exploration, crafting, quest, social, endgame
	var rarity: int = 0  # 0=common, 1=uncommon, 2=rare, 3=epic, 4=legendary, 5=mythic
	var requirements: Dictionary = {}  # { stat: required_value }
	var rewards: Dictionary = {}  # { exp, gold, item, title }
	var is_hidden: bool = false
	var is_chain: bool = false
	var next_achievement: String = ""
	var progress_current: float = 0.0
	var progress_required: float = 1.0
	var unlocked: bool = false
	var unlock_time: float = 0.0

var achievements: Dictionary = {}  # id -> Achievement
var unlocked_count: int = 0
var total_count: int = 0
var recent_unlocks: Array = []  # Last 5 unlocked

signal achievement_unlocked(achievement_id: String, name: String, rarity: int)
signal achievement_progress(achievement_id: String, progress: float, required: float)

func _ready() -> void:
	_register_achievements()

func _register_achievements() -> void:
	# Combat achievements
	_add_achievement("first_kill", "First Blood", "Defeat your first enemy", "combat", 0,
		{ kills = 1 }, { exp = 50 })
	_add_achievement("slayer_10", "Slayer", "Defeat 10 enemies", "combat", 0,
		{ kills = 10 }, { exp = 100 })
	_add_achievement("slayer_100", "Butcher", "Defeat 100 enemies", "combat", 1,
		{ kills = 100 }, { exp = 500, gold = 200 })
	_add_achievement("slayer_1000", "Exterminator", "Defeat 1,000 enemies", "combat", 2,
		{ kills = 1000 }, { exp = 2000, gold = 1000 })
	_add_achievement("slayer_10000", "Annihilator", "Defeat 10,000 enemies", "combat", 4,
		{ kills = 10000 }, { exp = 20000, gold = 10000, title = "Annihilator" })
	
	_add_achievement("boss_first", "Boss Slayer", "Defeat your first boss", "combat", 1,
		{ bosses = 1 }, { exp = 500, gold = 200 })
	_add_achievement("boss_10", "Boss Hunter", "Defeat 10 bosses", "combat", 2,
		{ bosses = 10 }, { exp = 2000, gold = 1000 })
	_add_achievement("boss_50", "Legendary Hunter", "Defeat 50 bosses", "combat", 4,
		{ bosses = 50 }, { exp = 10000, gold = 5000, title = "Legendary Hunter" })
	
	_add_achievement("dungeon_first", "Dungeon Delver", "Complete your first dungeon", "combat", 1,
		{ dungeons = 1 }, { exp = 500, gold = 200 })
	_add_achievement("dungeon_25", "Dungeon Master", "Complete 25 dungeons", "combat", 3,
		{ dungeons = 25 }, { exp = 5000, gold = 2500 })
	
	# Exploration achievements
	_add_achievement("explore_everbright", "Fields of Gold", "Discover Everbright Fields", "exploration", 0,
		{ explore_everbright = 1 }, { exp = 100 })
	_add_achievement("explore_all", "World Explorer", "Discover all regions", "exploration", 3,
		{ explore_all = 1 }, { exp = 5000, gold = 2000, title = "Explorer" })
	
	_add_achievement("discover_lore_10", "Lore Seeker", "Discover 10 lore entries", "exploration", 1,
		{ lore = 10 }, { exp = 500 })
	_add_achievement("discover_lore_all", "Loremaster", "Discover all lore entries", "exploration", 4,
		{ lore_all = 1 }, { exp = 5000, gold = 1000, title = "Loremaster" })
	
	# Crafting achievements
	_add_achievement("craft_first", "Crafter", "Craft your first item", "crafting", 0,
		{ craft = 1 }, { exp = 50 })
	_add_achievement("craft_100", "Artisan", "Craft 100 items", "crafting", 1,
		{ craft = 100 }, { exp = 1000, gold = 500 })
	_add_achievement("craft_legendary", "Master Artisan", "Craft a legendary quality item", "crafting", 4,
		{ craft_legendary = 1 }, { exp = 5000, gold = 2000, title = "Master Artisan" })
	
	_add_achievement("profession_max", "Professional", "Max out a profession to level 50", "crafting", 3,
		{ profession_max = 1 }, { exp = 5000, gold = 2000 })
	
	# Quest achievements
	_add_achievement("quest_first", "Quest Beginner", "Complete your first quest", "quest", 0,
		{ quests = 1 }, { exp = 50 })
	_add_achievement("quest_50", "Quest Adventurer", "Complete 50 quests", "quest", 1,
		{ quests = 50 }, { exp = 2000, gold = 1000 })
	_add_achievement("quest_250", "Quest Champion", "Complete 250 quests", "quest", 3,
		{ quests = 250 }, { exp = 10000, gold = 5000 })
	
	# Level achievements
	_add_achievement("level_10", "Getting Started", "Reach level 10", "general", 0,
		{ level = 10 }, { exp = 100 })
	_add_achievement("level_25", "Adventurer", "Reach level 25", "general", 1,
		{ level = 25 }, { exp = 500, gold = 200 })
	_add_achievement("level_50", "Veteran", "Reach level 50", "general", 2,
		{ level = 50 }, { exp = 2000, gold = 1000 })
	_add_achievement("level_100", "Legend", "Reach level 100", "general", 4,
		{ level = 100 }, { exp = 10000, gold = 5000, title = "Legend" })
	_add_achievement("level_200", "Myth", "Reach level 200", "general", 5,
		{ level = 200 }, { exp = 50000, gold = 25000, title = "Myth" })
	
	# Social achievements
	_add_achievement("first_party", "Social Butterfly", "Join a party", "social", 0,
		{ party = 1 }, { exp = 50 })
	_add_achievement("first_guild", "Guild Initiate", "Join a guild", "social", 1,
		{ guild = 1 }, { exp = 500, gold = 200 })
	_add_achievement("faction_max", "Faction Champion", "Max out faction reputation", "social", 3,
		{ faction_max = 1 }, { exp = 5000, gold = 2000, title = "Faction Champion" })
	
	# Endgame achievements
	_add_achievement("prestige_1", "New Beginning", "Prestige for the first time", "endgame", 3,
		{ prestige = 1 }, { exp = 5000, gold = 2000, title = "Reborn" })
	_add_achievement("prestige_5", "Cycle of Power", "Prestige 5 times", "endgame", 4,
		{ prestige = 5 }, { exp = 25000, gold = 10000, title = "Cycle Breaker" })
	_add_achievement("prestige_10", "Transcendent", "Prestige 10 times", "endgame", 5,
		{ prestige = 10 }, { exp = 100000, gold = 50000, title = "Transcendent" })
	
	_add_achievement("relic_first", "Relic Hunter", "Unlock your first relic", "endgame", 2,
		{ relic = 1 }, { exp = 2000, gold = 1000 })
	_add_achievement("relic_all", "Relic Collector", "Unlock all relics", "endgame", 5,
		{ relic_all = 1 }, { exp = 50000, gold = 25000, title = "Relic Collector" })
	
	total_count = achievements.size()

func check_achievements(stats: Dictionary) -> void:
	for aid in achievements:
		var ach = achievements[aid]
		if ach.unlocked:
			continue
		
		# Check each requirement
		var met = true
		for req_key in ach.requirements:
			var required = ach.requirements[req_key]
			var current = stats.get(req_key, 0.0)
			
			if ach.progress_required > 1 and current < required:
				ach.progress_current = current
				achievement_progress.emit(aid, ach.progress_current, ach.progress_required)
			
			if current < required:
				met = false
		
		if met:
			_unlock_achievement(aid)

func _unlock_achievement(achievement_id: String) -> void:
	var ach = achievements.get(achievement_id)
	if not ach or ach.unlocked:
		return
	
	ach.unlocked = true
	ach.unlock_time = Time.get_ticks_msec() / 1000.0
	unlocked_count += 1
	
	recent_unlocks.append(achievement_id)
	if recent_unlocks.size() > 5:
		recent_unlocks.pop_front()
	
	# Grant rewards
	_grant_rewards(ach.rewards)
	
	achievement_unlocked.emit(achievement_id, ach.name, ach.rarity)
	
	# Chain to next achievement
	if ach.next_achievement:
		call_deferred("_check_chain", ach.next_achievement)

func _grant_rewards(rewards: Dictionary) -> void:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return
	
	if rewards.has("exp"):
		var attr = player.get_node_or_null("AttributeSystem")
		if attr: attr.add_experience(rewards.exp)
	
	if rewards.has("gold"):
		var inv = player.get_node_or_null("InventorySystem")
		if inv: inv.add_gold(rewards.gold)

func get_achievement(achievement_id: String) -> Achievement:
	return achievements.get(achievement_id)

func get_unlocked() -> Array:
	var list = []
	for aid in achievements:
		if achievements[aid].unlocked:
			list.append(achievements[aid])
	return list

func get_locked() -> Array:
	var list = []
	for aid in achievements:
		if not achievements[aid].unlocked:
			list.append(achievements[aid])
	return list

func get_by_category(category: String) -> Array:
	var list = []
	for aid in achievements:
		if achievements[aid].category == category:
			list.append(achievements[aid])
	return list

func get_progress() -> Dictionary:
	return { unlocked = unlocked_count, total = total_count, percentage = float(unlocked_count) / max(1, total_count) * 100.0 }

func is_unlocked(achievement_id: String) -> bool:
	var ach = achievements.get(achievement_id)
	return ach.unlocked if ach else false

func _add_achievement(id: String, name: String, desc: String, category: String, rarity: int, requirements: Dictionary, rewards: Dictionary) -> void:
	var ach = Achievement.new()
	ach.id = id
	ach.name = name
	ach.description = desc
	ach.category = category
	ach.rarity = rarity
	ach.requirements = requirements.duplicate()
	ach.rewards = rewards.duplicate()
	achievements[id] = ach

func save() -> Dictionary:
	var data = { achievements = {} }
	for aid in achievements:
		var ach = achievements[aid]
		if ach.unlocked:
			data.achievements[aid] = { time = ach.unlock_time }
	return data

func load_data(data: Dictionary) -> void:
	unlocked_count = 0
	for aid in data.get("achievements", {}):
		var ach = achievements.get(aid)
		if ach:
			ach.unlocked = true
			ach.unlock_time = data.achievements[aid].get("time", 0.0)
			unlocked_count += 1
