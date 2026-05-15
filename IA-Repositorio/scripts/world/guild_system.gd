class_name GuildSystem
extends Node

class GuildMember:
	var player_id: int
	var name: String
	var rank: String = "Member"  # Leader, Officer, Veteran, Member, Initiate
	var join_date: float = 0.0
	var contribution: int = 0
	var last_online: float = 0.0
	var permissions: Array = []  # invite, kick, promote, bank, war_declare, settings

class Guild:
	var name: String
	var tag: String
	var description: String = ""
	var level: int = 1
	var experience: int = 0
	var members: Dictionary = {}  # player_id -> GuildMember
	var leader_id: int = -1
	var officers: Array = []
	var bank_gold: int = 0
	var bank_items: Dictionary = {}
	var hall_level: int = 1
	var perks: Array = []
	var buffs_active: Array = []
	var allies: Array = []  # guild_names
	var enemies: Array = []
	var created_date: float = 0.0
	var member_limit: int = 10
	var motd: String = ""
	var is_recruiting: bool = true
	var reputation: int = 0

var guilds: Dictionary = {}  # guild_name -> Guild
var player_guilds: Dictionary = {}  # player_id -> guild_name
var guild_invites: Dictionary = {}  # player_id -> { guild_name, from_peer }

signal guild_created(guild_name: String, leader_id: int)
signal guild_disbanded(guild_name: String)
signal guild_joined(player_id: int, guild_name: String)
signal guild_left(player_id: int, guild_name: String)
signal guild_kicked(player_id: int, guild_name: String, kicked_by: int)
signal guild_level_up(guild_name: String, new_level: int)
signal member_rank_changed(player_id: int, guild_name: String, old_rank: String, new_rank: String)
signal guild_bank_updated(guild_name: String, gold: int)
signal guild_perk_unlocked(guild_name: String, perk: String)
signal guild_hall_upgraded(guild_name: String, new_level: int)

func create_guild(name: String, tag: String, leader_id: int, leader_name: String) -> bool:
	if guilds.has(name) or name.is_empty() or tag.is_empty():
		return false
	if player_guilds.has(leader_id):
		return false
	
	var guild = Guild.new()
	guild.name = name
	guild.tag = tag
	guild.leader_id = leader_id
	guild.created_date = Time.get_ticks_msec() / 1000.0
	guild.member_limit = 10 + guild.level * 5
	
	var leader = GuildMember.new()
	leader.player_id = leader_id
	leader.name = leader_name
	leader.rank = "Leader"
	leader.join_date = guild.created_date
	leader.permissions = ["invite", "kick", "promote", "bank", "war_declare", "settings"]
	guild.members[leader_id] = leader
	
	guilds[name] = guild
	player_guilds[leader_id] = name
	
	guild_created.emit(name, leader_id)
	return true

func invite_player(guild_name: String, player_name: String, from_peer: int) -> bool:
	var guild = guilds.get(guild_name)
	if not guild:
		return false
	
	var target_id = _find_player_id(player_name)
	if target_id < 0:
		return false
	
	if guild.members.size() >= guild.member_limit:
		return false
	
	guild_invites[target_id] = { guild_name = guild_name, from_peer = from_peer }
	
	_send_guild_invite.rpc_id(target_id, guild_name, from_peer, guild.tag)
	return true

@rpc("any_peer", "reliable")
func _send_guild_invite(guild_name: String, from_peer: int, tag: String) -> void:
	# Show invite UI
	pass

func accept_invite(guild_name: String) -> bool:
	var invite = guild_invites.get(multiplayer.get_unique_id())
	if not invite or invite.guild_name != guild_name:
		return false
	
	_join_guild.rpc_id(1, guild_name, multiplayer.get_unique_id(), _get_local_player_name())

func reject_invite(guild_name: String) -> void:
	guild_invites.erase(multiplayer.get_unique_id())

@rpc("any_peer", "reliable")
func _join_guild(guild_name: String, player_id: int, player_name: String) -> void:
	if not multiplayer.is_server():
		return
	
	var guild = guilds.get(guild_name)
	if not guild:
		return
	
	var member = GuildMember.new()
	member.player_id = player_id
	member.name = player_name
	member.rank = "Member"
	member.join_date = Time.get_ticks_msec() / 1000.0
	guild.members[player_id] = member
	player_guilds[player_id] = guild_name
	guild_invites.erase(player_id)
	
	_sync_guild.rpc(guild_name, _serialize_guild(guild))
	guild_joined.emit(player_id, guild_name)

func leave_guild(player_id: int) -> void:
	var guild_name = player_guilds.get(player_id)
	if not guild_name:
		return
	
	if not multiplayer.is_server():
		_leave_guild.rpc_id(1, player_id, true)
		return
	
	var guild = guilds.get(guild_name)
	if not guild:
		return
	
	guild.members.erase(player_id)
	player_guilds.erase(player_id)
	
	if guild.members.is_empty():
		_disband_guild(guild_name)
	else:
		_sync_guild.rpc(guild_name, _serialize_guild(guild))
	
	guild_left.emit(player_id, guild_name)

@rpc("any_peer", "reliable")
func _leave_guild(player_id: int, send_left: bool) -> void:
	if not multiplayer.is_server():
		return
	leave_guild(player_id)

func kick_member(guild_name: String, player_id: int, kicked_by: int) -> void:
	if not multiplayer.is_server():
		return
	
	var guild = guilds.get(guild_name)
	if not guild or guild.leader_id == player_id:
		return
	
	guild.members.erase(player_id)
	player_guilds.erase(player_id)
	
	_kick_notify.rpc_id(player_id, guild_name)
	_sync_guild.rpc(guild_name, _serialize_guild(guild))
	guild_kicked.emit(player_id, guild_name, kicked_by)

@rpc("authority", "reliable")
func _kick_notify(guild_name: String) -> void:
	guild_left.emit(multiplayer.get_unique_id(), guild_name)

func promote_member(guild_name: String, player_id: int) -> void:
	var guild = guilds.get(guild_name)
	if not guild or guild.leader_id != multiplayer.get_unique_id():
		return
	
	var member = guild.members.get(player_id)
	if not member:
		return
	
	var old_rank = member.rank
	member.rank = _next_rank(member.rank)
	_sync_guild.rpc(guild_name, _serialize_guild(guild))
	member_rank_changed.emit(player_id, guild_name, old_rank, member.rank)

func _next_rank(current: String) -> String:
	match current:
		"Initiate": return "Member"
		"Member": return "Veteran"
		"Veteran": return "Officer"
		"Officer": return "Leader"
	return "Member"

func demote_member(guild_name: String, player_id: int) -> void:
	var guild = guilds.get(guild_name)
	if not guild or guild.leader_id != multiplayer.get_unique_id():
		return
	
	var member = guild.members.get(player_id)
	if not member:
		return
	
	var old_rank = member.rank
	member.rank = _prev_rank(member.rank)
	_sync_guild.rpc(guild_name, _serialize_guild(guild))
	member_rank_changed.emit(player_id, guild_name, old_rank, member.rank)

func _prev_rank(current: String) -> String:
	match current:
		"Member": return "Initiate"
		"Veteran": return "Member"
		"Officer": return "Veteran"
	return current

func add_guild_exp(guild_name: String, amount: int) -> void:
	if not multiplayer.is_server():
		return
	
	var guild = guilds.get(guild_name)
	if not guild:
		return
	
	guild.experience += amount
	var exp_needed = guild.level * 1000
	if guild.experience >= exp_needed:
		guild.level += 1
		guild.experience -= exp_needed
		guild.member_limit = 10 + guild.level * 5
		guild_level_up.emit(guild_name, guild.level)
		_sync_guild.rpc(guild_name, _serialize_guild(guild))

func deposit_gold(guild_name: String, amount: int, player_id: int) -> bool:
	var guild = guilds.get(guild_name)
	if not guild:
		return false
	
	var player = _get_player_by_id(player_id)
	if not player:
		return false
	
	var inv = player.get_node_or_null("InventorySystem")
	if not inv or not inv.remove_gold(amount):
		return false
	
	guild.bank_gold += amount
	guild_bank_updated.emit(guild_name, guild.bank_gold)
	return true

func withdraw_gold(guild_name: String, amount: int, player_id: int) -> bool:
	var guild = guilds.get(guild_name)
	if not guild or guild.bank_gold < amount:
		return false
	
	var member = guild.members.get(player_id)
	if not member or not member.permissions.has("bank"):
		return false
	
	var player = _get_player_by_id(player_id)
	if not player:
		return false
	
	var inv = player.get_node_or_null("InventorySystem")
	if not inv:
		return false
	
	guild.bank_gold -= amount
	inv.add_gold(amount)
	guild_bank_updated.emit(guild_name, guild.bank_gold)
	return true

func get_guild(guild_name: String) -> Guild:
	return guilds.get(guild_name)

func get_player_guild(player_id: int) -> String:
	return player_guilds.get(player_id, "")

func get_guild_members(guild_name: String) -> Array:
	var guild = guilds.get(guild_name)
	return guild.members.values() if guild else []

func get_guild_member_count(guild_name: String) -> int:
	var guild = guilds.get(guild_name)
	return guild.members.size() if guild else 0

func is_in_guild(player_id: int) -> bool:
	return player_guilds.has(player_id)

func is_guild_leader(guild_name: String, player_id: int) -> bool:
	var guild = guilds.get(guild_name)
	return guild.leader_id == player_id if guild else false

func get_guild_rank(guild_name: String, player_id: int) -> String:
	var guild = guilds.get(guild_name)
	if not guild:
		return ""
	var member = guild.members.get(player_id)
	return member.rank if member else ""

func has_permission(guild_name: String, player_id: int, permission: String) -> bool:
	var guild = guilds.get(guild_name)
	if not guild:
		return false
	var member = guild.members.get(player_id)
	return permission in member.permissions if member else false

func _serialize_guild(guild: Guild) -> Dictionary:
	var data = {
		name = guild.name, tag = guild.tag, description = guild.description,
		level = guild.level, experience = guild.experience,
		bank_gold = guild.bank_gold, hall_level = guild.hall_level,
		member_limit = guild.member_limit, motd = guild.motd,
		is_recruiting = guild.is_recruiting, reputation = guild.reputation,
		perks = guild.perks.duplicate(),
		members = {}
	}
	for pid in guild.members:
		var m = guild.members[pid]
		data.members[pid] = {
			name = m.name, rank = m.rank, join_date = m.join_date,
			contribution = m.contribution, permissions = m.permissions.duplicate()
		}
	return data

@rpc("authority", "reliable")
func _sync_guild(guild_name: String, data: Dictionary) -> void:
	if not guilds.has(guild_name):
		guilds[guild_name] = Guild.new()
	
	var guild = guilds[guild_name]
	guild.name = data.name
	guild.tag = data.tag
	guild.level = data.level
	guild.experience = data.experience
	guild.bank_gold = data.bank_gold
	guild.hall_level = data.hall_level
	guild.member_limit = data.member_limit
	guild.motd = data.motd
	guild.is_recruiting = data.is_recruiting
	guild.reputation = data.reputation
	guild.perks = data.perks.duplicate()
	guild.members.clear()
	
	for pid_str in data.members:
		var pid = int(pid_str)
		var md = data.members[pid_str]
		var m = GuildMember.new()
		m.player_id = pid
		m.name = md.name
		m.rank = md.rank
		m.join_date = md.join_date
		m.contribution = md.contribution
		m.permissions = md.permissions.duplicate()
		guild.members[pid] = m
		player_guilds[pid] = guild_name

func _disband_guild(guild_name: String) -> void:
	guilds.erase(guild_name)
	guild_disbanded.emit(guild_name)

func _find_player_id(name: String) -> int:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return -1
	for pid in mm.connected_players:
		var p = mm.connected_players.get(pid)
		if p and p.player_name.to_lower() == name.to_lower():
			return pid
	return -1

func _get_local_player_name() -> String:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	return player.player_name if player else "Player"

func _get_player_by_id(pid: int) -> Node:
	return get_tree().root.find_child(str(pid), true, false)

func save() -> Dictionary:
	var data = { guilds = {}, player_guilds = {} }
	for gname in guilds:
		data.guilds[gname] = _serialize_guild(guilds[gname])
	for pid in player_guilds:
		data.player_guilds[pid] = player_guilds[pid]
	return data

func load_data(data: Dictionary) -> void:
	guilds.clear()
	player_guilds.clear()
	for gname in data.get("guilds", {}):
		guilds[gname] = Guild.new()
		_sync_guild(gname, data.guilds[gname])
	for pid_str in data.get("player_guilds", {}):
		player_guilds[int(pid_str)] = data.player_guilds[pid_str]
