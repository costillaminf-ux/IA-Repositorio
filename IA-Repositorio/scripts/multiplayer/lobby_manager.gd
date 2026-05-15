class_name LobbyManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")

@export var max_players: int = Globals.MAX_PLAYERS
@export var server_name: String = "Aetherbound Server"
@export var password_protected: bool = false
@export var server_password: String = ""
@export var game_version: String = "0.1.0"

var lobby_state: String = "idle"  # idle, hosting, searching, joining, joined
var discovered_servers: Array = []
var current_server: Dictionary = {}
var player_list: Dictionary = {}  # peer_id -> player_info
var local_player_info: Dictionary = {}

signal lobby_created(server_name: String, port: int)
signal server_discovered(server_info: Dictionary)
signal server_lost(server_id: String)
signal player_joined(peer_id: int, player_info: Dictionary)
signal player_left(peer_id: int)
signal lobby_joined(server_info: Dictionary)
signal lobby_left()
signal connection_failed(reason: String)

func _ready() -> void:
	var multiplayer_mgr = get_node("/root/MultiplayerManager")
	if multiplayer_mgr:
		multiplayer_mgr.player_connected.connect(_on_player_connected)
		multiplayer_mgr.player_disconnected.connect(_on_player_disconnected)

func create_lobby(port: int = 34567, max_p: int = max_players, name: String = server_name, password: String = "") -> bool:
	var multiplayer_mgr = get_node("/root/MultiplayerManager")
	if not multiplayer_mgr:
		return false
	
	if password != "":
		password_protected = true
		server_password = password
	
	var result = multiplayer_mgr.start_server(port, max_p)
	if result:
		lobby_state = "hosting"
		current_server = {
			name = name,
			port = port,
			max_players = max_p,
			current_players = 1,
			password = password_protected,
			version = game_version,
			host = Network.get_unique_id()
		}
		player_list[1] = local_player_info
		lobby_created.emit(name, port)
		return true
	
	push_warning("Failed to create lobby")
	return false

func join_lobby(ip: String, port: int = 34567, password: String = "") -> bool:
	var multiplayer_mgr = get_node("/root/MultiplayerManager")
	if not multiplayer_mgr:
		return false
	
	if password_protected and password != server_password:
		connection_failed.emit("Incorrect password")
		return false
	
	multiplayer_mgr.connect_to_server(ip, port)
	lobby_state = "joining"
	return true

func leave_lobby() -> void:
	var multiplayer_mgr = get_node("/root/MultiplayerManager")
	if multiplayer_mgr:
		multiplayer_mgr.stop()
	
	lobby_state = "idle"
	player_list.clear()
	lobby_left.emit()

func refresh_servers() -> void:
	discovered_servers.clear()
	
	# LAN discovery
	var udp = PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	udp.set_dest_address("255.255.255.255", 34568)
	udp.put_var({ type = "discovery_request", version = game_version })
	
	# Wait for responses
	await get_tree().create_timer(2.0).timeout
	
	while udp.get_available_packet_count() > 0:
		var data = udp.get_var()
		if data.type == "discovery_response" and data.version == game_version:
			if not _is_server_already_discovered(data):
				discovered_servers.append(data)
				server_discovered.emit(data)
	
	udp.close()

func _is_server_already_discovered(server_info: Dictionary) -> bool:
	for s in discovered_servers:
		if s.ip == server_info.ip and s.port == server_info.port:
			return true
	return false

func advertise_server() -> void:
	if lobby_state != "hosting":
		return
	
	var udp = PacketPeerUDP.new()
	udp.set_broadcast_enabled(true)
	
	var advertise_timer = Timer.new()
	advertise_timer.wait_time = 5.0
	advertise_timer.timeout.connect(_advertise_tick.bind(udp))
	add_child(advertise_timer)
	advertise_timer.start()

func _advertise_tick(udp: PacketPeerUDP) -> void:
	if lobby_state != "hosting":
		udp.close()
		return
	
	var info = {
		type = "discovery_response",
		name = server_name,
		ip = IP.get_local_addresses()[0],
		port = current_server.port,
		current_players = player_list.size(),
		max_players = max_players,
		password = password_protected,
		version = game_version
	}
	udp.put_var(info)

func set_player_info(info: Dictionary) -> void:
	local_player_info = info
	if lobby_state == "hosting":
		player_list[multiplayer.get_unique_id()] = info

func get_player_list() -> Array:
	var list = []
	for peer_id in player_list:
		var info = player_list[peer_id].duplicate()
		info.peer_id = peer_id
		list.append(info)
	return list

func get_player_count() -> int:
	return player_list.size()

func kick_player(peer_id: int) -> void:
	if multiplayer.is_server() and peer_id != 1:
		multiplayer.disconnect_peer(peer_id)
		player_left.emit(peer_id)

@rpc("any_peer", "reliable")
func send_message(message: String, message_type: String = "chat") -> void:
	if not multiplayer.is_server():
		return
	
	var sender_id = multiplayer.get_remote_sender_id()
	var sender_info = player_list.get(sender_id, { name = "Unknown" })
	
	var chat = get_node_or_null("/root/ChatSystem")
	if chat:
		chat.receive_message(sender_id, sender_info.get("name", "Unknown"), message, message_type)

func _on_player_connected(peer_id: int, player_name: String) -> void:
	if not player_list.has(peer_id):
		player_list[peer_id] = { name = player_name }
	player_joined.emit(peer_id, player_list[peer_id])

func _on_player_disconnected(peer_id: int) -> void:
	player_list.erase(peer_id)
	player_left.emit(peer_id)

func send_invite(peer_id: int) -> void:
	if not multiplayer.is_server():
		return
	_send_invite.rpc_id(peer_id, current_server)

@rpc("authority", "reliable")
func _send_invite(server_info: Dictionary) -> void:
	# Client receives invite
	pass
