class_name AudioManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")

@export var master_bus: String = "Master"
@export var music_bus: String = "Music"
@export var sfx_bus: String = "SFX"
@export var ambient_bus: String = "Ambient"
@export var voice_bus: String = "Voice"

var music_manager: Node
var sfx_manager: Node
var ambient_system: Node
var procedural_audio: Node

var audio_buses: Dictionary = {}
var is_initialized: bool = false

signal audio_initialized()
signal bus_volume_changed(bus_name: String, volume_db: float)

func _ready() -> void:
	_setup_buses()
	_initialize_managers()
	is_initialized = true
	audio_initialized.emit()

func _setup_buses() -> void:
	var bus_names = [master_bus, music_bus, sfx_bus, ambient_bus, voice_bus]
	for bus_name in bus_names:
		var bus_idx = AudioServer.get_bus_index(bus_name)
		if bus_idx < 0:
			bus_idx = AudioServer.add_bus()
			AudioServer.set_bus_name(bus_idx, bus_name)
		audio_buses[bus_name] = bus_idx

func _initialize_managers() -> void:
	music_manager = MusicManager.new()
	music_manager.name = "MusicManager"
	add_child(music_manager)
	
	sfx_manager = SFXManager.new()
	sfx_manager.name = "SFXManager"
	add_child(sfx_manager)
	
	ambient_system = AmbientSystem.new()
	ambient_system.name = "AmbientSystem"
	add_child(ambient_system)
	
	procedural_audio = ProceduralAudio.new()
	procedural_audio.name = "ProceduralAudio"
	add_child(procedural_audio)

func set_bus_volume(bus_name: String, volume_linear: float) -> void:
	var bus_idx = audio_buses.get(bus_name)
	if bus_idx == null:
		bus_idx = AudioServer.get_bus_index(bus_name)
		if bus_idx < 0:
			return
		audio_buses[bus_name] = bus_idx
	
	var volume_db = linear_to_db(max(0.001, volume_linear))
	AudioServer.set_bus_volume_db(bus_idx, volume_db)
	AudioServer.set_bus_mute(bus_idx, volume_linear <= 0)
	bus_volume_changed.emit(bus_name, volume_db)

func get_bus_volume(bus_name: String) -> float:
	var bus_idx = audio_buses.get(bus_name, AudioServer.get_bus_index(bus_name))
	if bus_idx < 0:
		return 0.0
	var volume_db = AudioServer.get_bus_volume_db(bus_idx)
	return db_to_linear(volume_db)

func get_bus_index(bus_name: String) -> int:
	return audio_buses.get(bus_name, AudioServer.get_bus_index(bus_name))

func play_music(track_id: String, fade_time: float = 1.0) -> void:
	if music_manager:
		music_manager.play_track(track_id, fade_time)

func play_sfx(sfx_id: String, position: Vector3 = Vector3.ZERO, use_3d: bool = false) -> void:
	if sfx_manager:
		sfx_manager.play(sfx_id, position, use_3d)

func play_ambient(ambient_id: String, fade_time: float = 1.0) -> void:
	if ambient_system:
		ambient_system.play_ambient(ambient_id, fade_time)

func set_region_music(region_name: String) -> void:
	if music_manager:
		music_manager.set_region_music(region_name)

func set_weather_state(weather: Globals.Weather) -> void:
	if ambient_system:
		ambient_system.set_weather_state(weather)

func set_combat_state(in_combat: bool) -> void:
	if music_manager:
		music_manager.set_combat_state(in_combat)

func play_footstep(surface_type: String = "grass", position: Vector3 = Vector3.ZERO) -> void:
	play_sfx("footstep_%s" % surface_type, position, true)

func play_impact(surface_type: String = "metal", position: Vector3 = Vector3.ZERO) -> void:
	play_sfx("impact_%s" % surface_type, position, true)

func play_ui_sfx(sfx_id: String) -> void:
	play_sfx("ui_%s" % sfx_id, Vector3.ZERO, false)

func play_voice_line(voice_id: String, npc_name: String = "") -> void:
	if not procedural_audio:
		return
	
	var audio_player = AudioStreamPlayer2D.new()
	var stream = procedural_audio.generate_beep(0.3, 440.0, 0.5)
	audio_player.stream = stream
	audio_player.bus = voice_bus
	add_child(audio_player)
	audio_player.play()

func load_music_from_file(path: String, track_id: String) -> void:
	if music_manager:
		music_manager.load_track(path, track_id)

func load_sfx_from_file(path: String, sfx_id: String) -> void:
	if sfx_manager:
		sfx_manager.load_sfx(path, sfx_id)

func save() -> Dictionary:
	return { volumes = {} }

func load_data(data: Dictionary) -> void {
	var volumes = data.get("volumes", {})
	for bus_name in volumes:
		set_bus_volume(bus_name, volumes[bus_name])
}

func _set_bus_volume(bus_name: String, volume_linear: float) -> void:
	var bus_idx = AudioServer.get_bus_index(bus_name)
	if bus_idx >= 0:
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(max(0.001, volume_linear)))
		bus_volume_changed.emit(bus_name, volume_linear)
