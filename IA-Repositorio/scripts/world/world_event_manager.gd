class_name WorldEventManager
extends Node

class WorldEvent:
	var id: String
	var name: String
	var description: String
	var event_type: String  # invasion, festival, world_boss, seasonal, dynamic
	var state: String = "scheduled"  # scheduled, active, completed, expired
	var duration: float = 3600.0
	var time_remaining: float = 0.0
	var start_time: float = 0.0
	var end_time: float = 0.0
	var interval: float = 86400.0  # Repeat every 24h
	var region: String = ""
	var spawn_positions: Array = []
	var rewards: Dictionary = {}
	var phase: int = 0
	var max_phases: int = 1
	var player_participation: Dictionary = {}  # peer_id -> contribution
	var min_players: int = 1
	var max_players: int = 0  # 0 = unlimited

var events: Dictionary = {}  # event_id -> WorldEvent
var active_events: Dictionary = {}
var event_schedule: Array = []
var current_event_count: int = 0
var max_concurrent_events: int = 3

signal event_started(event_id: String, event_type: String, region: String)
signal event_phase_changed(event_id: String, phase: int)
signal event_completed(event_id: String, participants: int)
signal event_failed(event_id: String, reason: String)
signal event_reward_given(event_id: String, player_id: int, reward: Dictionary)
signal world_boss_spawned(boss_id: String, position: Vector3, region: String)
signal invasion_started(region: String, wave: int, total_waves: int)

func _ready() -> void:
	_register_events()
	_schedule_initial_events()
	set_process(true)

func _process(delta: float) -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	
	# Update active events
	for eid in active_events.keys():
		var event = active_events[eid]
		event.time_remaining -= delta
		
		if event.time_remaining <= 0:
			_end_event(eid, "time_expired")
	
	# Check scheduled events
	for event in event_schedule:
		if event.state == "scheduled" and current_time >= event.start_time:
			_start_event(event.id)

func _register_events() -> void:
	# World Boss events
	_register_event("world_boss_forest", {
		name = "Forest Titan Awakens",
		description = "The Forest Titan has awakened in the Verdant Forest! Defeat it before it reaches Ironhart Town.",
		type = "world_boss",
		duration = 1800.0,
		interval = 43200.0,
		region = "Verdant Forest",
		max_phases = 3,
		rewards = { experience = 5000, gold = 1000, items = ["forest_titan_heart"] }
	})
	
	_register_event("world_boss_dragon", {
		name = "Dragon's Fury",
		description = "An ancient dragon has been sighted in the Frostpeak Mountains! Rally the adventurers!",
		type = "world_boss",
		duration = 3600.0,
		interval = 86400.0,
		region = "Frostpeak Mountains",
		max_phases = 5,
		rewards = { experience = 20000, gold = 5000, items = ["dragon_scale", "dragon_heart"] }
	})
	
	_register_event("world_boss_lich", {
		name = "Lich King's Awakening",
		description = "The Lich King rises from his tomb in the Murkmire Swamp. The undead horde follows.",
		type = "world_boss",
		duration = 2700.0,
		interval = 86400.0,
		region = "Murkmire Swamp",
		max_phases = 4,
		rewards = { experience = 15000, gold = 3000, items = ["lich_philactery", "undead_crown"] }
	})
	
	# Invasion events
	_register_event("invasion_goblin", {
		name = "Goblin Raid",
		description = "A massive goblin warband is attacking the Everbright Fields! Defend the settlements!",
		type = "invasion",
		duration = 1200.0,
		interval = 21600.0,
		region = "Everbright Fields",
		max_phases = 5,
		rewards = { experience = 2000, gold = 500, items = ["goblin_war_standard"] }
	})
	
	_register_event("invasion_undead", {
		name = "Undead Horde",
		description = "The undead rise from the Murkmire Swamp! The barrier must hold!",
		type = "invasion",
		duration = 1800.0,
		interval = 43200.0,
		region = "Murkmire Swamp",
		max_phases = 8,
		rewards = { experience = 8000, gold = 2000, items = ["soul_fragment", "necrotic_essence"] }
	})
	
	# Festival events
	_register_event("festival_harvest", {
		name = "Harvest Festival",
		description = "Celebrate the bountiful harvest in Ironhart Town! Special merchants and activities available.",
		type = "festival",
		duration = 7200.0,
		interval = 604800.0,  # Weekly
		region = "Ironhart Town",
		max_phases = 1,
		rewards = { experience = 5000, gold = 1000, items = ["festival_token"] }
	})
	
	_register_event("festival_winter", {
		name = "Winter Solstice",
		description = "The Winter Solstice celebration in Frostpeak brings unique quests and rewards.",
		type = "festival",
		duration = 7200.0,
		interval = 604800.0,
		region = "Frostpeak Mountains",
		max_phases = 1,
		rewards = { experience = 8000, gold = 1500, items = ["winter_flower", "frost_token"] }
	})

func _register_event(event_id: String, config: Dictionary) -> void:
	var event = WorldEvent.new()
	event.id = event_id
	event.name = config.get("name", "Unknown Event")
	event.description = config.get("description", "")
	event.event_type = config.get("type", "dynamic")
	event.duration = config.get("duration", 3600.0)
	event.interval = config.get("interval", 86400.0)
	event.region = config.get("region", "")
	event.max_phases = config.get("max_phases", 1)
	event.rewards = config.get("rewards", {})
	event.min_players = config.get("min_players", 1)
	event.max_players = config.get("max_players", 0)
	events[event_id] = event

func _schedule_initial_events() -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	
	for eid in events:
		var event = events[eid]
		var schedule = event_schedule.find_custom(func(e): return e.id == eid)
		if schedule >= 0:
			continue
		
		var start_offset = randf_range(60.0, 300.0)
		var scheduled = WorldEvent.new()
		scheduled.id = event.id
		scheduled.name = event.name
		scheduled.description = event.description
		scheduled.event_type = event.event_type
		scheduled.duration = event.duration
		scheduled.interval = event.interval
		scheduled.region = event.region
		scheduled.max_phases = event.max_phases
		scheduled.rewards = event.rewards.duplicate()
		scheduled.state = "scheduled"
		scheduled.start_time = current_time + start_offset
		event_schedule.append(scheduled)

func _start_event(event_id: String) -> void:
	if current_event_count >= max_concurrent_events:
		return
	
	var event = _find_scheduled(event_id)
	if not event:
		return
	
	event.state = "active"
	event.start_time = Time.get_ticks_msec() / 1000.0
	event.time_remaining = event.duration
	active_events[event_id] = event
	
	current_event_count += 1
	
	match event.event_type:
		"world_boss":
			_spawn_world_boss(event)
		"invasion":
			_start_invasion(event)
		"festival":
			_start_festival(event)
	
	event_started.emit(event_id, event.event_type, event.region)

func _spawn_world_boss(event: WorldEvent) -> void:
	var region = get_node("/root/RegionManager")
	if not region:
		return
	
	var spawn_pos = _get_event_spawn_position(event.region)
	var boss = _create_world_boss(event)
	if boss:
		boss.global_position = spawn_pos
		get_tree().root.add_child(boss)
		world_boss_spawned.emit(event.id, spawn_pos, event.region)

func _create_world_boss(event: WorldEvent) -> Node:
	match event.id:
		"world_boss_forest":
			return preload("res://scenes/entities/boss_enemy.tscn").instantiate()
		"world_boss_dragon":
			return preload("res://scenes/entities/boss_enemy.tscn").instantiate()
		"world_boss_lich":
			return preload("res://scenes/entities/boss_enemy.tscn").instantiate()
	return preload("res://scenes/entities/boss_enemy.tscn").instantiate()

func _start_invasion(event: WorldEvent) -> void:
	var spawner = _get_region_spawner(event.region)
	if not spawner:
		return
	
	var waves = event.max_phases
	for wave in range(waves):
		call_deferred("_spawn_invasion_wave", event, wave + 1, waves)
	invasion_started.emit(event.region, 1, waves)

func _spawn_invasion_wave(event: WorldEvent, wave: int, total: int) -> void:
	var spawner = _get_region_spawner(event.region)
	if not spawner:
		return
	
	spawner.spawn_interval = 0.5
	spawner.max_enemies = 5 + wave * 3
	spawner.spawn_at_start = true
	event.phase = wave
	event_phase_changed.emit(event.id, wave)

func _start_festival(event: WorldEvent) -> void:
	# Activate special NPCs, shops, and quests in the region
	var region = get_node("/root/RegionManager")
	if not region:
		return
	
	event.phase = 1
	event_phase_changed.emit(event.id, 1)

func _end_event(event_id: String, reason: String) -> void:
	var event = active_events.get(event_id)
	if not event:
		return
	
	event.state = "completed" if reason != "time_expired" else "expired"
	
	if reason == "boss_defeated" or reason == "invasion_repelled":
		_distribute_rewards(event)
		event_completed.emit(event_id, event.player_participation.size())
	else:
		event_failed.emit(event_id, reason)
	
	active_events.erase(event_id)
	current_event_count -= 1
	
	# Reschedule if interval-based
	if event.interval > 0:
		var scheduled = WorldEvent.new()
		scheduled.id = event.id
		scheduled.name = event.name
		scheduled.description = event.description
		scheduled.event_type = event.event_type
		scheduled.duration = event.duration
		scheduled.interval = event.interval
		scheduled.region = event.region
		scheduled.max_phases = event.max_phases
		scheduled.rewards = event.rewards.duplicate()
		scheduled.state = "scheduled"
		scheduled.start_time = Time.get_ticks_msec() / 1000.0 + event.interval
		event_schedule.append(scheduled)

func _distribute_rewards(event: WorldEvent) -> void:
	for peer_id in event.player_participation:
		var contribution = event.player_participation[peer_id]
		var total_contribution = 0
		for p in event.player_participation:
			total_contribution += event.player_participation[p]
		
		if total_contribution <= 0:
			continue
		
		var share = contribution / total_contribution
		var reward = _calculate_reward(event.rewards, share)
		
		_give_reward.rpc_id(peer_id, reward)
		event_reward_given.emit(event.id, peer_id, reward)

func _calculate_reward(base_rewards: Dictionary, share: float) -> Dictionary:
	var reward = {}
	if base_rewards.has("experience"):
		reward.experience = int(base_rewards.experience * share * 2.0)
	if base_rewards.has("gold"):
		reward.gold = int(base_rewards.gold * share * 2.0)
	if base_rewards.has("items"):
		reward.items = base_rewards.items.duplicate()
	return reward

@rpc("authority", "reliable")
func _give_reward(reward: Dictionary) -> void:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return
	
	if reward.has("experience"):
		var attr = player.get_node_or_null("AttributeSystem")
		if attr: attr.add_experience(reward.experience)
	
	if reward.has("gold"):
		var inv = player.get_node_or_null("InventorySystem")
		if inv: inv.add_gold(reward.gold)
	
	if reward.has("items"):
		var inv = player.get_node_or_null("InventorySystem")
		if inv:
			for item_id in reward.items:
				inv.add_item(item_id, 1)

func register_participation(event_id: String, peer_id: int, contribution: float = 1.0) -> void:
	var event = active_events.get(event_id)
	if not event:
		return
	event.player_participation[peer_id] = event.player_participation.get(peer_id, 0) + contribution

func on_boss_defeated(event_id: String) -> void:
	_end_event(event_id, "boss_defeated")

func on_invasion_wave_cleared(event_id: String) -> void:
	var event = active_events.get(event_id)
	if not event:
		return
	
	if event.phase >= event.max_phases:
		_end_event(event_id, "invasion_repelled")
	else:
		event.phase += 1
		event_phase_changed.emit(event_id, event.phase)

func _find_scheduled(event_id: String) -> WorldEvent:
	for event in event_schedule:
		if event.id == event_id:
			return event
	return null

func _get_event_spawn_position(region_name: String) -> Vector3:
	var region = get_node("/root/RegionManager")
	if region and region.has_method("get_spawn_point"):
		return region.get_spawn_point(region_name)
	return Vector3(0, 0, 0)

func _get_region_spawner(region_name: String) -> Node:
	var spawners = get_tree().get_nodes_in_group("spawners")
	for s in spawners:
		if s.has_method("get_region") and s.region == region_name:
			return s
	return null

func get_active_events_list() -> Array:
	var list = []
	for eid in active_events:
		list.append(active_events[eid])
	return list

func get_active_event_count() -> int:
	return current_event_count

func is_event_active(event_id: String) -> bool:
	return event_id in active_events

func get_event_time_remaining(event_id: String) -> float:
	var event = active_events.get(event_id)
	return event.time_remaining if event else 0.0

func get_upcoming_events(limit: int = 5) -> Array:
	var upcoming = []
	var current_time = Time.get_ticks_msec() / 1000.0
	
	for event in event_schedule:
		if event.state == "scheduled" and event.start_time > current_time:
			upcoming.append(event)
		
		upcoming.sort_custom(func(a, b): return a.start_time < b.start_time)
		
		if upcoming.size() >= limit:
			break
	
	return upcoming

func save() -> Dictionary:
	var data = { schedule = [], active = [] }
	for event in event_schedule:
		if event.state == "scheduled":
			data.schedule.append({
				id = event.id, start_time = event.start_time,
				state = event.state
			})
	for eid in active_events:
		var e = active_events[eid]
		data.active.append({
			id = e.id, start_time = e.start_time,
			time_remaining = e.time_remaining, phase = e.phase
		})
	return data

func load_data(data: Dictionary) -> void:
	event_schedule.clear()
	for s in data.get("schedule", []):
		var template = events.get(s.id)
		if template:
			var event = WorldEvent.new()
			event.id = template.id
			event.name = template.name
			event.event_type = template.event_type
			event.duration = template.duration
			event.interval = template.interval
			event.region = template.region
			event.max_phases = template.max_phases
			event.rewards = template.rewards.duplicate()
			event.state = "scheduled"
			event.start_time = s.start_time
			event_schedule.append(event)
	
	for a in data.get("active", []):
		var template = events.get(a.id)
		if template:
			var event = WorldEvent.new()
			event.id = template.id
			event.name = template.name
			event.event_type = template.event_type
			event.duration = template.duration
			event.interval = template.interval
			event.region = template.region
			event.max_phases = template.max_phases
			event.rewards = template.rewards.duplicate()
			event.state = "active"
			event.start_time = a.start_time
			event.time_remaining = a.time_remaining
			event.phase = a.phase
			active_events[event.id] = event
			current_event_count += 1
