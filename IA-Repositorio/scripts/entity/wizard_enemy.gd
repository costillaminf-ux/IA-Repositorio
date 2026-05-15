class_name WizardEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var projectile_scene: PackedScene
@export var spell_cooldown: float = 4.0
@export var spell_range: float = 15.0
@export var cast_time: float = 1.5
@export var spell_element: Globals.Element = Globals.Element.ARCANE
@export var area_of_effect: bool = false
@export var aoe_radius: float = 3.0

var is_casting: bool = false
var cast_timer: float = 0.0
var last_spell_time: float = 0.0
var spell_target: Vector3 = Vector3.ZERO

func _ready() -> void:
	# Wizard-specific stats
	max_health = 30.0
	current_health = max_health
	attack_damage = 6.0  # Low melee damage
	move_speed = 1.8
	exp_reward = 12
	gold_reward = 6
	element = Globals.Element.ARCANE
	rarity = Globals.Rarity.UNCOMMON
	
	# Override base values for caster
	attack_range = 2.0  # Melee range
	
	# Initialize base systems
	_initialize_stats()

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Handle casting state
	if is_casting:
		cast_timer -= delta
		if cast_timer <= 0:
			_cast_spell()
			is_casting = false
		return
		
	# Call base processing for state management
	.call_deferred("super")._process(delta)

func _update_movement(delta: float) -> void:
	# Wizards try to keep distance unless casting
	if state == "chase" and target:
		var dist = global_position.distance_to(target.global_position)
		if dist > spell_range + 2.0:
			# Too far, chase to get in range
			super._update_movement(delta)
		elif dist < spell_range - 3.0 and not is_casting:
			# Too close and not casting, flee to maintain distance
			var flee_dir = (global_position - target.global_position).normalized()
			var flee_pos = global_position + flee_dir * 2.0
			if navigation_agent:
				navigation_agent.target_position = flee_pos
				velocity = navigation_agent.get_next_velocity()
				move_and_slide()
		elif dist <= spell_range + 2.0 and dist >= spell_range - 3.0:
			# Good range for casting, hold position or strafe
			_strafe_around_target(delta)
		else:
			# Default movement
			super._update_movement(delta)
	elif state == "attacking":
		# Don't move while casting spell
		if is_casting:
			velocity = Vector3.ZERO
		else:
			super._update_movement(delta)
	else:
		super._update_movement(delta)

func _strafe_around_target(delta: float) -> void:
	if not target:
		return
	
	# Strafe in circle around target
	var to_target = (global_position - target.global_position).normalized()
	var perp = Vector3(-to_target.z, 0, to_target.x).normalized()
	var strafe_dir = perp * (randf() * 2.0 - 1.0)
	var desired_pos = target.global_position + strafe_dir * spell_range
	
	if navigation_agent:
		navigation_agent.target_position = desired_pos
		velocity = navigation_agent.get_next_velocity()
		move_and_slide()

func _cast_spell() -> void:
	if not target or not projectile_scene:
		return
	
	last_spell_time = Time.get_ticks_msec() / 1000.0
	
	if area_of_effect:
		_cast_aoe_spell()
	else:
		_cast_single_target_spell()

func _cast_single_target_spell() -> void:
	if not target:
		return
	
	# Create spell projectile
	var spell = projectile_scene.instantiate()
	if not spell:
		return
		
	var start_pos = global_position + Vector3(0, 1.5, 0)  # Cast from chest/head
	var to_target = (target.global_position - start_pos).normalized()
	
	spell.global_position = start_pos
	spell.rotation = Vector3(0, atan2(to_target.x, to_target.z), 0)
	
	# Configure spell
	if spell.has_method("setup"):
		spell.setup(
			to_target, 
			12.0,  # spell speed
			attack_damage * 1.5,  # spell damage
			spell_element,
			self,
			area_of_effect,
			aoe_radius
		)
	else:
		# Fallback configuration
		if spell.has_property("velocity"):
			spell.velocity = to_target * 12.0
		if spell.has_property("damage"):
			spell.damage = attack_damage * 1.5
		if spell.has_property("element"):
			spell.element = spell_element
		if spell.has_property("owner"):
			spell.owner = self
		if spell.has_property("aoe"):
			spell.aoe = area_of_effect
			spell.aoe_radius = aoe_radius
	
	get_tree().root.add_child(spell)

func _cast_aoe_spell() -> void:
	# Create AoE spell centered on target
	if not target:
		return
	
	var spell_pos = target.global_position + Vector3(0, 0.5, 0)
	
	var spell = projectile_scene.instantiate()
	if not spell:
		return
		
	spell.global_position = spell_pos
	
	# Configure as AoE spell
	if spell.has_method("setup_aoe"):
		spell.setup_aoe(
			spell_pos,
			attack_damage * 1.8,  # AoE damage
			spell_element,
			self,
			aoe_radius
		)
	else:
		# Fallback
		if spell.has_property("position"):
			spell.global_position = spell_pos
		if spell.has_property("damage"):
			spell.damage = attack_damage * 1.8
		if spell.has_property("element"):
			spell.element = spell_element
		if spell.has_property("radius"):
			spell.radius = aoe_radius
		if spell.has_property("owner"):
			spell.owner = self
	
	get_tree().root.add_child(spell)

func take_damage(amount: float, attacker: Node = null) -> void:
	# Wizards might interrupt casting when hurt
	if is_casting and randf() < 0.4:
		is_casting = False
		cast_timer = 0
	# Chance to flee when low health
	if randf() < 0.2 and current_health - amount < max_health * 0.3:
		ai_controller.call_deferred("change_state", AIController.State.FLEE)
	super.take_damage(amount, attacker)
