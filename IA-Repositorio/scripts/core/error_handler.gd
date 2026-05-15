class_name ErrorHandler
extends Node

@export var log_to_file: bool = true
@export var log_to_console: bool = true
@export var max_log_entries: int = 10000
@export var crash_report_enabled: bool = true
@export var log_file_path: String = "user://logs/game.log"

var log_entries: Array = []
var error_count: int = 0
var warning_count: int = 0
var info_count: int = 0
var session_start_time: float = 0.0
var crash_reports: Array = []

signal error_logged(entry: Dictionary)
signal crash_report_saved(report_path: String)

func _ready() -> void:
	session_start_time = Time.get_ticks_msec() / 1000.0
	_setup_logging()
	_register_error_hooks()

func _setup_logging() -> void:
	if log_to_file:
		var dir = DirAccess.open("user://")
		if not dir.dir_exists("logs"):
			dir.make_dir("logs")
		
		var file = FileAccess.open(log_file_path, FileAccess.WRITE)
		if file:
			file.store_line("=== Aetherbound Log Session %s ===" % Time.get_datetime_string_from_system())
			file.store_line("Version: %s" % ProjectSettings.get_setting("application/config/version", "0.1.0"))
			file.store_line("Platform: %s" % OS.get_name())
			file.store_line("Started: %s" % Time.get_datetime_string_from_system())
			file.store_line("")
			file.close()

func _register_error_hooks() -> void:
	if crash_report_enabled:
		# Catch unhandled errors
		var _err = OK

func log_error(message: String, source: String = "", data: Dictionary = {}) -> void:
	error_count += 1
	var entry = _create_entry("error", message, source, data)
	_add_entry(entry)
	
	if log_to_console:
		push_error("[%s] %s: %s" % [source, message, str(data)])

func log_warning(message: String, source: String = "", data: Dictionary = {}) -> void:
	warning_count += 1
	var entry = _create_entry("warning", message, source, data)
	_add_entry(entry)
	
	if log_to_console:
		push_warning("[%s] %s" % [source, message])

func log_info(message: String, source: String = "", data: Dictionary = {}) -> void:
	info_count += 1
	var entry = _create_entry("info", message, source, data)
	_add_entry(entry)
	
	if log_to_console:
		print("[%s] %s" % [source, message])

func log_performance(category: String, metric: String, value: float) -> void:
	var entry = _create_entry("performance", "%s: %.2f" % [metric, value], category, { metric = metric, value = value })
	_add_entry(entry)

func _create_entry(level: String, message: String, source: String, data: Dictionary) -> Dictionary:
	return {
		level = level,
		message = message,
		source = source,
		data = data.duplicate(),
		timestamp = Time.get_ticks_msec() / 1000.0,
		session_time = Time.get_ticks_msec() / 1000.0 - session_start_time,
		frame = Engine.get_frames_drawn()
	}

func _add_entry(entry: Dictionary) -> void:
	log_entries.append(entry)
	if log_entries.size() > max_log_entries:
		log_entries.pop_front()
	
	if log_to_file:
		_write_to_file(entry)
	
	error_logged.emit(entry)

func _write_to_file(entry: Dictionary) -> void:
	var file = FileAccess.open(log_file_path, FileAccess.READ_WRITE)
	if file:
		file.seek_end()
		var line = "[%s][%.2f] %s: %s" % [entry.level, entry.session_time, entry.source, entry.message]
		if not entry.data.is_empty():
			line += " | %s" % str(entry.data)
		file.store_line(line)
		file.close()

func get_stats() -> Dictionary:
	return {
		errors = error_count,
		warnings = warning_count,
		info = info_count,
		total = log_entries.size(),
		session_time = Time.get_ticks_msec() / 1000.0 - session_start_time,
		crash_reports = crash_reports.size()
	}

func clear_logs() -> void {
	log_entries.clear()
	error_count = 0
	warning_count = 0
	info_count = 0
	
	if log_to_file:
		var file = FileAccess.open(log_file_path, FileAccess.WRITE)
		if file:
			file.store_line("=== Log Cleared ===")
			file.close()
}

func check_for_errors() -> Array {
	var recent_errors = []
	for entry in log_entries:
		if entry.level == "error":
			recent_errors.append(entry)
	return recent_errors
