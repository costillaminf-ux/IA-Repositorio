class_name BossTelegraph
extends Node3D

@export var telegraph_type: String = "line"  # line, circle, cone, cross, ring
@export var telegraph_color: Color = Color(1.0, 0.2, 0.0, 0.4)
@export var warning_time: float = 2.0
@export var telegraph_width: float = 2.0
@export var telegraph_length: float = 8.0
@export var telegraph_radius: float = 4.0
@export var telegraph_angle: float = 90.0
@export var pulse_speed: float = 4.0
@export var fade_out_on_trigger: bool = true
@export var fade_time: float = 0.3

var is_active: bool = false
var timer: float = 0.0
var triggered: bool = false
var telegraph_mesh: MeshInstance3D
var pulse_phase: float = 0.0

signal telegraph_triggered(telegraph: BossTelegraph)

func _ready() -> void:
	_create_telegraph_mesh()
	visible = false

func show_telegraph(position: Vector3, rotation_degrees: float = 0.0) -> void:
	global_position = position
	rotation.y = deg_to_rad(rotation_degrees)
	timer = warning_time
	triggered = false
	is_active = true
	visible = true
	pulse_phase = 0.0

func _process(delta: float) -> void:
	if not is_active:
		return
	
	pulse_phase += delta * pulse_speed
	_update_pulse()
	
	timer -= delta
	if timer <= 0 and not triggered:
		_trigger()
	if triggered and fade_out_on_trigger:
		_fade_out(delta)
		if get_modulate_alpha() <= 0:
			is_active = false
			visible = false

func _create_telegraph_mesh() -> void:
	telegraph_mesh = MeshInstance3D.new()
	var mat = StandardMaterial3D.new()
	mat.albedo_color = telegraph_color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	
	match telegraph_type:
		"line":
			var box = BoxMesh.new()
			box.size = Vector3(telegraph_width, 0.02, telegraph_length)
			telegraph_mesh.mesh = box
		"circle":
			var cylinder = CylinderMesh.new()
			cylinder.top_radius = telegraph_radius
			cylinder.bottom_radius = telegraph_radius
			cylinder.height = 0.02
			telegraph_mesh.mesh = cylinder
		"cone":
			var mesh = ArrayMesh.new()
			var st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var angle_rad = deg_to_rad(telegraph_angle)
			var segments = 16
			for i in range(segments):
				var a1 = -angle_rad / 2.0 + (i / float(segments)) * angle_rad
				var a2 = -angle_rad / 2.0 + ((i + 1) / float(segments)) * angle_rad
				var p0 = Vector3(0, 0, 0)
				var p1 = Vector3(sin(a1) * telegraph_length, 0, cos(a1) * telegraph_length)
				var p2 = Vector3(sin(a2) * telegraph_length, 0, cos(a2) * telegraph_length)
				st.add_vertex(p0)
				st.add_vertex(p1)
				st.add_vertex(p2)
			mesh = st.commit()
			telegraph_mesh.mesh = mesh
		"cross":
			var combined = ArrayMesh.new()
			var st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var half_w = telegraph_width / 2.0
			var half_l = telegraph_length / 2.0
			# Horizontal bar
			st.add_vertex(Vector3(-half_l, 0, -half_w))
			st.add_vertex(Vector3(half_l, 0, -half_w))
			st.add_vertex(Vector3(half_l, 0, half_w))
			st.add_vertex(Vector3(-half_l, 0, -half_w))
			st.add_vertex(Vector3(half_l, 0, half_w))
			st.add_vertex(Vector3(-half_l, 0, half_w))
			# Vertical bar
			st.add_vertex(Vector3(-half_w, 0, -half_l))
			st.add_vertex(Vector3(half_w, 0, -half_l))
			st.add_vertex(Vector3(half_w, 0, half_l))
			st.add_vertex(Vector3(-half_w, 0, -half_l))
			st.add_vertex(Vector3(half_w, 0, half_l))
			st.add_vertex(Vector3(-half_w, 0, half_l))
			combined = st.commit()
			telegraph_mesh.mesh = combined
		"ring":
			var torus = TorusMesh.new()
			torus.inner_radius = telegraph_radius - 0.3
			torus.outer_radius = telegraph_radius + 0.3
			torus.rings = 32
			torus.ring_segments = 8
			telegraph_mesh.mesh = torus
	
	telegraph_mesh.material_override = mat
	add_child(telegraph_mesh)

func _update_pulse() -> void:
	if not telegraph_mesh:
		return
	var alpha = telegraph_color.a * (0.5 + 0.5 * sin(pulse_phase))
	var mat = telegraph_mesh.material_override
	if mat:
		var color = mat.albedo_color
		color.a = alpha
		mat.albedo_color = color

func _trigger() -> void:
	triggered = true
	telegraph_triggered.emit(self)

func _fade_out(delta: float) -> void:
	if not telegraph_mesh:
		return
	var mat = telegraph_mesh.material_override
	if mat:
		var color = mat.albedo_color
		color.a -= delta / fade_time
		if color.a < 0:
			color.a = 0
		mat.albedo_color = color

func get_modulate_alpha() -> float:
	if not telegraph_mesh:
		return 0
	var mat = telegraph_mesh.material_override
	return mat.albedo_color.a if mat else 0

func get_telegraph_type() -> String:
	return telegraph_type

func get_warning_time() -> float:
	return warning_time

func get_telegraph_radius() -> float:
	match telegraph_type:
		"circle": return telegraph_radius
		"line": return telegraph_length / 2.0
		"cone": return telegraph_length
		"ring": return telegraph_radius
	return 1.0

static func create_telegraph(type: String, pos: Vector3, rot: float = 0.0, 
							color: Color = Color(1.0, 0.2, 0.0, 0.4), 
							warning_time: float = 2.0) -> BossTelegraph:
	var telegraph = BossTelegraph.new()
	telegraph.telegraph_type = type
	telegraph.telegraph_color = color
	telegraph.warning_time = warning_time
	return telegraph
