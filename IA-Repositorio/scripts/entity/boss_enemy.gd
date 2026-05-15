class_name BossEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var boss_type: String = "dragon"  // dragon, lich, golem, demon_lord
@export var phase_transitions: Array = []  // Array of { health_threshold: float, new_abilities: Array }
@export var enrage_at_health: float = 0.2
@export var summon_interval: float = 15.0
@export var summon_count: int = 2

var current_phase: int = 0
var is_enraged: bool = false
var summon_timer: float = 0.0
var phase_abilities: Array = []
var minions: Array = []

func _ready() -> void:
	# Bosses are significantly stronger
	max_health *= 10.0
	current_health = max_health
	attack_damage *= 3.0
	move_speed *= 0.8  # Slower but more powerful
	exp_reward = int(exp_reward * 20.0)
	gold_reward = int(gold_reward * 15.0)
	
	# Initialize phase transitions
	_initialize_phases()
	
	# Initialize base systems
	_initialize_stats()

func _initialize_phases() -> void:
	if boss_type == "dragon":
		phase_transitions = [
			{ health_threshold: 0.7, new_abilities = ["fire_breath", "wing_sweep", "tail_swipe"] },
			{ health_threshold: 0.4, new_abilities = ["fire_rain", "crash_landing"] },
			{ health_threshold: 0.15, new_abilities = ["enrage", "double_fire_breath"] }
		]
	elif boss_type == "lich":
		phase_transitions = [
			{ health_threshold: 0.6, new_abilities = ["bone_armor", "summon_skeletons"] },
			{ health_threshold: 0.3, new_abilities = ["plague_wave", "necrotic_explosion"] },
			{ health_threshold: 0.1, new_abilities = ["lich_form", "death_nova"] }
		]
	elif boss_type == "golem":
		phase_transitions = [
			{ health_threshold: 0.5, new_abilities = ["rock_throw", "earthquake"] },
			{ health_threshold: 0.2, new_abilities = ["lava_flow", "stone_skin"] }
		]
	
	# Start with base abilities
	phase_abilities = ["melee_attack", "stomp"]

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Update timers
	summon_timer -= delta
	
	# Check for phase transition
	_check_phase_transition()
	
	# Check for enrage
	_check_enrage()
	
	# Handle summoning
	if summon_timer <= 0 and _should_summon():
		_summon_minions()
		summon_timer = summon_interval + randf_range(-5.0, 5.0)
	
	# Update minion positions
	_update_minions()
	
	# Call base processing for core AI
	.call_deferred("super")._process(delta)

func _check_phase_transition() -> void:
	var health_pct = current_health / max_health
	for i in range(current_phase + 1, phase_transitions.size()):
		var transition = phase_transitions[i]
		if health_pct <= transition.health_threshold:
			_advance_phase(i)
			break

func _advance_phase(new_phase: int) -> void:
	var old_phase = current_phase
	current_phase = new_phase
	
	# Add new abilities
	if phase_transitions.size() > new_phase:
		var new_abs = phase_transitions[new_phase].new_abilities
		for ability in new_abs:
			if ability not in phase_abilities:
				phase_abilities.append(ability)
	
	# Visual/audio cues for phase change
	emit_signal("phase_changed", new_phase)
	
	# Apply phase-specific effects
	match boss_type:
		"dragon":
			match new_phase:
				case 1:
					# Wings become more aggressive
					pass
				case 2:
					# Start flying periodically
					pass
				case 3:
					# Enraged dragon mode
					pass
		"lich":
			match new_phase:
				case 1:
					# Bone armor appears
					pass
				case 2:
					# Plague aura
					pass
				case 3:
					# True lich form
					pass

func _check_enrage() -> void:
	if not is_enraged and current_health / max_health <= enrage_at_health:
		_start_enrage()

func _start_enrage() -> void:
	is_enraged = true
	# Enrage makes boss more dangerous
	attack_damage *= 1.5
	move_speed *= 1.2
	attack_cooldown *= 0.7
	
	# Visual effect
	if has_node("Sprite3D"):
		$Sprite3D.modulate = Color(1.0, 0.2, 0.2)
	
	emit_signal("boss_enraged")

func _should_summon() -> bool:
	# Only summon if we have minions to summon and aren't overwhelmed
	return minions.size() < summon_count * 2 and summon_timer <= 0

func _summon_minions() -> void:
	var to_summon = min(summon_count, summon_count * 2 - minions.size())
	for i in range(to_summon):
		var minion = _create_minion()
		if minion:
			minions.append(minion)
			get_tree().root.add_child(minion)
			# Position around boss
			var angle = (i / max(to_summon, 1)) * 2 * PI
			var offset = Vector3(cos(angle) * 3.0, 0, sin(angle) * 3.0)
			minion.global_position = global_position + offset

func _create_minion() -> Node:
	# Create appropriate minion based on boss type
	match boss_type:
		case "dragon":
			var whelp = preload("res://scenes/entities/dragon_whelp.tscn").instantiate()
			return whelp
		case "lich":
			var skeleton = preload("res://scenes/entities/skeleton_warrior.tscn").instantiate()
			return skeleton
		case "golem":
			var rock_golem = preload("res://scenes/entities/rock_golem.tscn").instantiate()
			return rock_golem
		default:
			var zombie = preload("res://scenes/entities/zombie.tscn").instantiate()
			return zombie

func _update_minions() -> void:
	var alive_minions = []
	for minion in minions:
		if minion and minion.is_instance_valid() and not minion.is_queued_for_deletion():
			if minion.has_method("is_alive") and minion.is_alive():
				alive_minions.append(minion)
			else:
				minion.queue_free()
		else:
			minion.queue_free()
	minions = alive_minions

func take_damage(amount: float, attacker: Node = null) -> void:
	# Bosses might have damage reduction phases
	var actual_damage = amount
	
	# Damage resistance based on phase
	match boss_type:
		case "golem":
			if current_phase >= 1:  # Stone skin phase
				actual_damage *= 0.6
			if current_phase == 2:  # Lava flow phase - reflects some damage
				if randf() < 0.2 and attacker:
					attacker.take_damage(amount * 0.3, self)
		case "lich":
			if current_phase >= 1:  # Bone armor
				actual_damage *= 0.7
	
	super.take_damage(actual_damage, attacker)
	
	# Enrage on low health (if not already enraged)
	if not is_enraged and current_health / max_health <= enrage_at_health:
		_start_enrage()
