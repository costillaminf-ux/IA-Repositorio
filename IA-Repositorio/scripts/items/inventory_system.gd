class_name InventorySystem
extends Node

const MAX_INVENTORY_SLOTS: int = 64
const MAX_EQUIPMENT_SLOTS: int = 10

enum EquipmentSlot { MAIN_HAND, OFF_HAND, HEAD, CHEST, LEGS, FEET, HANDS, RING1, RING2, NECKLACE }

class ItemStack:
	var item_id: String
	var quantity: int
	var data: Dictionary
	
	func _init(id: String, qty: int = 1, extra: Dictionary = {}):
		item_id = id
		quantity = qty
		data = extra
	
	func can_stack_with(other: ItemStack) -> bool:
		return item_id == other.item_id

var slots: Array = []
var equipment: Dictionary = {}
var gold: int = 0

signal inventory_changed(slot_index: int)
signal equipment_changed(slot: EquipmentSlot, item: ItemStack)
signal gold_changed(amount: int)

func _init():
	slots.resize(MAX_INVENTORY_SLOTS)
	for i in EquipmentSlot.values():
		equipment[i] = null

func add_item(item_id: String, quantity: int = 1, data: Dictionary = {}) -> int:
	var remaining = quantity
	for i in range(MAX_INVENTORY_SLOTS):
		if remaining <= 0:
			break
		var stack = slots[i]
		if stack and stack.can_stack_with(ItemStack.new(item_id, 1, data)):
			var space = 99 - stack.quantity
			var add = min(remaining, space)
			stack.quantity += add
			remaining -= add
			inventory_changed.emit(i)
	if remaining > 0:
		for i in range(MAX_INVENTORY_SLOTS):
			if remaining <= 0:
				break
			if not slots[i]:
				var add = min(remaining, 99)
				slots[i] = ItemStack.new(item_id, add, data)
				remaining -= add
				inventory_changed.emit(i)
	return quantity - remaining

func remove_item(slot_index: int, quantity: int = 1) -> bool:
	if slot_index < 0 or slot_index >= MAX_INVENTORY_SLOTS:
		return false
	var stack = slots[slot_index]
	if not stack or stack.quantity < quantity:
		return false
	stack.quantity -= quantity
	if stack.quantity <= 0:
		slots[slot_index] = null
	inventory_changed.emit(slot_index)
	return true

func get_item(slot_index: int) -> ItemStack:
	if slot_index < 0 or slot_index >= MAX_INVENTORY_SLOTS:
		return null
	return slots[slot_index]

func equip(slot_index: int) -> bool:
	var stack = slots[slot_index]
	if not stack:
		return false
	var equip_slot = _item_equip_slot(stack.item_id)
	if equip_slot == null:
		return false
	var current = equipment[equip_slot]
	equipment[equip_slot] = stack
	slots[slot_index] = current
	inventory_changed.emit(slot_index)
	equipment_changed.emit(equip_slot, stack)
	return true

func unequip(equip_slot: EquipmentSlot) -> bool:
	var stack = equipment[equip_slot]
	if not stack:
		return false
	for i in range(MAX_INVENTORY_SLOTS):
		if not slots[i]:
			slots[i] = stack
			equipment[equip_slot] = null
			inventory_changed.emit(i)
			equipment_changed.emit(equip_slot, null)
			return true
	return false

func _item_equip_slot(item_id: String) -> EquipmentSlot:
	match item_id.split("_")[0]:
		"weapon": return EquipmentSlot.MAIN_HAND
		"shield": return EquipmentSlot.OFF_HAND
		"helmet": return EquipmentSlot.HEAD
		"chest": return EquipmentSlot.CHEST
		"legs": return EquipmentSlot.LEGS
		"boots": return EquipmentSlot.FEET
		"gloves": return EquipmentSlot.HANDS
		"ring": return EquipmentSlot.RING1
		"necklace": return EquipmentSlot.NECKLACE
	return EquipmentSlot.MAIN_HAND

func has_item(item_id: String, quantity: int = 1) -> bool:
	var count = 0
	for stack in slots:
		if stack and stack.item_id == item_id:
			count += stack.quantity
			if count >= quantity:
				return true
	return false

func count_item(item_id: String) -> int:
	var count = 0
	for stack in slots:
		if stack and stack.item_id == item_id:
			count += stack.quantity
	return count

func add_gold(amount: int) -> void:
	gold += amount
	gold_changed.emit(gold)

func remove_gold(amount: int) -> bool:
	if gold < amount:
		return false
	gold -= amount
	gold_changed.emit(gold)
	return true

func get_equipment_stats() -> Dictionary:
	var stats = { damage = 0, defense = 0, magic_power = 0 }
	for slot in equipment.values():
		if slot and slot.data.has("stats"):
			for key in slot.data.stats:
				stats[key] = stats.get(key, 0) + slot.data.stats[key]
	return stats

func save() -> Dictionary:
	var data = {
		gold = gold,
		slots = [],
		equipment = {}
	}
	for stack in slots:
		if stack:
			data.slots.append({
				id = stack.item_id,
				qty = stack.quantity,
				data = stack.data
			})
		else:
			data.slots.append(null)
	for slot in equipment:
		var stack = equipment[slot]
		if stack:
			data.equipment[slot] = {
				id = stack.item_id,
				qty = stack.quantity,
				data = stack.data
			}
	return data

func load_data(data: Dictionary) -> void:
	gold = data.get("gold", 0)
	for i in range(MAX_INVENTORY_SLOTS):
		var entry = data.slots[i] if i < len(data.slots) else null
		if entry:
			slots[i] = ItemStack.new(entry.id, entry.qty, entry.data)
		else:
			slots[i] = null
	for slot_str in data.get("equipment", {}):
		var slot = int(slot_str)
		var entry = data.equipment[slot_str]
		if entry:
			equipment[slot] = ItemStack.new(entry.id, entry.qty, entry.data)
