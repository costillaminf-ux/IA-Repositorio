class_name EnemyEntity
extends CharacterBody3D
const Globals = preload("res://scripts/core/globals.gd")
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")
const CombatSystem = preload("res://scripts/combat/combat_system.gd")

@export var enemy_type: String = "basic"
@export var max_health: float = 50.0
@export var current_health: float = 50.0
@export var attack_damage: float = 10.0
@export var attack_range: float = 2.0
@export var attack_cooldown: float = 2.0
@export var move_speed: float = 2.0
@export var exp_reward: int = 10
@export var gold_reward: int = 5
@export var detection_range: float = 8.0
@export var aggro_range: float = 6.0
@export var element: Globals.Element = Globals.Element.PHYSICAL
@export var rarity: Globals.Rarity = Globals.Rarity.COMMON

var attribute_system: AttributeSystem
var combat_system: CombatSystem
var ai_controller: Node
var loot_table: Node
var navigation_agent: NavigationAgent3D
var target: Node3D = null
var state: String = "idle"
var last_attack_time: float = 0.0
var is_aggravated: bool = false
var patrol_points: Array = []
var current_patrol_index: int = 0
var patrol_wait_time: float = 0.0
var patrol_wait_max: float = 2.0

signal died()
signal took_damage(amount: float, attacker: Node)
signal enemy_spotted(target: Node3D)

func _ready() -> void:
	attribute_system = $AttributeSystem
	combat_system = $CombatSystem
	ai_controller = $AIController
	loot_table = $LootTable
	navigation_agent = $NavigationAgent
	
	# Initialize stats based on enemy type and rarity
	_initialize_stats()
	
	# Connect signals
	combat_system.health_changed.connect(_on_health_changed)
	combat_system.died.connect(_on_died)
	combat_system.took_damage.connect(_on_took_damage)

func _initialize_stats() -> void:
	# Scale stats based on rarity
	var rarity_mult = _rarity_multiplier()
	max_health *= rarity_mult
	current_health = max_health
	attack_damage *= rarity_mult
	exp_reward = int(exp_reward * rarity_mult)
	gold_reward = int(gold_reward * rarity_mult)
	
	# Initialize attribute system
	if has_node("AttributeSystem"):
		attribute_system.attributes.strength = int(attack_damage * 0.5)
		attribute_system.attributes.vitality = int(max_health * 0.1)
		attribute_system.attributes.dexterity = int(move_speed * 10)
	
	# Initialize combat system
	if has_node("CombatSystem"):
		combat_system.max_health = max_health
		combat_system.current_health = current_health
		combat_system.defense = attribute_system.get_attribute("vitality") * 2

func _rarity_multiplier() -> float:
	match rarity:
		Globals.Rarity.UNCOMMON: return 1.3
		Globals.Rarity.RARE: return 1.7
		Globals.Rarity.EPIC: return 2.2
		Globals.Rarity.LEGENDARY: return 3.0
		Globals.Rarity.MYTHIC: return 4.5
		_: return 1.0

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
	_update_ai(delta)
	_update_movement(delta)

func _update_ai(delta: float) -> void:
	if ai_controller:
		ai_controller.call("update", delta, target, self)
	else:
		_fallback_ai(delta)

func _fallback_ai(delta: float) -> void:
	var player = _find_nearest_player()
	if not player:
		_patrol(delta)
		return
	
	var distance_to_player = global_position.distance_to(player.global_position)
	
	if distance_to_player <= aggro_range:
		is_aggravated = true
		target = player
		if distance_to_player <= attack_range:
			_attack()
		else:
			_chase(player, delta)
	elif distance_to_player <= detection_range:
		# Investigate
		_investigate(player.global_position)
	elif is_aggravated and distance_to_player > aggro_range * 1.5:
		# Lost aggro, return to patrol
		is_aggravated = false
		target = null
		_patrol(delta)
	else:
		_patrol(delta)

func _update_movement(delta: float) -> void:
	if state == "chase" and target and navigation_agent:
		navigation_agent.target_position = target.global_position
		navigation_agent.velocity = navigation_agent.get_next_velocity()
		velocity = navigation_agent.velocity
		move_and_slide()
	elif state == "patrol" and navigation_agent and patrol_points.size() > 0:
		if patrol_wait_time > 0:
			patrol_wait_time -= delta
			velocity = Vector3.ZERO
		else:
			var target_point = patrol_points[current_patrol_index]
			navigation_agent.target_position = target_point
			navigation_agent.velocity = navigation_agent.get_next_velocity()
			velocity = navigation_agent.velocity
			
			if global_position.distance_to(target_point) < 0.5:
				current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
				patrol_wait_time = patrol_wait_max
			
			move_and_slide()
	else:
		velocity = Vector3.ZERO
		move_and_slide()

func _chase(target: Node3D, delta: float) -> void:
	state = "chase"
	if target:
		look_at(target.global_position, Vector3.UP)

func _attack() -> void:
	if Time.get_ticks_msec() / 1000.0 - last_attack_time < attack_cooldown:
		return
	last_attack_time = Time.get_ticks_msec() / 1000.0
	state = "attacking"
	
	# Play attack animation
	if has_node("AnimationPlayer"):
		$AnimationPlayer.play("attack")
	
	# Deal damage to target
	if target and target.has_method("take_damage"):
		var damage = attack_damage
		# Apply elemental bonus
		match element:
			Globals.Element.FIRE:
				damage *= 1.2
			Globals.Element.ICE:
				damage *= 1.1
				# Chance to slow
				if randf() < 0.3:
					target.call_deferred("apply_slow", 0.5, 3.0)
			Globals.Element.LIGHTNING:
				damage *= 1.15
				# Chain to nearby enemies
				_chain_lightning(target)
			Globals.Element.POISON:
				damage *= 1.1
				# Apply damage over time
				target.call_deferred("apply_poison", damage * 0.5, 5.0)
			Globals.Element.HOLY:
				if target.has_method("is_undead") and target.is_undead():
					damage *= 2.0
			Globals.Element.DARK:
				if target.has_method("is_holy") and target.is_holy():
					damage *= 1.5
		
		target.take_damage(damage, self)
	
	state = "idle"

func _investigate(target_position: Vector3) -> void:
	state = "investigate"
	if navigation_agent:
		navigation_agent.target_position = target_position
		navigation_agent.velocity = navigation_agent.get_next_velocity()
		velocity = navigation_agent.velocity
		move_and_slide()
		
		if global_position.distance_to(target_position) < 0.5:
			state = "idle"

func _patrol(delta: float) -> void:
	state = "patrol"
	if patrol_points.is_empty():
		# Generate random patrol points around spawn
		var spawn = global_position
		for i in range(3):
			var offset = Vector3(
				randf_range(-5.0, 5.0),
				0,
				randf_range(-5.0, 5.0)
			)
			patrol_points.append(spawn + offset)

func _find_nearest_player() -> Node3D:
	var players = get_tree().get_nodes_in_group("players")
	var nearest: Node3D = null
	var nearest_dist = inf
	
	for player in players:
		if player is Node3D:
			var dist = global_position.distance_to(player.global_position)
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = player
	
	return nearest if nearest_dist <= detection_range else null

func take_damage(amount: float, attacker: Node = null) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
	
	var actual_damage = combat_system.take_damage(amount, attacker)
	took_damage.emit(actual_damage, attacker)
	
	if attacker and attacker is Node3D:
		target = attacker
		is_aggravated = true

func apply_slow(amount: float, duration: float) -> void:
	# Implement slow effect
	pass

func apply_poison(dps: float, duration: float) -> void:
	# Implement poison damage over time
	pass

func _chain_lightning(target: Node3D) -> void:
	# Chain lightning to nearby enemies
	var enemies = get_tree().get_nodes_in_group("enemies")
	var chained = 0
	var max_chains = 2
	var chain_distance = 4.0
	
	for enemy in enemies:
		if chained >= max_chains:
			break
		if enemy is Node3D and enemy != self:
			var dist = enemy.global_position.distance_to(target.global_position)
			if dist <= chain_distance:
				enemy.take_damage(attack_damage * 0.5, self)
				chained += 1

func _on_health_changed(old_hp: float, new_hp: float, max_hp: float) -> void:
	pass

func _on_died() -> void:
	state = "dead"
	combat_system.state = Globals.EntityState.DEAD
	velocity = Vector3.ZERO
	set_physics_process(false)
	
	# Drop loot
	if loot_table:
		loot_table.call("drop_loot", global_position)
	
	# Give experience to attacker (if any)
	# This would be handled by the combat system or a game manager
	
	died.emit()

func _on_took_damage(amount: float, attacker: Node) -> void:
	# Aggro on attacker
	if attacker and attacker is Node3D:
		target = attacker
		is_aggravated = true

func set_patrol_points(points: Array) -> void:
	patrol_points = points.duplicate()
	current_patrol_index = 0

func get_loot() -> Array:
	if loot_table:
		return loot_table.call("get_loot")
	return []

func is_alive() -> bool:
	return current_health > 0
