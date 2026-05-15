class_name WeatherSystem
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var current_weather: Globals.Weather = Globals.Weather.CLEAR
@export var transition_duration: float = 5.0
@export var rain_particle_count: int = 5000
@export var snow_particle_count: int = 3000
@export var fog_density_clear: float = 0.001
@export var fog_density_rain: float = 0.015
@export var fog_density_storm: float = 0.025
@export var fog_density_snow: float = 0.02
@export var fog_density_fog: float = 0.04

var rain_system: GPUParticles3D
var snow_system: GPUParticles3D
var world_env: WorldEnvironment
var target_weather: Globals.Weather = Globals.Weather.CLEAR
var transition_progress: float = 1.0
var weather_timer: float = 0.0
var min_weather_duration: float = 60.0
var max_weather_duration: float = 300.0

signal weather_changed(old_weather: Globals.Weather, new_weather: Globals.Weather)

func _ready() -> void:
	rain_system = $Rain
	snow_system = $Snow
	world_env = $WorldEnvironment
	_setup_particles()
	_apply_weather(current_weather)
	weather_timer = randf_range(min_weather_duration, max_weather_duration)

func _process(delta: float) -> void:
	weather_timer -= delta
	if weather_timer <= 0 and transition_progress >= 1.0:
		_change_weather()
	if transition_progress < 1.0:
		transition_progress = min(1.0, transition_progress + delta / transition_duration)
		_lerp_weather()
	_particle_emission(delta)

func _setup_particles() -> void:
	if rain_system:
		rain_system.amount = rain_particle_count
		rain_system.lifetime = 3.0
		rain_system.one_shot = false
		rain_system.emitting = false
		var rain_mat = ParticleProcessMaterial.new()
		rain_mat.velocity_min = Vector3(-2, -15, -2)
		rain_mat.velocity_max = Vector3(2, -25, 2)
		rain_mat.gravity = Vector3.ZERO
		rain_mat.color = Color(0.7, 0.75, 0.85, 0.4)
		rain_mat.scale_min = 0.1
		rain_mat.scale_max = 0.3
		rain_system.process_material = rain_mat
	if snow_system:
		snow_system.amount = snow_particle_count
		snow_system.lifetime = 6.0
		snow_system.one_shot = false
		snow_system.emitting = false
		var snow_mat = ParticleProcessMaterial.new()
		snow_mat.velocity_min = Vector3(-1, -2, -1)
		snow_mat.velocity_max = Vector3(1, -5, 1)
		snow_mat.gravity = Vector3.ZERO
		snow_mat.color = Color.WHITE
		snow_mat.scale_min = 0.05
		snow_mat.scale_max = 0.15
		snow_system.process_material = snow_mat

func _change_weather() -> void:
	var old = current_weather
	var possible = [Globals.Weather.CLEAR, Globals.Weather.CLOUDY, Globals.Weather.RAIN, Globals.Weather.FOG]
	if randi() % 10 == 0:
		possible.append(Globals.Weather.STORM)
	if randi() % 15 == 0:
		possible.append(Globals.Weather.SNOW)
	target_weather = possible[randi() % len(possible)]
	transition_progress = 0.0
	weather_timer = randf_range(min_weather_duration, max_weather_duration)

func _apply_weather(weather: Globals.Weather) -> void:
	var env = world_env.environment
	match weather:
		Globals.Weather.CLEAR:
			env.fog_density = fog_density_clear
			rain_system.emitting = false
			snow_system.emitting = false
		Globals.Weather.CLOUDY:
			env.fog_density = fog_density_clear * 2
			rain_system.emitting = false
			snow_system.emitting = false
		Globals.Weather.RAIN:
			env.fog_density = fog_density_rain
			rain_system.emitting = true
			snow_system.emitting = false
		Globals.Weather.STORM:
			env.fog_density = fog_density_storm
			rain_system.emitting = true
			snow_system.emitting = false
			rain_system.amount = rain_particle_count * 2
		Globals.Weather.SNOW:
			env.fog_density = fog_density_snow
			rain_system.emitting = false
			snow_system.emitting = true
		Globals.Weather.FOG:
			env.fog_density = fog_density_fog
			rain_system.emitting = false
			snow_system.emitting = false

func _lerp_weather() -> void:
	var env = world_env.environment
	var current_density = _fog_for_weather(current_weather)
	var target_density = _fog_for_weather(target_weather)
	env.fog_density = lerp(current_density, target_density, transition_progress)
	if transition_progress >= 1.0:
		weather_changed.emit(current_weather, target_weather)
		current_weather = target_weather

func _fog_for_weather(weather: Globals.Weather) -> float:
	match weather:
		Globals.Weather.CLEAR: return fog_density_clear
		Globals.Weather.CLOUDY: return fog_density_clear * 2
		Globals.Weather.RAIN: return fog_density_rain
		Globals.Weather.STORM: return fog_density_storm
		Globals.Weather.SNOW: return fog_density_snow
		Globals.Weather.FOG: return fog_density_fog
	return fog_density_clear

func _particle_emission(delta: float) -> void:
	pass

func set_weather(weather: Globals.Weather, instant: bool = false) -> void:
	var old = current_weather
	target_weather = weather
	if instant:
		current_weather = weather
		_apply_weather(weather)
		transition_progress = 1.0
	else:
		transition_progress = 0.0
	weather_changed.emit(old, weather)
