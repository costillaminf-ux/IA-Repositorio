class_name AntiCheat
extends Node
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

@export var max_speed: float = 20.0
@export var max_acceleration: float = 50.0
@export var max_jumps_per_second: int = 3
@export var max_attacks_per_second: float = 10.0
@export var max_heal_per_second: float = 500.0
@export var max_damage_per_hit: float = 10000.0
@export var enable_logging: bool = false
@export var auto_ban: bool = false
@export var ban_threshold: int = 5

var violations: Dictionary = {}  # peer_id -> [violations]
var player_positions: Dictionary = {}  # peer_id -> { pos, timestamp }
var player_actions: Dictionary = {}  # peer_id -> { last_attack, last_jump, actions_this_second }

signal violation_detected(peer_id: int, violation_type: String, details: Dictionary)
signal player_banned(peer_id: int, reason: String)

func _ready() -> void:
	if not multiplayer.is_server():
		set_process(false)

func _process(delta: float) -> void:
	if not multiplayer.is_server():
		return
	
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Clean up old positions
	var to_remove = []
	for pid in player_positions:
		if current_time - player_positions[pid].timestamp > 5.0:
			to_remove.append(pid)
	for pid in to_remove:
		player_positions.erase(pid)
	
	# Clean up old action tracking
	for pid in player_actions:
		var actions = player_actions[pid]
		if current_time - actions.get("second_start", 0) > 1.0:
			actions.actions_this_second = 0
			actions.second_start = current_time

func validate_input(player: PlayerEntity, input_data: Dictionary) -> bool:
	var peer_id = player.player_id
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Speed validation
	if input_data.has("move"):
		var dir = input_data.move
		var speed = Vector2(dir[0], dir[1]).length()
		if speed > max_speed:
			_report_violation(peer_id, "speed_hack", { speed = speed, max = max_speed })
			return false
	
	# Position validation
	var pos = player.global_position
	if player_positions.has(peer_id):
		var last = player_positions[peer_id]
		var dt = current_time - last.timestamp
		if dt > 0.0:
			var distance = pos.distance_to(last.pos)
			var calculated_speed = distance / dt
			if calculated_speed > max_speed * 1.5:
				_report_violation(peer_id, "teleport_hack", { speed = calculated_speed, distance = distance, dt = dt })
				return false
	
	player_positions[peer_id] = { pos = pos, timestamp = current_time }
	
	# Attack rate validation
	if input_data.has("attack") and input_data.attack:
		var actions = _get_actions(peer_id, current_time)
		if current_time - actions.last_attack < (1.0 / max_attacks_per_second):
			_report_violation(peer_id, "attack_speed_hack", {})
			return false
		actions.last_attack = current_time
		actions.actions_this_second += 1
	
	# Dodge validation (not too frequent)
	if input_data.has("dodge") and input_data.dodge:
		var actions = _get_actions(peer_id, current_time)
		if current_time - actions.last_dodge < 0.5:
			_report_violation(peer_id, "dodge_spam", {})
			return false
		actions.last_dodge = current_time
	
	return true

func validate_damage(attacker_id: int, target_id: int, damage: float, attacker_level: int, target_level: int) -> bool:
	if damage > max_damage_per_hit:
		_report_violation(attacker_id, "damage_hack", { damage = damage, max = max_damage_per_hit })
		return false
	
	# Check level-based damage cap
	var level_diff = max(1, attacker_level - target_level)
	var expected_max = 100.0 + level_diff * 50.0
	if damage > expected_max * 3:
		_report_violation(attacker_id, "damage_anomaly", { damage = damage, expected_max = expected_max })
		return false
	
	return true

func validate_health_change(peer_id: int, old_hp: float, new_hp: float) -> bool:
	var diff = new_hp - old_hp
	if diff > max_heal_per_second:
		_report_violation(peer_id, "heal_hack", { heal = diff, max = max_heal_per_second })
		return false
	return true

func validate_stat_change(peer_id: int, stat_name: String, old_val: int, new_val: int, level: int) -> bool {
	# Stat points validation
	var expected_max = 10 + level * 5 + 10
	if new_val > expected_max + 50:
		_report_violation(peer_id, "stat_hack", { stat = stat_name, value = new_val, expected_max = expected_max })
		return false
	return true
}

func validate_level_up(peer_id: int, old_level: int, new_level: int, time_played: float) -> bool {
	# Check if level up is impossibly fast
	var level_diff = new_level - old_level
	if level_diff > 0:
		var expected_time = pow(new_level, 1.5) * 60  # seconds
		if time_played < expected_time * 0.1:
			_report_violation(peer_id, "level_hack", { old_level = old_level, new_level = new_level, time_played = time_played })
			return false
	return true
}

func _report_violation(peer_id: int, violation_type: String, details: Dictionary) -> void:
	if not violations.has(peer_id):
		violations[peer_id] = []
	violations[peer_id].append({ type = violation_type, time = Time.get_ticks_msec() / 1000.0, details = details })
	
	if enable_logging:
		print("AntiCheat: Player %d violated %s: %s" % [peer_id, violation_type, str(details)])
	
	violation_detected.emit(peer_id, violation_type, details)
	
	if auto_ban and violations[peer_id].size() >= ban_threshold:
		_ban_player(peer_id, "Auto-ban: %d violations" % violations[peer_id].size())

func _ban_player(peer_id: int, reason: String) -> void:
	if not multiplayer.is_server():
		return
	
	player_banned.emit(peer_id, reason)
	multiplayer.disconnect_peer(peer_id)
	
	var ban_list = _load_ban_list()
	ban_list[peer_id] = { reason = reason, time = Time.get_ticks_msec() / 1000.0 }
	_save_ban_list(ban_list)

func _load_ban_list() -> Dictionary:
	var file = FileAccess.open("user://bans.dat", FileAccess.READ)
	if file:
		var data = file.get_var()
		file.close()
		return data if data else {}
	return {}

func _save_ban_list(bans: Dictionary) -> void:
	var file = FileAccess.open("user://bans.dat", FileAccess.WRITE)
	if file:
		file.store_var(bans)
		file.close()

func is_banned(peer_id: int) -> bool:
	var bans = _load_ban_list()
	if bans.has(peer_id):
		var ban = bans[peer_id]
		var ban_time = ban.get("time", 0)
		var current_time = Time.get_ticks_msec() / 1000.0
		if current_time - ban_time < 86400:  # 24 hour ban
			return true
		else:
			bans.erase(peer_id)
			_save_ban_list(bans)
	return false

func _get_actions(peer_id: int, current_time: float) -> Dictionary:
	if not player_actions.has(peer_id):
		player_actions[peer_id] = { last_attack = 0, last_dodge = 0, last_jump = 0, actions_this_second = 0, second_start = current_time }
	return player_actions[peer_id]

func get_violation_count(peer_id: int) -> int:
	return violations.get(peer_id, []).size()

func clear_violations(peer_id: int) -> void:
	violations.erase(peer_id)
