class_name SkillTreeUI
extends Control
const SkillTree = preload("res://scripts/skills/skill_tree.gd")

@export var skill_tree: SkillTree
@export var skill_points_label: Label
@export var skill_container: VBoxContainer

var is_open: bool = false
var skill_buttons: Dictionary = {}

func _ready() -> void:
	hide()

func setup(tree: SkillTree) -> void:
	skill_tree = tree
	if not skill_tree:
		return
	skill_tree.skill_learned.connect(_on_skill_learned)
	skill_tree.skill_points_changed.connect(_on_points_changed)
	_build_tree()

func _build_tree() -> void:
	if not skill_container:
		return
	for child in skill_container.get_children():
		child.queue_free()
	skill_buttons.clear()
	for skill in skill_tree.get_all_skills():
		var btn = preload("res://scenes/ui/skill_button.tscn").instantiate()
		btn.setup(skill)
		btn.pressed.connect(_on_skill_pressed.bind(skill.id))
		skill_container.add_child(btn)
		skill_buttons[skill.id] = btn

func _on_skill_pressed(skill_id: String) -> void:
	skill_tree.learn_skill(skill_id)

func _on_skill_learned(skill_id: String, level: int) -> void:
	var btn = skill_buttons.get(skill_id)
	if btn:
		btn.update_level(level)

func _on_points_changed(points: int) -> void:
	if skill_points_label:
		skill_points_label.text = "Skill Points: %d" % points

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		_on_points_changed(skill_tree.skill_points)
		_update_all()

func _update_all() -> void:
	for sid in skill_buttons:
		var btn = skill_buttons[sid]
		var skill = skill_tree.get_skill(sid)
		if skill:
			btn.update_level(skill.current_level)
			btn.set_disabled(not skill_tree.can_learn(sid))

func open() -> void:
	is_open = true
	visible = true
	_update_all()

func close() -> void:
	is_open = false
	visible = false
