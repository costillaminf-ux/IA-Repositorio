class_name DialogueSystem
extends Resource

class DialogueNode:
	var id: String
	var text: String
	var speaker: String
	var options: Array = []  # Array of { text, next_node, condition, action }
	var conditions: Dictionary = {}
	var actions: Array = []
	var is_end: bool = false
	var on_enter: String = ""
	var on_exit: String = ""

class DialogueOption:
	var text: String
	var next_node: String
	var condition: String = ""
	var action: String = ""
	var required_quest: String = ""
	var required_item: String = ""
	var required_faction: String = ""
	var required_level: int = 0
	var hide_if_not_available: bool = false

var dialogue_id: String = ""
var nodes: Dictionary = {}  # node_id -> DialogueNode
var current_node: DialogueNode = null
var variables: Dictionary = {}
var node_history: Array = []

signal dialogue_started(dialogue_id: String)
signal dialogue_ended(dialogue_id: String)
signal node_changed(node_id: String)
signal option_selected(option_index: int, option_text: String)

func _init(id: String = ""):
	dialogue_id = id

func add_node(node_id: String, text: String, speaker: String = "", is_end: bool = false) -> DialogueNode:
	var node = DialogueNode.new()
	node.id = node_id
	node.text = text
	node.speaker = speaker
	node.is_end = is_end
	nodes[node_id] = node
	return node

func add_option(node_id: String, option_text: String, next_node: String, 
				condition: String = "", action: String = "",
				required_quest: String = "", required_item: String = "",
				required_faction: String = "", required_level: int = 0) -> void:
	var node = nodes.get(node_id)
	if not node:
		push_warning("Dialogue node not found: %s" % node_id)
		return
	
	var option = DialogueOption.new()
	option.text = option_text
	option.next_node = next_node
	option.condition = condition
	option.action = action
	option.required_quest = required_quest
	option.required_item = required_item
	option.required_faction = required_faction
	option.required_level = required_level
	node.options.append(option)

func set_node_actions(node_id: String, on_enter: String = "", on_exit: String = "") -> void:
	var node = nodes.get(node_id)
	if node:
		node.on_enter = on_enter
		node.on_exit = on_exit

func set_node_condition(node_id: String, condition_key: String, condition_value: Variant) -> void:
	var node = nodes.get(node_id)
	if node:
		node.conditions[condition_key] = condition_value

func start(start_node: String = "start") -> void:
	var node = nodes.get(start_node)
	if not node:
		push_warning("Start node not found: %s" % start_node)
		return
	current_node = node
	node_history = [start_node]
	dialogue_started.emit(dialogue_id)
	_execute_actions(node.on_enter)

func select_option(option_index: int) -> bool:
	if not current_node or option_index >= current_node.options.size():
		return false
	
	var option = current_node.options[option_index]
	
	# Check conditions
	if not _check_option_condition(option):
		return false
	
	# Execute action
	if option.action:
		_execute_actions(option.action)
	
	# Change node
	var next_node = nodes.get(option.next_node)
	if not next_node:
		push_warning("Next node not found: %s" % option.next_node)
		return false
	
	_execute_actions(current_node.on_exit)
	node_history.append(option.next_node)
	current_node = next_node
	option_selected.emit(option_index, option.text)
	
	# Check if this is the end
	if next_node.is_end:
		dialogue_ended.emit(dialogue_id)
		return true
	
	_execute_actions(next_node.on_enter)
	node_changed.emit(next_node.id)
	return true

func go_back() -> bool:
	if node_history.size() <= 1:
		return false
	
	node_history.pop_back()
	var prev_id = node_history.back()
	var prev_node = nodes.get(prev_id)
	if prev_node:
		_execute_actions(current_node.on_exit)
		current_node = prev_node
		_execute_actions(prev_node.on_enter)
		node_changed.emit(prev_id)
		return true
	return false

func get_current_options() -> Array:
	if not current_node:
		return []
	
	var available = []
	for i in range(current_node.options.size()):
		var option = current_node.options[i]
		if _check_option_condition(option):
			available.append({ index = i, text = option.text })
	return available

func _check_option_condition(option: DialogueOption) -> bool:
	var player = get_tree().root.get_node("PlayerEntity")
	if not player:
		return not option.hide_if_not_available
	
	# Check level requirement
	if option.required_level > 0:
		var attr = player.get_node_or_null("AttributeSystem")
		if attr and attr.level < option.required_level:
			return false
	
	# Check quest requirement
	if option.required_quest:
		var qm = get_tree().root.get_node("QuestManager")
		if qm:
			if required_quest == "__completed__":
				if not qm.is_quest_completed(option.required_quest):
					return false
			elif not qm.is_quest_active(option.required_quest):
				return false
	
	# Check item requirement
	if option.required_item:
		var inv = player.get_node_or_null("InventorySystem")
		if inv and not inv.has_item(option.required_item):
			return false
	
	# Check faction requirement
	if option.required_faction:
		var faction = player.get_node_or_null("FactionSystem")
		if faction:
			if not faction.has_faction(option.required_faction):
				return false
	
	return true

func _execute_actions(action_string: String) -> void:
	if action_string.is_empty():
		return
	
	var parts = action_string.split(";")
	for part in parts:
		part = part.strip_edges()
		if part.is_empty():
			continue
		_parse_and_execute(part)

func _parse_and_execute(action: String) -> void:
	var parts = action.split("(")
	if parts.size() < 1:
		return
	var command = parts[0].strip_edges()
	var arg_str = parts[1].trim_suffix(")").strip_edges() if parts.size() > 1 else ""
	var args = arg_str.split(",") if arg_str else []
	args = args.map(func(a): return a.strip_edges().trim_prefix("\"").trim_suffix("\""))
	
	match command:
		"accept_quest":
			if args.size() > 0:
				_accept_quest(args[0])
		"complete_quest":
			if args.size() > 0:
				var qm = _get_quest_manager()
				if qm: qm.complete_quest(args[0])
		"give_item":
			if args.size() > 1:
				_give_item(args[0], int(args[1]))
		"remove_item":
			if args.size() > 1:
				_remove_item(args[0], int(args[1]))
		"add_gold":
			if args.size() > 0:
				_add_gold(int(args[0]))
		"remove_gold":
			if args.size() > 0:
				_remove_gold(int(args[0]))
		"add_exp":
			if args.size() > 0:
				_add_exp(int(args[0]))
		"teleport":
			if args.size() > 0:
				_teleport(args[0])
		"set_flag":
			if args.size() > 1:
				variables[args[0]] = args[1]
		"open_shop":
			_open_shop()

func _get_quest_manager() -> QuestManager:
	return get_tree().root.get_node_or_null("QuestManager")

func _accept_quest(quest_id: String) -> void:
	var qm = _get_quest_manager()
	if qm:
		var player = get_tree().root.get_node("PlayerEntity")
		if player:
			var attr = player.get_node_or_null("AttributeSystem")
			var level = attr.level if attr else 1
			qm.accept_quest(quest_id, level, qm.get_completed_quests())

func _give_item(item_id: String, count: int) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var inv = player.get_node_or_null("InventorySystem")
		if inv:
			inv.add_item(item_id, count)

func _remove_item(item_id: String, count: int) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var inv = player.get_node_or_null("InventorySystem")
		if inv:
			inv.remove_item_slot(inv._find_item_slot(item_id), count)

func _add_gold(amount: int) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var inv = player.get_node_or_null("InventorySystem")
		if inv:
			inv.add_gold(amount)

func _remove_gold(amount: int) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var inv = player.get_node_or_null("InventorySystem")
		if inv:
			inv.remove_gold(amount)

func _add_exp(amount: int) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var attr = player.get_node_or_null("AttributeSystem")
		if attr:
			attr.add_experience(amount)

func _teleport(location: String) -> void:
	var player = get_tree().root.get_node("PlayerEntity")
	if player:
		var region_mgr = get_tree().root.get_node("RegionManager")
		if region_mgr:
			var spawn = region_mgr.get_spawn_point(location)
			player.global_position = spawn

func _open_shop() -> void:
	var ui = get_tree().root.find_child("UI", true, false)
	if ui and ui.has_method("open_shop"):
		ui.open_shop()

func create_default_greeting(title: String = "Traveler") -> String:
	var greeting_node = add_node("start", "Hello there, %s. How can I help you?" % title)
	add_option("start", "Who are you?", "introduce")
	add_option("start", "What quests do you have?", "quest_list", "", "", "", "", "", 0, true)
	add_option("start", "I'd like to trade.", "open_shop_action", "", "open_shop")
	add_option("start", "Goodbye.", "farewell")
	
	var intro_node = add_node("introduce", "I am a humble resident of these lands. I've seen many adventurers pass through here.", "Stranger")
	add_option("introduce", "Tell me more about this area.", "area_info")
	add_option("introduce", "Back to main.", "start")
	
	var area_node = add_node("area_info", "These lands are vast and dangerous. To the north lie the Frostpeak Mountains, to the east the Scorched Desert.")
	add_option("area_info", "Interesting...", "start")
	
	var farewell_node = add_node("farewell", "Safe travels, adventurer.", "Stranger", true)
	
	var quest_node = add_node("quest_list", "Let me see what tasks I have available.", "Stranger")
	add_option("quest_list", "Back to main.", "start")
	
	var shop_node = add_node("open_shop_action", "Take a look at my wares.", "Stranger", true)
	
	return "start"
