class_name Projectile
extends Area3D
const Globals = preload("res://scripts/core/globals.gd")

@export var speed: float = 15.0
@export var damage: float = 10.0
@export var element: Globals.Element = Globals.Element.PHYSICAL
@export var owner: Node = null
@export var lifetime: float = 5.0
@export var piercing: bool = false
@export var explode_on_impact: bool = false
@export var explosion_radius: float = 2.0
@export var explosion_damage_multiplier: float = 0.5

var velocity: Vector3 = Vector3.ZERO
var hit_targets: Array = []
var life_timer: float = 0.0

signal hit(target: Node, damage: float, element: Globals.Element)
signal exploded(position: Vector3, radius: float)

func _ready() -> void:
	life_timer = lifetime
	monitoring = true
	monitorable = true
	body_entered.connect(_on_body_entered)

func _process(delta: float) -> void:
	life_timer -= delta
	if life_timer <= 0:
		_queue_free()
		return
	
	# Move projectile
	global_position += velocity * delta
	
	# Rotate to face direction of movement
	if velocity.length() > 0.01:
		var direction = velocity.normalized()
		look_at(global_position + direction, Vector3.UP)

func _on_body_entered(body: Node) -> void:
	# Check if we hit the owner (don't hit yourself)
	if body == owner:
		return
	
	# Check if we already hit this target (for piercing)
	if body in hit_targets:
		return
	
	# Apply damage
	if body.has_method("take_damage"):
		body.take_damage(damage, self)
		hit_targets.append(body)
		hit.emit(body, damage, element)
		
		# If not piercing, destroy on impact
		if not piercing:
			_if_explode_then_free()
	
	# Always explode on impact if configured
	if explode_on_impact:
		_explode()

func _explode() -> void:
	if explosion_radius > 0:
		var space = get_world_3d().direct_space_state
		var points = space.intersect_point(PhysicsPointQueryParameters3D.create(global_position, [1]))
		
		# Simple approach: check nearby enemies
		var enemies = get_tree().get_nodes_in_group("enemies")
		for enemy in enemies:
			if enemy is Node3D:
				var dist = enemy.global_position.distance_to(global_position)
				if dist <= explosion_radius:
					var enemy_damage = damage * explosion_damage_multiplier
					# Apply falloff based on distance
					var falloff = 1.0 - (dist / explosion_radius)
					enemy_damage *= falloff
					if enemy.has_method("take_damage"):
						enemy.take_damage(enemy_damage, self, element)
		
		# Also check for players (if PvP enabled)
		var players = get_tree().get_nodes_in_group("players")
		for player in players:
			if player is Node3D:
				var dist = player.global_position.distance_to(global_position)
				if dist <= explosion_radius:
					var player_damage = damage * explosion_damage_multiplier * 0.5  # Less damage to players
					var falloff = 1.0 - (dist / explosion_radius)
					player_damage *= falloff
					if player.has_method("take_damage"):
						player.take_damage(player_damage, self, element)
	
	exploded.emit(global_position, explosion_radius)
	_queue_free()

func _if_explode_then_free() -> void:
	if explode_on_impact:
		_explode()
	else:
		_queue_free()

func set_properties(speed: float, damage: float, element: Globals.Element, owner: Node, 
				   piercing: bool = false, explode: bool = false, radius: float = 0.0) -> void:
	self.speed = speed
	self.damage = damage
	self.element = element
	self.owner = owner
	self.piercing = piercing
	self.explode_on_impact = explode
	self.explosion_radius = radius
