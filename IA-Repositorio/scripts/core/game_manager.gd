class_name GameManager
extends Node

enum GameState { MENU, LOADING, PLAYING, PAUSED, CUTSCENE }

var current_state: GameState = GameState.MENU
var game_time: float = 0.0
var is_paused: bool = false
var save_slot: int = 0

signal game_state_changed(old_state: GameState, new_state: GameState)
signal game_saved(slot: int)
signal game_loaded(slot: int)

func _ready() -> void:
	process_mode = ProcessMode.PROCESS_MODE_ALWAYS

func _process(delta: float) -> void:
	if current_state == GameState.PLAYING:
		game_time += delta

func change_state(new_state: GameState) -> void:
	var old = current_state
	current_state = new_state
	game_state_changed.emit(old, new_state)
	match new_state:
		GameState.PAUSED:
			Engine.time_scale = 0.0
			is_paused = true
		GameState.PLAYING:
			Engine.time_scale = 1.0
			is_paused = false

func save_game(slot: int = 0) -> void:
	save_slot = slot
	var data = {
		player = _save_player(),
		game_time = game_time,
		timestamp = Time.get_unix_time_from_system()
	}
	var file = FileAccess.open("user://save_%d.dat" % slot, FileAccess.WRITE)
	if file:
		file.store_var(data)
		file.close()
		game_saved.emit(slot)

func load_game(slot: int = 0) -> void:
	save_slot = slot
	var file = FileAccess.open("user://save_%d.dat" % slot, FileAccess.READ)
	if not file:
		push_error("Save file not found: save_%d.dat" % slot)
		return
	var data = file.get_var()
	file.close()
	_load_player(data.get("player", {}))
	game_time = data.get("game_time", 0.0)
	game_loaded.emit(slot)

func _save_player() -> Dictionary:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return {}
	var data = {}
	if player.has_node("AttributeSystem"):
		data.attributes = player.get_node("AttributeSystem").save()
	if player.has_node("SkillTree"):
		data.skills = player.get_node("SkillTree").save()
	if player.has_node("InventorySystem"):
		data.inventory = player.get_node("InventorySystem").save()
	if player.has_node("ProfessionSystem"):
		data.professions = player.get_node("ProfessionSystem").save()
	data.position = [player.global_position.x, player.global_position.y, player.global_position.z]
	data.name = player.player_name
	return data

func _load_player(data: Dictionary) -> void:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return
	if data.has("attributes") and player.has_node("AttributeSystem"):
		player.get_node("AttributeSystem").load_data(data.attributes)
	if data.has("skills") and player.has_node("SkillTree"):
		player.get_node("SkillTree").load_data(data.skills)
	if data.has("inventory") and player.has_node("InventorySystem"):
		player.get_node("InventorySystem").load_data(data.inventory)
	if data.has("professions") and player.has_node("ProfessionSystem"):
		player.get_node("ProfessionSystem").load_data(data.professions)
	if data.has("position"):
		var pos = data.position
		player.global_position = Vector3(pos[0], pos[1], pos[2])
	if data.has("name"):
		player.player_name = data.name

func has_save(slot: int = 0) -> bool:
	return FileAccess.file_exists("user://save_%d.dat" % slot)

func get_save_info(slot: int) -> Dictionary:
	var file = FileAccess.open("user://save_%d.dat" % slot, FileAccess.READ)
	if not file:
		return {}
	var data = file.get_var()
	file.close()
	return {
		game_time = data.get("game_time", 0),
		timestamp = data.get("timestamp", 0)
	}

func quit_game() -> void:
	get_tree().quit()
