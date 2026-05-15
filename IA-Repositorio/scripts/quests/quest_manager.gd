class_name QuestManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")

var quest_definitions: Dictionary = {}
var active_quests: Dictionary = {}  # quest_id -> Quest
var completed_quests: Array = []
var available_quests: Array = []
var quest_progress: Dictionary = {}  # quest_id -> { objective_index, values }

signal quest_accepted(quest_id: String)
signal quest_completed(quest_id: String)
signal quest_turned_in(quest_id: String)
signal quest_updated(quest_id: String)
signal quest_failed(quest_id: String, reason: String)
signal quest_available(quest_id: String)

func _ready() -> void:
	_register_default_quests()

func _register_default_quests() -> void:
	_register_quest(_create_quest_first_steps())
	_register_quest(_create_quest_goblin_problem())
	_register_quest(_create_quest_into_the_forest())
	_register_quest(_create_quest_dungeon_delve())
	_register_quest(_create_quest_boss_hunt())
	_register_quest(_create_quest_crafting_intro())
	_register_quest(_create_quest_rare_materials())
	_register_quest(_create_quest_the_corrupted_grove())
	_register_quest(_create_quest_ancient_ruins())
	_register_quest(_create_quest_merchant_escort())
	_register_quest(_create_quest_exploration_quest())
	_register_quest(_create_quest_faction_choice())

func _create_quest_first_steps() -> Quest:
	var quest = Quest.new("first_steps", "First Steps", "kill")
	quest.description = "Welcome to Aetherbound! Defeat 5 slimes to prove your worth."
	quest.level_required = 1
	quest.quest_giver = "Guardian"
	quest.zone = "Everbright Fields"
	quest.add_kill_objective("slime", "Slime", 5)
	quest.set_rewards(100, 50, [])
	quest.set_next_quest("goblin_problem")
	return quest

func _create_quest_goblin_problem() -> Quest:
	var quest = Quest.new("goblin_problem", "Goblin Problem", "kill")
	quest.description = "Goblins have been raiding the village. Eliminate 10 goblins."
	quest.level_required = 3
	quest.quest_giver = "Guardian"
	quest.zone = "Everbright Fields"
	quest.set_prerequisites(["first_steps"])
	quest.add_kill_objective("goblin", "Goblin", 10)
	quest.set_rewards(250, 100, [])
	quest.set_next_quest("into_the_forest")
	return quest

func _create_quest_into_the_forest() -> Quest:
	var quest = Quest.new("into_the_forest", "Into the Forest", "exploration")
	quest.description = "Explore the Verdant Forest and discover its secrets."
	quest.level_required = 5
	quest.quest_giver = "Town Elder"
	quest.zone = "Verdant Forest"
	quest.set_prerequisites(["goblin_problem"])
	quest.add_exploration_objective("Verdant Forest Heart", "Reach the heart of the Verdant Forest")
	quest.set_rewards(500, 200, [])
	return quest

func _create_quest_dungeon_delve() -> Quest:
	var quest = Quest.new("dungeon_delve", "Dungeon Delve", "dungeon")
	quest.description = "Clear the Ruins Dungeon and defeat the boss within."
	quest.level_required = 10
	quest.quest_giver = "Adventurer's Guild"
	quest.zone = "Ruins Dungeon"
	quest.add_dungeon_objective("ruins_dungeon_1", "Ruins of the Ancients", 1)
	quest.set_rewards(1000, 500, [])
	return quest

func _create_quest_boss_hunt() -> Quest:
	var quest = Quest.new("boss_hunt", "Boss Hunt: Forest Titan", "boss")
	quest.description = "The Forest Titan terrorizes the Verdant Forest. Defeat it."
	quest.level_required = 15
	quest.quest_giver = "Hunter"
	quest.zone = "Verdant Forest"
	quest.add_boss_objective("forest_titan", "Forest Titan", 1)
	quest.set_rewards(2000, 1000, [])
	return quest

func _create_quest_crafting_intro() -> Quest:
	var quest = Quest.new("crafting_intro", "Crafting Introduction", "crafting")
	quest.description = "Learn the basics of crafting by creating a copper sword."
	quest.level_required = 2
	quest.quest_giver = "Blacksmith"
	quest.zone = "Ironhart Town"
	quest.add_crafting_objective("copper_sword", "Copper Sword", 1)
	quest.set_rewards(150, 75, [])
	return quest

func _create_quest_rare_materials() -> Quest:
	var quest = Quest.new("rare_materials", "Rare Materials", "gather")
	quest.description = "Collect rare materials from across the regions."
	quest.level_required = 8
	quest.quest_giver = "Blacksmith"
	quest.zone = "Multiple Regions"
	quest.add_gather_objective("iron_ore", "Iron Ore", 10)
	quest.add_gather_objective("magic_crystal", "Magic Crystal", 5)
	quest.add_gather_objective("ancient_wood", "Ancient Wood", 3)
	quest.set_rewards(800, 400, [])
	return quest

func _create_quest_the_corrupted_grove() -> Quest:
	var quest = Quest.new("corrupted_grove", "The Corrupted Grove", "kill")
	quest.description = "The Murkmire Swamp spreads corruption. Cleanse the grove of corrupted creatures."
	quest.level_required = 20
	quest.quest_giver = "Druid"
	quest.zone = "Murkmire Swamp"
	quest.add_kill_objective("corrupted_slime", "Corrupted Slime", 15)
	quest.add_kill_objective("swamp_spirit", "Swamp Spirit", 8)
	quest.add_boss_objective("swamp_king", "Swamp King", 1)
	quest.set_rewards(3000, 1500, [])
	return quest

func _create_quest_ancient_ruins() -> Quest:
	var quest = Quest.new("ancient_ruins", "Ancient Ruins", "exploration")
	quest.description = "Discover the secrets hidden in the Scorched Desert ruins."
	quest.level_required = 25
	quest.quest_giver = "Scholar"
	quest.zone = "Scorched Desert"
	quest.add_exploration_objective("Desert Temple", "Find the hidden Desert Temple")
	quest.add_gather_objective("ancient_tablet", "Ancient Tablet", 3)
	quest.add_boss_objective("sand_wyrm", "Sand Wyrm", 1)
	quest.set_rewards(5000, 2000, [])
	return quest

func _create_quest_merchant_escort() -> Quest:
	var quest = Quest.new("merchant_escort", "Merchant Escort", "escort")
	quest.description = "Escort the merchant safely through Frostpeak Mountains."
	quest.level_required = 30
	quest.quest_giver = "Merchant"
	quest.zone = "Frostpeak Mountains"
	quest.add_escort_objective("merchant", "Frostpeak Pass", "Escort the merchant to Frostpeak Pass")
	quest.add_kill_objective("frost_giant", "Frost Giant", 5)
	quest.set_rewards(8000, 3000, [])
	return quest

func _create_quest_exploration_quest() -> Quest:
	var quest = Quest.new("world_explorer", "World Explorer", "exploration")
	quest.description = "Visit all major regions of Aetherbound."
	quest.level_required = 5
	quest.quest_giver = "Cartographer"
	quest.zone = "All Regions"
	quest.add_exploration_objective("Everbright Fields", "Visit Everbright Fields")
	quest.add_exploration_objective("Verdant Forest", "Visit Verdant Forest")
	quest.add_exploration_objective("Scorched Desert", "Visit Scorched Desert")
	quest.add_exploration_objective("Frostpeak Mountains", "Visit Frostpeak Mountains")
	quest.add_exploration_objective("Murkmire Swamp", "Visit Murkmire Swamp")
	quest.set_rewards(5000, 2500, [])
	return quest

func _create_quest_faction_choice() -> Quest:
	var quest = Quest.new("faction_choice", "A Faction to Call Home", "exploration")
	quest.description = "Choose a faction to align with and prove your loyalty."
	quest.level_required = 10
	quest.quest_giver = "Faction Representative"
	quest.zone = "Ironhart Town"
	quest.add_exploration_objective("Faction Headquarters", "Visit the faction headquarters")
	quest.set_rewards(1000, 500, [])
	return quest

func _register_quest(quest: Quest) -> void:
	quest_definitions[quest.quest_id] = quest
	if quest.state == "locked":
		quest.state = "available"
		available_quests.append(quest.quest_id)

func accept_quest(quest_id: String, player_level: int, completed: Array = []) -> bool:
	var quest = quest_definitions.get(quest_id)
	if not quest:
		push_warning("Quest not found: %s" % quest_id)
		return false
	
	if quest_id in active_quests:
		return false
	
	if quest_id in completed_quests and not quest.is_repeatable:
		return false
	
	if not quest.can_accept(player_level, completed):
		return false
	
	# Create a working copy
	var quest_instance = _clone_quest(quest)
	quest_instance.state = "active"
	active_quests[quest_id] = quest_instance
	available_quests.erase(quest_id)
	
	quest_accepted.emit(quest_id)
	return true

func _clone_quest(quest: Quest) -> Quest:
	var clone = Quest.new(quest.quest_id, quest.quest_name, quest.quest_type)
	clone.description = quest.description
	clone.level_required = quest.level_required
	clone.quest_giver = quest.quest_giver
	clone.quest_turn_in = quest.quest_turn_in
	clone.zone = quest.zone
	clone.faction = quest.faction
	clone.rewards = quest.rewards.duplicate()
	clone.next_quest_id = quest.next_quest_id
	clone.prerequisites = quest.prerequisites.duplicate()
	clone.is_repeatable = quest.is_repeatable
	clone.auto_complete = quest.auto_complete
	
	# Deep copy objectives
	for obj in quest.objectives:
		clone.objectives.append(obj.duplicate(true))
	
	return clone

func complete_quest(quest_id: String) -> bool:
	var quest = active_quests.get(quest_id)
	if not quest:
		return false
	
	if quest.state != "completed":
		# Force complete all objectives
		for obj in quest.objectives:
			obj.completed = true
			if obj.has("current") and obj.has("required"):
				obj.current = obj.required
	
	quest.state = "completed"
	if quest_id not in completed_quests:
		completed_quests.append(quest_id)
	
	quest_completed.emit(quest_id)
	
	# Unlock next quest in chain
	if quest.next_quest_id != "":
		var next_q = quest_definitions.get(quest.next_quest_id)
		if next_q and next_q.state == "locked":
			next_q.state = "available"
			available_quests.append(quest.next_quest_id)
			quest_available.emit(quest.next_quest_id)
	
	return true

func turn_in_quest(quest_id: String) -> Dictionary:
	var quest = active_quests.get(quest_id)
	if not quest:
		return {}
	
	if quest.state != "completed":
		if quest.auto_complete:
			complete_quest(quest_id)
		else:
			return {}
	
	# Calculate rewards
	var rewards = quest.rewards.duplicate()
	
	# Apply reputation bonuses if any
	if quest.faction != Globals.Faction.NONE and rewards.has("reputation"):
		var faction_system = get_node_or_null("/root/FactionSystem")
		if faction_system and faction_system.has_method("add_reputation"):
			for faction_name in rewards.reputation:
				faction_system.add_reputation(faction_name, rewards.reputation[faction_name])
	
	# Remove from active
	active_quests.erase(quest_id)
	quest.state = "turned_in"
	quest.times_completed += 1
	quest.completion_time = Time.get_ticks_msec() / 1000.0
	
	quest_turned_in.emit(quest_id)
	
	# Re-add repeatable quests
	if quest.is_repeatable:
		call_deferred("_make_quest_available_again", quest_id)
	
	return rewards

func _make_quest_available_again(quest_id: String) -> void:
	var quest = quest_definitions.get(quest_id)
	if quest:
		quest.state = "available"
		if quest_id not in available_quests:
			available_quests.append(quest_id)
		completed_quests.erase(quest_id)

func update_objective(quest_id: String, target_id: String, amount: int = 1) -> void:
	var quest = active_quests.get(quest_id)
	if not quest:
		return
	
	for i in range(quest.objectives.size()):
		var obj = quest.objectives[i]
		if obj.get("target_id") == target_id or obj.get("item_id") == target_id or obj.get("boss_id") == target_id:
			if not obj.get("completed", false):
				obj.current = obj.get("current", 0) + amount
				if obj.has("required") and obj.current >= obj.required:
					obj.current = obj.required
					obj.completed = true
					_check_auto_complete(quest)
					_check_all_objectives(quest)
				quest_updated.emit(quest_id)
			return

func update_exploration(quest_id: String, zone_name: String) -> void:
	var quest = active_quests.get(quest_id)
	if not quest:
		return
	
	for i in range(quest.objectives.size()):
		var obj = quest.objectives[i]
		if obj.get("zone_name") == zone_name and not obj.get("completed", false):
			obj.completed = true
			_check_auto_complete(quest)
			_check_all_objectives(quest)
			quest_updated.emit(quest_id)
			return

func update_dungeon(quest_id: String, dungeon_id: String) -> void:
	var quest = active_quests.get(quest_id)
	if not quest:
		return
	
	for i in range(quest.objectives.size()):
		var obj = quest.objectives[i]
		if obj.get("dungeon_id") == dungeon_id and not obj.get("completed", false):
			obj.completed = true
			_check_auto_complete(quest)
			_check_all_objectives(quest)
			quest_updated.emit(quest_id)
			return

func update_crafting(quest_id: String, item_id: String, amount: int = 1) -> void:
	update_objective(quest_id, item_id, amount)

func update_escort(quest_id: String, npc_id: String, destination: String) -> void:
	var quest = active_quests.get(quest_id)
	if not quest:
		return
	
	for i in range(quest.objectives.size()):
		var obj = quest.objectives[i]
		if obj.get("npc_id") == npc_id and obj.get("destination") == destination and not obj.get("completed", false):
			obj.completed = true
			_check_auto_complete(quest)
			_check_all_objectives(quest)
			quest_updated.emit(quest_id)
			return

func _check_auto_complete(quest: Quest) -> void:
	if quest.auto_complete:
		var all_done = true
		for obj in quest.objectives:
			if not obj.get("completed", false):
				all_done = false
				break
		if all_done:
			quest.state = "completed"
			if quest.quest_id not in completed_quests:
				completed_quests.append(quest.quest_id)

func _check_all_objectives(quest: Quest) -> void:
	var all_done = true
	for obj in quest.objectives:
		if not obj.get("completed", false):
			all_done = false
			break
	if all_done:
		quest.state = "completed"
		quest_completed.emit(quest.quest_id)

func fail_quest(quest_id: String, reason: String = "") -> void:
	if quest_id in active_quests:
		active_quests[quest_id].state = "failed"
		active_quests.erase(quest_id)
		quest_failed.emit(quest_id, reason)
		# Make available again
		var quest = quest_definitions.get(quest_id)
		if quest:
			quest.state = "available"
			if quest_id not in available_quests:
				available_quests.append(quest_id)

func get_active_quest(quest_id: String) -> Quest:
	return active_quests.get(quest_id)

func get_all_active_quests() -> Array:
	return active_quests.values()

func get_available_quests() -> Array:
	var quests = []
	for qid in available_quests:
		var q = quest_definitions.get(qid)
		if q:
			quests.append(q)
	return quests

func get_completed_quests() -> Array:
	return completed_quests.duplicate()

func is_quest_completed(quest_id: String) -> bool:
	return quest_id in completed_quests

func is_quest_active(quest_id: String) -> bool:
	return quest_id in active_quests

func has_quests_at_npc(npc_name: String) -> Array:
	var quests = []
	for qid in available_quests:
		var q = quest_definitions.get(qid)
		if q and q.quest_giver == npc_name:
			quests.append(q)
	return quests

func has_turn_in_at_npc(npc_name: String) -> Array:
	var quests = []
	for qid in active_quests:
		var q = active_quests[qid]
		if q and q.quest_turn_in == npc_name and q.state == "completed":
			quests.append(q)
	return quests

func get_quest_count() -> Dictionary:
	return {
		active = active_quests.size(),
		completed = completed_quests.size(),
		available = available_quests.size()
	}

func save() -> Dictionary:
	var data = {
		active = {},
		completed = completed_quests.duplicate(),
		available = available_quests.duplicate()
	}
	for qid in active_quests:
		data.active[qid] = active_quests[qid].serialize()
	return data

func load_data(data: Dictionary) -> void:
	active_quests.clear()
	completed_quests = data.get("completed", [])
	available_quests = data.get("available", [])
	
	for qid in data.get("active", {}):
		var def = quest_definitions.get(qid)
		if def:
			var clone = _clone_quest(def)
			clone.deserialize(data.active[qid])
			active_quests[qid] = clone
		else:
			if qid in available_quests:
				available_quests.erase(qid)
