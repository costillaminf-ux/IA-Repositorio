class_name BuffIndicator
extends HBoxContainer

class BuffIcon:
	var buff_id: String
	var name: String
	var icon: Texture2D
	var duration: float
	var max_duration: float
	var stacks: int = 1
	var is_debuff: bool = false
	var source: String = ""

var active_buffs: Dictionary = {}  # buff_id -> BuffIcon
var icon_scenes: Dictionary = {}  # buff_id -> Control

signal buff_added(buff_id: String, name: String)
signal buff_removed(buff_id: String)
signal buff_expired(buff_id: String)

func _process(delta: float) -> void:
	var to_remove = []
	for buff_id in active_buffs:
		var buff = active_buffs[buff_id]
		buff.duration -= delta
		if buff.duration <= 0:
			to_remove.append(buff_id)
		else:
			_update_icon_visual(buff_id)
	
	for buff_id in to_remove:
		remove_buff(buff_id)

func add_buff(buff_id: String, name: String, duration: float, is_debuff: bool = false, stacks: int = 1, icon: Texture2D = null, source: String = "") -> void:
	if buff_id in active_buffs:
		var existing = active_buffs[buff_id]
		existing.duration = max(existing.duration, duration)
		existing.stacks = min(existing.stacks + stacks, 99)
		_update_icon_visual(buff_id)
		return
	
	var buff = BuffIcon.new()
	buff.buff_id = buff_id
	buff.name = name
	buff.duration = duration
	buff.max_duration = duration
	buff.stacks = stacks
	buff.is_debuff = is_debuff
	buff.source = source
	
	active_buffs[buff_id] = buff
	_create_icon(buff)
	buff_added.emit(buff_id, name)

func remove_buff(buff_id: String) -> void:
	active_buffs.erase(buff_id)
	var icon = icon_scenes.get(buff_id)
	if icon:
		icon.queue_free()
		icon_scenes.erase(buff_id)
	buff_removed.emit(buff_id)

func has_buff(buff_id: String) -> bool:
	return buff_id in active_buffs

func get_buff_stacks(buff_id: String) -> int:
	var buff = active_buffs.get(buff_id)
	return buff.stacks if buff else 0

func get_buff_duration(buff_id: String) -> float:
	var buff = active_buffs.get(buff_id)
	return buff.duration if buff else 0.0

func get_active_buffs_list() -> Array:
	var list = []
	for buff_id in active_buffs:
		list.append(active_buffs[buff_id])
	return list

func clear_all_buffs() -> void:
	for buff_id in active_buffs.keys():
		remove_buff(buff_id)

func _create_icon(buff: BuffIcon) -> void:
	var container = VBoxContainer.new()
	
	var icon_rect = TextureRect.new()
	if buff.icon:
		icon_rect.texture = buff.icon
	icon_rect.custom_minimum_size = Vector2(24, 24)
	icon_rect.expand_mode = TextureRect.EXPAND_KEEP_SIZE
	
	var label = Label.new()
	label.text = str(buff.stacks) if buff.stacks > 1 else ""
	label.add_theme_color_override("font_color", Color.WHITE)
	label.add_theme_font_size_override("font_size", 10)
	
	container.add_child(icon_rect)
	container.add_child(label)
	
	var bg_color = Color(0.2, 0.5, 0.2, 0.7) if not buff.is_debuff else Color(0.5, 0.2, 0.2, 0.7)
	icon_rect.modulate = bg_color
	
	add_child(container)
	icon_scenes[buff.buff_id] = container

func _update_icon_visual(buff_id: String) -> void:
	var buff = active_buffs.get(buff_id)
	var icon = icon_scenes.get(buff_id)
	if not buff or not icon:
		return
	
	var progress = buff.duration / buff.max_duration
	if icon.get_child_count() > 0:
		var icon_rect = icon.get_child(0)
		if icon_rect is TextureRect:
			icon_rect.modulate.a = 0.5 + 0.5 * progress
	
	if icon.get_child_count() > 1:
		var label = icon.get_child(1)
		if label is Label:
			label.text = str(buff.stacks) if buff.stacks > 1 else ""
