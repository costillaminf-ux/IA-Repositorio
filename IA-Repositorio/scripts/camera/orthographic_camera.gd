class_name OrthoCamera
extends Camera3D

@export var target: Node3D
@export var ortho_size: float = 10.0
@export var height: float = 15.0
@export var tilt_angle: float = 50.0
@export var follow_speed: float = 8.0
@export var rotation_speed: float = 3.0
@export var zoom_min: float = 4.0
@export var zoom_max: float = 25.0
@export var zoom_speed: float = 2.0
@export var shake_intensity: float = 0.0
@export var shake_decay: float = 4.0

var target_offset := Vector2.ZERO
var current_rotation := 0.0
var target_rotation := 0.0
var velocity := Vector3.ZERO
var is_rotating := false

func _ready() -> void:
	projection = Camera3D.PROJECTION_ORTHOGONAL
	size = ortho_size
	_set_camera_transform()

func _process(delta: float) -> void:
	if shake_intensity > 0:
		shake_intensity = max(0, shake_intensity - shake_decay * delta)
	_handle_rotation(delta)
	_follow_target(delta)
	_update_shake(delta)

func _physics_process(delta: float) -> void:
	pass

func _follow_target(delta: float) -> void:
	if not target:
		return
	var target_pos = target.global_position
	var desired_pos = target_pos + Vector3(target_offset.x, height, target_offset.y)
	global_position = global_position.lerp(desired_pos, follow_speed * delta)

func _handle_rotation(delta: float) -> void:
	if is_rotating:
		current_rotation = lerp(current_rotation, target_rotation, rotation_speed * delta)
		if abs(current_rotation - target_rotation) < 0.01:
			current_rotation = target_rotation
			is_rotating = false
	_set_camera_transform()

func _set_camera_transform() -> void:
	var rad = deg_to_rad(tilt_angle)
	set_rotation(Vector3(rad, current_rotation, 0))

func rotate_camera(degrees: float) -> void:
	target_rotation = current_rotation + deg_to_rad(degrees)
	is_rotating = true

func zoom_in() -> void:
	ortho_size = max(zoom_min, ortho_size - zoom_speed)
	size = ortho_size

func zoom_out() -> void:
	ortho_size = min(zoom_max, ortho_size + zoom_speed)
	size = ortho_size

func set_zoom(level: float) -> void:
	ortho_size = clamp(level, zoom_min, zoom_max)
	size = ortho_size

func add_shake(amount: float) -> void:
	shake_intensity = min(shake_intensity + amount, 10.0)

func _update_shake(delta: float) -> void:
	if shake_intensity <= 0:
		return
	var shake = Vector3(
		randf_range(-shake_intensity, shake_intensity),
		randf_range(-shake_intensity, shake_intensity),
		randf_range(-shake_intensity, shake_intensity)
	) * 0.05
	global_position += shake

func set_target(new_target: Node3D) -> void:
	target = new_target
