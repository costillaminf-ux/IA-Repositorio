class_name AssetGenerator
extends Node
const Globals = preload("res://scripts/core/globals.gd")

static func generate_character_sprite(size: Vector2i = Vector2i(32, 48), color: Color = Color(0.3, 0.6, 0.9), weapon_type: Globals.WeaponType = Globals.WeaponType.SWORD, frame: int = 0) -> Image:
	var img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	
	var cx = size.x / 2
	var cy = size.y / 2
	var body_color = color
	var skin_color = Color(0.9, 0.75, 0.6)
	var armor_color = Color(0.4, 0.4, 0.5)
	
	# Head
	_draw_rect(img, cx - 4, 2, 8, 8, skin_color)
	_draw_pixel(img, cx, 3, Color(0.1, 0.1, 0.1))
	_draw_pixel(img, cx - 2, 3, Color(0.1, 0.1, 0.1))
	_draw_pixel(img, cx + 2, 3, Color(0.1, 0.1, 0.1))
	_draw_pixel(img, cx, 5, Color(0.8, 0.6, 0.3))
	
	# Body / Armor
	_draw_rect(img, cx - 5, 10, 10, 12, body_color)
	_draw_rect(img, cx - 5, 10, 10, 2, armor_color)
	_draw_rect(img, cx - 6, 13, 12, 1, armor_color.lightened(0.2))
	
	# Shoulder pads
	_draw_rect(img, cx - 7, 10, 2, 4, armor_color)
	_draw_rect(img, cx + 5, 10, 2, 4, armor_color)
	
	# Arms
	var arm_offset = int(sin(frame * 0.3) * 2) if frame > 0 else 0
	_draw_rect(img, cx - 7, 14 + arm_offset, 2, 8, skin_color)
	_draw_rect(img, cx + 5, 14 - arm_offset, 2, 8, skin_color)
	
	# Legs
	var leg_offset = int(sin(frame * 0.3 + 1.0) * 2) if frame > 0 else 0
	_draw_rect(img, cx - 4, 22, 3, 8, Color(0.2, 0.15, 0.1))
	_draw_rect(img, cx + 1, 22, 3, 8, Color(0.2, 0.15, 0.1))
	
	# Boots
	_draw_rect(img, cx - 4, 28, 3, 2, Color(0.3, 0.2, 0.1))
	_draw_rect(img, cx + 1, 28, 3, 2, Color(0.3, 0.2, 0.1))
	_draw_rect(img, cx - 5, 26 + leg_offset, 1, 2, Color(0.3, 0.2, 0.1))
	_draw_rect(img, cx + 4, 26 - leg_offset, 1, 2, Color(0.3, 0.2, 0.1))
	
	# Weapon based on type
	match weapon_type:
		Globals.WeaponType.SWORD:
			_draw_rect(img, cx + 6, 12, 2, 14, Color(0.7, 0.7, 0.8))
			_draw_rect(img, cx + 6, 10, 2, 2, Color(0.6, 0.4, 0.2))
		Globals.WeaponType.AXE:
			_draw_rect(img, cx + 5, 11, 4, 4, Color(0.6, 0.6, 0.7))
			_draw_rect(img, cx + 7, 12, 1, 10, Color(0.5, 0.3, 0.1))
		Globals.WeaponType.STAFF:
			_draw_rect(img, cx + 6, 8, 1, 16, Color(0.5, 0.3, 0.1))
			_draw_pixel(img, cx + 6, 7, Color(0.3, 0.6, 1.0))
		Globals.WeaponType.BOW:
			_draw_rect(img, cx + 6, 10, 1, 12, Color(0.5, 0.3, 0.1))
			_draw_pixel(img, cx + 7, 14, Color(0.6, 0.4, 0.2))
		Globals.WeaponType.SHIELD:
			_draw_rect(img, cx - 8, 12, 3, 8, Color(0.5, 0.4, 0.6))
			_draw_rect(img, cx - 8, 12, 3, 1, Color(0.7, 0.6, 0.8))
	
	return img

static func generate_weapon_sprite(weapon_type: Globals.WeaponType, rarity: Globals.Rarity, tier: int, size: Vector2i = Vector2i(32, 32)) -> Image:
	var img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	
	var rarity_color = _rarity_color(rarity)
	var metal_color = Color(0.6, 0.6, 0.7)
	var handle_color = Color(0.4, 0.2, 0.1)
	
	var cx = size.x / 2
	var cy = size.y / 2
	
	match weapon_type:
		Globals.WeaponType.SWORD:
			_draw_rect(img, cx - 1, 2, 2, 16, metal_color)
			_draw_rect(img, cx - 2, 18, 4, 4, handle_color)
			_draw_pixel(img, cx, 18, Color(0.7, 0.5, 0.2))
			_draw_rect(img, cx - 3, 4, 6, 1, rarity_color)
		Globals.WeaponType.AXE:
			_draw_rect(img, cx - 1, 12, 2, 8, handle_color)
			_draw_rect(img, cx - 4, 2, 8, 6, metal_color)
			_draw_rect(img, cx - 3, 8, 6, 2, metal_color)
			_draw_rect(img, cx - 5, 3, 2, 5, rarity_color)
		Globals.WeaponType.STAFF:
			_draw_rect(img, cx - 1, 2, 2, 20, handle_color)
			_draw_pixel(img, cx, 1, rarity_color)
			_draw_pixel(img, cx - 1, 1, rarity_color)
			_draw_pixel(img, cx + 1, 1, rarity_color)
		Globals.WeaponType.BOW:
			_draw_rect(img, cx, 2, 1, 18, handle_color)
			_draw_rect(img, cx - 6, 8, 12, 1, metal_color)
			_draw_pixel(img, cx - 6, 9, metal_color)
			_draw_pixel(img, cx + 6, 9, metal_color)
			_draw_rect(img, cx - 3, 9, 6, 4, rarity_color)
		Globals.WeaponType.DAGGER:
			_draw_rect(img, cx - 1, 2, 2, 10, metal_color)
			_draw_rect(img, cx - 1, 12, 2, 4, handle_color)
			_draw_rect(img, cx - 1, 2, 2, 1, rarity_color)
		Globals.WeaponType.SPEAR:
			_draw_rect(img, cx - 1, 2, 2, 12, metal_color)
			_draw_rect(img, cx - 3, 2, 6, 2, metal_color)
			_draw_rect(img, cx - 1, 14, 2, 10, handle_color)
			_draw_rect(img, cx - 2, 2, 4, 1, rarity_color)
	
	if tier >= 3:
		_draw_outline_glow(img, rarity_color)
	
	return img

static func generate_icon(size: Vector2i = Vector2i(32, 32), shape: String = "circle", color: Color = Color.WHITE, symbol: String = "") -> Image:
	var img = Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	
	match shape:
		"circle":
			_draw_circle(img, size.x / 2, size.y / 2, size.x / 2 - 1, color)
		"square":
			_draw_rect(img, 1, 1, size.x - 2, size.y - 2, color)
		"diamond":
			_draw_diamond(img, size.x / 2, size.y / 2, size.x / 2 - 1, color)
		"hex":
			_draw_hexagon(img, size.x / 2, size.y / 2, size.x / 2 - 1, color)
	
	_draw_outline(img, 0, 0, size.x, size.y, Color(0.1, 0.1, 0.1))
	
	return img

static func generate_skill_icon(skill_type: String, element: Globals.Element, size: Vector2i = Vector2i(32, 32)) -> Image:
	var element_color = _element_color(element)
	return generate_icon(size, _icon_shape_for_skill(skill_type), element_color)

static func generate_item_icon(item_type: String, rarity: Globals.Rarity, size: Vector2i = Vector2i(32, 32)) -> Image:
	var color = _rarity_color(rarity)
	var shape = "square"
	match item_type.split("_")[0]:
		"potion": shape = "circle"
		"scroll": shape = "diamond"
		"gem": shape = "hex"
	return generate_icon(size, shape, color)

static func generate_particle_texture(size: int = 8, shape: String = "circle", color: Color = Color.WHITE) -> Image:
	var img = Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color.TRANSPARENT)
	
	match shape:
		"circle":
			_draw_circle_smooth(img, size / 2, size / 2, size / 2 - 1, color)
		"square":
			_draw_rect(img, 0, 0, size, size, color)
		"star":
			_draw_star(img, size / 2, size / 2, size / 2 - 1, color)
		"diamond":
			_draw_diamond(img, size / 2, size / 2, size / 2 - 1, color)
	
	return img

static func generate_normal_map(img: Image, strength: float = 1.0) -> Image:
	var w = img.get_width()
	var h = img.get_height()
	var normal = Image.create(w, h, false, Image.FORMAT_RGBA8)
	
	for y in range(h):
		for x in range(w):
			var height = img.get_pixel(x, y).a
			var h_l = img.get_pixel(max(0, x - 1), y).a if x > 0 else height
			var h_r = img.get_pixel(min(w - 1, x + 1), y).a if x < w - 1 else height
			var h_d = img.get_pixel(x, max(0, y - 1)).a if y > 0 else height
			var h_u = img.get_pixel(x, min(h - 1, y + 1)).a if y < h - 1 else height
			
			var nx = (h_l - h_r) * strength
			var ny = (h_d - h_u) * strength
			var nz = sqrt(max(0.0, 1.0 - nx * nx - ny * ny))
			
			var r = int((nx * 0.5 + 0.5) * 255)
			var g = int((ny * 0.5 + 0.5) * 255)
			var b = int(nz * 255)
			
			normal.set_pixel(x, y, Color(r / 255.0, g / 255.0, b / 255.0, 1.0))
	
	return normal

static func _draw_pixel(img: Image, x: int, y: int, color: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, color)

static func _draw_rect(img: Image, rx: int, ry: int, rw: int, rh: int, color: Color) -> void:
	for x in range(max(0, rx), min(img.get_width(), rx + rw)):
		for y in range(max(0, ry), min(img.get_height(), ry + rh)):
			img.set_pixel(x, y, color)

static func _draw_circle(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if x * x + y * y <= radius * radius:
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, color)

static func _draw_circle_smooth(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for x in range(-radius - 1, radius + 2):
		for y in range(-radius - 1, radius + 2):
			var dist = sqrt(x * x + y * y)
			if dist <= radius:
				var alpha = 1.0
				if dist > radius - 1:
					alpha = radius - dist
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					var existing = img.get_pixel(px, py)
					var blended = Color(color.r, color.g, color.b, alpha)
					img.set_pixel(px, py, blended)

static func _draw_diamond(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			if abs(x) + abs(y) <= radius:
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, color)

static func _draw_hexagon(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			var dx = abs(x)
			var dy = abs(y)
			if dy * 1.732 + dx * 0.5 <= radius * 1.5:
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, color)

static func _draw_star(img: Image, cx: int, cy: int, radius: int, color: Color) -> void:
	for x in range(-radius, radius + 1):
		for y in range(-radius, radius + 1):
			var angle = atan2(y, x)
			var dist = sqrt(x * x + y * y)
			var spikes = 5.0
			var star_radius = radius * (0.5 + 0.5 * abs(cos(angle * spikes)))
			if dist <= star_radius:
				var px = cx + x
				var py = cy + y
				if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
					img.set_pixel(px, py, color)

static func _draw_outline(img: Image, ox: int, oy: int, w: int, h: int, color: Color) -> void:
	for x in range(ox, ox + w):
		_draw_pixel(img, x, oy, color)
		_draw_pixel(img, x, oy + h - 1, color)
	for y in range(oy, oy + h):
		_draw_pixel(img, ox, y, color)
		_draw_pixel(img, ox + w - 1, y, color)

static func _draw_outline_glow(img: Image, color: Color) -> void:
	var w = img.get_width()
	var h = img.get_height()
	var glow = Color(color.r, color.g, color.b, 0.3)
	for x in range(w):
		for y in range(h):
			if img.get_pixel(x, y).a > 0:
				if x > 0 and img.get_pixel(x - 1, y).a == 0:
					_draw_pixel(img, x - 1, y, glow)
				if x < w - 1 and img.get_pixel(x + 1, y).a == 0:
					_draw_pixel(img, x + 1, y, glow)
				if y > 0 and img.get_pixel(x, y - 1).a == 0:
					_draw_pixel(img, x, y - 1, glow)
				if y < h - 1 and img.get_pixel(x, y + 1).a == 0:
					_draw_pixel(img, x, y + 1, glow)

static func _rarity_color(rarity: Globals.Rarity) -> Color:
	match rarity:
		Globals.Rarity.UNCOMMON: return Color(0.2, 0.8, 0.2)
		Globals.Rarity.RARE: return Color(0.2, 0.4, 1.0)
		Globals.Rarity.EPIC: return Color(0.6, 0.2, 1.0)
		Globals.Rarity.LEGENDARY: return Color(1.0, 0.6, 0.0)
		Globals.Rarity.MYTHIC: return Color(1.0, 0.1, 0.1)
		_: return Color(0.7, 0.7, 0.7)

static func _element_color(element: Globals.Element) -> Color:
	match element:
		Globals.Element.FIRE: return Color(1.0, 0.3, 0.0)
		Globals.Element.ICE: return Color(0.3, 0.6, 1.0)
		Globals.Element.LIGHTNING: return Color(1.0, 0.9, 0.0)
		Globals.Element.HOLY: return Color(1.0, 0.9, 0.6)
		Globals.Element.DARK: return Color(0.4, 0.1, 0.4)
		Globals.Element.POISON: return Color(0.2, 0.7, 0.2)
		Globals.Element.ARCANE: return Color(0.8, 0.2, 0.8)
		_: return Color(0.7, 0.7, 0.7)

static func _icon_shape_for_skill(skill_type: String) -> String:
	match skill_type:
		"melee": return "square"
		"magic": return "diamond"
		"support": return "circle"
		"summon": return "hex"
		"passive": return "hex"
	return "circle"
