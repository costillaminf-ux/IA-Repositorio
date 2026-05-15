class_name Quest
extends Resource
const Globals = preload("res://scripts/core/globals.gd")

@export var quest_id: String = ""
@export var quest_name: String = "New Quest"
@export var description: String = ""
@export var quest_type: String = "kill"  # kill, gather, delivery, escort, exploration, boss, dungeon, crafting
@export var faction: Globals.Faction = Globals.Faction.NONE
@export var level_required: int = 0
@export var quest_giver: String = ""
@export var quest_turn_in: String = ""
@export var zone: String = ""

@export var objectives: Array = []
@export var rewards: Dictionary = {}
@export var next_quest_id: String = ""
@export var prerequisites: Array = []
@export var is_repeatable: bool = false
@export var repeat_cooldown: float = 0.0
@export var is_chain_quest: bool = false
@export var auto_complete: bool = false

var state: String = "locked"  # locked, available, active, completed, turned_in
var current_objective_index: int = 0
var completion_time: float = 0.0
var times_completed: int = 0

signal quest_state_changed(quest_id: String, new_state: String)
signal objective_completed(quest_id: String, objective_index: int)
signal quest_completed(quest_id: String)
signal quest_turned_in(quest_id: String)

func _init(p_id: String = "", p_name: String = "", p_type: String = "kill"):
	quest_id = p_id
	quest_name = p_name
	quest_type = p_type

func add_kill_objective(target_id: String, target_name: String, count: int = 1) -> void:
	objectives.append({
		type = "kill",
		target_id = target_id,
		target_name = target_name,
		required = count,
		current = 0,
		completed = false
	})

func add_gather_objective(item_id: String, item_name: String, count: int = 1) -> void:
	objectives.append({
		type = "gather",
		item_id = item_id,
		item_name = item_name,
		required = count,
		current = 0,
		completed = false
	})

func add_delivery_objective(item_id: String, target_npc: String, description: String = "") -> void:
	objectives.append({
		type = "delivery",
		item_id = item_id,
		target_npc = target_npc,
		description = description,
		completed = false
	})

func add_escort_objective(npc_id: String, destination: String, description: String = "") -> void:
	objectives.append({
		type = "escort",
		npc_id = npc_id,
		destination = destination,
		description = description,
		completed = false
	})

func add_exploration_objective(zone_name: String, description: String = "") -> void:
	objectives.append({
		type = "exploration",
		zone_name = zone_name,
		description = description,
		completed = false
	})

func add_boss_objective(boss_id: String, boss_name: String, count: int = 1) -> void:
	objectives.append({
		type = "boss",
		boss_id = boss_id,
		boss_name = boss_name,
		required = count,
		current = 0,
		completed = false
	})

func add_dungeon_objective(dungeon_id: String, dungeon_name: String, difficulty: int = 1) -> void:
	objectives.append({
		type = "dungeon",
		dungeon_id = dungeon_id,
		dungeon_name = dungeon_name,
		difficulty = difficulty,
		completed = false
	})

func add_crafting_objective(item_id: String, item_name: String, count: int = 1) -> void:
	objectives.append({
		type = "crafting",
		item_id = item_id,
		item_name = item_name,
		required = count,
		current = 0,
		completed = false
	})

func set_rewards(exp: int = 0, gold: int = 0, items: Array = [], reputation: Dictionary = {}) -> void:
	rewards = {
		experience = exp,
		gold = gold,
		items = items,
		reputation = reputation
	}

func set_prerequisites(quest_ids: Array) -> void:
	prerequisites = quest_ids

func set_next_quest(quest_id: String) -> void:
	next_quest_id = quest_id
	is_chain_quest = true

func set_giver_turn_in(giver: String, turn_in: String = "") -> void:
	quest_giver = giver
	quest_turn_in = turn_in if turn_in else giver

func can_accept(player_level: int, completed_quests: Array) -> bool:
	if level_required > player_level:
		return false
	for prereq in prerequisites:
		if prereq not in completed_quests:
			return false
	return true

func get_current_objective() -> Dictionary:
	if current_objective_index < objectives.size():
		return objectives[current_objective_index]
	return {}

func get_objective_progress() -> Dictionary:
	var obj = get_current_objective()
	if obj.is_empty():
		return {}
	if obj.has("required") and obj.has("current"):
		return {
			current = obj.current,
			required = obj.required,
			text = "%s: %d/%d" % [obj.get("target_name", ""), obj.current, obj.required]
		}
	return {}

func is_completed() -> bool:
	return state == "completed"

func can_turn_in() -> bool:
	return state == "completed"

func serialize() -> Dictionary:
	var data = {
		quest_id = quest_id,
		state = state,
		current_objective_index = current_objective_index,
		objectives = [],
		completion_time = completion_time,
		times_completed = times_completed
	}
	for obj in objectives:
		data.objectives.append(obj.duplicate())
	return data

func deserialize(data: Dictionary) -> void:
	state = data.get("state", "locked")
	current_objective_index = data.get("current_objective_index", 0)
	completion_time = data.get("completion_time", 0.0)
	times_completed = data.get("times_completed", 0)
	for i in range(objectives.size()):
		if i < data.objectives.size():
			var saved = data.objectives[i]
			objectives[i].current = saved.get("current", 0)
			objectives[i].completed = saved.get("completed", false)

func to_string() -> String:
	var s = "%s [%s]" % [quest_name, state]
	if not objectives.is_empty():
		s += "\n" + get_objective_progress().get("text", "")
	return s
