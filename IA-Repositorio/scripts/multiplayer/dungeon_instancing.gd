class_name DungeonInstancing
extends Node

@export var max_instances: int = 10
@export var instance_timeout: float = 1800.0

var instances: Dictionary = {}
var instance_counter: int = 0

signal instance_created(instance_id: int, dungeon_id: int, players: Array)
signal instance_joined(instance_id: int, player: Node)
signal instance_left(instance_id: int, player: Node)
signal instance_closed(instance_id: int)
signal instance_synced(instance_id: int, data: Dictionary)

class DungeonInstanceData:
	var id: int
	var dungeon_id: int
	var generator_seed: int
	var difficulty: int
	var dungeon_type: String
	var players: Array = []
	var state: String = "active"
	var created_time: float = 0.0
	var boss_alive: bool = true
	var enemies_alive: int = 0
	var cleared: bool = false
	var world_node: Node = null

func _ready() -> void:
	pass

func create_instance(player: Node, dungeon_id: int, difficulty: int = 1, dungeon_type: String = "ruins") -> int:
	if instances.size() >= max_instances:
		push_warning("Max dungeon instances reached")
		return -1
	
	instance_counter += 1
	var instance_id = instance_counter
	
	# Create instance data
	var instance = DungeonInstanceData.new()
	instance.id = instance_id
	instance.dungeon_id = dungeon_id
	instance.generator_seed = randi()
	instance.difficulty = difficulty
	instance.dungeon_type = dungeon_type
	instance.created_time = Time.get_ticks_msec() / 1000.0
	instance.players.append(player)
	
	# Get the dungeon manager
	var dungeon_manager = get_node_or_null("/root/DungeonManager")
	if not dungeon_manager:
		dungeon_manager = get_node("/root/GameManager").get_node_or_null("DungeonManager")
	
	if dungeon_manager:
		var actual_dungeon_id = dungeon_manager.create_dungeon_instance(difficulty, dungeon_type, instance.generator_seed)
		instance.dungeon_id = actual_dungeon_id if actual_dungeon_id >= 0 else dungeon_id
	
	instances[instance_id] = instance
	
	# If multiplayer, replicate across network
	if multiplayer.is_server():
		_replicate_instance.rpc(instance_id, dungeon_id, difficulty, dungeon_type)
	
	instance_created.emit(instance_id, dungeon_id, [player])
	return instance_id

func join_instance(player: Node, instance_id: int) -> bool:
	var instance = instances.get(instance_id)
	if not instance:
		push_warning("Instance not found: %d" % instance_id)
		return false
	
	if instance.state != "active":
		return false
	
	if player not in instance.players:
		instance.players.append(player)
	
	# Teleport player to instance
	var dungeon_manager = get_node_or_null("/root/DungeonManager")
	if dungeon_manager:
		dungeon_manager.enter_dungeon(player, instance.dungeon_id)
	
	instance_joined.emit(instance_id, player)
	
	if multiplayer.is_server():
		_sync_instance.rpc_id(player.get_multiplayer_authority(), instance_id)
	
	return true

func leave_instance(player: Node, instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if not instance:
		return
	
	instance.players.erase(player)
	
	var dungeon_manager = get_node_or_null("/root/DungeonManager")
	if dungeon_manager:
		dungeon_manager.exit_dungeon(player, instance.dungeon_id)
	
	instance_left.emit(instance_id, player)
	
	if multiplayer.is_server():
		_remove_player_from_instance.rpc_id(player.get_multiplayer_authority(), instance_id)
	
	_check_instance_cleanup(instance_id)

func _check_instance_cleanup(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if not instance:
		return
	
	if instance.players.is_empty():
		close_instance(instance_id)

func close_instance(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if not instance:
		return
	
	instance.state = "closed"
	
	var dungeon_manager = get_node_or_null("/root/DungeonManager")
	if dungeon_manager:
		dungeon_manager._cleanup_dungeon(instance.dungeon_id)
	
	# Clean up all players
	for player in instance.players:
		if player and player.is_instance_valid():
			dungeon_manager.exit_dungeon(player, instance.dungeon_id)
	
	instance.players.clear()
	instances.erase(instance_id)
	
	instance_closed.emit(instance_id)
	
	if multiplayer.is_server():
		_close_instance.rpc(instance_id)

func on_boss_defeated(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if not instance:
		return
	
	instance.boss_alive = false
	instance.cleared = true
	
	if multiplayer.is_server():
		_sync_boss_status.rpc(instance_id, false)
	
	var dungeon_manager = get_node_or_null("/root/DungeonManager")
	if dungeon_manager:
		dungeon_manager.on_boss_defeated(instance.dungeon_id, instance.dungeon_type)

func on_enemy_killed(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if instance:
		instance.enemies_alive -= 1
		_sync_enemy_count(instance_id)

func on_enemy_spawned(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if instance:
		instance.enemies_alive += 1
		_sync_enemy_count(instance_id)

func _sync_enemy_count(instance_id: int) -> void:
	var instance = instances.get(instance_id)
	if not instance:
		return
	
	if multiplayer.is_server():
		_sync_enemy_count_client.rpc(instance_id, instance.enemies_alive)

func get_instance(instance_id: int) -> DungeonInstanceData:
	return instances.get(instance_id)

func get_player_instance(player: Node) -> int:
	for instance_id in instances:
		var instance = instances[instance_id]
		if player in instance.players:
			return instance_id
	return -1

func get_instance_count() -> int:
	return instances.size()

func get_active_instance_count() -> int:
	var count = 0
	for instance in instances.values():
		if instance.state == "active":
			count += 1
	return count

func is_in_instance(player: Node) -> bool:
	return get_player_instance(player) >= 0

func _process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	var to_remove = []
	
	for instance_id in instances:
		var instance = instances[instance_id]
		if instance.state == "active":
			if current_time - instance.created_time > instance_timeout:
				to_remove.append(instance_id)
	
	for instance_id in to_remove:
		close_instance(instance_id)

# RPC methods for multiplayer
@rpc("authority", "reliable")
func _replicate_instance(instance_id: int, dungeon_id: int, difficulty: int, dungeon_type: String) -> void:
	# Client receives instance replication
	pass

@rpc("any_peer", "reliable")
func _request_join(instance_id: int) -> void:
	if not multiplayer.is_server():
		return
	var player = multiplayer.get_remote_sender_id()
	var player_node = get_tree().root.get_node("Players/%d" % player)
	if player_node:
		join_instance(player_node, instance_id)

@rpc("authority", "reliable")
func _sync_instance(instance_id: int) -> void:
	# Client receives sync data
	pass

@rpc("authority", "reliable")
func _remove_player_from_instance(instance_id: int) -> void:
	pass

@rpc("authority", "reliable")
func _close_instance(instance_id: int) -> void:
	instances.erase(instance_id)

@rpc("authority", "reliable")
func _sync_boss_status(instance_id: int, boss_alive: bool) -> void:
	var instance = instances.get(instance_id)
	if instance:
		instance.boss_alive = boss_alive

@rpc("authority", "unreliable")
func _sync_enemy_count_client(instance_id: int, count: int) -> void:
	var instance = instances.get(instance_id)
	if instance:
		instance.enemies_alive = count

func reset() -> void:
	for instance_id in instances.keys():
		close_instance(instance_id)
	instances.clear()
	instance_counter = 0
