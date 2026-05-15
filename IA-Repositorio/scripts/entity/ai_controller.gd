class_name AIController
extends Node

enum State { IDLE, PATROL, INVESTIGATE, CHASE, ATTACKING, FLEE, DEAD }

var state: State = State.IDLE
var target: Node3D = null
var enemy: EnemyEntity
var patrol_points: Array = []
var current_patrol_index: int = 0
var patrol_timer: float = 0.0
var patrol_wait_time: float = 0.0
var investigate_timer: float = 0.0
var flee_timer: float = 0.0
var last_known_player_pos: Vector3 = Vector3.ZERO

func _ready() -> void:
	enemy = get_owner() as EnemyEntity
	if not enemy:
		push_error("AIController must be attached to an EnemyEntity")
		return

func update(delta: float, target_player: Node3D, enemy_self: EnemyEntity) -> void:
	target = target_player
	
	match state:
		State.IDLE:
			_update_idle(delta)
		State.PATROL:
			_update_patrol(delta)
		State.INVESTIGATE:
			_update_investigate(delta)
		State.CHASE:
			_update_chase(delta)
		State.ATTACKING:
			_update_attacking(delta)
		State.FLEE:
			_update_flee(delta)
		State.DEAD:
			pass

func _update_idle(delta: float) -> void:
	if not target:
		# Start patrolling
		_change_state(State.PATROL)
		return
	
	var dist = enemy.global_position.distance_to(target.global_position)
	if dist <= enemy.detection_range:
		if dist <= enemy.aggro_range:
			_change_state(State.CHASE)
		else:
			_change_state(State.INVESTIGATE)

func _update_patrol(delta: float) -> void:
	if patrol_points.is_empty():
		# Generate patrol points around spawn
		var spawn = enemy.global_position
		for i in range(3):
			var offset = Vector3(
				randf_range(-4.0, 4.0),
				0,
				randf_range(-4.0, 4.0)
			)
			patrol_points.append(spawn + offset)
	
	if patrol_wait_time > 0:
		patrol_wait_time -= delta
		enemy.velocity = Vector3.ZERO
		return
	
	var target_point = patrol_points[current_patrol_index]
	if enemy.navigation_agent:
		enemy.navigation_agent.target_position = target_point
		enemy.velocity = enemy.navigation_agent.get_next_velocity()
		enemy.move_and_slide()
		
		if enemy.global_position.distance_to(target_point) < 0.5:
			current_patrol_index = (current_patrol_index + 1) % patrol_points.size()
			patrol_wait_time = 2.0
	
	# Check for target
	if target and enemy.global_position.distance_to(target.global_position) <= enemy.detection_range:
		if enemy.global_position.distance_to(target.global_position) <= enemy.aggro_range:
			_change_state(State.CHASE)
		else:
			_change_state(State.INVESTIGATE)

func _update_investigate(delta: float) -> void:
	investigate_timer -= delta
	if investigate_timer <= 0:
		_change_state(State.IDLE)
		return
	
	if target:
		var dist = enemy.global_position.distance_to(target.global_position)
		if dist <= enemy.aggro_range:
			_change_state(State.CHASE)
		elif dist > enemy.detection_range * 1.5:
			_change_state(State.IDLE)
	
	# Move to last known position
	if enemy.navigation_agent:
		enemy.navigation_agent.target_position = last_known_player_pos
		enemy.velocity = enemy.navigation_agent.get_next_velocity()
		enemy.move_and_slide()
		
		if enemy.global_position.distance_to(last_known_player_pos) < 0.5:
			investigate_timer = 0  # Force timeout

func _update_chase(delta: float) -> void:
	if not target:
		_change_state(State.IDLE)
		return
	
	var dist = enemy.global_position.distance_to(target.global_position)
	if dist > enemy.detection_range * 2:
		# Lost target
		_change_state(State.IDLE)
		return
	
	if dist <= enemy.attack_range:
		_change_state(State.ATTACKING)
		return
	
	# Chase target
	if enemy.navigation_agent:
		enemy.navigation_agent.target_position = target.global_position
		enemy.velocity = enemy.navigation_agent.get_next_velocity()
		enemy.move_and_slide()
	
	# Face target
	if target:
		var direction = (target.global_position - enemy.global_position).normalized()
		if direction.length() > 0.1:
			enemy.look_at(enemy.global_position + direction, Vector3.UP)

func _update_attacking(delta: float) -> void:
	# Simple attack timer
	if Time.get_ticks_msec() / 1000.0 - enemy.last_attack_time < enemy.attack_cooldown:
		# Still in attack animation
		return
	
	# Perform attack
	enemy._attack()
	
	# Go back to chase
	_change_state(State.CHASE)

func _update_flee(delta: float) -> void:
	flee_timer -= delta
	if flee_timer <= 0:
		_change_state(State.IDLE)
		return
	
	# Flee from target
	if target:
		var flee_dir = (enemy.global_position - target.global_position).normalized()
		var flee_pos = enemy.global_position + flee_dir * 5.0
		if enemy.navigation_agent:
			enemy.navigation_agent.target_position = flee_pos
			enemy.velocity = enemy.navigation_agent.get_next_velocity()
			enemy.move_and_slide()

func _change_state(new_state: State) -> void:
	if state == new_state:
		return
	
	state = new_state
	match new_state:
		State.IDLE:
			patrol_timer = randf_range(3.0, 8.0)
			investigate_timer = 0
			flee_timer = 0
		State.PATROL:
			patrol_timer = randf_range(5.0, 15.0)
			current_patrol_index = 0
			patrol_wait_time = 0
		State.INVESTIGATE:
			investigate_timer = randf_range(2.0, 5.0)
			last_known_player_pos = target ? target.global_position : enemy.global_position
		State.CHASE:
			pass
		State.ATTACKING:
			enemy.last_attack_time = Time.get_ticks_msec() / 1000.0 - 0.1  # So attack happens soon
		State.FLEE:
			flee_timer = randf_range(3.0, 6.0)

func get_state() -> State:
	return state
