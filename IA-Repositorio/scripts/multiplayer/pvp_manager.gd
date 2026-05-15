class_name PvPManager
extends Node

enum PvPState { PEACE, DUELING, FACTION_WAR, OPEN_PVP }

var pvp_state: PvPState = PvPState.PEACE
var active_duels: Dictionary = {}  # duel_id -> Duel
var duel_counter: int = 0
var zones_data: Dictionary = {}

signal duel_requested(challenger: int, challenger_name: String)
signal duel_accepted(duel_id: int, player1: int, player2: int)
signal duel_declined(duel_id: int, player: int)
signal duel_started(duel_id: int)
signal duel_ended(duel_id: int, winner: int, loser: int)
signal duel_draw(duel_id: int)
signal pvp_state_changed(player_id: int, old_state: PvPState, new_state: PvPState)
signal faction_war_declared(faction1: String, faction2: String)

class Duel:
	var id: int
	var challenger: int
	var opponent: int
	var challenger_name: String
	var opponent_name: String
	var state: String = "requested"  # requested, accepted, starting, active, ended
	var start_time: float = 0.0
	var duration: float = 300.0
	var challenger_hp: float = 1.0
	var opponent_hp: float = 1.0
	var ready_count: int = 0

func _ready() -> void:
	_register_pvp_zones()

func _register_pvp_zones() -> void:
	zones_data = {
		arena = { type = "open", requires_consent = false },
		faction_territory = { type = "faction", requires_consent = false },
		wilderness = { type = "open", requires_consent = true },
		safe_zone = { type = "peace", requires_consent = false }
	}

func duel_request(target_name: String) -> void:
	var target_id = _find_player_id(target_name)
	if target_id < 0 or target_id == multiplayer.get_unique_id():
		return
	
	_send_duel_request.rpc_id(target_id, multiplayer.get_unique_id(), _get_local_player_name())

@rpc("any_peer", "reliable")
func _send_duel_request(challenger: int, challenger_name: String) -> void:
	duel_requested.emit(challenger, challenger_name)

func accept_duel(challenger: int) -> void:
	if multiplayer.is_server():
		_create_duel(challenger, multiplayer.get_unique_id())
	else:
		_accept_duel_server.rpc_id(1, challenger)

@rpc("any_peer", "reliable")
func _accept_duel_server(challenger: int) -> void:
	if not multiplayer.is_server():
		return
	var opponent = multiplayer.get_remote_sender_id()
	_create_duel(challenger, opponent)

func decline_duel(challenger: int) -> void:
	_decline_duel.rpc_id(challenger, multiplayer.get_unique_id())

@rpc("any_peer", "reliable")
func _decline_duel(decliner: int) -> void:
	duel_declined.emit(0, decliner)

func _create_duel(player1: int, player2: int) -> void:
	duel_counter += 1
	var duel = Duel.new()
	duel.id = duel_counter
	duel.challenger = player1
	duel.opponent = player2
	duel.challenger_name = _get_player_name(player1)
	duel.opponent_name = _get_player_name(player2)
	duel.state = "accepted"
	active_duels[duel_counter] = duel
	
	duel_accepted.emit(duel_counter, player1, player2)
	
	# Start duel after short countdown
	_duel_countdown.rpc(duel_counter)

@rpc("authority", "reliable")
func _duel_countdown(duel_id: int) -> void:
	var duel = active_duels.get(duel_id)
	if not duel:
		return
	duel.state = "starting"
	duel.start_time = Time.get_ticks_msec() / 1000.0 + 3.0
	duel_started.emit(duel_id)

func on_player_damage(attacker: Node, target: Node, damage: float) -> bool:
	if not attacker or not target:
		return false
	
	var attacker_id = _get_entity_peer_id(attacker)
	var target_id = _get_entity_peer_id(target)
	
	if attacker_id == target_id:
		return true  # Can damage self
	
	if pvp_state == PvPState.PEACE:
		# Check if in duel
		var duel_id = _find_duel(attacker_id, target_id)
		if duel_id >= 0:
			return true
		return false
	
	if pvp_state == PvPState.OPEN_PVP:
		return true
	
	return false

func _find_duel(player1: int, player2: int) -> int:
	for did in active_duels:
		var duel = active_duels[did]
		if duel.state != "active":
			continue
		if (duel.challenger == player1 and duel.opponent == player2) or \
		   (duel.challenger == player2 and duel.opponent == player1):
			return did
	return -1

func end_duel(duel_id: int, winner: int) -> void:
	var duel = active_duels.get(duel_id)
	if not duel:
		return
	duel.state = "ended"
	var loser = duel.challenger if duel.opponent == winner else duel.opponent
	duel_ended.emit(duel_id, winner, loser)
	active_duels.erase(duel_id)
	
	_duel_ended_notify.rpc(duel_id, winner, loser)

@rpc("authority", "reliable")
func _duel_ended_notify(duel_id: int, winner: int, loser: int) -> void:
	duel_ended.emit(duel_id, winner, loser)

func set_pvp_state(new_state: PvPState, player_id: int = -1) -> void:
	if player_id < 0:
		player_id = multiplayer.get_unique_id()
	
	if not multiplayer.is_server():
		return
	
	var old = pvp_state
	pvp_state = new_state
	pvp_state_changed.emit(player_id, old, new_state)

func is_in_duel(player_id: int) -> bool:
	for did in active_duels:
		var duel = active_duels[did]
		if duel.state == "active" and (duel.challenger == player_id or duel.opponent == player_id):
			return true
	return false

func get_active_duel(player_id: int) -> Duel:
	for did in active_duels:
		var duel = active_duels[did]
		if duel.state == "active" and (duel.challenger == player_id or duel.opponent == player_id):
			return duel
	return null

func _find_player_id(name: String) -> int:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return -1
	for pid in mm.connected_players:
		var p = mm.connected_players.get(pid)
		if p and p.player_name.to_lower() == name.to_lower():
			return pid
	return -1

func _get_player_name(peer_id: int) -> String:
	var mm = get_node("/root/MultiplayerManager")
	if mm and mm.connected_players.has(peer_id):
		var p = mm.connected_players[peer_id]
		if p: return p.player_name
	return "Player %d" % peer_id

func _get_local_player_name() -> String:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	return player.player_name if player else "Player"

func _get_entity_peer_id(entity: Node) -> int:
	if entity.has_method("get_player_id"):
		return entity.player_id
	if entity.has_meta("peer_id"):
		return entity.get_meta("peer_id")
	return -1

func get_pvp_state() -> PvPState:
	return pvp_state

func get_zone_pvp_type(zone_name: String) -> String:
	return zones_data.get(zone_name, {}).get("type", "peace")
