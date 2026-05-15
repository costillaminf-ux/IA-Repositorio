class_name ChatSystem
extends Node

@export var max_messages: int = 100
@export var chat_history: Array = []
@export var chat_ui: Node

var local_player_name: String = "Player"
var channels: Dictionary = {
	general = { color = Color.WHITE, icon = "" },
	party = { color = Color(0.3, 0.8, 0.3), icon = "[P]" },
	whisper = { color = Color(0.8, 0.3, 0.8), icon = "[W]" },
	global = { color = Color(1.0, 0.8, 0.2), icon = "[G]" },
	system = { color = Color(0.5, 0.8, 1.0), icon = "[S]" },
	combat = { color = Color(1.0, 0.4, 0.2), icon = "[C]" },
	trade = { color = Color(0.2, 0.6, 0.2), icon = "[T]" }
}

signal message_received(sender: String, text: String, channel: String)
signal chat_opened()
signal chat_closed()

func _ready() -> void:
	var mm = get_node("/root/MultiplayerManager")
	if mm:
		mm.player_connected.connect(_on_player_connected)

func send_message(text: String, channel: String = "general", target: String = "") -> void:
	if text.is_empty():
		return
	
	if text.begins_with("/"):
		_handle_command(text)
		return
	
	var sender_id = multiplayer.get_unique_id()
	
	if channel == "party":
		var party = get_node_or_null("/root/PartyManager")
		if party:
			party.send_party_chat.rpc(sender_id, local_player_name, text)
		return
	elif channel == "whisper" and not target.is_empty():
		_send_whisper(text, target)
		return
	
	if multiplayer.is_server():
		_broadcast_message.rpc(sender_id, local_player_name, text, channel)
	else:
		_send_to_server.rpc_id(1, text, channel)

@rpc("any_peer", "reliable")
func _send_to_server(message: String, channel: String) -> void:
	if not multiplayer.is_server():
		return
	
	var sender_id = multiplayer.get_remote_sender_id()
	var sender_name = _get_player_name(sender_id)
	_broadcast_message.rpc(sender_id, sender_name, message, channel)

@rpc("authority", "reliable")
func _broadcast_message(sender_id: int, sender_name: String, message: String, channel: String) -> void:
	var entry = {
		sender_id = sender_id,
		sender = sender_name,
		text = message,
		channel = channel,
		timestamp = Time.get_ticks_msec() / 1000.0
	}
	
	chat_history.append(entry)
	if chat_history.size() > max_messages:
		chat_history.pop_front()
	
	message_received.emit(sender_name, message, channel)
	
	# Update UI
	if chat_ui and chat_ui.has_method("add_message"):
		chat_ui.add_message(entry)

func receive_message(sender_id: int, sender_name: String, message: String, channel: String) -> void:
	_broadcast_message(sender_id, sender_name, message, channel)

func _send_whisper(text: String, target: String) -> void:
	var target_id = _find_player_by_name(target)
	if target_id < 0:
		_system_message("Player '%s' not found." % target)
		return
	
	_send_whisper_rpc.rpc_id(target_id, local_player_name, text)
	_system_message("[Whisper -> %s] %s" % [target, text])

@rpc("any_peer", "reliable")
func _send_whisper_rpc(sender_name: String, message: String) -> void {
	_system_message("[Whisper <- %s] %s" % [sender_name, message])
}

func _system_message(text: String) -> void:
	var entry = {
		sender_id = 0,
		sender = "",
		text = text,
		channel = "system",
		timestamp = Time.get_ticks_msec() / 1000.0
	}
	chat_history.append(entry)
	message_received.emit("System", text, "system")

func _handle_command(command: String) -> void:
	var parts = command.split(" ")
	var cmd = parts[0].to_lower()
	var args = parts.slice(1)
	
	match cmd:
		"/w", "/whisper":
			if args.size() >= 2:
				send_message(args.slice(1).join(" "), "whisper", args[0])
			else:
				_system_message("Usage: /w <player> <message>")
		"/p", "/party":
			send_message(args.join(" "), "party")
		"/g", "/global":
			send_message(args.join(" "), "global")
		"/t", "/trade":
			send_message(args.join(" "), "trade")
		"/invite":
			if args.size() >= 1:
				var party = get_node_or_null("/root/PartyManager")
				if party:
					party.invite_player(args[0])
		"/leave":
			var party = get_node_or_null("/root/PartyManager")
			if party:
				party.leave_party()
		"/duel":
			if args.size() >= 1:
				var pvp = get_node_or_null("/root/PvPManager")
				if pvp:
					pvp.duel_request(args[0])
		"/help":
			_system_message("Commands: /w <player> <msg>, /p <msg>, /g <msg>, /invite <player>, /leave, /duel <player>")
		_:
			_system_message("Unknown command: %s" % cmd)

func _get_player_name(peer_id: int) -> String:
	var mm = get_node("/root/MultiplayerManager")
	if mm and mm.connected_players.has(peer_id):
		var player = mm.connected_players[peer_id]
		if player and player.has_method("get_name"):
			return player.player_name
	return "Player %d" % peer_id

func _find_player_by_name(name: String) -> int:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return -1
	for pid in mm.connected_players:
		var player = mm.connected_players[pid]
		if player and player.player_name.to_lower() == name.to_lower():
			return pid
	return -1

func _on_player_connected(peer_id: int, player_name: String) -> void:
	_system_message("%s has joined the game." % player_name)

func open_chat() -> void:
	chat_opened.emit()

func close_chat() -> void:
	chat_closed.emit()

func get_chat_history(channel: String = "") -> Array:
	if channel == "":
		return chat_history.duplicate()
	
	var filtered = []
	for entry in chat_history:
		if entry.channel == channel:
			filtered.append(entry)
	return filtered

func clear_history() -> void:
	chat_history.clear()
