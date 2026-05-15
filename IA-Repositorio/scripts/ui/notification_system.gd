class_name NotificationSystem
extends Control

class Notification:
	var id: String
	var text: String
	var type: String  # info, success, warning, error, quest, levelup, loot
	var duration: float
	var icon: Texture2D
	var data: Dictionary

@export var container: VBoxContainer
@export var max_visible: int = 5
@export var default_duration: float = 3.0
@export var queue: Array = []
@export var active_notifications: Array = []
@export var notification_height: int = 40

signal notification_shown(notification: Notification)
signal notification_hidden(notification: Notification)

func show_notification(text: String, type: String = "info", duration: float = -1.0, icon: Texture2D = null, data: Dictionary = {}) -> void:
	var n = Notification.new()
	n.id = str(Time.get_ticks_us())
	n.text = text
	n.type = type
	n.duration = duration if duration >= 0 else default_duration
	n.icon = icon
	n.data = data
	
	if active_notifications.size() < max_visible:
		_display_notification(n)
	else:
		queue.append(n)

func _display_notification(notification: Notification) -> void:
	var panel = Panel.new()
	panel.name = notification.id
	panel.custom_minimum_size = Vector2(300, notification_height)
	
	var hbox = HBoxContainer.new()
	hbox.anchor_left = 0.02
	hbox.anchor_top = 0.1
	hbox.anchor_right = 0.98
	hbox.anchor_bottom = 0.9
	
	# Icon
	if notification.icon:
		var icon_rect = TextureRect.new()
		icon_rect.texture = notification.icon
		icon_rect.custom_minimum_size = Vector2(20, 20)
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
		hbox.add_child(icon_rect)
	
	# Text
	var label = Label.new()
	label.text = notification.text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(label)
	
	panel.add_child(hbox)
	
	# Style by type
	var style = panel.get_theme_stylebox("panel", "Panel")
	var color = _type_color(notification.type)
	if style:
		style.bg_color = color
	
	container.add_child(panel)
	active_notifications.append(notification)
	
	# Fade in
	panel.modulate = Color(1, 1, 1, 0)
	var tween = create_tween()
	tween.tween_property(panel, "modulate", Color.WHITE, 0.2)
	
	# Remove after duration
	await get_tree().create_timer(notification.duration).timeout
	_hide_notification(notification.id)

func _hide_notification(notification_id: String) -> void:
	var panel = container.get_node_or_null(notification_id)
	if panel:
		var tween = create_tween()
		tween.tween_property(panel, "modulate", Color(1, 1, 1, 0), 0.3)
		await tween.finished
		panel.queue_free()
	
	var idx = -1
	for i in range(active_notifications.size()):
		if active_notifications[i].id == notification_id:
			idx = i
			break
	
	if idx >= 0:
		var n = active_notifications[idx]
		active_notifications.remove_at(idx)
		notification_hidden.emit(n)
		
		# Process queue
		if queue.size() > 0:
			var next = queue.pop_front()
			_display_notification(next)

func _type_color(type: String) -> Color:
	match type:
		"success": return Color(0.1, 0.4, 0.1, 0.9)
		"warning": return Color(0.4, 0.3, 0.1, 0.9)
		"error": return Color(0.4, 0.1, 0.1, 0.9)
		"quest": return Color(0.3, 0.3, 0.5, 0.9)
		"levelup": return Color(0.4, 0.3, 0.0, 0.9)
		"loot": return Color(0.2, 0.4, 0.3, 0.9)
		_: return Color(0.2, 0.2, 0.3, 0.9)

func clear_all() -> void:
	for child in container.get_children():
		child.queue_free()
	active_notifications.clear()
	queue.clear()
