class_name SlimeEnemy
extends EnemyEntity
const Globals = preload("res://scripts/core/globals.gd")

@export var jump_chance: float = 0.3
@export var jump_cooldown: float = 3.0
@export var split_on_death: bool = false
@export var split_chance: float = 0.2
@export var split_count: int = 2

var last_jump_time: float = 0.0

func _ready() -> void:
	# Slime-specific stats
	max_health = 25.0
	current_health = max_health
	attack_damage = 8.0
	move_speed = 1.5
	attack_range = 1.5
	attack_cooldown = 2.0
	exp_reward = 5
	gold_reward = 2
	element = Globals.Element.PHYSICAL
	rarity = Globals.Rarity.COMMON
	
	# Initialize base systems
	_initialize_stats()

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
		
	# Slime-specific behavior: occasional jump
	if randf() < jump_chance * 0.01 and Time.get_ticks_msec() / 1000.0 - last_jump_time > jump_cooldown:
		_jump()
		last_jump_time = Time.get_ticks_msec() / 1000.0
		
	# Call base enemy processing
	.call_deferred("super")._process(delta)

func _jump() -> void:
	var player = _find_nearest_player()
	if player:
		var direction = (player.global_position - global_position).normalized()
		var jump_force = Vector3(direction.x * 3.0, 4.0, direction.z * 3.0)
		velocity = jump_force
	else:
		# Random jump
		var angle = randf_range(0, 2 * PI)
		var jump_force = Vector3(cos(angle) * 3.0, 4.0, sin(angle) * 3.0)
		velocity = jump_force

func take_damage(amount: float, attacker: Node = null) -> void:
	var was_alive = is_alive()
	super.take_damage(amount, attacker)
	
	# Slime splits on death if conditions met
	if was_alive and not is_alive() and split_on_death and randf() < split_chance:
		_split_slimes()

func _split_slimes() -> void:
	var spawner = get_owner().get_node_or_null("../Spawner")  # Assuming spawner is parent
	if not spawner:
		return
	
	for i in range(split_count):
		var slime = SlimeEnemy.new()
		slime.global_position = global_position + Vector3(randf_range(-1.0, 1.0), 0, randf_range(-1.0, 1.0))
		slime.max_health = max_health * 0.5
		slime.current_health = slime.max_health
		slime.attack_damage = attack_damage * 0.5
		get_tree().root.add_child(slime)
		slime.add_to_group("enemies")
