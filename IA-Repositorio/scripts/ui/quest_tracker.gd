class_name QuestTracker
extends VBoxContainer

var tracked_quests: Array = []  # Array of quest_ids
var quest_manager: QuestManager
var quest_labels: Dictionary = {}  # quest_id -> Label
var tracked_count: int = 0
var max_tracked: int = 5

signal quest_untracked(quest_id: String)

func _ready() -> void:
	quest_manager = get_node_or_null("/root/QuestManager")
	if quest_manager:
		quest_manager.quest_updated.connect(_on_quest_updated)
		quest_manager.quest_completed.connect(_on_quest_completed)
		quest_manager.quest_accepted.connect(_on_quest_accepted)

func track_quest(quest_id: String) -> void:
	if track_count() >= max_tracked or quest_id in tracked_quests:
		return
	tracked_quests.append(quest_id)
	_add_quest_label(quest_id)

func untrack_quest(quest_id: String) -> void:
	tracked_quests.erase(quest_id)
	var label = quest_labels.get(quest_id)
	if label:
		label.queue_free()
		quest_labels.erase(quest_id)
	quest_untracked.emit(quest_id)

func toggle_track(quest_id: String) -> void:
	if quest_id in tracked_quests:
		untrack_quest(quest_id)
	else:
		track_quest(quest_id)

func track_count() -> int:
	return tracked_quests.size()

func clear_tracked() -> void:
	for qid in tracked_quests.duplicate():
		untrack_quest(qid)

func _add_quest_label(quest_id: String) -> void:
	var quest = quest_manager.get_active_quest(quest_id) if quest_manager else null
	if not quest:
		return
	
	var quest_box = VBoxContainer.new()
	
	# Quest title
	var title_label = Label.new()
	title_label.text = quest.quest_name
	title_label.add_theme_color_override("font_color", Color(1.0, 0.8, 0.3))
	title_label.add_theme_font_size_override("font_size", 14)
	quest_box.add_child(title_label)
	
	# Quest objectives
	var obj_label = Label.new()
	obj_label.text = _get_objective_text(quest)
	obj_label.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8))
	obj_label.add_theme_font_size_override("font_size", 11)
	quest_box.add_child(obj_label)
	
	quest_labels[quest_id] = quest_box
	add_child(quest_box)

func _get_objective_text(quest: Quest) -> String:
	var text = ""
	for i in range(quest.objectives.size()):
		var obj = quest.objectives[i]
		var completed = obj.get("completed", false)
		var icon = "•" if not completed else "✓"
		
		if obj.has("target_name") and obj.has("required"):
			text += "%s %s: %d/%d\n" % [icon, obj.target_name, obj.current, obj.required]
		elif obj.has("item_name") and obj.has("required"):
			text += "%s %s: %d/%d\n" % [icon, obj.item_name, obj.current, obj.required]
		elif obj.has("zone_name"):
			text += "%s Explore: %s\n" % [icon, obj.zone_name]
		elif obj.has("description"):
			text += "%s %s\n" % [icon, obj.description]
		else:
			text += "%s Objective %d\n" % [icon, i + 1]
	return text

func _update_quest_label(quest_id: String) -> void:
	var label = quest_labels.get(quest_id)
	if not label:
		return
	var quest = quest_manager.get_active_quest(quest_id) if quest_manager else null
	if not quest:
		untrack_quest(quest_id)
		return
	
	# Update objective label (second child)
	if label.get_child_count() >= 2:
		var obj_label = label.get_child(1)
		if obj_label is Label:
			obj_label.text = _get_objective_text(quest)

func _on_quest_updated(quest_id: String) -> void:
	if quest_id in tracked_quests:
		_update_quest_label(quest_id)

func _on_quest_completed(quest_id: String) -> void:
	if quest_id in tracked_quests:
		var label = quest_labels.get(quest_id)
		if label:
			label.modulate = Color(0.5, 0.8, 0.5)
		call_deferred("_remove_delayed", quest_id, 3.0)

func _on_quest_accepted(quest_id: String) -> void:
	if track_count() < max_tracked and quest_id not in tracked_quests:
		track_quest(quest_id)

func _remove_delayed(quest_id: String, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	if quest_id in tracked_quests:
		untrack_quest(quest_id)

func clear() -> void:
	for child in get_children():
		child.queue_free()
	tracked_quests.clear()
	quest_labels.clear()
