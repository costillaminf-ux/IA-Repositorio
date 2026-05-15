class_name MultiplayerManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

const PORT: int = 34567
const MAX_PLAYERS: int = Globals.MAX_PLAYERS
const DEFAULT_HOST: String = "127.0.0.1"

var peer: ENetMultiplayerPeer
var is_server: bool = false
var is_client: bool = false
var player_scene: PackedScene
var connected_players: Dictionary = {}
var local_player_id: int = 0

signal player_connected(peer_id: int, player_name: String)
signal player_disconnected(peer_id: int)
signal server_started()
signal connection_failed()

func _ready() -> void:
	player_scene = preload("res://scenes/characters/player.tscn")
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

func start_server(port: int = PORT, max_players: int = MAX_PLAYERS) -> void:
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_server(port, max_players)
	if err != OK:
		push_error("Failed to create server: ", err)
		return
	multiplayer.multiplayer_peer = peer
	is_server = true
	local_player_id = 1
	var world = preload("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	_spawn_local_player(world)
	server_started.emit()

func connect_to_server(host: String = DEFAULT_HOST, port: int = PORT) -> void:
	peer = ENetMultiplayerPeer.new()
	var err = peer.create_client(host, port)
	if err != OK:
		push_error("Failed to connect: ", err)
		connection_failed.emit()
		return
	multiplayer.multiplayer_peer = peer
	is_client = true

func _on_player_connected(peer_id: int) -> void:
	if is_server:
		_register_player.rpc_id(peer_id, peer_id)

func _on_player_disconnected(peer_id: int) -> void:
	if connected_players.has(peer_id):
		var player = connected_players[peer_id]
		player.queue_free()
		connected_players.erase(peer_id)
	player_disconnected.emit(peer_id)

func _on_connected_to_server() -> void:
	local_player_id = multiplayer.get_unique_id()
	var world = preload("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	_spawn_local_player(world)

func _on_connection_failed() -> void:
	connection_failed.emit()

func _on_server_disconnected() -> void:
	get_tree().root.get_children().filter(func(c): return c.name == "World").map(func(c): c.queue_free())
	connected_players.clear()

func _spawn_local_player(world: Node) -> void:
	var player = player_scene.instantiate()
	player.name = str(local_player_id)
	player.player_id = local_player_id
	player.is_multiplayer = true
	world.get_node("Players").add_child(player)
	if is_server:
		player.set_multiplayer_authority(local_player_id)
	connected_players[local_player_id] = player
	if is_server:
		_spawn_for_others(player)

func _spawn_for_others(player: Node) -> void:
	for pid in multiplayer.get_peers():
		_spawn_player.rpc_id(pid, player.player_id, player.player_name, player.global_position)

@rpc("any_peer", "reliable")
func _register_player(peer_id: int) -> void:
	var player = player_scene.instantiate()
	player.name = str(peer_id)
	player.player_id = peer_id
	player.is_multiplayer = true
	var world = get_tree().root.get_node("World")
	world.get_node("Players").add_child(player)
	connected_players[peer_id] = player
	player.set_multiplayer_authority(peer_id)
	player_connected.emit(peer_id, "Player %d" % peer_id)

@rpc("authority", "reliable")
func _spawn_player(peer_id: int, p_name: String, position: Vector3) -> void:
	var player = player_scene.instantiate()
	player.name = str(peer_id)
	player.player_id = peer_id
	player.player_name = p_name
	player.is_multiplayer = true
	player.global_position = position
	var world = get_tree().root.get_node("World")
	world.get_node("Players").add_child(player)
	connected_players[peer_id] = player
	player_connected.emit(peer_id, p_name)

@rpc("unreliable")
func sync_transform(position: Vector3, rotation: Vector3, velocity: Vector3, state: int) -> void:
	var player = connected_players.get(multiplayer.get_remote_sender_id())
	if not player:
		return
	player.global_position = position
	player.rotation = rotation
	player.velocity = velocity

func send_player_transform(player: PlayerEntity) -> void:
	if not is_server and not is_client:
		return
	if is_server:
		for pid in multiplayer.get_peers():
			sync_transform.rpc_id(pid, player.global_position, player.rotation, player.velocity, player.combat_system.state)
	else:
		sync_transform.rpc(player.global_position, player.rotation, player.velocity, player.combat_system.state)

func stop() -> void:
	multiplayer.multiplayer_peer = null
	if peer:
		peer.close()
		peer = null
	is_server = false
	is_client = false
	connected_players.clear()
