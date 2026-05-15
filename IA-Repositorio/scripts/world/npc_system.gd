class_name NPCSystem
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

@export var npc_name: String = "Villager"
@export var npc_title: String = ""
@export var dialogue_id: String = ""
@export var is_quest_giver: bool = false
@export var is_merchant: bool = false
@export var is_trainer: bool = false
@export var profession: Globals.Profession = Globals.Profession.MINING
@export var faction: Globals.Faction = Globals.Faction.NONE
@export var dialogue_radius: float = 3.0

var player_in_range: bool = false
var current_dialogue_state: String = "greeting"
var dialogue_tree: Dictionary = {}
var quests_available: Array = []
var shop_items: Array = []

signal dialogue_started(npc: NPCSystem)
signal dialogue_ended(npc: NPCSystem)
signal quest_offered(quest_id: String)
signal shop_opened(npc: NPCSystem)

func _ready() -> void:
	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)
	_setup_dialogue()

func _setup_dialogue() -> void:
	dialogue_tree = {
		"greeting": {
			"text": "Hello there, traveler.",
			"options": [
				{"text": "Who are you?", "next": "introduce"},
				{"text": "Goodbye.", "next": "farewell"}
			]
		},
		"introduce": {
			"text": "I am %s, %s." % [npc_name, npc_title if npc_title else "a humble resident of these lands"],
			"options": [
				{"text": "Tell me about this area.", "next": "area_info"},
				{"text": "I must be going.", "next": "farewell"}
			]
		},
		"area_info": {
			"text": "These lands are full of danger and opportunity. Be careful out there.",
			"options": [
				{"text": "Thanks for the warning.", "next": "farewell"}
			]
		},
		"farewell": {
			"text": "Safe travels, adventurer.",
			"options": []
		}
	}

func _on_area_entered(area: Area3D) -> void:
	var parent = area.get_parent()
	if parent is PlayerEntity:
		player_in_range = true

func _on_area_exited(area: Area3D) -> void:
	var parent = area.get_parent()
	if parent is PlayerEntity:
		player_in_range = false
		if current_dialogue_state != "greeting":
			end_dialogue()

func interact(player: PlayerEntity) -> void:
	if is_merchant:
		open_shop()
	elif is_quest_giver:
		offer_quests()
	elif is_trainer:
		open_training()
	else:
		start_dialogue()

func start_dialogue() -> void:
	current_dialogue_state = "greeting"
	dialogue_started.emit(self)

func get_current_dialogue() -> Dictionary:
	var state = dialogue_tree.get(current_dialogue_state, dialogue_tree["greeting"])
	return state

func advance_dialogue(option_index: int) -> Dictionary:
	var state = dialogue_tree.get(current_dialogue_state)
	if not state or option_index >= len(state.get("options", [])):
		return get_current_dialogue()
	var next_state = state.options[option_index].get("next", "greeting")
	if next_state == "farewell":
		end_dialogue()
		return {}
	current_dialogue_state = next_state
	return get_current_dialogue()

func end_dialogue() -> void:
	current_dialogue_state = "greeting"
	dialogue_ended.emit(self)

func open_shop() -> void:
	shop_opened.emit(self)

func offer_quests() -> void:
	if quests_available.size() > 0:
		quest_offered.emit(quests_available[0])

func open_training() -> void:
	pass

func add_quest(quest_id: String) -> void:
	quests_available.append(quest_id)

func add_shop_item(item_data: Dictionary) -> void:
	shop_items.append(item_data)

func save() -> Dictionary:
	return {
		quests = quests_available.duplicate(),
		shop_items = shop_items.duplicate()
	}

func load_data(data: Dictionary) -> void:
	quests_available = data.get("quests", [])
	shop_items = data.get("shop_items", [])
