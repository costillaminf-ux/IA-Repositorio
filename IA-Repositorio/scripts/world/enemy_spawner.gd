class_name EnemySpawner
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var enemy_scene: PackedScene
@export var spawn_radius: float = 10.0
@export var max_enemies: int = 5
@export var spawn_interval: float = 5.0
@export var spawn_at_start: bool = true
@export var enemy_variants: Array = []  # Array of dictionaries with scene, weight, min_level, max_level
@export var required_player_level: int = 0
@export var active: bool = true

var spawn_timer: float = 0.0
var spawned_enemies: Array = []
var player_level: int = 1

func _ready() -> void:
	if spawn_at_start:
		_spawn_initial()
		
	# Connect to player level changes if available
	var player = get_tree().root.get_node("PlayerEntity")
	if player and player.has_node("AttributeSystem"):
		player.attribute_system.level_up.connect(_on_player_level_up)

func _on_player_level_up(new_level: int) -> void:
	player_level = new_level
	# Respawn if needed based on new level
	_cleanup_dead()
	_maybe_spawn()

func _process(delta: float) -> void:
	if not active:
		return
		
	spawn_timer -= delta
	if spawn_timer <= 0:
		_maybe_spawn()
		spawn_timer = spawn_interval + randf_range(-spawn_interval * 0.3, spawn_interval * 0.3)

func _maybe_spawn() -> void:
	_cleanup_dead()
	
	var current_count = spawned_enemies.size()
	if current_count >= max_enemies:
		return
		
	var to_spawn = max_enemies - current_count
	for i in range(to_spawn):
		if _can_spawn():
			_spawn_enemy()

func _can_spawn() -> bool:
	if not active:
		return false
		
	# Check player level requirement
	if player_level < required_player_level:
		return false
		
	return true

func _spawn_initial() -> void:
	_cleanup_dead()
	var initial_count = min(max_enemies, 3)  # Spawn fewer initially
	for i in range(initial_count):
		if _can_spawn():
			_spawn_enemy()

func _spawn_enemy() -> void:
	if not enemy_scene and enemy_variants.is_empty():
		push_warning("EnemySpawner: No enemy scene or variants defined")
		return
	
	var scene_to_spawn: PackedScene
	if enemy_variants.size() > 0:
		scene_to_spawn = _select_variant()
	else:
		scene_to_spawn = enemy_scene
		
	if not scene_to_spawn:
		return
		
	var enemy_instance = scene_to_spawn.instantiate()
	if not enemy_instance:
		return
		
	# Position around spawner
	var angle = randf_range(0, 2 * PI)
	var distance = randf_range(0.0, spawn_radius)
	var offset = Vector3(cos(angle) * distance, 0, sin(angle) * distance)
	var spawn_pos = global_position + offset
	
	# Try to find a valid ground position (raycast down)
	var space = get_world_3d().direct_space_state
	var from = spawn_pos + Vector3(0, 5, 0)
	var to = spawn_pos - Vector3(0, 10, 0)
	var result = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, [1]))
	if result:
		spawn_pos = result.position
	
	enemy_instance.global_position = spawn_pos
	get_tree().root.add_child(enemy_instance)
	
	# Add to tracking
	if enemy_instance has_method("add_to_group"):
		enemy_instance.add_to_group("enemies")
	if enemy_instance has_method("set_spawner"):
		enemy_instance.set_spawner(self)
		
	spawned_enemies.append(enemy_instance)
	
	# Connect to death signal
	if enemy_instance.has_method("died"):
		enemy_instance.died.connect(_on_enemy_died.bind(enemy_instance))

func _select_variant() -> PackedScene:
	var total_weight = 0
	for variant in enemy_variants:
		if variant.min_level <= player_level and (variant.max_level == 0 or player_level <= variant.max_level):
			total_weight += variant.weight
	
	if total_weight == 0:
		# Fallback to any variant if none match level
		for variant in enemy_variants:
			total_weight += variant.weight
	
	if total_weight == 0:
		return null
		
	var rand_val = randf() * total_weight
	var weight_sum = 0.0
	for variant in enemy_variants:
		if variant.min_level <= player_level and (variant.max_level == 0 or player_level <= variant.max_level):
			weight_sum += variant.weight
			if rand_val <= weight_sum:
				return variant.scene
	
	return enemy_variants[0].scene  # fallback

func _cleanup_dead() -> void:
	var alive_enemies = []
	for enemy in spawned_enemies:
		if enemy and enemy.is_instance_valid() and not enemy.is_queued_for_deletion():
			# Check if enemy is dead
			var is_dead = false
			if enemy.has_method("is_alive"):
				is_dead = not enemy.is_alive()
			elif enemy.has_node("CombatSystem"):
				var combat = enemy.get_node("CombatSystem")
				if combat and hasattr(combat, "state"):
					is_dead = combat.state == Globals.EntityState.DEAD
			
			if not is_dead:
				alive_enemies.append(enemy)
			else:
				enemy.queue_free()
		else:
			# Already freed or invalid
			pass
	spawned_enemies = alive_enemies

func _on_enemy_died(enemy: Node) -> void:
	if enemy in spawned_enemies:
		spawned_enemies.erase(enemy)
	# Spawner will automatically respawn via _process loop

func set_active(active: bool) -> void:
	self.active = active
	if not active:
		# Optionally despawn all enemies when deactivated
		for enemy in spawned_enemies:
			if enemy and enemy.is_instance_valid():
				enemy.queue_free()
		spawned_enemies.clear()

func get_spawn_count() -> int:
	return spawned_enemies.size()
