class_name QuestObjective
extends Node

var quest_ref: Quest
var objective_index: int = 0

signal objective_updated(quest_id: String, index: int, current: int, required: int)
signal objective_completed(quest_id: String, index: int)

func _init(quest: Quest, index: int):
	quest_ref = quest
	objective_index = index

func get_objective_data() -> Dictionary:
	if not quest_ref or objective_index >= quest_ref.objectives.size():
		return {}
	return quest_ref.objectives[objective_index]

func progress(amount: int = 1) -> void:
	var obj = get_objective_data()
	if obj.is_empty() or obj.get("completed", false):
		return
	
	obj.current = obj.get("current", 0) + amount
	if obj.has("required") and obj.current >= obj.required:
		obj.current = obj.required
		obj.completed = true
		_on_completed()
	else:
		objective_updated.emit(quest_ref.quest_id, objective_index, obj.current, obj.required)

func set_completed(completed: bool = true) -> void:
	var obj = get_objective_data()
	if obj.is_empty():
		return
	obj.completed = completed
	if completed:
		if obj.has("current") and obj.has("required"):
			obj.current = obj.required
		_on_completed()

func _on_completed() -> void:
	objective_completed.emit(quest_ref.quest_id, objective_index)
	
	# Check if all objectives are done
	if quest_ref:
		var all_done = true
		for obj in quest_ref.objectives:
			if not obj.get("completed", false):
				all_done = false
				break
		if all_done:
			quest_ref.state = "completed"
			quest_ref.quest_completed.emit(quest_ref.quest_id)

func is_completed() -> bool:
	var obj = get_objective_data()
	return obj.get("completed", false)

func get_progress_text() -> String:
	var obj = get_objective_data()
	if obj.is_empty():
		return ""
	if obj.has("required") and obj.has("current"):
		return "%s: %d/%d" % [obj.get("target_name", ""), obj.current, obj.required]
	if obj.has("description"):
		return obj.description
	return ""
