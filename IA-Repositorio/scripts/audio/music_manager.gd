class_name MusicManager
extends Node

@export var crossfade_duration: float = 1.5
@export var combat_transition_speed: float = 0.8
@export var default_volume: float = 0.7

var current_track: AudioStreamPlayer = null
var previous_track: AudioStreamPlayer = null
var queued_track: String = ""
var is_transitioning: bool = false
var is_in_combat: bool = false
var current_region: String = ""
var combat_music_active: bool = false
var tracks: Dictionary = {}  # track_id -> AudioStream

var region_music: Dictionary = {
	everbright_fields = "music_everbright",
	ironhart_town = "music_town",
	verdant_forest = "music_forest",
	scorched_desert = "music_desert",
	frostpeak_mountains = "music_frostpeak",
	murkmire_swamp = "music_swamp",
	ashlands = "music_ashlands",
	sunken_shores = "music_ocean",
	frozen_tundra = "music_tundra"
}

var combat_music: String = "music_combat"
var boss_music: String = "music_boss"
var dungeon_music: String = "music_dungeon"
var menu_music: String = "music_menu"

signal music_changed(old_track: String, new_track: String)
signal combat_music_toggled(active: bool)

func _ready() -> void:
	_generate_placeholder_tracks()

func _generate_placeholder_tracks() -> void:
	var procedural = get_node_or_null("../ProceduralAudio")
	if not procedural:
		procedural = ProceduralAudio.new()
		add_child(procedural)
	
	var track_list = [
		"music_menu", "music_everbright", "music_town", "music_forest",
		"music_desert", "music_frostpeak", "music_swamp", "music_ashlands",
		"music_ocean", "music_tundra", "music_combat", "music_boss",
		"music_dungeon", "music_dungeon_boss"
	]
	
	for track_id in track_list:
		var stream = _generate_track_for_type(track_id)
		if stream:
			tracks[track_id] = stream

func _generate_track_for_type(track_id: String) -> AudioStream:
	var procedural = get_node_or_null("../ProceduralAudio")
	if not procedural:
		return null
	
	var duration = 8.0
	var base_freq = 220.0
	
	match track_id:
		"music_menu": base_freq = 261.63; duration = 12.0
		"music_everbright": base_freq = 293.66; duration = 10.0
		"music_town": base_freq = 349.23; duration = 10.0
		"music_forest": base_freq = 392.00; duration = 12.0
		"music_desert": base_freq = 220.00; duration = 10.0
		"music_frostpeak": base_freq = 174.61; duration = 10.0
		"music_swamp": base_freq = 185.00; duration = 10.0
		"music_ashlands": base_freq = 207.65; duration = 10.0
		"music_ocean": base_freq = 261.63; duration = 12.0
		"music_tundra": base_freq = 164.81; duration = 10.0
		"music_combat": base_freq = 440.00; duration = 8.0
		"music_boss": base_freq = 523.25; duration = 10.0
		"music_dungeon": base_freq = 196.00; duration = 10.0
		"music_dungeon_boss": base_freq = 466.16; duration = 10.0
	
	return procedural.generate_ambient_track(duration, base_freq, track_id.contains("combat") or track_id.contains("boss"))

func play_track(track_id: String, fade_time: float = 1.0) -> void:
	var stream = tracks.get(track_id)
	if not stream:
		return
	
	crossfade_duration = fade_time
	_is_transitioning = true
	queued_track = track_id
	
	var old_track = current_track
	
	# Create new player
	var new_player = AudioStreamPlayer.new()
	new_player.stream = stream
	new_player.bus = "Music"
	new_player.volume_db = -80
	add_child(new_player)
	new_player.play()
	
	# Fade out old, fade in new
	if old_track:
		var tween_old = create_tween()
		tween_old.tween_property(old_track, "volume_db", -80, fade_time)
		tween_old.tween_callback(old_track.queue_free)
	
	var tween_new = create_tween()
	tween_new.tween_property(new_player, "volume_db", linear_to_db(default_volume), fade_time)
	tween_new.tween_callback(_on_transition_complete.bind(track_id, old_track))
	
	current_track = new_player
	if previous_track:
		previous_track = old_track
	
	music_changed.emit(old_track, track_id)

func _on_transition_complete(track_id: String, old_track: AudioStreamPlayer) -> void:
	is_transitioning = false
	if old_track and old_track != current_track:
		old_track.stop()
		old_track.queue_free()

func set_region_music(region_name: String) -> void:
	current_region = region_name
	var track_id = region_music.get(region_name.to_lower().replace(" ", "_"), "music_everbright")
	
	if is_in_combat:
		return
	
	play_track(track_id, crossfade_duration)

func set_combat_state(in_combat: bool) -> void:
	if in_combat == is_in_combat:
		return
	
	is_in_combat = in_combat
	
	if in_combat:
		combat_music_active = true
		play_track(combat_music, combat_transition_speed)
	else:
		combat_music_active = false
		# Return to region music
		if current_region != "":
			call_deferred("_return_to_region_music")
	
	combat_music_toggled.emit(in_combat)

func _return_to_region_music() -> void:
	var track_id = region_music.get(current_region.to_lower().replace(" ", "_"), "music_everbright")
	play_track(track_id, crossfade_duration)

func play_boss_music() -> void:
	is_in_combat = true
	combat_music_active = true
	play_track(boss_music, combat_transition_speed)

func play_dungeon_music(is_boss_room: bool = false) -> void:
	if is_boss_room:
		play_track("music_dungeon_boss", crossfade_duration)
	else:
		play_track(dungeon_music, crossfade_duration)

func play_menu_music() -> void:
	play_track(menu_music, 2.0)

func stop_music(fade_time: float = 1.0) -> void:
	if current_track:
		var tween = create_tween()
		tween.tween_property(current_track, "volume_db", -80, fade_time)
		tween.tween_callback(current_track.stop)
		tween.tween_callback(current_track.queue_free)
		current_track = null
		is_transitioning = false

func load_track(path: String, track_id: String) -> void:
	var resource = ResourceLoader.load(path)
	if resource and resource is AudioStream:
		tracks[track_id] = resource

func is_playing() -> bool:
	return current_track != null and current_track.playing

func get_current_track_id() -> String:
	return queued_track if is_transitioning else ""

func get_current_track_name() -> String:
	return queued_track.capitalize().replace("_", " ") if queued_track != "" else "None"
