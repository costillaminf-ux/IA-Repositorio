class_name DungeonManager
extends Node3D

@export var dungeon_generator: DungeonGenerator
@export var active_dungeon: Node3D = null
@export var max_dungeons: int = 10
@export var dungeon_clear_reward_mult: float = 1.0

var active_dungeons: Dictionary = {}
var dungeon_counter: int = 0
var players_in_dungeon: Dictionary = {}

signal dungeon_entered(dungeon_id: int, instance: Node)
signal dungeon_cleared(dungeon_id: int, players: Array)
signal dungeon_failed(dungeon_id: int, reason: String)
signal boss_defeated(dungeon_id: int, boss_type: String)
signal treasure_claimed(dungeon_id: int, player: Node, loot: Array)
signal door_opened(dungeon_id: int, door_position: Vector3)

func _ready() -> void:
	dungeon_generator = $DungeonGenerator
	if not dungeon_generator:
		dungeon_generator = DungeonGenerator.new()
		add_child(dungeon_generator)

func create_dungeon_instance(difficulty: int = 1, dungeon_type: String = "ruins", seed_offset: int = 0) -> int:
	if active_dungeons.size() >= max_dungeons:
		push_warning("Max dungeons reached")
		return -1
	
	dungeon_counter += 1
	var dungeon_id = dungeon_counter
	
	# Generate dungeon
	dungeon_generator.difficulty_tier = difficulty
	dungeon_generator.dungeon_theme = dungeon_type
	dungeon_generator.seed_value = randi() + seed_offset
	dungeon_generator.generate()
	
	# Create dungeon instance node
	var instance = DungeonInstance.new()
	instance.name = "Dungeon_%d" % dungeon_id
	instance.dungeon_id = dungeon_id
	instance.difficulty = difficulty
	instance.dungeon_type = dungeon_type
	instance.generator = dungeon_generator
	
	active_dungeons[dungeon_id] = instance
	
	dungeon_entered.emit(dungeon_id, instance)
	return dungeon_id

func enter_dungeon(player: Node, dungeon_id: int) -> void:
	var instance = active_dungeons.get(dungeon_id)
	if not instance:
		push_warning("Dungeon instance not found: %d" % dungeon_id)
		return
	
	# Add player to dungeon
	if not players_in_dungeon.has(dungeon_id):
		players_in_dungeon[dungeon_id] = []
	players_in_dungeon[dungeon_id].append(player)
	
	# Teleport player to dungeon start
	var start_pos = instance.generator.get_start_position()
	if start_pos:
		player.global_position = start_pos
	
	# Add player to dungeon scene
	instance.add_player(player)

func exit_dungeon(player: Node, dungeon_id: int) -> void:
	var instance = active_dungeons.get(dungeon_id)
	if not instance:
		return
	
	instance.remove_player(player)
	
	if players_in_dungeon.has(dungeon_id):
		players_in_dungeon[dungeon_id].erase(player)
		if players_in_dungeon[dungeon_id].is_empty():
			_cleanup_dungeon(dungeon_id)

func _cleanup_dungeon(dungeon_id: int) -> void:
	var instance = active_dungeons.get(dungeon_id)
	if instance:
		instance.queue_free()
	active_dungeons.erase(dungeon_id)
	players_in_dungeon.erase(dungeon_id)

func get_dungeon_instance(dungeon_id: int) -> Node:
	return active_dungeons.get(dungeon_id)

func is_player_in_dungeon(player: Node) -> bool:
	for dungeon_id in players_in_dungeon:
		if player in players_in_dungeon[dungeon_id]:
			return true
	return false

func get_player_dungeon(player: Node) -> int:
	for dungeon_id in players_in_dungeon:
		if player in players_in_dungeon[dungeon_id]:
			return dungeon_id
	return -1

func on_boss_defeated(dungeon_id: int, boss_type: String) -> void:
	var instance = active_dungeons.get(dungeon_id)
	if not instance:
		return
	
	instance.boss_defeated = true
	boss_defeated.emit(dungeon_id, boss_type)
	
	# Mark dungeon as clearable
	var players = players_in_dungeon.get(dungeon_id, [])
	dungeon_cleared.emit(dungeon_id, players)
	
	# Spawn exit portal
	if instance and instance.has_method("spawn_exit"):
		instance.spawn_exit()

func on_door_opened(dungeon_id: int, door_pos: Vector3) -> void:
	door_opened.emit(dungeon_id, door_pos)

func on_treasure_claimed(dungeon_id: int, player: Node, loot: Array) -> void:
	treasure_claimed.emit(dungeon_id, player, loot)

func get_all_dungeons() -> Array:
	return active_dungeons.values()

func get_dungeon_count() -> int:
	return active_dungeons.size()

func reset() -> void:
	for dungeon_id in active_dungeons.keys():
		_cleanup_dungeon(dungeon_id)
	active_dungeons.clear()
	dungeon_counter = 0
	players_in_dungeon.clear()
