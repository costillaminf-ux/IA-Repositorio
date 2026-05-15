class_name DayNightCycle
extends Node3D

@export var cycle_duration: float = 1200.0
@export var current_time: float = 0.0
@export var time_scale: float = 1.0
@export var sun_angle_min: float = -30.0
@export var sun_angle_max: float = 30.0

var sun: DirectionalLight3D
var moon: DirectionalLight3D
var world_environment: WorldEnvironment
var fog_volume: FogVolume

var is_night: bool = false
var current_hour: int = 0
var current_minute: int = 0

signal time_changed(hour: int, minute: int, is_night: bool)
signal day_started()
signal night_started()

func _ready() -> void:
	sun = $Sun
	moon = $Moon
	world_environment = $WorldEnvironment
	fog_volume = $FogVolume
	_update_cycle()

func _process(delta: float) -> void:
	current_time += delta * time_scale
	if current_time >= cycle_duration:
		current_time = 0.0
	_update_cycle()

func _update_cycle() -> void:
	var progress = current_time / cycle_duration
	var total_minutes = int(progress * 24 * 60)
	current_hour = total_minutes / 60
	current_minute = total_minutes % 60
	
	var was_night = is_night
	is_night = current_hour < 6 or current_hour >= 20
	
	var angle = lerp(sun_angle_min, sun_angle_max, _day_progress())
	sun.rotation.x = deg_to_rad(angle)
	moon.rotation.x = deg_to_rad(angle + 180)
	
	var day_factor = _day_factor()
	_sun_color(day_factor)
	_ambient_light(day_factor)
	_fog_settings(day_factor)
	
	time_changed.emit(current_hour, current_minute, is_night)
	if is_night and not was_night:
		night_started.emit()
	elif not is_night and was_night:
		day_started.emit()

func _day_progress() -> float:
	if current_hour < 6: return 0.0
	if current_hour < 12: return (current_hour - 6 + current_minute / 60.0) / 6.0
	if current_hour < 18: return 1.0 - (current_hour - 12 + current_minute / 60.0) / 6.0
	return 0.0

func _day_factor() -> float:
	if current_hour < 6: return 0.1
	if current_hour < 8: return lerp(0.1, 1.0, (current_hour - 6 + current_minute / 60.0) / 2.0)
	if current_hour < 18: return 1.0
	if current_hour < 20: return lerp(1.0, 0.1, (current_hour - 18 + current_minute / 60.0) / 2.0)
	return 0.1

func _sun_color(day_factor: float) -> void:
	var color = Color.WHITE.lerp(Color(1.0, 0.6, 0.2), 1.0 - day_factor)
	sun.light_color = color
	sun.light_energy = lerp(0.3, 1.2, day_factor)

func _ambient_light(day_factor: float) -> void:
	var env = world_environment.environment
	var ambient = Color(0.1, 0.1, 0.15).lerp(Color(0.4, 0.45, 0.5), day_factor)
	env.ambient_light_color = ambient
	env.ambient_light_energy = lerp(0.1, 0.6, day_factor)
	moon.light_energy = lerp(0.5, 0.0, day_factor)

func _fog_settings(day_factor: float) -> void:
	var env = world_environment.environment
	var fog_color = Color(0.02, 0.02, 0.05).lerp(Color(0.6, 0.65, 0.7), day_factor)
	env.fog_light_color = fog_color
	env.fog_density = lerp(0.015, 0.005, day_factor)
	if fog_volume:
		fog_volume.material.set_shader_parameter("fog_color", fog_color)
		fog_volume.material.set_shader_parameter("density", lerp(0.02, 0.008, day_factor))

func get_time_of_day() -> String:
	var am_pm = "AM" if current_hour < 12 else "PM"
	var h = current_hour % 12
	if h == 0: h = 12
	return "%02d:%02d %s" % [h, current_minute, am_pm]

func set_time(hour: int, minute: int) -> void:
	var progress = (hour * 60 + minute) / (24.0 * 60.0)
	current_time = progress * cycle_duration
