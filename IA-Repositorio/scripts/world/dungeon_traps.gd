class_name DungeonTrap
extends Area3D
const Globals = preload("res://scripts/core/globals.gd")

@export var trap_type: String = "arrow"  # arrow, spike, fire, ice, lightning, poison
@export var damage: float = 20.0
@export var cooldown: float = 3.0
@export var trigger_delay: float = 0.5
@export var duration: float = 2.0
@export var aoe_range: float = 2.0
@export var detection_radius: float = 1.5
@export var visible_warning: bool = true
@export var warning_time: float = 0.8
@export var reset_automatically: bool = true
@export var max_triggers: int = 5
@export var element: Globals.Element = Globals.Element.PHYSICAL

var is_triggered: bool = false
var trigger_count: int = 0
var players_in_range: Array = []
var cooldown_timer: float = 0.0
var warning_active: bool = false
var warning_timer: float = 0.0
var active_timer: float = 0.0
var is_active: bool = false

signal trap_triggered(trap: DungeonTrap, target: Node)
signal trap_deactivated(trap: DungeonTrap)

func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_visual()
	monitoring = true

func _process(delta: float) -> void:
	if cooldown_timer > 0:
		cooldown_timer -= delta
	if warning_active:
		warning_timer -= delta
		if warning_timer <= 0:
			_activate_trap()
		return
	if is_active:
		active_timer -= delta
		if active_timer <= 0:
			_deactivate_trap()
	if not is_triggered and not is_active and cooldown_timer <= 0:
		_check_trigger()

func _setup_visual() -> void:
	var mesh = MeshInstance3D.new()
	var shape = CollisionShape3D.new()
	match trap_type:
		"arrow":
			var box = BoxMesh.new()
			box.size = Vector3(0.3, 0.1, 0.3)
			mesh.mesh = box
			var bshape = BoxShape3D.new()
			bshape.size = Vector3(0.3, 0.1, 0.3)
			shape.shape = bshape
		"spike":
			var cylinder = CylinderMesh.new()
			cylinder.top_radius = 0.3
			cylinder.bottom_radius = 0.3
			cylinder.height = 0.5
			mesh.mesh = cylinder
			var cshape = CylinderShape3D.new()
			cshape.radius = 0.3
			cshape.height = 0.5
			shape.shape = cshape
		"fire", "ice", "lightning", "poison":
			var sphere = SphereMesh.new()
			sphere.radius = 0.2
			sphere.height = 0.4
			mesh.mesh = sphere
			var sshape = SphereShape3D.new()
			sshape.radius = 0.2
			shape.shape = sshape
	
	# Set material color based on element
	var material = StandardMaterial3D.new()
	match element:
		Globals.Element.FIRE: material.albedo_color = Color(1.0, 0.2, 0.0)
		Globals.Element.ICE: material.albedo_color = Color(0.2, 0.5, 1.0)
		Globals.Element.LIGHTNING: material.albedo_color = Color(1.0, 1.0, 0.0)
		Globals.Element.POISON: material.albedo_color = Color(0.2, 0.8, 0.2)
		_: material.albedo_color = Color(0.5, 0.5, 0.5)
	
	material.emission = material.albedo_color
	material.emission_energy = 0.5
	mesh.material_override = material
	
	add_child(mesh)
	add_child(shape)
	
	# Detection area
	var detection = CollisionShape3D.new()
	var sphere_shape = SphereShape3D.new()
	sphere_shape.radius = detection_radius
	detection.shape = sphere_shape
	add_child(detection)

func _on_body_entered(body: Node) -> void:
	if body is CharacterBody3D:
		if body not in players_in_range:
			players_in_range.append(body)

func _on_body_exited(body: Node) -> void:
	players_in_range.erase(body)

func _check_trigger() -> void:
	if trigger_count >= max_triggers:
		return
	if players_in_range.is_empty():
		return
	
	if visible_warning:
		warning_active = true
		warning_timer = warning_time
		_show_warning()
	else:
		_activate_trap()

func _show_warning() -> void:
	var warning = MeshInstance3D.new()
	warning.name = "Warning"
	var warn_mesh = BoxMesh.new()
	warn_mesh.size = Vector3(1.5, 0.02, 1.5)
	warning.mesh = warn_mesh
	var warn_mat = StandardMaterial3D.new()
	warn_mat.albedo_color = Color(1.0, 0.2, 0.0, 0.5)
	warn_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	warning.material_override = warn_mat
	warning.position.y = 0.01
	add_child(warning)

func _activate_trap() -> void:
	warning_active = false
	is_active = true
	is_triggered = true
	trigger_count += 1
	active_timer = duration
	
	# Remove warning
	var warning = get_node_or_null("Warning")
	if warning:
		warning.queue_free()
	
	# Apply damage to players in range
	for player in players_in_range:
		if player and player.is_instance_valid():
			if player.has_method("take_damage"):
				player.take_damage(damage, self)
				trap_triggered.emit(self, player)
	
	# For AoE traps, apply to all within range
	if aoe_range > detection_radius:
		var space = get_world_3d().direct_space_state
		var query = PhysicsShapeQueryParameters3D.new()
		var sphere = SphereShape3D.new()
		sphere.radius = aoe_range
		query.shape = sphere
		query.transform = Transform3D.IDENTITY.translated(global_position)
		query.collision_mask = 1
		
		var results = space.intersect_shape(query)
		for result in results:
			var collider = result.collider
			if collider != self and collider.has_method("take_damage"):
				collider.take_damage(damage * 0.5, self)
	
	_play_effect()

func _play_effect() -> void:
	match trap_type:
		"arrow":
			_spawn_projectiles(3)
		"spike":
			_create_ground_effect("spike")
		"fire":
			_create_aoe_effect("fire")
		"ice":
			_create_aoe_effect("ice")
		"lightning":
			_create_aoe_effect("lightning")
		"poison":
			_create_aoe_effect("poison")

func _spawn_projectiles(count: int) -> void:
	for i in range(count):
		var angle = (i / float(count)) * 2 * PI + randf() * 0.5
		var dir = Vector3(cos(angle), 0, sin(angle))
		
		var projectile = preload("res://scenes/entities/arrow_projectile.tscn").instantiate()
		if projectile:
			projectile.global_position = global_position + Vector3(0, 0.5, 0)
			projectile.global_rotation = Vector3(0, atan2(dir.x, dir.z), 0)
			add_child(projectile)

func _create_ground_effect(effect_type: String) -> void:
	var effect = MeshInstance3D.new()
	var mesh = CylinderMesh.new()
	mesh.top_radius = aoe_range
	mesh.bottom_radius = aoe_range
	mesh.height = 0.1
	effect.mesh = mesh
	var mat = StandardMaterial3D.new()
	match effect_type:
		"spike": mat.albedo_color = Color(0.5, 0.5, 0.5, 0.6)
		"fire": mat.albedo_color = Color(1.0, 0.3, 0.0, 0.4)
		"ice": mat.albedo_color = Color(0.3, 0.6, 1.0, 0.4)
		"lightning": mat.albedo_color = Color(1.0, 1.0, 0.0, 0.3)
		"poison": mat.albedo_color = Color(0.2, 0.8, 0.2, 0.3)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	effect.material_override = mat
	effect.position.y = 0.05
	add_child(effect)
	
	# Fade out
	var tween = create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, duration)
	tween.tween_callback(effect.queue_free)

func _create_aoe_effect(effect_type: String) -> void:
	var particles = GPUParticles3D.new()
	var mat = ParticleProcessMaterial.new()
	
	match effect_type:
		"fire":
			mat.color = Color(1.0, 0.3, 0.0)
			mat.velocity_min = Vector3(-1, 0.5, -1)
			mat.velocity_max = Vector3(1, 2, 1)
		"ice":
			mat.color = Color(0.3, 0.6, 1.0)
			mat.velocity_min = Vector3(-0.5, -0.5, -0.5)
			mat.velocity_max = Vector3(0.5, 0.5, 0.5)
		"lightning":
			mat.color = Color(1.0, 1.0, 0.0)
			mat.velocity_min = Vector3(-2, -0.5, -2)
			mat.velocity_max = Vector3(2, 1, 2)
		"poison":
			mat.color = Color(0.2, 0.8, 0.2)
			mat.velocity_min = Vector3(-0.5, 0.2, -0.5)
			mat.velocity_max = Vector3(0.5, 1, 0.5)
	
	particles.process_material = mat
	particles.amount = 15
	particles.lifetime = duration
	particles.one_shot = true
	particles.emitting = true
	add_child(particles)

func _deactivate_trap() -> void:
	is_active = false
	if reset_automatically:
		is_triggered = false
		cooldown_timer = cooldown
	trap_deactivated.emit(self)

func reset() -> void:
	is_triggered = false
	is_active = false
	cooldown_timer = 0
	trigger_count = 0
	warning_active = false
	warning_timer = 0
	active_timer = 0
	# Remove warning
	var warning = get_node_or_null("Warning")
	if warning:
		warning.queue_free()
