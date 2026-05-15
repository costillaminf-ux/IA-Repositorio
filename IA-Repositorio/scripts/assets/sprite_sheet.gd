class_name SpriteSheet
extends Resource

@export var texture: Texture2D
@export var frame_size: Vector2i = Vector2i(32, 48)
@export var frames_per_row: int = 4
@export var rows: int = 4
@export var animations: Dictionary = {}
@export var pivot: Vector2 = Vector2(0.5, 1.0)

class AnimationDef:
	var name: String
	var row: int
	var frame_start: int
	var frame_end: int
	var speed: float = 8.0
	var loop: bool = true

func get_frame(anim_name: String, frame_index: int) -> AtlasTexture:
	var anim = _get_anim(anim_name)
	if not anim:
		return null
	var frame = anim.frame_start + frame_index % (anim.frame_end - anim.frame_start + 1)
	var col = frame % frames_per_row
	var row = anim.row
	var atlas = AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(
		col * frame_size.x,
		row * frame_size.y,
		frame_size.x,
		frame_size.y
	)
	return atlas

func get_frame_count(anim_name: String) -> int:
	var anim = _get_anim(anim_name)
	if not anim:
		return 1
	return anim.frame_end - anim.frame_start + 1

func get_anim_speed(anim_name: String) -> float:
	var anim = _get_anim(anim_name)
	return anim.speed if anim else 8.0

func anim_loops(anim_name: String) -> bool:
	var anim = _get_anim(anim_name)
	return anim.loop if anim else true

func _get_anim(anim_name: String) -> AnimationDef:
	if animations.has(anim_name):
		return animations[anim_name]
	return null

static func create_player_sheet() -> SpriteSheet:
	var sheet = SpriteSheet.new()
	sheet.frame_size = Vector2i(32, 48)
	sheet.frames_per_row = 4
	sheet.rows = 5
	sheet.animations = {
		idle = _anim("idle", 0, 0, 3, 4.0, true),
		walk = _anim("walk", 1, 0, 3, 8.0, true),
		run = _anim("run", 1, 0, 3, 12.0, true),
		attack = _anim("attack", 2, 0, 2, 10.0, false),
		cast = _anim("cast", 2, 3, 3, 6.0, false),
		dodge = _anim("dodge", 3, 0, 1, 12.0, false),
		death = _anim("death", 3, 2, 3, 4.0, false)
	}
	return sheet

static func _anim(name: String, row: int, start: int, end: int, speed: float, loop: bool) -> Dictionary:
	return { name = name, row = row, frame_start = start, frame_end = end, speed = speed, loop = loop }
