class_name InventoryUI
extends Control

@export var slot_scene: PackedScene
@export var grid_container: GridContainer
@export var equipment_panel: Panel
@export var item_description: RichTextLabel
@export var gold_label: Label

var inventory: InventorySystem
var is_open: bool = false
var selected_slot: int = -1

func _ready() -> void:
	hide()

func setup(inv: InventorySystem) -> void:
	inventory = inv
	if not inventory:
		return
	inventory.inventory_changed.connect(_update_slot)
	inventory.equipment_changed.connect(_update_equipment)
	inventory.gold_changed.connect(_update_gold)
	_build_grid()

func _build_grid() -> void:
	for i in range(InventorySystem.MAX_INVENTORY_SLOTS):
		var slot = preload("res://scenes/ui/inventory_slot.tscn").instantiate()
		slot.slot_index = i
		slot.pressed.connect(_on_slot_pressed.bind(i))
		grid_container.add_child(slot)

func _update_slot(index: int) -> void:
	var slot = grid_container.get_child(index)
	if not slot:
		return
	var item = inventory.get_item(index)
	if item:
		slot.set_item(item)
	else:
		slot.clear()

func _update_equipment(slot: InventorySystem.EquipmentSlot, stack: InventorySystem.ItemStack) -> void:
	pass

func _update_gold(amount: int) -> void:
	if gold_label:
		gold_label.text = "%d G" % amount

func _on_slot_pressed(index: int) -> void:
	selected_slot = index
	var item = inventory.get_item(index)
	if item:
		_update_description(item)
		if Input.is_action_just_pressed("inventory_equip"):
			inventory.equip(index)
		elif Input.is_action_just_pressed("inventory_drop"):
			inventory.remove_item(index, 1)

func _update_description(item: InventorySystem.ItemStack) -> void:
	if not item_description:
		return
	var text = "[center][b]%s[/b][/center]\n" % item.item_id
	text += "Quantity: %d\n" % item.quantity
	if item.data.has("stats"):
		for key in item.data.stats:
			text += "%s: %d\n" % [key.capitalize(), item.data.stats[key]]
	item_description.text = text

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		_update_gold(inventory.gold)

func open() -> void:
	is_open = true
	visible = true
	_update_gold(inventory.gold)

func close() -> void:
	is_open = false
	visible = false
