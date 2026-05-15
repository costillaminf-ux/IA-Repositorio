class_name MainMenu
extends Control
const SettingsMenu = preload("res://scripts/ui/settings_menu.gd")
const GameManager = preload("res://scripts/core/game_manager.gd")

@export var settings_panel: SettingsMenu
@export var credits_panel: Panel

@onready var version_label: Label = $VersionLabel
@onready var press_any_key_label: Label = $PressAnyKeyLabel
@onready var main_panel: Panel = $MainPanel
@onready var load_panel: Panel = $LoadPanel
@onready var new_game_button: Button = $MainPanel/NewGame
@onready var load_game_button: Button = $MainPanel/LoadGame
@onready var settings_button: Button = $MainPanel/Settings
@onready var credits_button: Button = $MainPanel/Credits
@onready var quit_button: Button = $MainPanel/Quit

var state: String = "title"  # title, main, load, settings, credits
var show_title: bool = true
var title_timer: float = 0.0
var any_key_pressed: bool = false

func _ready() -> void:
	if version_label:
		version_label.text = "v%s" % ProjectSettings.get_setting("application/config/version", "0.1.0")
	
	_hide_all()
	if press_any_key_label:
		press_any_key_label.show()
	if main_panel:
		main_panel.hide()
	if load_panel:
		load_panel.hide()
	
	_connect_signals()

func _connect_signals() -> void:
	if new_game_button:
		new_game_button.pressed.connect(_on_new_game)
	if load_game_button:
		load_game_button.pressed.connect(_on_load_game)
	if settings_button:
		settings_button.pressed.connect(_on_settings)
	if credits_button:
		credits_button.pressed.connect(_on_credits)
	if quit_button:
		quit_button.pressed.connect(_on_quit)

func _process(delta: float) -> void:
	if state == "title" and not any_key_pressed:
		title_timer += delta
		if press_any_key_label:
			press_any_key_label.modulate.a = 0.3 + 0.7 * abs(sin(title_timer * 2.0))
		
		if Input.is_action_just_pressed("ui_accept") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			any_key_pressed = true
			_show_main_menu()

func _show_main_menu() -> void:
	state = "main"
	if press_any_key_label:
		press_any_key_label.hide()
	if main_panel:
		main_panel.show()

func _hide_all() -> void:
	if main_panel:
		main_panel.hide()
	if load_panel:
		load_panel.hide()
	if settings_panel:
		settings_panel.hide()
	if credits_panel:
		credits_panel.hide()

func _on_new_game() -> void:
	var game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.change_state(GameManager.GameState.LOADING)
	
	var character_creation = preload("res://scenes/ui/character_creation.tscn").instantiate()
	get_tree().root.add_child(character_creation)
	queue_free()

func _on_load_game() -> void:
	_hide_all()
	if load_panel:
		load_panel.show()
		_populate_saves()

func _populate_saves() -> void:
	if not load_panel:
		return
	
	var save_container = load_panel.get_node_or_null("SaveContainer")
	if not save_container:
		return
	
	for child in save_container.get_children():
		child.queue_free()
	
	var game_manager = get_node("/root/GameManager")
	if not game_manager:
		return
	
	for slot in range(3):
		var btn = Button.new()
		if game_manager.has_save(slot):
			var info = game_manager.get_save_info(slot)
			var time_str = _format_time(info.get("game_time", 0))
			btn.text = "Slot %d: %s" % [slot + 1, time_str]
			btn.pressed.connect(_on_load_slot.bind(slot))
		else:
			btn.text = "Slot %d: Empty" % [slot + 1]
		save_container.add_child(btn)

func _on_load_slot(slot: int) -> void:
	var game_manager = get_node("/root/GameManager")
	if game_manager:
		game_manager.load_game(slot)
		game_manager.change_state(GameManager.GameState.PLAYING)
	
	var world = preload("res://scenes/world/world.tscn").instantiate()
	get_tree().root.add_child(world)
	queue_free()

func _on_settings() -> void:
	_hide_all()
	if settings_panel:
		settings_panel.show()
		settings_panel.setup()

func _on_credits() -> void:
	_hide_all()
	if credits_panel:
		credits_panel.show()

func _on_quit() -> void:
	get_tree().quit()

func _on_back_to_menu() -> void:
	_hide_all()
	if main_panel:
		main_panel.show()

func _format_time(seconds: float) -> String:
	var h = int(seconds) / 3600
	var m = (int(seconds) % 3600) / 60
	var s = int(seconds) % 60
	return "%02d:%02d:%02d" % [h, m, s]
