class_name GoblinEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var attack_chain_chance: float = 0.4
@export var flee_when_hurt: bool = true
@export var flee_threshold: float = 0.3

var chain_count: int = 0
var last_chain_time: float = 0.0

func _ready() -> void:
	# Goblin-specific stats
	max_health = 20.0
	current_health = max_health
	attack_damage = 6.0
	move_speed = 2.5
	attack_range = 1.8
	attack_cooldown = 1.5
	exp_reward = 4
	gold_reward = 1
	element = Globals.Element.PHYSICAL
	rarity = Globals.Rarity.COMMON
	
	# Goblins are weak but fast and can chain attacks
	initialize_stats()

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Goblins flee when hurt badly
	if flee_when_hurt and current_health / max_health < flee_threshold:
		var ai_ctrl = get_node_or_null("AIController")
		if ai_ctrl:
			ai_ctrl.call_deferred("change_state", AIController.State.FLEE)
	
	# Chain attack chance
	if chain_count > 0 and Time.get_ticks_msec() / 1000.0 - last_chain_time > 3.0:
		chain_count = 0
	
	# Base processing
	.call_deferred("super")._process(delta)

func take_damage(amount: float, attacker: Node = null) -> void:
	# Goblins might go berserk when hurt
	if randf() < 0.2 and current_health - amount < max_health * 0.5:
		chain_count += 1
		last_chain_time = Time.get_ticks_msec() / 1000.0
		# Increase attack speed temporarily
		var combat = get_node_or_null("CombatSystem")
		if combat:
			combat.attack_cooldown *= 0.7
	
	super.take_damage(amount, attacker)
	
	# Reset attack speed bonus after a moment
	if chain_count > 0:
		call_deferred("_reset_attack_speed", 2.0)

func _reset_attack_speed() -> void:
	if chain_count > 0:
		chain_count -= 1
		if chain_count == 0:
			var combat = get_node_or_null("CombatSystem")
			if combat:
				combat.attack_cooldown = 1.5  # Reset to base
