class_name InputHandler
extends Node

const PlayerEntity = preload("res://scripts/entity/player_entity.gd")
const OrthoCamera = preload("res://scripts/camera/orthographic_camera.gd")

var player: PlayerEntity
var camera: OrthoCamera

func _ready() -> void:
	pass

func setup(p: PlayerEntity, cam: OrthoCamera) -> void:
	player = p
	camera = cam
	if not player:
		return
	player.set_camera(cam)

func _input(event: InputEvent) -> void:
	if not player or not player.is_multiplayer or player.get_multiplayer_authority() == multiplayer.get_unique_id():
		_handle_player_input(event)

func _handle_player_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack"):
		player.attack()
	if event.is_action_pressed("dodge"):
		player.dodge()
	if event.is_action_pressed("interact"):
		var target = player.get_interaction_target()
		if target and target.has_method("interact"):
			target.interact(player)
	if event.is_action_pressed("inventory"):
		_toggle_inventory()
	if event.is_action_pressed("skill_tree"):
		_toggle_skill_tree()
	if event.is_action_pressed("menu"):
		_toggle_menu()
	if event.is_action_pressed("zoom_in"):
		camera.zoom_in()
	if event.is_action_pressed("zoom_out"):
		camera.zoom_out()
	if Input.is_key_pressed(KEY_Q):
		camera.rotate_camera(-90)
	if Input.is_key_pressed(KEY_E):
		camera.rotate_camera(90)

func _process(delta: float) -> void:
	if not player:
		return
	var dir = Vector2.ZERO
	if Input.is_action_pressed("move_right"):
		dir.x += 1
	if Input.is_action_pressed("move_left"):
		dir.x -= 1
	if Input.is_action_pressed("move_back"):
		dir.y += 1
	if Input.is_action_pressed("move_forward"):
		dir.y -= 1
	player.set_input(dir)
	player.sprint(Input.is_action_pressed("sprint"))
	_handle_skill_input()

func _handle_skill_input() -> void:
	if Input.is_action_just_pressed("skill_1"):
		player.use_skill("power_strike")
	if Input.is_action_just_pressed("skill_2"):
		player.use_skill("whirlwind")
	if Input.is_action_just_pressed("skill_3"):
		player.use_skill("dash_strike")
	if Input.is_action_just_pressed("skill_4"):
		player.use_skill("heal")
	if Input.is_action_just_pressed("skill_5"):
		player.use_skill("fireball")
	if Input.is_action_just_pressed("skill_6"):
		player.use_skill("ice_barrier")
	if Input.is_action_just_pressed("skill_7"):
		player.use_skill("summon_spirit")
	if Input.is_action_just_pressed("skill_8"):
		player.use_skill("berserk")

func _toggle_inventory() -> void:
	var ui = get_tree().root.find_child("UI", true, false)
	if ui and ui.has_method("toggle_inventory"):
		ui.toggle_inventory()

func _toggle_skill_tree() -> void:
	var ui = get_tree().root.find_child("UI", true, false)
	if ui and ui.has_method("toggle_skill_tree"):
		ui.toggle_skill_tree()

func _toggle_menu() -> void:
	var ui = get_tree().root.find_child("UI", true, false)
	if ui and ui.has_method("toggle_menu"):
		ui.toggle_menu()
