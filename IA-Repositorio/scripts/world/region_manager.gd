class_name RegionManager
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

class Region:
	var name: String
	var region_type: Globals.RegionType
	var bounds: AABB
	var spawn_points: Array = []
	var dungeons: Array = []
	var npcs: Array = []
	var enemies: Array = []
	var resources: Array = []
	var weather_override: Globals.Weather = Globals.Weather.CLEAR
	var difficulty_level: int = 1
	var ambient_color: Color = Color.WHITE
	
	func contains(pos: Vector3) -> bool:
		return bounds.has_point(pos)

var regions: Dictionary = {}
var current_region: Region
var current_region_name: String = ""

signal region_changed(old_region: String, new_region: String)

func _ready() -> void:
	_define_regions()

func _define_regions() -> void:
	_add_region("Everbright Fields", Globals.RegionType.PLAINS, AABB(Vector3(-512, -10, -512), Vector3(1024, 100, 1024)), 1, Color(0.8, 0.9, 0.7))
	_add_region("Verdant Forest", Globals.RegionType.FOREST, AABB(Vector3(512, -10, -512), Vector3(1024, 100, 1024)), 5, Color(0.3, 0.6, 0.2))
	_add_region("Scorched Desert", Globals.RegionType.DESERT, AABB(Vector3(-1024, -10, 512), Vector3(1024, 100, 1024)), 15, Color(0.8, 0.6, 0.3))
	_add_region("Frostpeak Mountains", Globals.RegionType.MOUNTAIN, AABB(Vector3(512, -10, 512), Vector3(1024, 200, 1024)), 25, Color(0.9, 0.9, 1.0))
	_add_region("Murkmire Swamp", Globals.RegionType.SWAMP, AABB(Vector3(-1024, -10, -1024), Vector3(1024, 50, 1024)), 35, Color(0.2, 0.3, 0.1))
	_add_region("Ashlands", Globals.RegionType.VOLCANIC, AABB(Vector3(0, -10, -1024), Vector3(1024, 100, 1024)), 50, Color(0.4, 0.1, 0.0))
	_add_region("Sunken Shores", Globals.RegionType.OCEAN, AABB(Vector3(-1024, -30, 0), Vector3(1024, 40, 1024)), 10, Color(0.2, 0.4, 0.6))
	_add_region("Ironhart Town", Globals.RegionType.TOWN, AABB(Vector3(0, -5, 0), Vector3(128, 20, 128)), 1, Color(0.7, 0.65, 0.55))
	_add_region("Frozen Tundra", Globals.RegionType.TUNDRA, AABB(Vector3(1024, -10, 1024), Vector3(1024, 100, 1024)), 40, Color(0.8, 0.85, 0.9))

func _add_region(name: String, type: Globals.RegionType, bounds: AABB, level: int, ambient: Color) -> void:
	var region = Region.new()
	region.name = name
	region.region_type = type
	region.bounds = bounds
	region.difficulty_level = level
	region.ambient_color = ambient
	regions[name] = region

func get_region_at(position: Vector3) -> Region:
	for rname in regions:
		var region = regions[rname]
		if region.contains(position):
			return region
	return null

func get_region(name: String) -> Region:
	return regions.get(name)

func update_player_region(player_position: Vector3) -> void:
	var region = get_region_at(player_position)
	if not region:
		return
	if region.name != current_region_name:
		var old = current_region_name
		current_region_name = region.name
		current_region = region
		region_changed.emit(old, region.name)

func get_spawn_point(region_name: String) -> Vector3:
	var region = regions.get(region_name)
	if not region or region.spawn_points.is_empty():
		return Vector3.ZERO
	return region.spawn_points[randi() % len(region.spawn_points)]

func get_difficulty(region_name: String) -> int:
	var region = regions.get(region_name)
	return region.difficulty_level if region else 1

func get_region_type(region_name: String) -> Globals.RegionType:
	var region = regions.get(region_name)
	return region.region_type if region else Globals.RegionType.PLAINS

func get_ambient_color(region_name: String) -> Color:
	var region = regions.get(region_name)
	return region.ambient_color if region else Color.WHITE
