class_name PerformanceManager
extends Node

@export var target_fps: int = 60
@export var enable_lod: bool = true
@export var lod_distances: Array = [10.0, 25.0, 50.0, 100.0]
@export var enable_frustum_culling: bool = true
@export var enable_occlusion_culling: bool = true
@export var enable_gpu_instancing: bool = true
@export var dynamic_resolution: bool = false
@export var resolution_scale_min: float = 0.5
@export var resolution_scale_max: float = 1.0
@export var vsync_mode: int = DisplayServer.VSYNC_ENABLED

var fps_history: Array = []
var frame_times: Array = []
var average_fps: float = 0.0
var is_performance_mode: bool = false
var lod_registry: Dictionary = {}  # node_path -> [lod_meshes]
var chunk_manager: Node = null

signal performance_mode_changed(active: bool)
signal fps_dropped(fps: float, threshold: int)
signal lod_changed(node: Node, level: int)

func _ready() -> void:
	Engine.max_fps = target_fps
	DisplayServer.window_set_vsync_mode(vsync_mode)

func _process(delta: float) -> void:
	var fps = Engine.get_fps()
	fps_history.append(fps)
	if fps_history.size() > 60:
		fps_history.pop_front()
	
	average_fps = _average(fps_history)
	
	# Dynamic resolution scaling
	if dynamic_resolution:
		_adjust_resolution(fps)
	
	# LOD management
	if enable_lod:
		_update_lod()

func _physics_process(delta: float) -> void:
	if enable_frustum_culling:
		_update_frustum_culling()

func _adjust_resolution(current_fps: float) -> void:
	var target = target_fps
	if current_fps < target * 0.8:
		var scale = max(resolution_scale_min, get_viewport().scaling_3d_scale - 0.05)
		get_viewport().scaling_3d_scale = scale
	elif current_fps > target * 1.2 and get_viewport().scaling_3d_scale < resolution_scale_max:
		var scale = min(resolution_scale_max, get_viewport().scaling_3d_scale + 0.05)
		get_viewport().scaling_3d_scale = scale

func _update_lod() -> void:
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	
	for node_path in lod_registry:
		var node = get_node_or_null(node_path)
		if not node:
			continue
		
		var dist = camera.global_position.distance_to(node.global_position)
		var lod_level = _calculate_lod_level(dist)
		var meshes = lod_registry[node_path]
		
		if lod_level < meshes.size():
			var mesh_instance = node as MeshInstance3D
			if mesh_instance and meshes[lod_level] != null:
				mesh_instance.mesh = meshes[lod_level]
				lod_changed.emit(node, lod_level)

func _calculate_lod_level(distance: float) -> int:
	for i in range(lod_distances.size()):
		if distance < lod_distances[i]:
			return i
	return lod_distances.size() - 1

func register_lod(node_path: NodePath, lods: Array) -> void:
	lod_registry[node_path] = lods

func unregister_lod(node_path: NodePath) -> void:
	lod_registry.erase(node_path)

func _update_frustum_culling() -> void:
	var camera = get_viewport().get_camera_3d()
	if not camera:
		return
	
	var plane_count = 6
	var planes = []
	for i in range(plane_count):
		planes.append(camera.frustum[i])

func set_performance_mode(active: bool) -> void:
	is_performance_mode = active
	if active:
		Engine.max_fps = 30
		enable_lod = true
		enable_frustum_culling = true
		get_viewport().scaling_3d_scale = 0.75
	else:
		Engine.max_fps = target_fps
		get_viewport().scaling_3d_scale = 1.0
	
	performance_mode_changed.emit(active)

func set_target_fps(fps: int) -> void:
	target_fps = fps
	Engine.max_fps = fps if not is_performance_mode else min(fps, 30)

func set_shadow_quality(quality: int) -> void:
	match quality:
		0:  # Low
			RenderingServer.directional_shadow_atlas_size = 512
			RenderingServer.positional_shadow_atlas_size = 512
		1:  # Medium
			RenderingServer.directional_shadow_atlas_size = 1024
			RenderingServer.positional_shadow_atlas_size = 1024
		2:  # High
			RenderingServer.directional_shadow_atlas_size = 2048
			RenderingServer.positional_shadow_atlas_size = 2048
		3:  # Ultra
			RenderingServer.directional_shadow_atlas_size = 4096
			RenderingServer.positional_shadow_atlas_size = 4096

func set_texture_quality(quality: int) -> void:
	match quality:
		0:  # Quarter
			ProjectSettings.set_setting("rendering/textures/default_filters/anisotropic_filtering_level", 0)
		1:  # Half
			ProjectSettings.set_setting("rendering/textures/default_filters/anisotropic_filtering_level", 2)
		2:  # Full
			ProjectSettings.set_setting("rendering/textures/default_filters/anisotropic_filtering_level", 4)

func toggle_glow(active: bool) -> void:
	var env = get_viewport().get_environment()
	if env:
		env.glow_enabled = active

func toggle_volumetric_fog(active: bool) -> void:
	var env = get_viewport().get_environment()
	if env:
		env.volumetric_fog_enabled = active

func toggle_ssao(active: bool) -> void:
	var env = get_viewport().get_environment()
	if env:
		env.ssao_enabled = active

func get_performance_stats() -> Dictionary:
	return {
		fps = Engine.get_fps(),
		average_fps = average_fps,
		frame_time = 1000.0 / max(1, Engine.get_frames_per_second()),
		memory_mb = OS.get_static_memory_usage() / (1024 * 1024),
		objects = Performance.get_monitor(Performance.OBJECT_COUNT),
		nodes = Performance.get_monitor(Performance.NODE_COUNT),
		draw_calls = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		triangle_count = Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		vertices = Performance.get_monitor(Performance.RENDER_VERTICES_IN_FRAME)
	}

func _average(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sum = 0.0
	for v in values:
		sum += v
	return sum / values.size()
