class_name Minimap
extends Control

@export var map_size: int = 200
@export var map_scale: float = 2.0
@export var update_interval: float = 0.5
@export var show_players: bool = true
@export var show_enemies: bool = true
@export var show_quest_markers: bool = true
@export var show_region_borders: bool = true
@export var player_color: Color = Color(0.2, 0.8, 0.2)
@export var enemy_color: Color = Color(0.8, 0.2, 0.2)
@export var quest_color: Color = Color(1.0, 0.8, 0.2)
@export var boss_color: Color = Color(1.0, 0.2, 0.0)
@export var chest_color: Color = Color(1.0, 0.6, 0.0)
@export var npc_color: Color = Color(0.2, 0.4, 1.0)
@export var border_color: Color = Color(0.3, 0.3, 0.4)

var player_ref: Node3D
var map_image: Image
var map_texture: ImageTexture
var map_rect: TextureRect
var markers: Array = []
var update_timer: float = 0.0
var is_visible_map: bool = false

func _ready() -> void:
	custom_minimum_size = Vector2(map_size, map_size)
	
	map_rect = TextureRect.new()
	map_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	map_rect.custom_minimum_size = Vector2(map_size, map_size)
	map_rect.expand_mode = TextureRect.EXPAND_FIT_HEIGHT_PROPORTIONAL
	add_child(map_rect)
	
	map_image = Image.create(map_size, map_size, false, Image.FORMAT_RGBA8)
	map_image.fill(Color(0.08, 0.08, 0.12, 0.8))
	map_texture = ImageTexture.create_from_image(map_image)
	map_rect.texture = map_texture

func setup(player: Node3D) -> void:
	player_ref = player

func _process(delta: float) -> void:
	update_timer -= delta
	if update_timer <= 0:
		_update_map()
		update_timer = update_interval

func toggle() -> void:
	is_visible_map = not is_visible_map
	visible = is_visible_map

func show_minimap() -> void:
	is_visible_map = true
	visible = true

func hide_minimap() -> void:
	is_visible_map = false
	visible = false

func _update_map() -> void:
	if not player_ref:
		return
	
	map_image.fill(Color(0.08, 0.08, 0.12, 0.8))
	
	var half_size = map_size / 2.0
	var px = player_ref.global_position.x
	var pz = player_ref.global_position.z
	
	# Draw grid
	var grid_spacing = 10.0
	for x in range(map_size):
		for y in range(map_size):
			var wx = px + (x - half_size) / map_scale
			var wz = pz + (y - half_size) / map_scale
			
			if int(wx) % int(grid_spacing) == 0 or int(wz) % int(grid_spacing) == 0:
				if map_image.get_pixel(x, y) == Color(0.08, 0.08, 0.12, 0.8):
					map_image.set_pixel(x, y, Color(0.1, 0.1, 0.15, 0.5))
	
	# Draw player at center
	_draw_circle(half_size, half_size, 3, player_color)
	
	# Draw quest markers
	if show_quest_markers:
		var qm = get_node_or_null("/root/QuestManager")
		if qm:
			for quest in qm.get_all_active_quests():
				if quest.zone:
					var rx = half_size + 20 * sin(quest.zone.hash())
					var ry = half_size + 20 * cos(quest.zone.hash())
					_draw_diamond(rx, ry, 3, quest_color)
	
	# Draw enemies nearby
	if show_enemies:
		var enemies = get_tree().get_nodes_in_group("enemies")
		for enemy in enemies:
			if enemy is Node3D and enemy.is_inside_tree():
				var dist = player_ref.global_position.distance_to(enemy.global_position)
				if dist < 50.0:
					var ex = half_size + (enemy.global_position.x - px) * map_scale
					var ey = half_size + (enemy.global_position.z - pz) * map_scale
					if ex >= 0 and ex < map_size and ey >= 0 and ey < map_size:
						var col = boss_color if enemy.is_in_group("mini_bosses") else enemy_color
						_draw_circle(ex, ey, 2, col)
	
	# Draw NPCs
	var npcs = get_tree().get_nodes_in_group("npcs")
	for npc in npcs:
		if npc is Node3D:
			var dist = player_ref.global_position.distance_to(npc.global_position)
			if dist < 50.0:
				var nx = half_size + (npc.global_position.x - px) * map_scale
				var ny = half_size + (npc.global_position.z - pz) * map_scale
				if nx >= 0 and nx < map_size and ny >= 0 and ny < map_size:
					_draw_circle(nx, ny, 2, npc_color)
	
	# Draw player direction indicator
	var dir_x = half_size + 5 * sin(player_ref.global_rotation.y)
	var dir_y = half_size + 5 * cos(player_ref.global_rotation.y)
	_draw_line(half_size, half_size, dir_x, dir_y, Color.WHITE)
	
	map_texture.update(map_image)

func _draw_circle(cx: float, cy: float, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x * x + y * y <= radius * radius:
				var px = int(cx + x)
				var py = int(cy + y)
				if px >= 0 and px < map_size and py >= 0 and py < map_size:
					map_image.set_pixel(px, py, color)

func _draw_diamond(cx: float, cy: float, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if abs(x) + abs(y) <= radius:
				var px = int(cx + x)
				var py = int(cy + y)
				if px >= 0 and px < map_size and py >= 0 and py < map_size:
					map_image.set_pixel(px, py, color)

func _draw_line(x1: float, y1: float, x2: float, y2: float, color: Color) -> void:
	var steps = int(max(abs(x2 - x1), abs(y2 - y1)))
	if steps == 0:
		return
	for i in range(steps + 1):
		var t = i / float(steps)
		var px = int(x1 + (x2 - x1) * t)
		var py = int(y1 + (y2 - y1) * t)
		if px >= 0 and px < map_size and py >= 0 and py < map_size:
			map_image.set_pixel(px, py, color)
