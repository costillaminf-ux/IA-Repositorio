class_name SettingsMenu
extends Control

@export var video_tab: Panel
@export var audio_tab: Panel
@export var controls_tab: Panel

# Video
@export var resolution_option: OptionButton
@export var fullscreen_check: CheckBox
@export var vsync_option: OptionButton
@export var quality_option: OptionButton
@export var shadow_quality: OptionButton
@export var brightness_slider: HSlider
@export var glow_check: CheckBox
@export var bloom_check: CheckBox
@export var fog_check: CheckBox
@export var ssao_check: CheckBox

# Audio
@export var master_volume: HSlider
@export var music_volume: HSlider
@export var sfx_volume: HSlider
@export var ambient_volume: HSlider
@export var master_label: Label
@export var music_label: Label
@export var sfx_label: Label
@export var ambient_label: Label

# Controls
@export var keybind_container: VBoxContainer
@export var mouse_sensitivity: HSlider
@export var invert_y: CheckBox

var is_open: bool = false
var settings_data: Dictionary = {}
var keybinding_mode: bool = false
var current_key_action: String = ""

func _ready() -> void:
	hide()
	_connect_signals()
	_load_settings()

func _connect_signals() -> void:
	if resolution_option:
		resolution_option.item_selected.connect(_on_resolution_changed)
	if fullscreen_check:
		fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	if vsync_option:
		vsync_option.item_selected.connect(_on_vsync_changed)
	
	if master_volume:
		master_volume.value_changed.connect(_on_volume_changed.bind("master"))
	if music_volume:
		music_volume.value_changed.connect(_on_volume_changed.bind("music"))
	if sfx_volume:
		sfx_volume.value_changed.connect(_on_volume_changed.bind("sfx"))
	if ambient_volume:
		ambient_volume.value_changed.connect(_on_volume_changed.bind("ambient"))

func setup() -> void:
	_populate_resolutions()
	_load_settings()
	_apply_settings()
	
	if master_volume: master_volume.value = settings_data.get("master_volume", 0.8)
	if music_volume: music_volume.value = settings_data.get("music_volume", 0.7)
	if sfx_volume: sfx_volume.value = settings_data.get("sfx_volume", 0.9)
	if ambient_volume: ambient_volume.value = settings_data.get("ambient_volume", 0.5)
	if mouse_sensitivity: mouse_sensitivity.value = settings_data.get("mouse_sensitivity", 0.5)
	if invert_y: invert_y.button_pressed = settings_data.get("invert_y", false)

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		setup()

func _populate_resolutions() -> void:
	if not resolution_option:
		return
	resolution_option.clear()
	resolution_option.add_item("1920x1080")
	resolution_option.add_item("2560x1440")
	resolution_option.add_item("3840x2160")
	resolution_option.add_item("1366x768")
	resolution_option.add_item("1280x720")
	resolution_option.select(settings_data.get("resolution", 0))

func _on_resolution_changed(index: int) -> void:
	settings_data.resolution = index
	var res = _get_resolution(index)
	if res:
		get_window().size = res
	_save_settings()

func _get_resolution(index: int) -> Vector2i:
	match index:
		0: return Vector2i(1920, 1080)
		1: return Vector2i(2560, 1440)
		2: return Vector2i(3840, 2160)
		3: return Vector2i(1366, 768)
		4: return Vector2i(1280, 720)
	return Vector2i(1920, 1080)

func _on_fullscreen_toggled(toggled: bool) -> void:
	settings_data.fullscreen = toggled
	if toggled:
		get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	else:
		get_window().mode = Window.MODE_WINDOWED
	_save_settings()

func _on_vsync_changed(index: int) -> void:
	settings_data.vsync = index
	DisplayServer.window_set_vsync_mode(index)
	_save_settings()

func _on_volume_changed(value: float, bus: String) -> void:
	settings_data["%s_volume" % bus] = value
	
	var bus_index = AudioServer.get_bus_index(bus.capitalize())
	if bus_index < 0:
		bus_index = AudioServer.get_bus_index("Master")
	
	var db = linear_to_db(value)
	AudioServer.set_bus_volume_db(bus_index, db)
	AudioServer.set_bus_mute(bus_index, value <= 0)
	
	# Update label
	var label_map = { master = master_label, music = music_label, sfx = sfx_label, ambient = ambient_label }
	var label = label_map.get(bus)
	if label:
		label.text = "%d%%" % int(value * 100)
	
	_save_settings()

func _on_controls_changed() -> void:
	pass

func _on_reset_controls() -> void:
	settings_data.controls = {}
	_save_settings()

func _load_settings() -> void:
	var file = FileAccess.open("user://settings.cfg", FileAccess.READ)
	if file:
		settings_data = file.get_var()
		file.close()
	else:
		settings_data = {
			resolution = 0,
			fullscreen = true,
			vsync = 1,
			quality = 0,
			master_volume = 0.8,
			music_volume = 0.7,
			sfx_volume = 0.9,
			ambient_volume = 0.5,
			mouse_sensitivity = 0.5,
			invert_y = false
		}

func _save_settings() -> void:
	var file = FileAccess.open("user://settings.cfg", FileAccess.WRITE)
	if file:
		file.store_var(settings_data)
		file.close()

func _apply_settings() -> void:
	if settings_data.get("fullscreen", true):
		get_window().mode = Window.MODE_EXCLUSIVE_FULLSCREEN
	
	var res = _get_resolution(settings_data.get("resolution", 0))
	get_window().size = res
	
	DisplayServer.window_set_vsync_mode(settings_data.get("vsync", 1))

func get_setting(key: String, default_val: Variant = null) -> Variant:
	return settings_data.get(key, default_val)
