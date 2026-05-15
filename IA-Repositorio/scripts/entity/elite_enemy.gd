class_name EliteEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var elite_type: String = "brute"  // brute, assassin, commander
@export var enrage_threshold: float = 0.3  // Enrage when below this % health
@export var enrage_duration: float = 8.0
@export var enrage_cooldown: float = 20.0

var is_enraged: bool = false
var enrage_timer: float = 0.0
var enrage_cooldown_timer: float = 0.0
var original_damage: float = 0.0
var original_speed: float = 0.0
var original_attack_cooldown: float = 0.0

func _ready() -> void:
	# Elite enemies are stronger versions of base enemies
	max_health *= 2.0
	current_health = max_health
	attack_damage *= 1.5
	move_speed *= 1.1
	exp_reward = int(exp_reward * 2.5)
	gold_reward = int(gold_reward * 2.0)
	
	# Store original values for enrage
	original_damage = attack_damage
	original_speed = move_speed
	original_attack_cooldown = attack_cooldown
	
	# Elite enemies often have special abilities based on type
	match elite_type:
		"brute":
			# High damage, tanky
			attack_damage *= 1.3
			max_health *= 1.2
			current_health = max_health
			element = Globals.Element.PHYSICAL
		"assassin":
			# Fast, high crit chance
			move_speed *= 1.4
			attack_cooldown *= 0.7
			element = Globals.Element.DARK
		"commander":
			# Buffs nearby enemies
			pass
		"berserker":
			# Enrages easily
			enrage_threshold = 0.5
			enrage_duration = 12.0
	
	# Initialize base systems
	_initialize_stats()

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Update enrage timers
	if enrage_cooldown_timer > 0:
		enrage_cooldown_timer -= delta
	if is_enraged:
		enrage_timer -= delta
		if enrage_timer <= 0:
			_end_enrage()
	
	# Check for enrage trigger
	if not is_enraged and enrage_cooldown_timer <= 0:
		var health_pct = current_health / max_health
		if health_pct <= enrage_threshold:
			_start_enrage()
	
	# Call base processing
	.call_deferred("super")._process(delta)

func _start_enrage() -> void:
	is_enraged = true
	enrage_timer = enrage_duration
	enrage_cooldown_timer = enrage_cooldown
	
	# Apply enrage buffs
	attack_damage = original_damage * 1.8
	move_speed = original_speed * 1.3
	attack_cooldown = original_attack_cooldown * 0.6
	
	# Visual effect - could add red tint, particles, etc.
	if has_node("Sprite3D"):
		$Sprite3D.modulate = Color(1.0, 0.3, 0.3)
	
	# Play enrage sound/effect
	emit_signal("enraged")

func _end_enrage() -> void:
	is_enraged = false
	
	# Restore original stats
	attack_damage = original_damage
	move_speed = original_speed
	attack_cooldown = original_attack_cooldown
	
	# Remove visual effect
	if has_node("Sprite3D"):
		$Sprite3D.modulate = Color.WHITE
	
	emit_signal("enrage_ended")

func take_damage(amount: float, attacker: Node = null) -> void:
	# Elites might have damage resistance or retaliation
	var actual_damage = amount
	
	# Chance to deflect damage
	if randf() < 0.1 and elite_type == "brute":
		actual_damage *= 0.3  # Block 70% of damage
		emit_signal("deflected")
	
	super.take_damage(actual_damage, attacker)
	
	# Retaliate on hit (small chance)
	if randf() < 0.15 and attacker and attacker is Node3D:
		if is_alive():
			var retaliate_damage = attack_damage * 0.5
			attacker.take_damage(retaliate_damage, self)
