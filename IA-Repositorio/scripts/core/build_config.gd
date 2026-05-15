class_name BuildConfig
extends Node
const Globals = preload("res://scripts/core/globals.gd")

@export var game_version: String = "0.1.0"
@export var build_number: int = 1
@export var is_dedicated_server: bool = false
@export var enable_steam: bool = false
@export var enable_analytics: bool = false
@export var build_target: String = "windows"  # windows, linux, macos, web

var export_presets: Dictionary = {
	windows = {
		name = "Windows Desktop",
		platform = "Windows",
		runnable = true,
		dedicated_server = false,
		extensions = ["exe"],
		icon = "res://icon.ico",
		dsapi = false
	},
	linux = {
		name = "Linux Desktop",
		platform = "Linux",
		runnable = true,
		dedicated_server = true,
		extensions = ["x86_64"],
		icon = "",
		dsapi = false
	},
	macos = {
		name = "macOS Desktop",
		platform = "macOS",
		runnable = true,
		dedicated_server = false,
		extensions = ["dmg"],
		icon = "",
		dsapi = false
	},
	web = {
		name = "Web (HTML5)",
		platform = "Web",
		runnable = false,
		dedicated_server = false,
		extensions = ["html", "pck"],
		icon = "",
		dsapi = false
	},
	server = {
		name = "Linux Dedicated Server",
		platform = "Linux",
		runnable = true,
		dedicated_server = true,
		extensions = ["x86_64"],
		icon = "",
		dsapi = false,
		headless = true
	}
}

signal build_started(target: String)
signal build_completed(target: String, path: String)
signal build_failed(target: String, error: String)
signal auto_update_available(version: String, download_url: String)

func _ready() -> void:
	if OS.has_feature("server"):
		is_dedicated_server = true
		_setup_dedicated_server()

func _setup_dedicated_server() -> void:
	Engine.max_fps = 0
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)
	
	var multiplayer_mgr = get_node("/root/MultiplayerManager")
	if multiplayer_mgr:
		multiplayer_mgr.start_server(34567, Globals.MAX_PLAYERS)
	
	# Disable rendering features
	get_viewport().disable_3d = true
	get_viewport().disable_2d = true

func export_game(target: String = "windows", output_path: String = "") -> void:
	var preset = export_presets.get(target)
	if not preset:
		build_failed.emit(target, "Unknown target: %s" % target)
		return
	
	build_started.emit(target)
	
	if output_path == "":
		output_path = "build/aetherbound_%s_%s" % [target, game_version]
	
	# Update version
	_update_version()
	
	var args = []
	args.append("--export")
	args.append(preset.name)
	args.append(output_path)
	
	var output = []
	var exit_code = OS.execute(OS.get_executable_path(), args, output)
	
	if exit_code == 0:
		var full_path = "%s.%s" % [output_path, preset.extensions[0]]
		build_completed.emit(target, full_path)
	else:
		build_failed.emit(target, "Export failed with code %d" % exit_code)

func export_dedicated_server(output_path: String = "") -> void:
	export_game("server", output_path)

func export_all_platforms() -> void:
	for target in export_presets:
		if target != "server":
			export_game(target)

func _update_version() -> void:
	ProjectSettings.set_setting("application/config/version", game_version)
	build_number += 1

func check_for_updates() -> void:
	# Placeholder - would check a remote server
	var current_version = game_version
	# Simulate: would compare with server version
	auto_update_available.emit("0.2.0", "https://aetherbound.game/download/latest")

func get_preset(target: String) -> Dictionary:
	return export_presets.get(target, {})

func get_available_targets() -> Array:
	return export_presets.keys()

func create_export_preset(target: String, name: String, platform: String) -> void:
	export_presets[target] = {
		name = name,
		platform = platform,
		runnable = true,
		dedicated_server = false,
		extensions = [],
		icon = ""
	}

func validate_build() -> Dictionary:
	var issues = []
	
	# Check if main scene exists
	if not ResourceLoader.exists("res://scenes/ui/main_menu.tscn"):
		issues.append("Main menu scene not found")
	
	# Check required directories
	var dirs = ["scenes", "scripts", "shaders", "art", "audio"]
	for dir in dirs:
		if not DirAccess.dir_exists_absolute("res://%s" % dir):
			issues.append("Missing directory: %s" % dir)
	
	return {
		valid = issues.is_empty(),
		issues = issues,
		version = game_version,
		build = build_number
	}

func get_build_info() -> Dictionary:
	return {
		version = game_version,
		build = build_number,
		platform = OS.get_name(),
		is_server = is_dedicated_server,
		target = build_target,
		steam = enable_steam,
		analytics = enable_analytics
	}

func save() -> Dictionary:
	return {
		version = game_version,
		build = build_number,
		target = build_target
	}

func load_data(data: Dictionary) -> void:
	game_version = data.get("version", game_version)
	build_number = data.get("build", build_number)
	build_target = data.get("target", build_target)
