class_name Hotbar
extends Panel

@export var slot_count: int = 8
@export var slot_scene: PackedScene
@export var grid: GridContainer
@export var show_numbers: bool = true

var slots: Array = []
var skill_refs: Dictionary = {}  # slot_index -> skill_id
var drag_source_index: int = -1
var drag_target_index: int = -1

signal skill_activated(slot_index: int, skill_id: String)
signal skill_reordered(from_index: int, to_index: int)

func _ready() -> void:
	_build_slots()
	_setup_input()

func _build_slots() -> void:
	if not grid:
		return
	for i in range(slot_count):
		var slot = preload("res://scenes/ui/hotbar_slot.tscn").instantiate()
		slot.slot_index = i
		slot.hotbar_ref = self
		grid.add_child(slot)
		slots.append(slot)

func _setup_input() -> void:
	set_process_input(true)

func assign_skill(skill_id: String, slot_index: int = -1) -> bool:
	if slot_index < 0:
		for i in range(slot_count):
			if not skill_refs.has(i) or skill_refs[i] == "":
				slot_index = i
				break
	if slot_index < 0 or slot_index >= slot_count:
		return false
	
	skill_refs[slot_index] = skill_id
	_update_slot(slot_index)
	return true

func clear_slot(slot_index: int) -> void:
	skill_refs.erase(slot_index)
	_update_slot(slot_index)

func get_skill_at(slot_index: int) -> String:
	return skill_refs.get(slot_index, "")

func activate_slot(slot_index: int) -> void:
	var skill_id = skill_refs.get(slot_index, "")
	if skill_id == "":
		return
	skill_activated.emit(slot_index, skill_id)

func move_skill(from: int, to: int) -> void:
	if from < 0 or from >= slot_count or to < 0 or to >= slot_count:
		return
	var skill = skill_refs.get(from, "")
	skill_refs.erase(from)
	
	var existing = skill_refs.get(to, "")
	if existing != "":
		skill_refs[from] = existing
	if skill != "":
		skill_refs[to] = skill
	
	_update_slot(from)
	_update_slot(to)
	skill_reordered.emit(from, to)

def _update_slot(slot_index: int) -> void:
	if slot_index < 0 or slot_index >= slots.size():
		return
	var slot = slots[slot_index]
	var skill_id = skill_refs.get(slot_index, "")
	slot.set_skill(skill_id)
	if show_numbers:
		slot.set_label(str(slot_index + 1))

func _process(delta: float) -> void:
	_update_cooldowns(delta)

func _update_cooldowns(delta: float) -> void:
	# Update cooldown indicators if we have a skill tree reference
	var skill_tree = _get_skill_tree()
	if not skill_tree:
		return
	
	for i in range(slot_count):
		var skill_id = skill_refs.get(i, "")
		if skill_id == "":
			continue
		var skill = skill_tree.get_skill(skill_id)
		if skill and slots.size() > i:
			# Cooldown tracking would be based on last use time
			pass

func _get_skill_tree() -> SkillTree:
	var player = _get_player()
	if not player:
		return null
	return player.get_node_or_null("SkillTree")

func _get_player() -> Node:
	var input_handler = get_node_or_null("/root/InputHandler")
	if input_handler and input_handler.has_method("get_player"):
		return input_handler.player
	return null

func _input(event: InputEvent) -> void:
	if not visible:
		return
	
	for i in range(min(slot_count, 8)):
		if event.is_action_pressed("skill_%d" % (i + 1)):
			activate_slot(i)

func save() -> Dictionary:
	return { skill_refs = skill_refs.duplicate() }

func load_data(data: Dictionary) -> void:
	skill_refs.clear()
	for key in data.get("skill_refs", {}):
		skill_refs[int(key)] = data.skill_refs[key]
	for i in range(slot_count):
		_update_slot(i)
