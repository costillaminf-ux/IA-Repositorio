class_name NetworkOptimizer
extends Node

@export var compression_enabled: bool = true
@export var delta_encoding_enabled: bool = true
@export var interest_management_enabled: bool = true
@export var interest_radius: float = 100.0
@export var update_interval: float = 0.05
@export var max_updates_per_tick: int = 20

var update_timer: float = 0.0
var last_states: Dictionary = {}  # entity_id -> last_state
var entity_positions: Dictionary = {}  # entity_id -> Vector3
var player_interests: Dictionary = {}  # player_id -> [entity_ids in range]

signal bandwidth_saved(bytes_saved: int)

func _process(delta: float) -> void:
	update_timer += delta
	if update_timer >= update_interval:
		update_timer = 0.0
		_update_interest_management()
		_cleanup_stale_entities()

func compress_data(data: Dictionary) -> PackedByteArray:
	if not compression_enabled:
		return var_to_bytes(data)
	
	var compressed = var_to_bytes(data)
	compressed = compressed.compress(FileAccess.COMPRESSION_GZIP)
	return compressed

func decompress_data(data: PackedByteArray) -> Dictionary:
	if not compression_enabled:
		return bytes_to_var(data)
	
	var decompressed = data.decompress(data.size() * 2, FileAccess.COMPRESSION_GZIP)
	if decompressed.size() == 0:
		return {}
	return bytes_to_var(decompressed)

func encode_delta(state: Dictionary, entity_id: int) -> PackedByteArray:
	if not delta_encoding_enabled:
		return var_to_bytes(state)
	
	var last_state = last_states.get(entity_id, {})
	var delta = {}
	
	for key in state:
		if key in last_state and last_state[key] == state[key]:
			continue  # Skip unchanged values
		delta[key] = state[key]
	
	# Always include position (most important)
	if state.has("position"):
		delta.position = state.position
	
	# Always include state and HP
	if state.has("state"):
		delta.state = state.state
	if state.has("hp"):
		delta.hp = state.hp
	
	# Track bandwidth savings
	var savings = var_to_bytes(state).size() - var_to_bytes(delta).size()
	if savings > 0:
		bandwidth_saved.emit(savings)
	
	last_states[entity_id] = state.duplicate()
	
	return compress_data(delta)

func decode_delta(compressed_delta: PackedByteArray, entity_id: int) -> Dictionary:
	var delta = decompress_data(compressed_delta)
	var current_state = last_states.get(entity_id, {}).duplicate()
	
	for key in delta:
		current_state[key] = delta[key]
	
	last_states[entity_id] = current_state.duplicate()
	return current_state

func _update_interest_management() -> void:
	if not interest_management_enabled or not multiplayer.is_server():
		return
	
	var players = get_tree().get_nodes_in_group("players")
	var entities = get_tree().get_nodes_in_group("entities")
	
	for player in players:
		if not player is Node3D:
			continue
		
		var player_id = player.get_multiplayer_authority()
		var player_pos = player.global_position
		var in_range = []
		
		for entity in entities:
			if not entity is Node3D:
				continue
			if entity == player:
				continue
			
			var dist = player_pos.distance_to(entity.global_position)
			if dist <= interest_radius:
				in_range.append(entity.get_instance_id())
		
		player_interests[player_id] = in_range

func is_entity_in_range(player_id: int, entity_id: int) -> bool:
	if not interest_management_enabled:
		return true
	
	var interests = player_interests.get(player_id, [])
	return entity_id in interests

func get_entities_for_player(player_id: int) -> Array:
	return player_interests.get(player_id, [])

func _cleanup_stale_entities() -> void:
	var to_remove = []
	for entity_id in entity_positions:
		var entity = instance_from_id(entity_id)
		if not entity or not is_instance_valid(entity):
			to_remove.append(entity_id)
	
	for entity_id in to_remove:
		entity_positions.erase(entity_id)
		last_states.erase(entity_id)

func set_interest_radius(radius: float) -> void:
	interest_radius = radius

func get_bandwidth_stats() -> Dictionary:
	return {
		compression = compression_enabled,
		delta_encoding = delta_encoding_enabled,
		interest_management = interest_management_enabled,
		interest_radius = interest_radius,
		tracked_entities = entity_positions.size()
	}

func save() -> Dictionary:
	return {
		compression = compression_enabled,
		delta_encoding = delta_encoding_enabled,
		interest_management = interest_management_enabled,
		interest_radius = interest_radius
	}

func load_data(data: Dictionary) -> void:
	compression_enabled = data.get("compression", true)
	delta_encoding_enabled = data.get("delta_encoding", true)
	interest_management_enabled = data.get("interest_management", true)
	interest_radius = data.get("interest_radius", 100.0)
