class_name AssetManager
extends Node
const Globals = preload("res://scripts/core/globals.gd")

signal assets_loaded()
signal asset_error(path: String, error: String)

var sprite_cache: Dictionary = {}
var icon_cache: Dictionary = {}
var scene_cache: Dictionary = {}
var texture_cache: Dictionary = {}
var material_cache: Dictionary = {}

var is_initialized: bool = false
var assets_to_load: int = 0
var assets_loaded_count: int = 0

const SPRITE_PATHS = {
	player = "res://art/characters/player/",
	enemies = "res://art/characters/enemies/",
	npc = "res://art/characters/npcs/"
}

func _ready() -> void:
	_generate_placeholder_assets()

func _generate_placeholder_assets() -> void:
	_generate_player_sprites()
	_generate_weapon_textures()
	_generate_skill_icons()
	_generate_item_icons()
	_generate_particle_textures()
	_generate_tile_textures()

func _generate_player_sprites() -> void:
	for dir_idx in range(4):
		for frame in range(4):
			var img = AssetGenerator.generate_character_sprite(
				Vector2i(32, 48),
				Color(0.3, 0.6, 0.9),
				Globals.WeaponType.SWORD,
				frame
			)
			var key = "player_idle_%d_%d" % [dir_idx, frame]
			_save_texture(key, img)

func _generate_weapon_textures() -> void:
	for type in Globals.WeaponType.values():
		for rarity in Globals.Rarity.values():
			for tier in range(1, 5):
				var img = AssetGenerator.generate_weapon_sprite(type, rarity, tier)
				var key = "weapon_%s_%s_t%d" % [Globals.WeaponType.keys()[type].to_lower(), Globals.Rarity.keys()[rarity].to_lower(), tier]
				_save_texture(key, img)

func _generate_skill_icons() -> void:
	var skill_types = ["melee", "magic", "support", "summon", "passive"]
	for st in skill_types:
		for element in Globals.Element.values():
			var img = AssetGenerator.generate_skill_icon(st, element)
			var key = "icon_skill_%s_%s" % [st, Globals.Element.keys()[element].to_lower()]
			_save_texture(key, img)

func _generate_item_icons() -> void:
	var item_types = ["potion_health", "potion_mana", "scroll_teleport", "gem_strength", "material_ore", "material_wood"]
	for it in item_types:
		for rarity in Globals.Rarity.values():
			var img = AssetGenerator.generate_item_icon(it, rarity)
			var key = "icon_item_%s_%s" % [it, Globals.Rarity.keys()[rarity].to_lower()]
			_save_texture(key, img)

func _generate_particle_textures() -> void:
	var shapes = ["circle", "square", "star", "diamond"]
	var colors = [Color(1, 1, 1), Color(1, 0.3, 0), Color(0.3, 0.6, 1), Color(1, 0.9, 0), Color(0.6, 0.2, 1)]
	for shape in shapes:
		for i in range(len(colors)):
			var img = AssetGenerator.generate_particle_texture(16, shape, colors[i])
			var key = "particle_%s_%d" % [shape, i]
			_save_texture(key, img)

func _generate_tile_textures() -> void:
	var tile_colors = {
		grass = Color(0.3, 0.6, 0.2),
		dirt = Color(0.5, 0.35, 0.2),
		stone = Color(0.4, 0.4, 0.4),
		sand = Color(0.7, 0.65, 0.4),
		snow = Color(0.9, 0.92, 0.95),
		water = Color(0.2, 0.4, 0.6)
	}
	for tname in tile_colors:
		var img = Image.create(32, 32, false, Image.FORMAT_RGBA8)
		var color = tile_colors[tname]
		img.fill(color)
		img.set_pixel(0, 0, color.darkened(0.2))
		img.set_pixel(31, 0, color.darkened(0.15))
		img.set_pixel(0, 31, color.darkened(0.1))
		img.set_pixel(31, 31, color.darkened(0.05))
		var key = "tile_%s" % tname
		_save_texture(key, img)

func _save_texture(key: String, img: Image) -> void:
	var texture = ImageTexture.create_from_image(img)
	texture_cache[key] = texture

func get_texture(key: String) -> ImageTexture:
	return texture_cache.get(key)

func get_weapon_sprite(type: Globals.WeaponType, rarity: Globals.Rarity, tier: int) -> ImageTexture:
	var key = "weapon_%s_%s_t%d" % [Globals.WeaponType.keys()[type].to_lower(), Globals.Rarity.keys()[rarity].to_lower(), min(tier, 4)]
	return get_texture(key)

func get_skill_icon(skill_type: String, element: int) -> ImageTexture:
	var key = "icon_skill_%s_%s" % [skill_type, Globals.Element.keys()[element].to_lower()]
	return get_texture(key)

func get_item_icon(item_type: String, rarity: Globals.Rarity) -> ImageTexture:
	var key = "icon_item_%s_%s" % [item_type, Globals.Rarity.keys()[rarity].to_lower()]
	return get_texture(key)

func get_particle_texture(shape: String, variant: int = 0) -> ImageTexture:
	var key = "particle_%s_%d" % [shape, variant]
	return get_texture(key)

func get_tile_texture(name: String) -> ImageTexture:
	var key = "tile_%s" % name
	return get_texture(key)

func get_character_sprite(state: String, direction: int, frame: int) -> ImageTexture:
	var key = "player_%s_%d_%d" % [state, direction, frame]
	return get_texture(key)

func save_textures_to_disk() -> void:
	var dir = DirAccess.open("res://")
	if not dir.dir_exists("art/generated"):
		dir.make_dir_recursive("art/generated")
	
	for key in texture_cache:
		var texture = texture_cache[key]
		var image = texture.get_image()
		var path = "res://art/generated/%s.png" % key
		if dir.file_exists(path):
			continue
		var err = image.save_png(path)
		if err != OK:
			push_warning("Failed to save texture: %s" % key)

func clear_cache() -> void:
	sprite_cache.clear()
	icon_cache.clear()
	scene_cache.clear()
	texture_cache.clear()
	material_cache.clear()
