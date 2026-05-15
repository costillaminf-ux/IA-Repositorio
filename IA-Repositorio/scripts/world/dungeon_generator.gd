class_name DungeonGenerator
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var dungeon_width: int = 50
@export var dungeon_depth: int = 50
@export var min_room_size: int = 5
@export var max_room_size: int = 12
@export var room_count: int = 10
@export var corridor_width: int = 2
@export var seed_value: int = 0
@export var difficulty_tier: int = 1
@export var dungeon_theme: String = "ruins"

enum TileType { WALL, FLOOR, CORRIDOR, DOOR, CHEST, SPAWNER, TRAP, ENTRANCE, EXIT, BOSS_ROOM }
enum RoomType { START, NORMAL, TREASURE, BOSS, CONNECTING }

var grid: Array = []
var rooms: Array = []
var corridors: Array = []
var player_start: Vector3 = Vector3.ZERO
var boss_room_pos: Vector3 = Vector3.ZERO
var exit_pos: Vector3 = Vector3.ZERO
var trap_positions: Array = []
var chest_positions: Array = []
var spawner_positions: Array = []
var door_positions: Array = []

signal dungeon_generated(room_count: int, boss_room: Vector3)

func generate(seed_val: int = 0) -> void:
	if seed_val != 0:
		seed_value = seed_val
	seed(seed_value)
	
	_initialize_grid()
	_place_rooms()
	_connect_rooms()
	_place_special_rooms()
	_place_features()
	_cleanup()
	dungeon_generated.emit(rooms.size(), boss_room_pos)

func _initialize_grid() -> void:
	grid.clear()
	rooms.clear()
	corridors.clear()
	trap_positions.clear()
	chest_positions.clear()
	spawner_positions.clear()
	door_positions.clear()
	
	for x in range(dungeon_width):
		grid.append([])
		for z in range(dungeon_depth):
			grid[x].append(TileType.WALL)

func _place_rooms() -> void:
	var attempts = 0
	var max_attempts = room_count * 10
	var placed = 0
	
	# Place start room first
	var start_placed = _try_place_room(dungeon_width / 2, dungeon_depth / 2, 0, RoomType.START)
	if start_placed >= 0:
		placed = 1
	
	while placed < room_count and attempts < max_attempts:
		var x = randi_range(2, dungeon_width - max_room_size - 2)
		var z = randi_range(2, dungeon_depth - max_room_size - 2)
		var room_idx = _try_place_room(x, z, placed, RoomType.NORMAL)
		if room_idx >= 0:
			placed += 1
		attempts += 1

func _try_place_room(x: int, z: int, idx: int, room_type: RoomType) -> int:
	var w = randi_range(min_room_size, max_room_size)
	var d = randi_range(min_room_size, max_room_size)
	
	# Add padding between rooms
	var padding = 2
	for rx in range(x - padding, x + w + padding):
		for rz in range(z - padding, z + d + padding):
			if rx < 0 or rx >= dungeon_width or rz < 0 or rz >= dungeon_depth:
				return -1
			if grid[rx][rz] != TileType.WALL:
				return -1
	
	var room = {
		x = x, z = z, w = w, d = d,
		cx = x + w / 2, cz = z + d / 2,
		type = room_type,
		connected = false
	}
	rooms.append(room)
	
	for rx in range(x, x + w):
		for rz in range(z, z + d):
			var tile = TileType.FLOOR
			if rx == x or rx == x + w - 1 or rz == z or rz == z + d - 1:
				tile = TileType.WALL
			if room_type == RoomType.START:
				if rx == x and rz == z + d / 2:
					tile = TileType.ENTRANCE
					player_start = Vector3(rx, 0, rz)
			if room_type == RoomType.BOSS:
				if rx == x + w / 2 and rz == z + d / 2:
					tile = TileType.BOSS_ROOM
					boss_room_pos = Vector3(rx, 0, rz)
			grid[rx][rz] = tile
	
	return rooms.size() - 1

func _connect_rooms() -> void:
	if rooms.is_empty():
		return
	
	# Connect rooms using Delaunay-like approach (connect nearest neighbors)
	for i in range(rooms.size()):
		var room = rooms[i]
		if room.connected:
			continue
		
		var nearest = -1
		var nearest_dist = INF
		
		for j in range(rooms.size()):
			if i == j or rooms[j].connected:
				continue
			var dist = _room_distance(room, rooms[j])
			if dist < nearest_dist:
				nearest_dist = dist
				nearest = j
		
		if nearest >= 0:
			_create_corridor(room, rooms[nearest])
			room.connected = true
			rooms[nearest].connected = true
	
	# Ensure all rooms are connected (handle isolated rooms)
	var connected_count = 0
	for room in rooms:
		if room.connected:
			connected_count += 1
	
	if connected_count < rooms.size():
		# Connect isolated rooms to nearest connected room
		for i in range(rooms.size()):
			if not rooms[i].connected:
				var nearest = -1
				var nearest_dist = INF
				for j in range(rooms.size()):
					if i != j and rooms[j].connected:
						var dist = _room_distance(rooms[i], rooms[j])
						if dist < nearest_dist:
							nearest_dist = dist
							nearest = j
				if nearest >= 0:
					_create_corridor(rooms[i], rooms[nearest])
					rooms[i].connected = true
	
	# Connect entrance to nearest room
	var entrance_room = _find_entrance_room()
	if entrance_room >= 0:
		var nearest = _find_nearest_room(entrance_room)
		if nearest >= 0:
			_create_corridor(rooms[entrance_room], rooms[nearest])

func _room_distance(a: Dictionary, b: Dictionary) -> float:
	return sqrt(pow(a.cx - b.cx, 2) + pow(a.cz - b.cz, 2))

func _find_entrance_room() -> int:
	for i in range(rooms.size()):
		if rooms[i].type == RoomType.START:
			return i
	return -1

func _find_nearest_room(idx: int) -> int:
	var nearest = -1
	var nearest_dist = INF
	for j in range(rooms.size()):
		if j == idx:
			continue
		var dist = _room_distance(rooms[idx], rooms[j])
		if dist < nearest_dist:
			nearest_dist = dist
			nearest = j
	return nearest

func _create_corridor(a: Dictionary, b: Dictionary) -> void:
	var ax = a.cx
	var az = a.cz
	var bx = b.cx
	var bz = b.cz
	
	var horizontal_first = randi() % 2 == 0
	
	if horizontal_first:
		_carve_horizontal(ax, bx, az)
		_carve_vertical(az, bz, bx)
	else:
		_carve_vertical(az, bz, ax)
		_carve_horizontal(ax, bx, bz)

func _carve_horizontal(x1: int, x2: int, z: int) -> void:
	for x in range(min(x1, x2), max(x1, x2) + 1):
		if x >= 0 and x < dungeon_width and z >= 0 and z < dungeon_depth:
			if grid[x][z] == TileType.WALL:
				grid[x][z] = TileType.CORRIDOR
			# Widen corridor
			for wz in range(-corridor_width / 2 + 1, corridor_width / 2 + 1):
				var nz = z + wz
				if x >= 0 and x < dungeon_width and nz >= 0 and nz < dungeon_depth:
					if grid[x][nz] == TileType.WALL:
						grid[x][nz] = TileType.CORRIDOR

func _carve_vertical(z1: int, z2: int, x: int) -> void:
	for z in range(min(z1, z2), max(z1, z2) + 1):
		if x >= 0 and x < dungeon_width and z >= 0 and z < dungeon_depth:
			if grid[x][z] == TileType.WALL:
				grid[x][z] = TileType.CORRIDOR
			for wx in range(-corridor_width / 2 + 1, corridor_width / 2 + 1):
				var nx = x + wx
				if nx >= 0 and nx < dungeon_width and z >= 0 and z < dungeon_depth:
					if grid[nx][z] == TileType.WALL:
						grid[nx][z] = TileType.CORRIDOR

func _place_special_rooms() -> void:
	if rooms.is_empty():
		return
	
	# Pick farthest room from start as boss room
	var entrance_idx = _find_entrance_room()
	if entrance_idx < 0:
		return
	
	var farthest_idx = entrance_idx
	var farthest_dist = 0
	
	for i in range(rooms.size()):
		if i != entrance_idx:
			var dist = _room_distance(rooms[i], rooms[entrance_idx])
			if dist > farthest_dist:
				farthest_dist = dist
				farthest_idx = i
	
	# Convert to boss room
	if farthest_idx >= 0 and farthest_idx != entrance_idx:
		rooms[farthest_idx].type = RoomType.BOSS
		var room = rooms[farthest_idx]
		for rx in range(room.x, room.x + room.w):
			for rz in range(room.z, room.z + room.d):
				if rx == room.x + room.w / 2 and rz == room.z + room.d / 2:
					grid[rx][rz] = TileType.BOSS_ROOM
					boss_room_pos = Vector3(rx, 0, rz)
				elif rx == room.x + room.w - 1 and rz == room.z + room.d / 2:
					if grid[rx][rz] == TileType.FLOOR:
						grid[rx][rz] = TileType.DOOR
	
	# Place treasure room (second farthest)
	var treasure_idx = -1
	var treasure_dist = 0
	for i in range(rooms.size()):
		if i != entrance_idx and i != farthest_idx:
			var dist = _room_distance(rooms[i], rooms[entrance_idx])
			if dist > treasure_dist:
				treasure_dist = dist
				treasure_idx = i
	
	if treasure_idx >= 0:
		rooms[treasure_idx].type = RoomType.TREASURE

func _place_features() -> void:
	for z in range(dungeon_depth):
		for x in range(dungeon_width):
			if grid[x][z] == TileType.FLOOR or grid[x][z] == TileType.CORRIDOR:
				# Check if adjacent to wall (good for placement)
				var adjacent_to_wall = false
				var wall_count = 0
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						var nx = x + dx
						var nz = z + dz
						if nx >= 0 and nx < dungeon_width and nz >= 0 and nz < dungeon_depth:
							if grid[nx][nz] == TileType.WALL:
								wall_count += 1
				
				if wall_count >= 5 and randf() < 0.02:
					if x != int(player_start.x) and z != int(player_start.z):
						grid[x][z] = TileType.CHEST
						chest_positions.append(Vector3(x, 0, z))
				
				if wall_count >= 6 and randf() < 0.03:
					if x != int(player_start.x) and z != int(player_start.z):
						grid[x][z] = TileType.SPAWNER
						spawner_positions.append(Vector3(x, 0, z))
				
				if wall_count >= 4 and randf() < 0.04:
					if x != int(player_start.x) and z != int(player_start.z):
						grid[x][z] = TileType.TRAP
						trap_positions.append(Vector3(x, 0, z))

func _cleanup() -> void:
	# Remove dead ends and isolated corridor tiles
	for _iter in range(3):
		var changed = false
		for x in range(1, dungeon_width - 1):
			for z in range(1, dungeon_depth - 1):
				if grid[x][z] == TileType.CORRIDOR:
					var open_count = 0
					var neighbors = [
						grid[x-1][z], grid[x+1][z],
						grid[x][z-1], grid[x][z+1]
					]
					for n in neighbors:
						if n != TileType.WALL:
							open_count += 1
					if open_count <= 1:
						grid[x][z] = TileType.WALL
						changed = true
		if not changed:
			break

func get_tile(x: int, z: int) -> TileType:
	if x >= 0 and x < dungeon_width and z >= 0 and z < dungeon_depth:
		return grid[x][z]
	return TileType.WALL

func is_floor(x: int, z: int) -> bool:
	var tile = get_tile(x, z)
	return tile != TileType.WALL

func is_walkable(x: int, z: int) -> bool:
	var tile = get_tile(x, z)
	return tile != TileType.WALL

func get_room_at(x: int, z: int) -> Dictionary:
	for room in rooms:
		if x >= room.x and x < room.x + room.w and z >= room.z and z < room.z + room.d:
			return room
	return {}

func is_in_room(x: int, z: int) -> bool:
	return not get_room_at(x, z).is_empty()

func get_start_position() -> Vector3:
	return player_start

func get_boss_position() -> Vector3:
	return boss_room_pos

func get_exit_position() -> Vector3:
	return exit_pos

func get_difficulty() -> int:
	return difficulty_tier

func get_rooms() -> Array:
	return rooms

func to_world_position(grid_x: int, grid_z: int) -> Vector3:
	return Vector3(grid_x * Globals.TILE_SIZE, 0, grid_z * Globals.TILE_SIZE)

func to_grid_position(world_pos: Vector3) -> Vector2i:
	return Vector2i(
		int(round(world_pos.x / Globals.TILE_SIZE)),
		int(round(world_pos.z / Globals.TILE_SIZE))
	)

func save() -> Dictionary:
	var data = {
		width = dungeon_width,
		depth = dungeon_depth,
		seed = seed_value,
		grid = [],
		rooms = rooms.duplicate(),
		player_start = [player_start.x, player_start.y, player_start.z],
		boss_room = [boss_room_pos.x, boss_room_pos.y, boss_room_pos.z],
		exit = [exit_pos.x, exit_pos.y, exit_pos.z],
		traps = [],
		chests = [],
		spawners = []
	}
	for t in trap_positions:
		data.traps.append([t.x, t.y, t.z])
	for c in chest_positions:
		data.chests.append([c.x, c.y, c.z])
	for s in spawner_positions:
		data.spawners.append([s.x, s.y, s.z])
	return data

func load_data(data: Dictionary) -> void:
	dungeon_width = data.get("width", 50)
	dungeon_depth = data.get("depth", 50)
	seed_value = data.get("seed", 0)
	rooms = data.get("rooms", [])
	var sp = data.get("player_start", [0, 0, 0])
	player_start = Vector3(sp[0], sp[1], sp[2])
	var bp = data.get("boss_room", [0, 0, 0])
	boss_room_pos = Vector3(bp[0], bp[1], bp[2])
	var ep = data.get("exit", [0, 0, 0])
	exit_pos = Vector3(ep[0], ep[1], ep[2])
	
	# Rebuild grid from saved data
	grid.clear()
	for x in range(dungeon_width):
		grid.append([])
		for z in range(dungeon_depth):
			grid[x].append(TileType.WALL)
	
	for room in rooms:
		for rx in range(room.x, room.x + room.w):
			for rz in range(room.z, room.z + room.d):
				var tile = TileType.FLOOR
				if rx == room.x or rx == room.x + room.w - 1 or rz == room.z or rz == room.z + room.d - 1:
					tile = TileType.WALL
				grid[rx][rz] = tile
	
	for t in data.get("traps", []):
		trap_positions.append(Vector3(t[0], t[1], t[2]))
		grid[t[0]][t[2]] = TileType.TRAP
	for c in data.get("chests", []):
		chest_positions.append(Vector3(c[0], c[1], c[2]))
		grid[c[0]][c[2]] = TileType.CHEST
	for s in data.get("spawners", []):
		spawner_positions.append(Vector3(s[0], s[1], s[2]))
		grid[s[0]][s[2]] = TileType.SPAWNER
	
	grid[bp[0]][bp[2]] = TileType.BOSS_ROOM
	grid[sp[0]][sp[2]] = TileType.ENTRANCE

func _get_random_spawn_in_room(room: Dictionary) -> Vector3:
	var x = randi_range(room.x + 1, room.x + room.w - 2)
	var z = randi_range(room.z + 1, room.z + room.d - 2)
	return Vector3(x, 0, z)
