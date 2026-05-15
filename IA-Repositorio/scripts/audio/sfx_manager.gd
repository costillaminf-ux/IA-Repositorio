class_name SFXManager
extends Node

@export var max_2d_players: int = 16
@export var max_3d_players: int = 32
@export var default_volume: float = 0.8

var sfx_library: Dictionary = {}  # sfx_id -> AudioStream
var audio_2d_pool: Array = []
var audio_3d_pool: Array = []
var active_2d_players: Array = []
var active_3d_players: Array = []

func _ready() -> void:
	_generate_placeholder_sfx()
	_prepare_pools()

func _generate_placeholder_sfx() -> void:
	var procedural = get_node_or_null("../ProceduralAudio")
	if not procedural:
		procedural = ProceduralAudio.new()
		add_child(procedural)
	
	var sfx_defs = {
		# UI sounds
		"ui_click": { type = "beep", freq = 800, dur = 0.05, vol = 0.3 },
		"ui_hover": { type = "beep", freq = 600, dur = 0.03, vol = 0.2 },
		"ui_error": { type = "beep", freq = 200, dur = 0.3, vol = 0.4 },
		"ui_success": { type = "beep", freq = 1200, dur = 0.15, vol = 0.4 },
		"ui_open": { type = "sweep", freq_start = 400, freq_end = 800, dur = 0.2, vol = 0.3 },
		"ui_close": { type = "sweep", freq_start = 800, freq_end = 400, dur = 0.15, vol = 0.3 },
		"ui_notification": { type = "beep", freq = 1000, dur = 0.1, vol = 0.4 },
		
		# Footsteps
		"footstep_grass": { type = "noise", dur = 0.1, vol = 0.2 },
		"footstep_stone": { type = "beep", freq = 150, dur = 0.08, vol = 0.3 },
		"footstep_wood": { type = "beep", freq = 300, dur = 0.06, vol = 0.25 },
		"footstep_sand": { type = "noise", dur = 0.12, vol = 0.15 },
		"footstep_snow": { type = "noise", dur = 0.15, vol = 0.12 },
		"footstep_water": { type = "sweep", freq_start = 200, freq_end = 100, dur = 0.15, vol = 0.2 },
		
		# Weapon sounds
		"sword_swing": { type = "sweep", freq_start = 200, freq_end = 800, dur = 0.15, vol = 0.3 },
		"sword_hit": { type = "beep", freq = 400, dur = 0.1, vol = 0.4 },
		"axe_swing": { type = "sweep", freq_start = 150, freq_end = 600, dur = 0.2, vol = 0.35 },
		"bow_shoot": { type = "beep", freq = 500, dur = 0.05, vol = 0.25 },
		"bow_hit": { type = "beep", freq = 300, dur = 0.08, vol = 0.3 },
		"staff_cast": { type = "sweep", freq_start = 400, freq_end = 1200, dur = 0.3, vol = 0.3 },
		"shield_block": { type = "beep", freq = 100, dur = 0.15, vol = 0.5 },
		
		# Magic sounds
		"magic_fire": { type = "noise", dur = 0.5, vol = 0.3 },
		"magic_ice": { type = "sweep", freq_start = 800, freq_end = 200, dur = 0.4, vol = 0.3 },
		"magic_lightning": { type = "beep", freq = 100, dur = 0.05, vol = 0.5 },
		"magic_heal": { type = "sweep", freq_start = 500, freq_end = 1000, dur = 0.5, vol = 0.3 },
		"magic_arcane": { type = "beep", freq = 1500, dur = 0.3, vol = 0.3 },
		"magic_explosion": { type = "noise", dur = 0.4, vol = 0.5 },
		
		# Combat sounds
		"combat_hit": { type = "beep", freq = 250, dur = 0.08, vol = 0.4 },
		"combat_crit": { type = "beep", freq = 1000, dur = 0.15, vol = 0.5 },
		"combat_dodge": { type = "sweep", freq_start = 600, freq_end = 1200, dur = 0.1, vol = 0.3 },
		"combat_death": { type = "sweep", freq_start = 400, freq_end = 50, dur = 0.5, vol = 0.4 },
		"combat_levelup": { type = "sweep", freq_start = 400, freq_end = 1600, dur = 0.6, vol = 0.5 },
		
		# Enemy sounds
		"enemy_aggro": { type = "beep", freq = 200, dur = 0.2, vol = 0.3 },
		"enemy_death": { type = "sweep", freq_start = 300, freq_end = 50, dur = 0.3, vol = 0.3 },
		"enemy_hit": { type = "beep", freq = 150, dur = 0.08, vol = 0.3 },
		"boss_roar": { type = "noise", dur = 1.0, vol = 0.6 },
		"boss_phase": { type = "beep", freq = 800, dur = 0.5, vol = 0.5 },
		
		# Interactive sounds
		"chest_open": { type = "sweep", freq_start = 200, freq_end = 600, dur = 0.3, vol = 0.3 },
		"door_open": { type = "sweep", freq_start = 100, freq_end = 300, dur = 0.4, vol = 0.3 },
		"door_close": { type = "sweep", freq_start = 300, freq_end = 100, dur = 0.3, vol = 0.3 },
		"pickup_item": { type = "beep", freq = 1000, dur = 0.1, vol = 0.3 },
		"drop_item": { type = "beep", freq = 400, dur = 0.08, vol = 0.25 },
		"craft_success": { type = "sweep", freq_start = 400, freq_end = 1200, dur = 0.4, vol = 0.4 },
		"craft_fail": { type = "beep", freq = 200, dur = 0.3, vol = 0.3 },
		"teleport": { type = "sweep", freq_start = 300, freq_end = 1500, dur = 0.5, vol = 0.3 },
		"quest_complete": { type = "sweep", freq_start = 500, freq_end = 1500, dur = 0.6, vol = 0.5 },
		"quest_accept": { type = "beep", freq = 800, dur = 0.2, vol = 0.3 },
		
		# Ambient interaction
		"water_splash": { type = "noise", dur = 0.3, vol = 0.25 },
		"fire_crackle": { type = "noise", dur = 0.5, vol = 0.2 }
	}
	
	for sfx_id in sfx_defs:
		var def = sfx_defs[sfx_id]
		var stream = procedural.generate_sfx(def.type, def)
		if stream:
			sfx_library[sfx_id] = stream

func _prepare_pools() -> void:
	for i in range(max_2d_players):
		var player = AudioStreamPlayer2D.new()
		player.bus = "SFX"
		player.volume_db = linear_to_db(default_volume)
		add_child(player)
		audio_2d_pool.append(player)
		player.finished.connect(_on_2d_finished.bind(player))
	
	for i in range(max_3d_players):
		var player = AudioStreamPlayer3D.new()
		player.bus = "SFX"
		player.volume_db = linear_to_db(default_volume)
		add_child(player)
		audio_3d_pool.append(player)
		player.finished.connect(_on_3d_finished.bind(player))

func play(sfx_id: String, position: Vector3 = Vector3.ZERO, use_3d: bool = false) -> void:
	var stream = sfx_library.get(sfx_id)
	if not stream:
		return
	
	if use_3d:
		_play_3d(sfx_id, stream, position)
	else:
		_play_2d(sfx_id, stream)

func _play_2d(sfx_id: String, stream: AudioStream) -> void:
	var player = _get_available_2d_player()
	if not player:
		return
	
	player.stream = stream
	player.play()

func _play_3d(sfx_id: String, stream: AudioStream, position: Vector3) -> void:
	var player = _get_available_3d_player()
	if not player:
		return
	
	player.stream = stream
	player.global_position = position
	player.play()

func _get_available_2d_player() -> AudioStreamPlayer2D:
	for player in audio_2d_pool:
		if not player.playing:
			return player
	return null

func _get_available_3d_player() -> AudioStreamPlayer3D:
	for player in audio_3d_pool:
		if not player.playing:
			return player
	return null

func _on_2d_finished(player: AudioStreamPlayer2D) -> void:
	player.stream = null

func _on_3d_finished(player: AudioStreamPlayer3D) -> void:
	player.stream = null

func load_sfx(path: String, sfx_id: String) -> void:
	var resource = ResourceLoader.load(path)
	if resource and resource is AudioStream:
		sfx_library[sfx_id] = resource

func has_sfx(sfx_id: String) -> bool:
	return sfx_library.has(sfx_id)

func get_sfx_count() -> int:
	return sfx_library.size()
