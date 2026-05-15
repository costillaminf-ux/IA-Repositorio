class_name LoreBook
extends Control

@export var lore_container: VBoxContainer
@export var lore_detail_panel: Panel
@export var lore_title_label: Label
@export var lore_text_label: RichTextLabel
@export var lore_category_label: Label
@export var lore_progress_label: Label
@export var search_bar: LineEdit
@export var category_filter: OptionButton
@export var discovered_only_checkbox: CheckBox

var lore_system: LoreSystem
var is_open: bool = false
var current_entry: LoreSystem.LoreEntry = null

func _ready() -> void:
	hide()
	lore_system = get_node_or_null("/root/GameManager/LoreSystem")
	
	if category_filter:
		category_filter.add_item("All", 0)
		category_filter.add_item("Regions", 1)
		category_filter.add_item("Factions", 2)
		category_filter.add_item("Bestiary", 3)
		category_filter.add_item("Items", 4)
		category_filter.add_item("History", 5)
		category_filter.item_selected.connect(_on_category_changed)

func toggle() -> void:
	is_open = not is_open
	visible = is_open
	if is_open:
		refresh()

func refresh() -> void:
	if not lore_system:
		return
	_update_progress()
	_populate_entries()

func _update_progress() -> void:
	if lore_progress_label:
		var progress = lore_system.get_progress()
		lore_progress_label.text = "Lore: %d / %d (%.1f%%)" % [progress.discovered, progress.total, progress.percentage]

func _populate_entries() -> void:
	if not lore_container:
		return
	_clear_container(lore_container)
	
	var category = category_filter.get_item_text(category_filter.selected) if category_filter else "All"
	var search_text = search_bar.text.strip_edges().to_lower() if search_bar else ""
	var discovered_only = discovered_only_checkbox.button_pressed if discovered_only_checkbox else false
	
	var entries = []
	for eid in lore_system.lore_entries:
		var entry = lore_system.lore_entries[eid]
		if discovered_only and not entry.discovered:
			continue
		if category != "All":
			var cat_map = {"Regions": "region", "Factions": "faction", "Bestiary": "bestiary", "Items": "item", "History": "history"}
			if cat_map.get(category, "") != entry.category:
				continue
		if search_text != "":
			var title_lower = entry.title.to_lower()
			var text_lower = entry.text.to_lower()
			if search_text not in title_lower and search_text not in text_lower:
				continue
		entries.append(entry)
	
	# Sort: discovered first
	entries.sort_custom(func(a, b): 
		var a_val = 1 if a.discovered else 0
		var b_val = 1 if b.discovered else 0
		return a_val > b_val
	)
	
	for entry in entries:
		var btn = Button.new()
		btn.text = entry.title
		if entry.discovered:
			btn.text = "✓ " + btn.text
			btn.modulate = Color(0.8, 1.0, 0.8)
		else:
			btn.text = "? " + ("???" if not entry.discovered else "")
			btn.modulate = Color(0.5, 0.5, 0.5)
		btn.pressed.connect(_on_entry_selected.bind(entry))
		lore_container.add_child(btn)

func _clear_container(container: VBoxContainer) -> void:
	for child in container.get_children():
		child.queue_free()

func _on_entry_selected(entry: LoreSystem.LoreEntry) -> void:
	current_entry = entry
	if not lore_detail_panel:
		return
	
	lore_detail_panel.show()
	
	if lore_title_label:
		lore_title_label.text = entry.title if entry.discovered else "???"
	if lore_category_label:
		lore_category_label.text = entry.category.capitalize()
	if lore_text_label:
		if entry.discovered:
			lore_text_label.text = entry.text
		else:
			lore_text_label.text = "This entry has not been discovered yet.\n\nKeep exploring to unlock more lore!"

func _on_category_changed(index: int) -> void:
	refresh()

func _on_search_text_changed(new_text: String) -> void:
	refresh()

func _on_discovered_only_toggled(toggled: bool) -> void:
	refresh()

func open() -> void:
	is_open = true
	visible = true
	refresh()

func close() -> void:
	is_open = false
	visible = false
