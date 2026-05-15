class_name QuestLog
extends Control

@export var quest_list_container: VBoxContainer
@export var quest_detail_panel: Panel
@export var quest_title_label: Label
@export var quest_description_label: Label
@export var quest_objectives_label: Label
@export var quest_rewards_label: Label
@export var quest_giver_label: Label
@export var quest_zone_label: Label
@export var no_quest_label: Label
@export var tab_container: TabContainer
@export var active_quests_container: VBoxContainer
@export var completed_quests_container: VBoxContainer
@export var available_quests_container: VBoxContainer

var is_open: bool = false
var selected_quest: Quest = null
var quest_buttons: Dictionary = {}  # quest_id -> Button
var quest_manager: QuestManager

signal quest_selected(quest: Quest)
signal quest_tracked(quest: Quest)
signal quest_abandoned(quest: Quest)

func _ready() -> void:
	hide()
	quest_manager = get_node_or_null("/root/QuestManager")

func setup(qm: QuestManager) -> void:
	quest_manager = qm
	if not quest_manager:
		return
	quest_manager.quest_accepted.connect(_on_quest_accepted)
	quest_manager.quest_completed.connect(_on_quest_completed)
	quest_manager.quest_updated.connect(_on_quest_updated)
	quest_manager.quest_turned_in.connect(_on_quest_turned_in)

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		refresh()

func open() -> void:
	is_open = true
	visible = true
	refresh()

func close() -> void:
	is_open = false
	visible = false

func refresh() -> void:
	if not quest_manager:
		return
	_populate_active_quests()
	_populate_completed_quests()
	_populate_available_quests()

func _populate_active_quests() -> void:
	if not active_quests_container:
		return
	_clear_container(active_quests_container)
	
	var active = quest_manager.get_all_active_quests()
	if active.is_empty():
		_add_empty_label(active_quests_container, "No active quests")
		return
	
	for quest in active:
		var btn = _create_quest_button(quest)
		if btn:
			active_quests_container.add_child(btn)
			quest_buttons[quest.quest_id] = btn

func _populate_completed_quests() -> void:
	if not completed_quests_container:
		return
	_clear_container(completed_quests_container)
	
	var completed = quest_manager.get_completed_quests()
	if completed.is_empty():
		_add_empty_label(completed_quests_container, "No completed quests")
		return
	
	for qid in completed:
		var quest = quest_manager.get_active_quest(qid)
		if not quest:
			continue
		var btn = _create_quest_button(quest)
		if btn:
			btn.modulate = Color(0.6, 0.6, 0.6)
			completed_quests_container.add_child(btn)

func _populate_available_quests() -> void:
	if not available_quests_container:
		return
	_clear_container(available_quests_container)
	
	var available = quest_manager.get_available_quests()
	if available.is_empty():
		_add_empty_label(available_quests_container, "No available quests")
		return
	
	for quest in available:
		var btn = _create_quest_button(quest)
		if btn:
			btn.modulate = Color(0.8, 1.0, 0.8)
			available_quests_container.add_child(btn)

func _create_quest_button(quest: Quest) -> Button:
	if not quest:
		return null
	var btn = Button.new()
	btn.text = quest.quest_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.tooltip_text = quest.description
	btn.pressed.connect(_on_quest_button_pressed.bind(quest.quest_id))
	return btn

func _add_empty_label(container: VBoxContainer, text: String) -> void:
	var label = Label.new()
	label.text = text
	label.modulate = Color(0.5, 0.5, 0.5)
	container.add_child(label)

func _clear_container(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()

func _on_quest_button_pressed(quest_id: String) -> void:
	var quest = quest_manager.get_active_quest(quest_id)
	if not quest:
		# Check available quests
		for q in quest_manager.get_available_quests():
			if q.quest_id == quest_id:
				quest = q
				break
	
	if not quest:
		return
	
	selected_quest = quest
	_display_quest_detail(quest)
	quest_selected.emit(quest)

func _display_quest_detail(quest: Quest) -> void:
	if not quest:
		_hide_detail()
		return
	
	if quest_title_label:
		quest_title_label.text = quest.quest_name
	if quest_description_label:
		quest_description_label.text = quest.description
	if quest_giver_label:
		quest_giver_label.text = "Quest Giver: %s" % quest.quest_giver
	if quest_zone_label:
		quest_zone_label.text = "Zone: %s" % quest.zone
	
	# Objectives
	if quest_objectives_label:
		var obj_text = ""
		for i in range(quest.objectives.size()):
			var obj = quest.objectives[i]
			var completed_icon = "[x]" if obj.get("completed", false) else "[ ]"
			if obj.has("target_name") and obj.has("required") and obj.has("current"):
				obj_text += "%s %s: %d/%d\n" % [completed_icon, obj.target_name, obj.current, obj.required]
			elif obj.has("item_name") and obj.has("required") and obj.has("current"):
				obj_text += "%s %s: %d/%d\n" % [completed_icon, obj.item_name, obj.current, obj.required]
			elif obj.has("description"):
				obj_text += "%s %s\n" % [completed_icon, obj.description]
			elif obj.has("zone_name"):
				obj_text += "%s %s\n" % [completed_icon, obj.zone_name]
			else:
				obj_text += "%s Objective %d\n" % [completed_icon, i + 1]
		quest_objectives_label.text = obj_text
	
	# Rewards
	if quest_rewards_label:
		var reward_text = ""
		var rewards = quest.rewards
		if rewards.get("experience", 0) > 0:
			reward_text += "EXP: %d\n" % rewards.experience
		if rewards.get("gold", 0) > 0:
			reward_text += "Gold: %d\n" % rewards.gold
		if rewards.get("items", []).size() > 0:
			reward_text += "Items: %s\n" % str(rewards.items)
		if reward_text == "":
			reward_text = "No rewards"
		quest_rewards_label.text = reward_text
	
	_show_detail()

func _display_available_quest_detail(quest: Quest) -> void:
	# Similar to full display but limited info
	_display_quest_detail(quest)

func _hide_detail() -> void:
	if quest_detail_panel:
		quest_detail_panel.hide()
	if no_quest_label:
		no_quest_label.show()

func _show_detail() -> void:
	if quest_detail_panel:
		quest_detail_panel.show()
	if no_quest_label:
		no_quest_label.hide()

func _on_quest_accepted(quest_id: String) -> void:
	if is_open:
		refresh()

func _on_quest_completed(quest_id: String) -> void:
	if is_open:
		refresh()
	
	# Show notification
	var hud = get_node_or_null("/root/HUD")
	if hud and hud.has_method("show_notification"):
		var quest = quest_manager.get_active_quest(quest_id)
		if quest:
			hud.show_notification("Quest Completed: %s" % quest.quest_name)

func _on_quest_updated(quest_id: String) -> void:
	if is_open:
		refresh()
		
		# Update detail if selected
		if selected_quest and selected_quest.quest_id == quest_id:
			_display_quest_detail(selected_quest)

func _on_quest_turned_in(quest_id: String) -> void:
	if is_open:
		refresh()
		_hide_detail()

func track_quest(quest_id: String) -> void:
	quest_tracked.emit(
		quest_manager.get_active_quest(quest_id)
	)

func abandon_quest(quest_id: String) -> void:
	if not quest_manager.is_quest_active(quest_id):
		return
	quest_manager.fail_quest(quest_id, "Abandoned by player")
	quest_abandoned.emit(
		quest_manager.get_active_quest(quest_id)
	)
	if is_open:
		refresh()
		_hide_detail()

func get_tracked_quests() -> Array:
	return []

func set_tracked_quests(quest_ids: Array) -> void:
	pass
