class_name MountEntity
extends CharacterBody3D

@export var mount_name: String = "Horse"
@export var mount_type: String = "ground"  # ground, flying, aquatic
@export var base_speed: float = 8.0
@export var sprint_multiplier: float = 2.0
@export var jump_velocity: float = 5.0
@export var acceleration: float = 10.0
@export var turning_speed: float = 5.0
@export var stamina: float = 100.0
@export var max_stamina: float = 100.0
@export var stamina_drain: float = 15.0
@export var stamina_regen: float = 10.0
@export var is_flying: bool = false
@export var can_boost: bool = false
@export var boost_speed: float = 20.0
@export var boost_duration: float = 3.0

var rider: Node3D = null
var is_mounted: bool = false
var is_sprinting: bool = false
var is_boosting: bool = false
var current_speed: float = 0.0
var boost_timer: float = 0.0
var input_direction: Vector3 = Vector3.ZERO
var camera_ref: Node3D = null

signal mounted(rider: Node3D)
signal dismounted(rider: Node3D)
signal boost_activated()
signal boost_ended()
signal stamina_depleted()
signal stamina_recovered()

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	if not is_mounted or not rider:
		return
	
	_update_stamina(delta)
	_update_boost(delta)
	_update_movement(delta)

func _physics_process(delta: float) -> void:
	if not is_mounted or not rider:
		return
	
	_apply_movement(delta)

func mount(player: Node3D) -> void:
	if is_mounted:
		return
	
	rider = player
	is_mounted = true
	
	# Reposition player to mount
	player.global_position = global_position + Vector3(0, 0.5, 0)
	player.get_parent().remove_child(player)
	add_child(player)
	player.position = Vector3(0, 0.5, 0)
	
	# Disable player movement
	if player.has_method("set_physics_process"):
		player.set_physics_process(false)
	if player.has_method("set_process"):
		player.set_process(false)
	
	mounted.emit(player)

func dismount() -> void:
	if not is_mounted or not rider:
		return
	
	var player = rider
	
	# Restore player to world
	remove_child(player)
	get_tree().root.add_child(player)
	player.global_position = global_position + Vector3(1, 0, 1)
	
	# Enable player movement
	if player.has_method("set_physics_process"):
		player.set_physics_process(true)
	if player.has_method("set_process"):
		player.set_process(true)
	
	var old_rider = rider
	rider = null
	is_mounted = false
	is_sprinting = false
	current_speed = 0.0
	
	dismounted.emit(old_rider)

func set_input(dir: Vector3) -> void:
	input_direction = dir

func set_sprinting(sprinting: bool) -> void:
	is_sprinting = sprinting and stamina > 0

func activate_boost() -> void:
	if not can_boost or is_boosting or boost_timer > 0:
		return
	is_boosting = true
	boost_timer = boost_duration
	boost_activated.emit()

func _update_stamina(delta: float) -> void:
	if is_sprinting:
		stamina = max(0, stamina - stamina_drain * delta)
		if stamina <= 0:
			is_sprinting = false
			stamina_depleted.emit()
	elif stamina < max_stamina:
		var old_stamina = stamina
		stamina = min(max_stamina, stamina + stamina_regen * delta)
		if old_stamina <= 0 and stamina > 0:
			stamina_recovered.emit()

func _update_boost(delta: float) -> void:
	if is_boosting:
		boost_timer -= delta
		if boost_timer <= 0:
			is_boosting = false
			boost_ended.emit()

func _update_movement(delta: float) -> void:
	var target_speed = base_speed
	
	if is_boosting:
		target_speed = boost_speed
	elif is_sprinting:
		target_speed = base_speed * sprint_multiplier
	
	current_speed = move_toward(current_speed, target_speed, acceleration * delta)

func _apply_movement(delta: float) -> void:
	if input_direction.length() > 0.1:
		var move_dir = input_direction.normalized()
		var camera_basis = camera_ref.global_transform.basis if camera_ref else Basis()
		var forward = -camera_basis.z if camera_ref else Vector3.FORWARD
		var right = camera_basis.x if camera_ref else Vector3.RIGHT
		
		var world_dir = (forward * move_dir.z + right * move_dir.x).normalized()
		world_dir.y = 0
		
		if world_dir.length() > 0:
			var target_basis = Basis.looking_at(world_dir, Vector3.UP)
			global_transform.basis = global_transform.basis.slerp(target_basis, turning_speed * delta)
		
		velocity = world_dir * current_speed
	else:
		velocity = Vector3.ZERO
	
	move_and_slide()

func set_camera(cam: Node3D) -> void:
	camera_ref = cam

func get_speed_percentage() -> float:
	return current_speed / boost_speed if is_boosting else current_speed / (base_speed * sprint_multiplier)

func get_stamina_percentage() -> float:
	return stamina / max_stamina

func get_mount_info() -> Dictionary:
	return {
		name = mount_name,
		type = mount_type,
		speed = base_speed,
		sprint = base_speed * sprint_multiplier,
		boost = boost_speed if can_boost else 0,
		stamina_percent = get_stamina_percentage(),
		speed_percent = get_speed_percentage(),
		is_flying = is_flying
	}

func save() -> Dictionary:
	return {
		mount_name = mount_name,
		mount_type = mount_type,
		base_speed = base_speed,
		stamina = stamina,
		max_stamina = max_stamina
	}

func load_data(data: Dictionary) -> void:
	mount_name = data.get("mount_name", mount_name)
	mount_type = data.get("mount_type", mount_type)
	base_speed = data.get("base_speed", base_speed)
	stamina = data.get("stamina", max_stamina)
	max_stamina = data.get("max_stamina", max_stamina)
