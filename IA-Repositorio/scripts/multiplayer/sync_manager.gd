class_name SyncManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

@export var tick_rate: float = Globals.TICK_RATE
@export var interpolation_time: float = 0.1
@export var prediction_enabled: bool = true

var tick_timer: float = 0.0
var server_time: float = 0.0
var local_time: float = 0.0
var time_offset: float = 0.0

var entity_states: Dictionary = {}  # entity_id -> { state_history: [], last_state: {} }
var input_buffer: Array = []
var last_processed_input: int = 0

signal state_received(entity_id: int, state: Dictionary)
signal input_processed(input_id: int)

func _ready() -> void:
	if multiplayer.is_server():
		set_process(false)

func _process(delta: float) -> void:
	tick_timer += delta
	if tick_timer >= 1.0 / tick_rate:
		tick_timer -= 1.0 / tick_rate
		_server_tick()
	
	if multiplayer.is_server():
		return
	
	local_time += delta
	_interpolate_entities(delta)

func _server_tick() -> void:
	if not multiplayer.is_server():
		return
	
	server_time += 1.0 / tick_rate
	
	var players = get_tree().get_nodes_in_group("players")
	for player in players:
		if player is PlayerEntity and player.is_multiplayer:
			var state = _capture_player_state(player)
			_broadcast_state.rpc(state)

func _capture_player_state(player: PlayerEntity, full: bool = false) -> Dictionary:
	var state = {
		entity_id = player.player_id,
		position = [player.global_position.x, player.global_position.y, player.global_position.z],
		rotation = [player.global_rotation.x, player.global_rotation.y, player.global_rotation.z],
		velocity = [player.velocity.x, player.velocity.y, player.velocity.z],
		state = player.combat_system.state,
		hp = player.combat_system.current_health,
		mp = player.combat_system.current_mana,
		timestamp = server_time,
		input_id = last_processed_input
	}
	
	if full or _should_send_full_state(player):
		state.full_state = true
		state.level = player.attribute_system.level
		state.attributes = player.attribute_system.attributes.duplicate()
		state.weapon = player.weapon_system.save() if player.weapon_system else {}
	
	return state

func _should_send_full_state(player: PlayerEntity) -> bool:
	return randi() % 20 == 0  # Full state every ~20 ticks

@rpc("authority", "unreliable")
func _broadcast_state(state: Dictionary) -> void:
	var eid = state.entity_id
	
	if not entity_states.has(eid):
		entity_states[eid] = { history = [], last_state = {} }
	
	var entity_data = entity_states[eid]
	entity_data.history.append(state)
	
	# Keep only recent history for interpolation
	var max_history = int(interpolation_time * tick_rate) + 2
	if entity_data.history.size() > max_history:
		entity_data.history.pop_front()
	
	entity_data.last_state = state
	state_received.emit(eid, state)
	
	# Update entity directly if it's us
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if player and player.player_id == eid:
		return  # Local player uses prediction
	
	# Apply state to remote entities
	var entity = _get_entity_by_id(eid)
	if entity:
		_apply_state(entity, state)

func _apply_state(entity: Node, state: Dictionary) -> void:
	if not entity or not entity.is_inside_tree():
		return
	
	var pos = state.position
	entity.global_position = Vector3(pos[0], pos[1], pos[2])
	
	var rot = state.rotation
	entity.global_rotation = Vector3(rot[0], rot[1], rot[2])
	
	var vel = state.velocity
	entity.velocity = Vector3(vel[0], vel[1], vel[2])
	
	if entity.has_node("CombatSystem"):
		var combat = entity.get_node("CombatSystem")
		combat.current_health = state.get("hp", combat.current_health)
		combat.current_mana = state.get("mp", combat.current_mana)
		if state.has("state"):
			combat.set_state(state.state)

func _interpolate_entities(delta: float) -> void:
	var render_time = server_time - interpolation_time
	
	for eid in entity_states:
		var data = entity_states[eid]
		var history = data.history
		if history.size() < 2:
			continue
		
		var prev_state = null
		var next_state = null
		
		for i in range(history.size() - 1):
			var current = history[i]
			var nxt = history[i + 1]
			if current.timestamp <= render_time and nxt.timestamp >= render_time:
				prev_state = current
				next_state = nxt
				break
		
		if not prev_state or not next_state:
			prev_state = history[-2]
			next_state = history[-1]
		
		var t = 0.0
		if next_state.timestamp - prev_state.timestamp > 0:
			t = (render_time - prev_state.timestamp) / (next_state.timestamp - prev_state.timestamp)
			t = clamp(t, 0.0, 1.0)
		
		var pos = _lerp_vector3(
			Vector3(prev_state.position[0], prev_state.position[1], prev_state.position[2]),
			Vector3(next_state.position[0], next_state.position[1], next_state.position[2]),
			t
		)
		
		var rot = _lerp_vector3(
			Vector3(prev_state.rotation[0], prev_state.rotation[1], prev_state.rotation[2]),
			Vector3(next_state.rotation[0], next_state.rotation[1], next_state.rotation[2]),
			t
		)
		
		var entity = _get_entity_by_id(eid)
		if entity:
			entity.global_position = pos
			entity.global_rotation = rot

func _lerp_vector3(a: Vector3, b: Vector3, t: float) -> Vector3:
	return Vector3(
		a.x + (b.x - a.x) * t,
		a.y + (b.y - a.y) * t,
		a.z + (b.z - a.z) * t
	)

func send_input(input_data: Dictionary) -> void:
	input_data.input_id = last_processed_input + 1
	input_data.timestamp = local_time
	input_buffer.append(input_data)
	
	_process_input.rpc_id(1, input_data)

@rpc("any_peer", "unreliable")
func _process_input(input_data: Dictionary) -> void:
	if not multiplayer.is_server():
		return
	
	var player_id = multiplayer.get_remote_sender_id()
	var player = _get_entity_by_id(player_id)
	if not player:
		return
	
	# Validate input
	var anti_cheat = get_node_or_null("/root/AntiCheat")
	if anti_cheat and not anti_cheat.validate_input(player, input_data):
		return
	
	# Process input on server
	_apply_input(player, input_data)
	
	last_processed_input = input_data.input_id
	input_processed.emit(input_data.input_id)

func _apply_input(player: PlayerEntity, input_data: Dictionary) -> void:
	if input_data.has("move"):
		var dir = input_data.move
		player.set_input(Vector2(dir[0], dir[1]))
	if input_data.has("sprint"):
		player.sprint(input_data.sprint)
	if input_data.has("attack") and input_data.attack:
		player.attack()
	if input_data.has("dodge") and input_data.dodge:
		player.dodge()
	if input_data.has("skill"):
		player.use_skill(input_data.skill)

func _get_entity_by_id(eid: int) -> Node:
	var path = get_tree().root.get_node_or_null("World/Players/%d" % eid)
	if path:
		return path
	return get_tree().root.find_child(str(eid), true, false)

func sync_player(player: PlayerEntity) -> void:
	if not multiplayer.is_server():
		return
	
	var state = _capture_player_state(player)
	_broadcast_state(state)

func on_player_connected(peer_id: int, player: PlayerEntity) -> void:
	if not multiplayer.is_server():
		return
	
	# Send current state of all players to new player
	for eid in entity_states:
		var last_state = entity_states[eid].last_state
		if not last_state.is_empty():
			_send_initial_state.rpc_id(peer_id, last_state)

@rpc("authority", "reliable")
func _send_initial_state(state: Dictionary) -> void:
	_broadcast_state(state)

func get_server_time() -> float:
	return server_time

func get_ping() -> float:
	return time_offset

func get_state(entity_id: int) -> Dictionary:
	var data = entity_states.get(entity_id)
	return data.last_state if data else {}
