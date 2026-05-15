class_name DungeonRoom
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var room_type: DungeonGenerator.RoomType = DungeonGenerator.RoomType.NORMAL
@export var room_width: int = 10
@export var room_depth: int = 10
@export var grid_x: int = 0
@export var grid_z: int = 0
@export var spawn_enemies: bool = true
@export var max_enemies: int = 4
@export var spawn_chests: bool = false
@export var has_traps: bool = false
@export var trap_chance: float = 0.3
@export var lighting_color: Color = Color(0.8, 0.7, 0.6)
@export var ambient_light: float = 0.4

var is_cleared: bool = false
var spawned_enemies: Array = []
var spawned_chests: Array = []
var spawned_traps: Array = []
var walls: Array = []
var floor_tiles: Array = []
var decorations: Array = []

signal room_entered(room: DungeonRoom)
signal room_cleared(room: DungeonRoom)
signal room_occupied(room: DungeonRoom, enemies: int)

func _ready() -> void:
	_build_room()

func _build_room() -> void:
	_generate_floor()
	_generate_walls()
	if spawn_enemies:
		_spawn_room_enemies()
	if spawn_chests:
		_spawn_chests()
	if has_traps:
		_spawn_traps()

func _generate_floor() -> void:
	var floor_node = MeshInstance3D.new()
	var mesh = QuadMesh.new()
	mesh.size = Vector2(room_width * Globals.TILE_SIZE, room_depth * Globals.TILE_SIZE)
	mesh.orientation = Mesh.FACE_Z
	floor_node.mesh = mesh
	floor_node.position = Vector3(
		room_width * Globals.TILE_SIZE / 2.0,
		0,
		room_depth * Globals.TILE_SIZE / 2.0
	)
	floor_node.rotation.x = -PI / 2.0
	add_child(floor_node)
	floor_tiles.append(floor_node)

func _generate_walls() -> void:
	var wall_height = 3.0
	var wall_thickness = 0.2
	
	# Wall color based on theme
	var wall_color = Color(0.3, 0.25, 0.2)
	match dungeon_type:
		"ice":
			wall_color = Color(0.6, 0.7, 0.9)
		"volcanic":
			wall_color = Color(0.3, 0.1, 0.05)
		"crystal":
			wall_color = Color(0.4, 0.3, 0.6)
		"abyssal":
			wall_color = Color(0.05, 0.05, 0.1)
	
	# Four walls
	var wall_positions = [
		{ pos = Vector3(room_width * Globals.TILE_SIZE / 2.0, wall_height / 2.0, 0), 
		  size = Vector3(room_width * Globals.TILE_SIZE, wall_height, wall_thickness) },
		{ pos = Vector3(room_width * Globals.TILE_SIZE / 2.0, wall_height / 2.0, room_depth * Globals.TILE_SIZE), 
		  size = Vector3(room_width * Globals.TILE_SIZE, wall_height, wall_thickness) },
		{ pos = Vector3(0, wall_height / 2.0, room_depth * Globals.TILE_SIZE / 2.0), 
		  size = Vector3(wall_thickness, wall_height, room_depth * Globals.TILE_SIZE) },
		{ pos = Vector3(room_width * Globals.TILE_SIZE, wall_height / 2.0, room_depth * Globals.TILE_SIZE / 2.0), 
		  size = Vector3(wall_thickness, wall_height, room_depth * Globals.TILE_SIZE) }
	]
	
	for wp in wall_positions:
		var wall = MeshInstance3D.new()
		var mesh = BoxMesh.new()
		mesh.size = wp.size
		wall.mesh = mesh
		wall.position = wp.pos
		add_child(wall)
		walls.append(wall)

func _spawn_room_enemies() -> void:
	var enemy_count = randi_range(1, max_enemies)
	for i in range(enemy_count):
		var enemy_scene = _get_random_enemy_scene()
		if not enemy_scene:
			continue
		var enemy = enemy_scene.instantiate()
		var offset = Vector3(
			randf_range(0.5, room_width * Globals.TILE_SIZE - 0.5),
			0,
			randf_range(0.5, room_depth * Globals.TILE_SIZE - 0.5)
		)
		enemy.global_position = global_position + offset
		add_child(enemy)
		spawned_enemies.append(enemy)

func _get_random_enemy_scene() -> PackedScene:
	var possible = []
	var dungeon_type_key = dungeon_type
	match dungeon_type_key:
		"ruins":
			possible = [preload("res://scenes/entities/goblin_enemy.tscn"), preload("res://scenes/entities/slime_enemy.tscn")]
		"ice":
			possible = [preload("res://scenes/entities/wizard_enemy.tscn"), preload("res://scenes/entities/goblin_enemy.tscn")]
		"volcanic":
			possible = [preload("res://scenes/entities/elite_enemy.tscn"), preload("res://scenes/entities/slime_enemy.tscn")]
		"crystal":
			possible = [preload("res://scenes/entities/wizard_enemy.tscn"), preload("res://scenes/entities/elite_enemy.tscn")]
		"abyssal":
			possible = [preload("res://scenes/entities/elite_enemy.tscn"), preload("res://scenes/entities/wizard_enemy.tscn")]
	
	if possible.is_empty():
		return preload("res://scenes/entities/slime_enemy.tscn")
	return possible[randi() % possible.size()]

func _spawn_chests() -> void:
	var chest_count = randi_range(1, 2)
	for i in range(chest_count):
		var chest = MeshInstance3D.new()
		var mesh = BoxMesh.new()
		mesh.size = Vector3(0.5, 0.4, 0.5)
		chest.mesh = mesh
		chest.position = Vector3(
			randf_range(0.5, room_width * Globals.TILE_SIZE - 0.5),
			0.2,
			randf_range(0.5, room_depth * Globals.TILE_SIZE - 0.5)
		)
		add_child(chest)
		spawned_chests.append(chest)

func _spawn_traps() -> void:
	var trap_count = randi_range(1, 3)
	for i in range(trap_count):
		if randf() < trap_chance:
			var trap_pos = Vector3(
				randf_range(0.5, room_width * Globals.TILE_SIZE - 0.5),
				0,
				randf_range(0.5, room_depth * Globals.TILE_SIZE - 0.5)
			)
			var dungeon_manager = get_node_or_null("/root/DungeonManager")
			if dungeon_manager and dungeon_manager.has_method("create_trap"):
				var trap = dungeon_manager.create_trap(room_type, trap_pos)
				if trap:
					add_child(trap)
					spawned_traps.append(trap)

func on_room_entered() -> void:
	room_entered.emit(self)
	if not is_cleared and spawned_enemies.size() > 0:
		room_occupied.emit(self, spawned_enemies.size())
		# Close doors behind player
		_seal_entrance()

func on_room_cleared() -> void:
	is_cleared = true
	room_cleared.emit(self)
	_unseal_entrance()
	# Spawn reward if applicable
	if spawn_chests:
		_spawn_reward_chest()

func _seal_entrance() -> void:
	for door in get_tree().get_nodes_in_group("dungeon_doors"):
		if door and door.has_method("close"):
			if door.global_position.distance_to(global_position) < room_width * Globals.TILE_SIZE:
				door.close()

func _unseal_entrance() -> void:
	for door in get_tree().get_nodes_in_group("dungeon_doors"):
		if door and door.has_method("open"):
			if door.global_position.distance_to(global_position) < room_width * Globals.TILE_SIZE:
				door.open()

func _spawn_reward_chest() -> void:
	var chest = MeshInstance3D.new()
	var mesh = BoxMesh.new()
	mesh.size = Vector3(0.6, 0.5, 0.6)
	chest.mesh = mesh
	chest.position = Vector3(
		room_width * Globals.TILE_SIZE / 2.0,
		0.25,
		room_depth * Globals.TILE_SIZE / 2.0
	)
	chest.set_meta("reward", true)
	add_child(chest)
	spawned_chests.append(chest)
