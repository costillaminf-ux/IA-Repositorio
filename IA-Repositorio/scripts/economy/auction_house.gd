class_name AuctionHouse
extends Node

class AuctionItem:
	var id: int
	var seller_id: int
	var seller_name: String
	var item_id: String
	var item_count: int = 1
	var item_data: Dictionary = {}
	var buyout_price: int = 0
	var bid_price: int = 0
	var current_bid: int = 0
	var current_bidder: int = 0
	var current_bidder_name: String = ""
	var duration: float = 86400.0  # 24h default
	var start_time: float = 0.0
	var end_time: float = 0.0
	var state: String = "active"  # active, sold, expired, cancelled
	var category: String = "misc"
	var rarity: int = 0
	var quality: int = 0

var auction_items: Dictionary = {}  # item_id -> AuctionItem
var auction_counter: int = 0
var seller_listings: Dictionary = {}  # seller_id -> [item_ids]
var tax_rate: float = 0.05  # 5% listing fee
var max_listings_per_player: int = 10

signal item_listed(auction_id: int, seller: int, item_id: String, price: int)
signal item_sold(auction_id: int, buyer: int, seller: int, price: int)
signal bid_placed(auction_id: int, bidder: int, amount: int)
signal auction_expired(auction_id: int, seller: int)
signal auction_cancelled(auction_id: int, seller: int)
signal buyout_completed(auction_id: int, buyer: int, seller: int, price: int)

func _process(delta: float) -> void:
	var current_time = Time.get_ticks_msec() / 1000.0
	
	if not multiplayer.is_server():
		return
	
	for aid in auction_items.keys():
		var item = auction_items[aid]
		if item.state == "active" and current_time >= item.end_time:
			_expire_auction(aid)

func list_item(seller_id: int, seller_name: String, item_id: String, count: int, buyout: int, bid: int = 0, duration_hours: float = 24.0) -> int:
	if not multiplayer.is_server():
		return -1
	
	var seller_list = seller_listings.get(seller_id, [])
	if seller_list.size() >= max_listings_per_player:
		return -2
	
	# Calculate listing fee
	var fee = int(buyout * tax_rate)
	var seller_inv = _get_inventory(seller_id)
	if not seller_inv:
		return -3
	
	if not seller_inv.remove_gold(fee):
		return -4  # Can't afford listing fee
	
	if not seller_inv.has_item(item_id, count):
		seller_inv.add_gold(fee)
		return -5  # Don't have the item
	
	seller_inv.remove_item_by_id(item_id, count)
	
	auction_counter += 1
	var auction = AuctionItem.new()
	auction.id = auction_counter
	auction.seller_id = seller_id
	auction.seller_name = seller_name
	auction.item_id = item_id
	auction.item_count = count
	auction.buyout_price = buyout
	auction.bid_price = bid
	auction.current_bid = bid
	auction.duration = duration_hours * 3600.0
	auction.start_time = Time.get_ticks_msec() / 1000.0
	auction.end_time = auction.start_time + auction.duration
	auction.category = _categorize_item(item_id)
	
	auction_items[auction_counter] = auction
	seller_list.append(auction_counter)
	seller_listings[seller_id] = seller_list
	
	item_listed.emit(auction_counter, seller_id, item_id, buyout)
	return auction_counter

func place_bid(auction_id: int, bidder_id: int, bidder_name: String, amount: int) -> bool:
	if not multiplayer.is_server():
		return false
	
	var auction = auction_items.get(auction_id)
	if not auction or auction.state != "active":
		return false
	
	if amount < auction.current_bid + auction.bid_price:
		return false
	
	var bidder_inv = _get_inventory(bidder_id)
	if not bidder_inv or not bidder_inv.remove_gold(amount):
		return false
	
	# Refund previous bidder
	if auction.current_bidder > 0:
		var prev_bidder_inv = _get_inventory(auction.current_bidder)
		if prev_bidder_inv:
			prev_bidder_inv.add_gold(auction.current_bid)
	
	auction.current_bid = amount
	auction.current_bidder = bidder_id
	auction.current_bidder_name = bidder_name
	auction.end_time = min(auction.end_time + 300.0, auction.start_time + auction.duration * 2)  # Extend 5 min
	
	_bid_update.rpc(auction_id, amount, bidder_name)
	bid_placed.emit(auction_id, bidder_id, amount)
	return true

func buyout(auction_id: int, buyer_id: int, buyer_name: String) -> bool:
	if not multiplayer.is_server():
		return false
	
	var auction = auction_items.get(auction_id)
	if not auction or auction.state != "active":
		return false
	
	var buyer_inv = _get_inventory(buyer_id)
	if not buyer_inv or not buyer_inv.remove_gold(auction.buyout_price):
		return false
	
	var seller_inv = _get_inventory(auction.seller_id)
	if seller_inv:
		seller_inv.add_gold(auction.buyout_price - int(auction.buyout_price * tax_rate))
	
	if auction.current_bidder > 0:
		var prev_bidder_inv = _get_inventory(auction.current_bidder)
		if prev_bidder_inv:
			prev_bidder_inv.add_gold(auction.current_bid)
	
	buyer_inv.add_item(auction.item_id, auction.item_count, auction.item_data)
	
	auction.state = "sold"
	_remove_from_seller_list(auction)
	
	_sold_notification.rpc(auction_id, buyer_id, auction.seller_id, auction.buyout_price)
	buyout_completed.emit(auction_id, buyer_id, auction.seller_id, auction.buyout_price)
	return true

func cancel_listing(auction_id: int, seller_id: int) -> bool:
	if not multiplayer.is_server():
		return false
	
	var auction = auction_items.get(auction_id)
	if not auction or auction.seller_id != seller_id or auction.state != "active":
		return false
	
	if auction.current_bidder > 0:
		return false  # Can't cancel if there are bids
	
	# Return item to seller
	var seller_inv = _get_inventory(seller_id)
	if seller_inv:
		seller_inv.add_item(auction.item_id, auction.item_count, auction.item_data)
	
	auction.state = "cancelled"
	_remove_from_seller_list(auction)
	
	_cancel_notification.rpc(auction_id, seller_id)
	auction_cancelled.emit(auction_id, seller_id)
	return true

func _expire_auction(auction_id: int) -> void:
	var auction = auction_items.get(auction_id)
	if not auction:
		return
	
	if auction.current_bidder > 0:
		# Sold to highest bidder
		var bidder_inv = _get_inventory(auction.current_bidder)
		if bidder_inv:
			bidder_inv.add_item(auction.item_id, auction.item_count, auction.item_data)
		
		var seller_inv = _get_inventory(auction.seller_id)
		if seller_inv:
			seller_inv.add_gold(auction.current_bid - int(auction.current_bid * tax_rate))
		
		auction.state = "sold"
		_sold_notification.rpc(auction_id, auction.current_bidder, auction.seller_id, auction.current_bid)
	else:
		# Return to seller
		var seller_inv = _get_inventory(auction.seller_id)
		if seller_inv:
			seller_inv.add_item(auction.item_id, auction.item_count, auction.item_data)
		
		auction.state = "expired"
		_expired_notification.rpc(auction_id, auction.seller_id)
	
	_remove_from_seller_list(auction)
	auction_expired.emit(auction_id, auction.seller_id)

func _remove_from_seller_list(auction: AuctionItem) -> void:
	var list = seller_listings.get(auction.seller_id, [])
	list.erase(auction.id)
	if list.is_empty():
		seller_listings.erase(auction.seller_id)

func _categorize_item(item_id: String) -> String:
	var parts = item_id.split("_")
	var prefix = parts[0] if parts.size() > 0 else ""
	match prefix:
		"weapon": return "weapons"
		"armor", "helmet", "chest", "legs", "boots", "gloves", "shield": return "armor"
		"potion", "scroll": return "consumables"
		"gem", "rune": return "gems"
		"material", "ore", "wood": return "materials"
		"recipe": return "recipes"
		_: return "misc"


func search_items(query: Dictionary) -> Array:
	var results = []
	var current_time = Time.get_ticks_msec() / 1000.0
	for aid in auction_items:
		var item = auction_items[aid]
		if item.state != "active":
			continue
		
		if query.has("category") and item.category != query.category:
			continue
		if query.has("rarity_min") and item.rarity < query.rarity_min:
			continue
		if query.has("rarity_max") and item.rarity > query.rarity_max:
			continue
		if query.has("price_min") and item.buyout_price < query.price_min:
			continue
		if query.has("price_max") and item.buyout_price > query.price_max:
			continue
		if query.has("seller") and item.seller_id != query.seller:
			continue
		if query.has("search") and query.search.to_lower() not in item.item_id.to_lower():
			continue
		
		results.append({
			id = item.id, item_id = item.item_id, count = item.item_count,
			buyout = item.buyout_price, current_bid = item.current_bid,
			bidder_name = item.current_bidder_name, rarity = item.rarity,
			time_left = item.end_time - current_time
		})
	
	return results

func get_seller_listings(seller_id: int) -> Array {
	var list = seller_listings.get(seller_id, [])
	var results = []
	for aid in list:
		var item = auction_items.get(aid)
		if item:
			results.append({
				id = item.id, item_id = item.item_id, count = item.item_count,
				buyout = item.buyout_price, current_bid = item.current_bid,
				state = item.state, time_left = item.end_time - Time.get_ticks_msec() / 1000.0
			})
	return results
}

func get_auction_count() -> int:
	var count = 0
	for item in auction_items.values():
		if item.state == "active":
			count += 1
	return count

func _get_inventory(peer_id: int) -> InventorySystem:
	var player = get_tree().root.find_child(str(peer_id), true, false)
	return player.get_node_or_null("InventorySystem") if player else null

@rpc("authority", "reliable")
func _bid_update(auction_id: int, amount: int, bidder_name: String) -> void:
	bid_placed.emit(auction_id, multiplayer.get_unique_id(), amount)

@rpc("authority", "reliable")
func _sold_notification(auction_id: int, buyer: int, seller: int, price: int) -> void:
	item_sold.emit(auction_id, buyer, seller, price)

@rpc("authority", "reliable")
func _cancel_notification(auction_id: int, seller: int) -> void:
	auction_cancelled.emit(auction_id, seller)

@rpc("authority", "reliable")
func _expired_notification(auction_id: int, seller: int) -> void:
	auction_expired.emit(auction_id, seller)

func save() -> Dictionary:
	var data = { items = {}, listings = {}, counter = auction_counter }
	for aid in auction_items:
		var a = auction_items[aid]
		if a.state == "active":
			data.items[aid] = {
				id = a.id, seller = a.seller_id, item = a.item_id,
				count = a.item_count, buyout = a.buyout_price, bid = a.bid_price,
				current_bid = a.current_bid, bidder = a.current_bidder,
				duration = a.duration, start = a.start_time,
				category = a.category
			}
	for sid in seller_listings:
		data.listings[sid] = seller_listings[sid]
	return data

func load_data(data: Dictionary) -> void:
	auction_counter = data.get("counter", 0)
	for aid_str in data.get("items", {}):
		var ad = data.items[aid_str]
		var a = AuctionItem.new()
		a.id = ad.id; a.seller_id = ad.seller; a.item_id = ad.item
		a.item_count = ad.count; a.buyout_price = ad.buyout
		a.bid_price = ad.bid; a.current_bid = ad.current_bid
		a.current_bidder = ad.bidder; a.duration = ad.duration
		a.start_time = ad.start; a.end_time = ad.start + ad.duration
		a.category = ad.category; a.state = "active"
		auction_items[a.id] = a
	for sid_str in data.get("listings", {}):
		seller_listings[int(sid_str)] = data.listings[sid_str]
