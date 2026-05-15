class_name ArcherEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var projectile_scene: PackedScene
@export var attack_range: float = 12.0
@export var preferred_range: float = 10.0
@export var shoot_cooldown: float = 2.5
@export var projectile_speed: float = 15.0
@export var aim_delay: float = 0.5

var last_shot_time: float = 0.0
var is_aiming: bool = false
var aim_timer: float = 0.0

func _ready() -> void:
	# Archer-specific stats
	max_health = 35.0
	current_health = max_health
	attack_damage = 12.0
	move_speed = 2.0
	exp_reward = 8
	gold_reward = 4
	element = Globals.Element.PHYSICAL
	rarity = Globals.Rarity.UNCOMMON
	
	# Override base values
	attack_range = 12.0
	
	# Initialize base systems
	_initialize_stats()

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Handle aiming state
	if is_aiming:
		aim_timer -= delta
		if aim_timer <= 0:
			_shoot_projectile()
			is_aiming = false
		return
		
	# Call base processing (will handle state transitions)
	.call_deferred("super")._process(delta)

func _update_movement(delta: float) -> void:
	# Archers try to maintain preferred range
	if state == "chase" and target:
		var dist = global_position.distance_to(target.global_position)
		if dist > preferred_range + 2.0:
			# Too far, chase
			super._update_movement(delta)
		elif dist < preferred_range - 2.0:
			# Too close, flee slightly
			var flee_dir = (global_position - target.global_position).normalized()
			var flee_pos = global_position + flee_dir * 2.0
			if navigation_agent:
				navigation_agent.target_position = flee_pos
				velocity = navigation_agent.get_next_velocity()
				move_and_slide()
		else:
			# At good range, strafe or hold position
			_strafe_around_target(delta)
	elif state == "attacking":
		# Handle attack state for shooting
		if Time.get_ticks_msec() / 1000.0 - last_shot_time > shoot_cooldown:
			is_aiming = true
			aim_timer = aim_delay
			state = "idle"  # Go back to idle after aiming
		# Don't move while aiming
		velocity = Vector3.ZERO
	else:
		super._update_movement(delta)

func _strafe_around_target(delta: float) -> void:
	if not target:
		return
	
	# Circle around target
	var to_target = (global_position - target.global_position).normalized()
	var perp = Vector3(-to_target.z, 0, to_target.x).normalized()
	var strafe_dir = perp * (randf() * 2.0 - 1.0)  # Random direction left/right
	var desired_pos = target.global_position + strafe_dir * preferred_range
	
	if navigation_agent:
		navigation_agent.target_position = desired_pos
		velocity = navigation_agent.get_next_velocity()
		move_and_slide()

func _shoot_projectile() -> void:
	if not target or not projectile_scene:
		return
	
	# Create projectile
	var projectile = projectile_scene.instantiate()
	if not projectile:
		return
		
	# Set projectile properties
	var start_pos = global_position + Vector3(0, 1.0, 0)  # Shoot from chest height
	var to_target = (target.global_position - start_pos).normalized()
	
	projectile.global_position = start_pos
	projectile.rotation = Vector3(0, atan2(to_target.x, to_target.z), 0)
	
	if projectile.has_method("setup"):
		projectile.setup(to_target, projectile_speed, attack_damage, element, self)
	else:
		# Fallback: assume projectile has velocity and damage properties
		if projectile.has_property("velocity"):
			projectile.velocity = to_target * projectile_speed
		if projectile.has_property("damage"):
			projectile.damage = attack_damage
		if projectile.has_property("element"):
			projectile.element = element
		if projectile.has_property("owner"):
			projectile.owner = self
	
	get_tree().root.add_child(projectile)
	last_shot_time = Time.get_ticks_msec() / 1000.0

func take_damage(amount: float, attacker: Node = null) -> void:
	# Archers are more likely to flee when hurt
	if randf() < 0.3 and current_health - amount < max_health * 0.5:
		# Try to flee
		ai_controller.call_deferred("change_state", AIController.State.FLEE)
		super.take_damage(amount, attacker)
	else:
		super.take_damage(amount, attacker)
