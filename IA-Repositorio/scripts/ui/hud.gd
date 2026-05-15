class_name HUD
extends CanvasLayer
const PlayerEntity = preload("res://scripts/entity/player_entity.gd")

@onready var health_bar: ProgressBar = $HealthBar
@onready var mana_bar: ProgressBar = $ManaBar
@onready var exp_bar: ProgressBar = $ExpBar
@onready var level_label: Label = $LevelLabel
@onready var gold_label: Label = $GoldLabel
@onready var time_label: Label = $TimeLabel
@onready var region_label: Label = $RegionLabel
@onready var combo_label: Label = $ComboLabel
@onready var skill_hotbar: Panel = $SkillHotbar
@onready var damage_numbers: Node = $DamageNumbers
@onready var buff_icons: HBoxContainer = $BuffIcons

var player: PlayerEntity
var is_visible_hud: bool = true

func _ready() -> void:
	hide_all()

func setup(p: PlayerEntity) -> void:
	player = p
	if not player:
		return
	player.combat_system.health_changed.connect(_update_health)
	player.combat_system.mana_changed.connect(_update_mana)
	player.attribute_system.level_up.connect(_update_level)
	player.combat_system.combo_advanced.connect(_show_combo)
	player.combat_system.took_damage.connect(_on_take_damage)
	_update_all()

func hide_all() -> void:
	for child in get_children():
		if child is Control:
			child.hide()

func show_hud() -> void:
	is_visible_hud = true
	for child in get_children():
		if child is Control:
			child.show()

func hide_hud() -> void:
	is_visible_hud = false
	hide_all()

func _update_all() -> void:
	if not player:
		return
	_update_health(player.combat_system.current_health, player.combat_system.current_health, player.combat_system.max_health)
	_update_mana(player.combat_system.current_mana, player.combat_system.current_mana, player.combat_system.max_mana)
	_update_level(player.attribute_system.level)

func _update_health(old_hp: float, new_hp: float, max_hp: float) -> void:
	if not health_bar:
		return
	health_bar.max_value = max_hp
	health_bar.value = new_hp
	health_bar.get_node("Label").text = "%d / %d" % [new_hp, max_hp]

func _update_mana(old_mp: float, new_mp: float, max_mp: float) -> void:
	if not mana_bar:
		return
	mana_bar.max_value = max_mp
	mana_bar.value = new_mp
	mana_bar.get_node("Label").text = "%d / %d" % [new_mp, max_mp]

func _update_level(level: int) -> void:
	if not level_label or not player:
		return
	level_label.text = "Lv.%d %s" % [level, player.player_name]
	exp_bar.max_value = player.attribute_system.get_exp_to_next_level()
	exp_bar.value = player.attribute_system.experience

func _show_combo(combo: int) -> void:
	combo_label.text = "%dx COMBO!" % (combo + 1)
	combo_label.modulate = Color(1, 0.8, 0)
	await get_tree().create_timer(0.5).timeout
	combo_label.modulate = Color.WHITE

func _on_take_damage(amount: float, attacker: Node) -> void:
	if not damage_numbers:
		return
	var dmg_label = Label.new()
	dmg_label.text = str(int(amount))
	dmg_label.add_theme_color_override("font_color", Color.RED)
	dmg_label.position = Vector2(
		randf_range(-20, 20),
		randf_range(-30, -10)
	)
	damage_numbers.add_child(dmg_label)
	var tween = create_tween()
	tween.tween_property(dmg_label, "position", dmg_label.position + Vector2(0, -40), 0.8)
	tween.tween_property(dmg_label, "modulate:a", 0.0, 0.8)
	await tween.finished
	dmg_label.queue_free()

func update_time(time_str: String) -> void:
	if time_label:
		time_label.text = time_str

func update_region(region_name: String) -> void:
	if region_label:
		region_label.text = region_name
		region_label.modulate = Color(1, 1, 1, 0)
		var tween = create_tween()
		tween.tween_property(region_label, "modulate:a", 1.0, 0.3)
		await get_tree().create_timer(3.0).timeout
		tween = create_tween()
		tween.tween_property(region_label, "modulate:a", 0.0, 0.5)

func update_gold(amount: int) -> void:
	if gold_label:
		gold_label.text = "%d G" % amount
