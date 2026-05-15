class_name AmbientSystem
extends Node
const Globals = preload("res://scripts/core/globals.gd")

@export var fade_duration: float = 2.0
@export var max_ambient_players: int = 4

class AmbientTrack:
	var id: String
	var stream: AudioStream
	var player: AudioStreamPlayer
	var region: String = ""
	var weather: int = -1
	var is_looping: bool = true
	var volume: float = 0.5

var ambient_tracks: Dictionary = {}  # id -> AmbientTrack
var active_tracks: Array = []
var current_region: String = ""
var current_weather: int = -1
var is_daytime: bool = true

func _ready() -> void:
	_generate_ambient_tracks()
	_prepare_players()

func _generate_ambient_tracks() -> void:
	var procedural = get_node_or_null("../ProceduralAudio")
	if not procedural:
		procedural = ProceduralAudio.new()
		add_child(procedural)
	
	var ambients = {
		"wind_light": { dur = 3.0, freq = 200, vol = 0.15 },
		"wind_strong": { dur = 4.0, freq = 100, vol = 0.25 },
		"rain_light": { dur = 3.0, freq = 400, vol = 0.2 },
		"rain_heavy": { dur = 3.0, freq = 200, vol = 0.35 },
		"thunder": { dur = 1.5, freq = 60, vol = 0.4 },
		"forest_birds": { dur = 4.0, freq = 2000, vol = 0.12 },
		"forest_insects": { dur = 3.0, freq = 4000, vol = 0.08 },
		"ocean_waves": { dur = 5.0, freq = 150, vol = 0.2 },
		"desert_wind": { dur = 4.0, freq = 250, vol = 0.2 },
		"cave_drip": { dur = 2.0, freq = 800, vol = 0.15 },
		"fire_campfire": { dur = 3.0, freq = 100, vol = 0.2 },
		"swamp_croak": { dur = 2.0, freq = 150, vol = 0.1 },
		"town_ambient": { dur = 4.0, freq = 500, vol = 0.15 },
		"tundra_wind": { dur = 4.0, freq = 120, vol = 0.25 },
		"volcanic_rumbles": { dur = 3.0, freq = 50, vol = 0.3 }
	}
	
	for amb_id in ambients:
		var def = ambients[amb_id]
		var stream = procedural.generate_ambient_track(def.dur, def.freq, false)
		if stream:
			var track = AmbientTrack.new()
			track.id = amb_id
			track.stream = stream
			track.volume = def.vol
			ambient_tracks[amb_id] = track

func _prepare_players() -> void:
	for i in range(max_ambient_players):
		var player = AudioStreamPlayer.new()
		player.bus = "Ambient"
		player.volume_db = -80
		player.finished.connect(_on_ambient_finished.bind(player))
		add_child(player)

func set_region(region_name: String) -> void:
	current_region = region_name
	_update_ambient()

func set_weather_state(weather: Globals.Weather) -> void:
	current_weather = weather
	_update_ambient()

func set_time_of_day(is_night: bool) -> void:
	is_daytime = not is_night
	_update_ambient()

func _update_ambient() -> void:
	# Clear current ambients
	_stop_all_ambients()
	
	# Get ambient tracks for current region
	var region_ambients = _get_region_ambients(current_region)
	for amb_id in region_ambients:
		_fade_in_ambient(amb_id)
	
	# Add weather ambients
	if current_weather >= 0:
		var weather_ambients = _get_weather_ambients(current_weather)
		for amb_id in weather_ambients:
			_fade_in_ambient(amb_id)

func _get_region_ambients(region: String) -> Array:
	match region.to_lower():
		"everbright fields", "ironhart town": return ["wind_light", "town_ambient"]
		"verdant forest": return ["wind_light", "forest_birds", "forest_insects"]
		"scorched desert": return ["desert_wind"]
		"frostpeak mountains": return ["tundra_wind"]
		"murkmire swamp": return ["swamp_croak", "wind_strong"]
		"ashlands": return ["volcanic_rumbles", "wind_strong"]
		"sunken shores": return ["ocean_waves", "wind_light"]
		"frozen tundra": return ["tundra_wind"]
		_: return ["wind_light"]

func _get_weather_ambients(weather: int) -> Array:
	match weather:
		Globals.Weather.RAIN: return ["rain_light"]
		Globals.Weather.STORM: return ["rain_heavy", "thunder"]
		Globals.Weather.SNOW: return ["wind_strong"]
		Globals.Weather.FOG: return ["wind_light"]
		_: return []

func play_ambient(ambient_id: String, fade_time: float = 1.0) -> void:
	_fade_in_ambient(ambient_id, fade_time)

func _fade_in_ambient(ambient_id: String, duration: float = -1.0) -> void:
	var track = ambient_tracks.get(ambient_id)
	if not track:
		return
	
	if track in active_tracks:
		return
	
	var player = _get_available_player()
	if not player:
		return
	
	player.stream = track.stream
	player.volume_db = -80
	player.play()
	
	active_tracks.append(track)
	
	var fade = duration if duration >= 0 else fade_duration
	var tween = create_tween()
	tween.tween_property(player, "volume_db", linear_to_db(track.volume), fade)

func _stop_all_ambients() -> void:
	for track in active_tracks:
		if track.player:
			var tween = create_tween()
			tween.tween_property(track.player, "volume_db", -80, fade_duration)
			tween.tween_callback(track.player.stop)
	active_tracks.clear()

func _get_available_player() -> AudioStreamPlayer:
	var players = get_children()
	for child in players:
		if child is AudioStreamPlayer and not child.playing:
			return child
	return null

func _on_ambient_finished(player: AudioStreamPlayer) -> void:
	# Re-loop ambient if it was active
	for track in active_tracks:
		if track.player == player:
			player.play()
			return
