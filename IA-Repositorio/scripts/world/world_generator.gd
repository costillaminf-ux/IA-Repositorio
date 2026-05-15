class_name WorldGenerator
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var chunk_size: int = Globals.CHUNK_SIZE
@export var view_distance: int = Globals.VIEW_DISTANCE
@export var ground_tile: PackedScene
@export var water_tile: PackedScene

var chunks: Dictionary = {}
var player_ref: Node3D
var noise_height: FastNoiseLite
var noise_biome: FastNoiseLite

func _ready() -> void:
	noise_height = FastNoiseLite.new()
	noise_height.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_height.fractal_type = FastNoiseLite.FRACTAL_FBM
	noise_height.fractal_octaves = 4
	noise_height.fractal_lacunarity = 2.0
	noise_height.fractal_gain = 0.5
	noise_height.frequency = 0.01
	
	noise_biome = FastNoiseLite.new()
	noise_biome.noise_type = FastNoiseLite.TYPE_PERLIN
	noise_biome.frequency = 0.002

func generate_around_player(player: Node3D) -> void:
	player_ref = player
	var player_chunk = _world_to_chunk(player.global_position)
	for x in range(-view_distance, view_distance + 1):
		for z in range(-view_distance, view_distance + 1):
			var chunk_pos = Vector2i(player_chunk.x + x, player_chunk.y + z)
			var key = _chunk_key(chunk_pos)
			if not chunks.has(key):
				_generate_chunk(chunk_pos)
	_cleanup_distant_chunks(player_chunk)

func _generate_chunk(chunk_pos: Vector2i) -> void:
	var key = _chunk_key(chunk_pos)
	var chunk = Node3D.new()
	chunk.name = "Chunk_%d_%d" % [chunk_pos.x, chunk_pos.y]
	var world_pos = Vector3(chunk_pos.x * chunk_size, 0, chunk_pos.y * chunk_size)
	chunk.position = world_pos
	for x in range(chunk_size):
		for z in range(chunk_size):
			var global_x = world_pos.x + x
			var global_z = world_pos.z + z
			var height = _get_height(global_x, global_z)
			var biome = _get_biome(global_x, global_z)
			_place_tile(chunk, x, height, z, biome)
	add_child(chunk)
	chunks[key] = chunk

func _place_tile(chunk: Node3D, x: float, height: float, z: float, biome: float) -> void:
	var tile: Node3D
	var pos = Vector3(x, height, z)
	if height < -0.5:
		tile = water_tile.instantiate()
	else:
		tile = ground_tile.instantiate()
		var color = _biome_color(biome)
		if tile.has_method("set_tint"):
			tile.set_tint(color)
	tile.position = pos
	chunk.add_child(tile)

func _get_height(x: float, z: float) -> float:
	return noise_height.get_noise_2d(x, z) * 10.0

func _get_biome(x: float, z: float) -> float:
	return noise_biome.get_noise_2d(x, z)

func _biome_color(biome: float) -> Color:
	if biome < -0.3:
		return Color(0.6, 0.7, 0.5)
	elif biome < 0.0:
		return Color(0.3, 0.6, 0.2)
	elif biome < 0.3:
		return Color(0.5, 0.4, 0.2)
	else:
		return Color(0.4, 0.5, 0.6)

func _world_to_chunk(pos: Vector3) -> Vector2i:
	return Vector2i(
		int(floor(pos.x / chunk_size)),
		int(floor(pos.z / chunk_size))
	)

func _chunk_key(pos: Vector2i) -> String:
	return "%d_%d" % [pos.x, pos.y]

func _cleanup_distant_chunks(player_chunk: Vector2i) -> void:
	var to_remove = []
	for key in chunks:
		var parts = key.split("_")
		var cpos = Vector2i(int(parts[0]), int(parts[1]))
		var dist = max(abs(cpos.x - player_chunk.x), abs(cpos.y - player_chunk.y))
		if dist > view_distance + 2:
			to_remove.append(key)
	for key in to_remove:
		chunks[key].queue_free()
		chunks.erase(key)
