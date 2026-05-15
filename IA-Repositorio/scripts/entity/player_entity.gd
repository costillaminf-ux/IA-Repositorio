class_name PlayerEntity
extends CharacterBody3D
const Globals = preload("res://scripts/core/globals.gd")
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")
const CombatSystem = preload("res://scripts/combat/combat_system.gd")
const WeaponSystem = preload("res://scripts/combat/weapon_system.gd")
const SkillTree = preload("res://scripts/skills/skill_tree.gd")
const OrthoCamera = preload("res://scripts/camera/orthographic_camera.gd")

@export var speed: float = 5.0
@export var sprint_multiplier: float = 1.6
@export var jump_velocity: float = 4.5
@export var dodge_speed: float = 12.0
@export var rotation_speed: float = 12.0

var attribute_system: AttributeSystem
var combat_system: CombatSystem
var weapon_system: WeaponSystem
var skill_tree: SkillTree
var camera: OrthoCamera

var player_name: String = "Adventurer"
var player_id: int = 0
var is_multiplayer: bool = false
var input_direction := Vector2.ZERO
var is_sprinting := false
var is_attacking := false
var target_direction := Vector3.FORWARD

func _ready() -> void:
	attribute_system = $AttributeSystem
	combat_system = $CombatSystem
	weapon_system = $WeaponSystem
	skill_tree = $SkillTree
	
	combat_system.health_changed.connect(_on_health_changed)
	combat_system.died.connect(_on_died)
	combat_system.dodged.connect(_on_dodged)
	combat_system.took_damage.connect(_on_took_damage)
	
	attribute_system.attributes.strength = 12
	attribute_system.attributes.dexterity = 10
	attribute_system.attributes.vitality = 10
	attribute_system.attributes.intelligence = 8
	attribute_system.attributes.spirit = 8
	attribute_system.attributes.wisdom = 8
	attribute_system.attributes.luck = 5

func _process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
	_handle_rotation(delta)
	_update_combat_state()

func _physics_process(delta: float) -> void:
	if combat_system.state == Globals.EntityState.DEAD:
		return
	_handle_movement(delta)

func _handle_movement(delta: float) -> void:
	var current_speed = speed
	if combat_system.is_dodging:
		current_speed = dodge_speed
	elif is_sprinting:
		current_speed *= sprint_multiplier
	var move_dir = Vector3(input_direction.x, 0, input_direction.y).normalized()
	if move_dir.length() > 0.1 and not combat_system.is_dodging:
		attribute_system.add_mastery_exp("running", delta * 2)
	velocity.x = move_dir.x * current_speed
	velocity.z = move_dir.z * current_speed
	move_and_slide()

func _handle_rotation(delta: float) -> void:
	if input_direction.length() > 0.1:
		var dir = Vector3(input_direction.x, 0, input_direction.y).normalized()
		target_direction = dir
	var target_basis = Basis.looking_at(target_direction, Vector3.UP)
	global_transform.basis = global_transform.basis.slerp(target_basis, rotation_speed * delta)

func _update_combat_state() -> void:
	if combat_system.is_dodging:
		return
	if Input.is_action_pressed("block"):
		combat_system.block(true)
	elif combat_system.state == Globals.EntityState.BLOCKING:
		combat_system.block(false)

func attack() -> void:
	if combat_system.state == Globals.EntityState.STUNNED or combat_system.state == Globals.EntityState.DEAD:
		return
	if not weapon_system:
		return
	var result = combat_system.attack(weapon_system)
	if result:
		attribute_system.add_mastery_exp(weapon_system.weapon_name, 5)

func dodge() -> void:
	if combat_system.dodge():
		var dir = Vector3(input_direction.x, 0, input_direction.y).normalized()
		if dir.length() < 0.1:
			dir = -target_direction
		velocity = dir * dodge_speed
		attribute_system.add_mastery_exp("dodging", 3)

func use_skill(skill_id: String) -> void:
	if combat_system.state == Globals.EntityState.STUNNED or combat_system.state == Globals.EntityState.DEAD:
		return
	var skill = skill_tree.get_skill(skill_id)
	if not skill or skill.current_level <= 0:
		return
	if not combat_system.use_mana(skill.mana_cost):
		return
	combat_system.set_state(Globals.EntityState.CASTING)
	attribute_system.add_mastery_exp("magic", 4)

func _on_health_changed(old_hp: float, new_hp: float, max_hp: float) -> void:
	pass

func _on_died() -> void:
	velocity = Vector3.ZERO
	set_physics_process(false)

func _on_dodged() -> void:
	pass

func _on_took_damage(amount: float, attacker: Node) -> void:
	if camera:
		camera.add_shake(amount * 0.05)

func set_camera(cam: OrthoCamera) -> void:
	camera = cam

func set_input(dir: Vector2) -> void:
	input_direction = dir

func sprint(active: bool) -> void:
	is_sprinting = active

func get_interaction_target() -> Node:
	var space = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.new()
	query.from = global_position + Vector3(0, 1.5, 0)
	query.to = global_position + target_direction * 3.0
	query.collision_mask = 1
	var result = space.intersect_ray(query)
	if result:
		return result.collider
	return null
