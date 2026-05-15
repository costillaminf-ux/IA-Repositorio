class_name PartyManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")

class PartyMember:
	var peer_id: int
	var name: String
	var level: int = 1
	var class_name: String = "Adventurer"
	var health: float = 100.0
	var max_health: float = 100.0
	var mana: float = 50.0
	var max_mana: float = 50.0
	var position: Vector3 = Vector3.ZERO
	var is_leader: bool = false
	var is_online: bool = true

var party: Dictionary = {}
var party_id: String = ""
var is_in_party: bool = false

signal party_created(party_id: String, leader: int)
signal party_joined(party_id: String, member: int)
signal party_left(party_id: String, member: int)
signal party_disbanded(party_id: String)
signal member_updated(peer_id: int, data: Dictionary)
signal invite_received(from_peer: int, from_name: String)

func create_party() -> bool:
	if is_in_party:
		return false
	if not multiplayer.is_server():
		return false
	party_id = "party_%d" % Time.get_ticks_us()
	party.clear()
	var leader = PartyMember.new()
	leader.peer_id = multiplayer.get_unique_id()
	leader.name = _get_local_player_name()
	leader.is_leader = true
	party[leader.peer_id] = leader
	is_in_party = true
	party_created.emit(party_id, leader.peer_id)
	return true

func invite_player(target_name: String) -> void:
	if not is_in_party or not _is_leader():
		return
	var target_id = _find_player_id(target_name)
	if target_id < 0 or party.size() >= Globals.MAX_PLAYERS:
		return
	_send_invite.rpc_id(target_id, party_id, multiplayer.get_unique_id(), _get_local_player_name())

@rpc("any_peer", "reliable")
func _send_invite(invite_party_id: String, from_peer: int, from_name: String) -> void:
	invite_received.emit(from_peer, from_name)

func accept_invite(from_peer: int) -> void:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return
	_join_party.rpc_id(1, from_peer, multiplayer.get_unique_id(), _get_local_player_name())

@rpc("any_peer", "reliable")
func _join_party(from_peer: int, new_peer: int, new_name: String) -> void:
	if not multiplayer.is_server():
		return
	var pm = get_node("/root/PartyManager")
	if not pm or not pm.is_in_party:
		return
	var member = PartyMember.new()
	member.peer_id = new_peer
	member.name = new_name
	pm.party[new_peer] = member
	_party_update.rpc(pm._serialize_party())

func leave_party() -> void:
	if not is_in_party:
		return
	if multiplayer.is_server() and _is_leader():
		_disband_party()
		return
	_leave_party.rpc_id(1, multiplayer.get_unique_id())
	_on_leave_local()

func kick_member(peer_id: int) -> void:
	if not multiplayer.is_server() or not _is_leader():
		return
	_kick_member.rpc_id(peer_id)
	party.erase(peer_id)
	_party_update.rpc(_serialize_party())

@rpc("authority", "reliable")
func _kick_member() -> void:
	is_in_party = false
	party.clear()
	party_left.emit("", multiplayer.get_unique_id())

func _disband_party() -> void:
	_disband.rpc()
	_on_leave_local()

@rpc("authority", "reliable")
func _disband() -> void:
	is_in_party = false
	party.clear()
	party_disbanded.emit(party_id)

func _on_leave_local() -> void:
	is_in_party = false
	party.erase(multiplayer.get_unique_id())
	party_left.emit(party_id, multiplayer.get_unique_id())

@rpc("authority", "unreliable")
func _party_update(serialized: Dictionary) -> void:
	_deserialize_party(serialized)

func _serialize_party() -> Dictionary:
	var data = { party_id = party_id, members = {} }
	for pid in party:
		var m = party[pid]
		data.members[pid] = {
			name = m.name, level = m.level,
			health = m.health, max_health = m.max_health,
			mana = m.mana, max_mana = m.max_mana,
			is_leader = m.is_leader, is_online = m.is_online
		}
	return data

func _deserialize_party(data: Dictionary) -> void:
	party_id = data.get("party_id", "")
	party.clear()
	for pid_str in data.get("members", {}):
		var pid = int(pid_str)
		var md = data.members[pid_str]
		var m = PartyMember.new()
		m.peer_id = pid; m.name = md.name; m.level = md.level
		m.health = md.health; m.max_health = md.max_health
		m.mana = md.mana; m.max_mana = md.max_mana
		m.is_leader = md.is_leader; m.is_online = md.is_online
		party[pid] = m
	is_in_party = party.size() > 0

func update_member_stats(peer_id: int, health: float, max_hp: float, mana: float, max_mp: float, level: int) -> void:
	if not is_in_party or not party.has(peer_id):
		return
	if multiplayer.is_server():
		_set_member_stats.rpc(peer_id, health, max_hp, mana, max_mp, level)

@rpc("authority", "unreliable")
func _set_member_stats(peer_id: int, hp: float, max_hp: float, mp: float, max_mp: float, level: int) -> void:
	if party.has(peer_id):
		var m = party[peer_id]
		m.health = hp; m.max_health = max_hp; m.mana = mp; m.max_mana = max_mp; m.level = level
		member_updated.emit(peer_id, { health = hp, max_health = max_hp, mana = mp, max_mana = max_mp, level = level })

func share_exp(exp_amount: int) -> void:
	if not is_in_party or not multiplayer.is_server():
		return
	var shared = exp_amount / max(1, party.size())
	for pid in party:
		if pid != multiplayer.get_unique_id():
			_give_exp.rpc_id(pid, shared)

@rpc("authority", "reliable")
func _give_exp(amount: int) -> void:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if player and player.has_node("AttributeSystem"):
		player.get_node("AttributeSystem").add_experience(amount)

func get_members() -> Array:
	var list = []
	for pid in party:
		list.append(party[pid])
	return list

func get_member_count() -> int:
	return party.size()

func is_leader(peer_id: int) -> bool:
	var m = party.get(peer_id)
	return m.is_leader if m else false

func _is_leader() -> bool:
	return is_leader(multiplayer.get_unique_id())

func _get_local_player_name() -> String:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	return player.player_name if player else "Player"

func _find_player_id(name: String) -> int:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return -1
	for pid in mm.connected_players:
		var p = mm.connected_players.get(pid)
		if p and p.player_name.to_lower() == name.to_lower():
			return pid
	return -1

func _get_next_leader() -> int:
	for pid in party:
		if pid != multiplayer.get_unique_id():
			return pid
	return -1
