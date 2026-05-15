class_name LoadingScreen
extends Control

@export var progress_bar: ProgressBar
@export var tip_label: Label
@export var loading_text: Label
@export var background_rect: ColorRect
@export var animation_player: AnimationPlayer

var tips: Array = [
	"Use dodge (Space) to avoid enemy attacks!",
	"Different weapons scale with different attributes.",
	"Joining a faction unlocks exclusive perks and rewards.",
	"Crafting higher quality items requires better ingredients.",
	"Blocking (Right Click) reduces damage by 60%.",
	"Explore all regions to discover lore and hidden treasures.",
	"Party up to share experience and tackle harder content.",
	"Prestige unlocks permanent stat bonuses and new titles.",
	"Relics provide powerful passive effects - equip up to 3!",
	"Complete achievements for titles and rare rewards.",
	"The Auction House lets you trade items with other players.",
	"Season Pass rewards scale with your season level.",
	"Dungeons reset daily with new rewards.",
	"Mounts make travel faster and have unique abilities.",
	"Armor sets provide bonuses when wearing multiple pieces.",
	"Enchanting items has a chance of failure or destruction.",
	"Guilds give access to shared banks and guild perks.",
	"Weather affects visibility and movement speed.",
	"Day and night cycles affect enemy spawns and behavior.",
	"Boss world events spawn on a timer - don't miss them!"
]

var load_queue: Array = []
var current_tip_index: int = 0
var is_loading: bool = false
var load_progress: float = 0.0
var resources_to_load: int = 0
var resources_loaded: int = 0

signal loading_started()
signal loading_progress(current: int, total: int)
signal loading_completed()
signal loading_failed(resource_path: String, error: String)

func _ready() -> void:
	hide()
	current_tip_index = randi() % tips.size()
	if tip_label:
		tip_label.text = "Tip: " + tips[current_tip_index]

func show_loading(load_async: bool = true) -> void:
	show()
	is_loading = true
	loading_started.emit()
	
	if animation_player:
		animation_player.play("fade_in")
	
	_cycle_tip()
	_update_progress()

func hide_loading() -> void:
	is_loading = false
	
	if animation_player:
		animation_player.play("fade_out")
		await animation_player.animation_finished
	
	hide()
	loading_completed.emit()

func load_resource_async(path: String) -> void:
	load_queue.append(path)
	resources_to_load += 1
	
	if not is_loading:
		show_loading()
	
	var loader = ResourceLoader.load_threaded_request(path)
	if loader == OK:
		_process_load_queue()
	else:
		loading_failed.emit(path, "Failed to start loading")

func _process_load_queue() -> void:
	if load_queue.is_empty():
		hide_loading()
		return
	
	var path = load_queue[0]
	var result = ResourceLoader.load_threaded_get_status(path)
	
	match result:
		ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			var progress = []
			ResourceLoader.load_threaded_get(path, progress)
			load_progress = progress[0] if progress.size() > 0 else 0.0
			_update_progress()
			call_deferred("_process_load_queue")
		
		ResourceLoader.THREAD_LOAD_LOADED:
			resources_loaded += 1
			load_queue.pop_front()
			_update_progress()
			loading_progress.emit(resources_loaded, resources_to_load)
			call_deferred("_process_load_queue")
		
		ResourceLoader.THREAD_LOAD_FAILED:
			loading_failed.emit(path, "Failed to load")
			load_queue.pop_front()
			resources_to_load -= 1
			call_deferred("_process_load_queue")

func load_scene_async(scene_path: String) -> void:
	load_resource_async(scene_path)

func get_loaded_scene(scene_path: String) -> PackedScene:
	if ResourceLoader.has_cached(scene_path):
		return ResourceLoader.load(scene_path)
	return null

func load_multiple_resources(paths: Array) -> void:
	for path in paths:
		load_resource_async(path)

func _update_progress() -> void:
	if progress_bar:
		if resources_to_load > 0:
			var total_progress = float(resources_loaded) / float(resources_to_load) + load_progress / float(resources_to_load)
			progress_bar.value = total_progress * 100.0
		else:
			progress_bar.value = load_progress * 100.0
	
	if loading_text:
		var percent = int(progress_bar.value) if progress_bar else 0
		loading_text.text = "Loading... %d%%" % percent

func _cycle_tip() -> void:
	if not tip_label:
		return
	
	current_tip_index = (current_tip_index + 1) % tips.size()
	tip_label.text = "Tip: " + tips[current_tip_index]
	
	var tween = create_tween()
	tween.tween_property(tip_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(_reset_tip_alpha)

func set_tips(custom_tips: Array) -> void:
	if custom_tips.size() > 0:
		tips = custom_tips.duplicate()

func get_loading_progress() -> float:
	return load_progress

func is_loading_complete() -> bool:
	return not is_loading

func _reset_tip_alpha() -> void:
	if tip_label:
		tip_label.modulate.a = 1.0

func set_background_color(color: Color) -> void:
	if background_rect:
		background_rect.color = color
