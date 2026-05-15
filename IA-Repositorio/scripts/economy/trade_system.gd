class_name TradeSystem
extends Node

class TradeOffer:
	var offerer: int
	var target: int
	var items_offered: Array = []  # [{id, count, data}]
	var gold_offered: int = 0
	var items_requested: Array = []
	var gold_requested: int = 0
	var state: String = "pending"  # pending, accepted, declined, cancelled, completed
	var timestamp: float = 0.0
	var trade_id: int = 0

var active_trades: Dictionary = {}  # trade_id -> TradeOffer
var trade_counter: int = 0

signal trade_requested(trade_id: int, from_peer: int, from_name: String)
signal trade_accepted(trade_id: int)
signal trade_declined(trade_id: int)
signal trade_completed(trade_id: int, offerer: int, target: int)
signal trade_cancelled(trade_id: int)

func request_trade(target_name: String) -> int:
	var target_id = _find_player_id(target_name)
	if target_id < 0 or target_id == multiplayer.get_unique_id():
		return -1
	
	trade_counter += 1
	var trade = TradeOffer.new()
	trade.trade_id = trade_counter
	trade.offerer = multiplayer.get_unique_id()
	trade.target = target_id
	trade.timestamp = Time.get_ticks_msec() / 1000.0
	active_trades[trade_counter] = trade
	
	_send_trade_request.rpc_id(target_id, trade_counter, multiplayer.get_unique_id(), _get_local_player_name())
	return trade_counter

@rpc("any_peer", "reliable")
func _send_trade_request(trade_id: int, from_peer: int, from_name: String) -> void:
	active_trades[trade_id] = TradeOffer.new()
	active_trades[trade_id].trade_id = trade_id
	active_trades[trade_id].offerer = from_peer
	active_trades[trade_id].target = multiplayer.get_unique_id()
	trade_requested.emit(trade_id, from_peer, from_name)

func accept_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if not trade:
		return
	trade.state = "accepted"
	_accepted_trade.rpc_id(trade.offerer, trade_id)
	trade_accepted.emit(trade_id)

@rpc("any_peer", "reliable")
func _accepted_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if trade:
		trade.state = "accepted"
		trade_accepted.emit(trade_id)

func decline_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if not trade:
		return
	trade.state = "declined"
	_decline_trade.rpc_id(trade.offerer, trade_id)
	active_trades.erase(trade_id)
	trade_declined.emit(trade_id)

@rpc("any_peer", "reliable")
func _decline_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if trade:
		trade.state = "declined"
		trade_declined.emit(trade_id)
		active_trades.erase(trade_id)

func cancel_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if not trade:
		return
	trade.state = "cancelled"
	_cancel_trade.rpc_id(trade.target if trade.offerer == multiplayer.get_unique_id() else trade.offerer, trade_id)
	active_trades.erase(trade_id)
	trade_cancelled.emit(trade_id)

@rpc("any_peer", "reliable")
func _cancel_trade(trade_id: int) -> void:
	var trade = active_trades.get(trade_id)
	if trade:
		trade.state = "cancelled"
		trade_cancelled.emit(trade_id)
		active_trades.erase(trade_id)

func add_item_to_offer(trade_id: int, item_id: String, count: int = 1, data: Dictionary = {}) -> bool:
	var trade = active_trades.get(trade_id)
	if not trade:
		return false
	
	if trade.offerer == multiplayer.get_unique_id():
		trade.items_offered.append({ id = item_id, count = count, data = data })
	else:
		trade.items_requested.append({ id = item_id, count = count, data = data })
	
	_sync_offer.rpc_id(_get_other_peer(trade), trade_id, trade.items_offered, trade.items_requested, trade.gold_offered, trade.gold_requested)
	return true

func set_gold_offer(trade_id: int, gold: int, is_offering: bool = true) -> void:
	var trade = active_trades.get(trade_id)
	if not trade:
		return
	
	if is_offering:
		trade.gold_offered = gold
	else:
		trade.gold_requested = gold
	
	_sync_offer.rpc_id(_get_other_peer(trade), trade_id, trade.items_offered, trade.items_requested, trade.gold_offered, trade.gold_requested)

@rpc("any_peer", "reliable")
func _sync_offer(trade_id: int, items_offered: Array, items_requested: Array, gold_offered: int, gold_requested: int) -> void:
	var trade = active_trades.get(trade_id)
	if not trade:
		return
	trade.items_offered = items_offered.duplicate()
	trade.items_requested = items_requested.duplicate()
	trade.gold_offered = gold_offered
	trade.gold_requested = gold_requested

func confirm_trade(trade_id: int) -> bool:
	var trade = active_trades.get(trade_id)
	if not trade or trade.state != "accepted":
		return false
	
	if not multiplayer.is_server():
		_confirm_trade.rpc_id(1, trade_id)
		return true
	
	# Execute trade on server
	var offerer_inv = _get_inventory(trade.offerer)
	var target_inv = _get_inventory(trade.target)
	if not offerer_inv or not target_inv:
		return false
	
	# Validate items exist
	for item in trade.items_offered:
		if not offerer_inv.has_item(item.id, item.count):
			cancel_trade(trade_id)
			return false
	
	for item in trade.items_requested:
		if not target_inv.has_item(item.id, item.count):
			cancel_trade(trade_id)
			return false
	
	# Validate gold
	if trade.gold_offered > 0 and not offerer_inv.remove_gold(trade.gold_offered):
		cancel_trade(trade_id)
		return false
	if trade.gold_requested > 0 and not target_inv.remove_gold(trade.gold_requested):
		cancel_trade(trade_id)
		return false
	
	# Transfer items
	for item in trade.items_offered:
		offerer_inv.remove_item_by_id(item.id, item.count)
		target_inv.add_item(item.id, item.count, item.data)
	
	for item in trade.items_requested:
		target_inv.remove_item_by_id(item.id, item.count)
		offerer_inv.add_item(item.id, item.count, item.data)
	
	# Transfer gold
	if trade.gold_offered > 0:
		target_inv.add_gold(trade.gold_offered)
	if trade.gold_requested > 0:
		offerer_inv.add_gold(trade.gold_requested)
	
	trade.state = "completed"
	_trade_completed.rpc(trade_id, trade.offerer, trade.target)
	return true

@rpc("any_peer", "reliable")
func _confirm_trade(trade_id: int) -> void:
	if not multiplayer.is_server():
		return
	confirm_trade(trade_id)

@rpc("authority", "reliable")
func _trade_completed(trade_id: int, offerer: int, target: int) -> void:
	var trade = active_trades.get(trade_id)
	if trade:
		trade.state = "completed"
	trade_completed.emit(trade_id, offerer, target)
	active_trades.erase(trade_id)

func _get_other_peer(trade: TradeOffer) -> int:
	return trade.target if trade.offerer == multiplayer.get_unique_id() else trade.offerer

func _get_inventory(peer_id: int) -> InventorySystem:
	var player = _get_player_by_id(peer_id)
	return player.get_node_or_null("InventorySystem") if player else null

func _get_player_by_id(pid: int) -> Node:
	return get_tree().root.find_child(str(pid), true, false)

func _get_local_player_name() -> String:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	return player.player_name if player else "Player"

func _find_player_id(name: String) -> int:
	var mm = get_node("/root/MultiplayerManager")
	if not mm:
		return -1
	for pid in mm.connected_players:
		var p = mm.connected_players.get(pid)
		if p and p.player_name.to_lower() == name.to_lower():
			return pid
	return -1
