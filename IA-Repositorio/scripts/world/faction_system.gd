class_name FactionSystem
extends Node

class Faction:
	var id: String
	var name: String
	var description: String
	var color: Color
	var reputation: float = 0.0
	var rank: int = 0
	var perks: Array = []
	var ranks: Array = []  # [{ name: String, rep_required: float, perks: [] }]

var factions: Dictionary = {}  # faction_id -> Faction
var player_factions: Dictionary = {}  # faction_id -> Faction (player's standing)
var reputation_multipliers: Dictionary = {}  # faction_id -> { target_id -> multiplier }

signal reputation_changed(faction_id: String, old_rep: float, new_rep: float)
signal rank_changed(faction_id: String, old_rank: int, new_rank: int)
signal faction_joined(faction_id: String)
signal faction_left(faction_id: String)
signal faction_unlocked(faction_id: String, reason: String)

func _ready() -> void:
	_register_factions()

func _register_factions() -> void:
	_add_faction("lightbringers", "Lightbringers", "An ancient order dedicated to protecting Aetherbound from darkness.", Color(1.0, 0.9, 0.6), [
		{ name = "Initiate", rep = 0, perks = ["access_hq"] },
		{ name = "Acolyte", rep = 500, perks = ["holy_weapon_enchant", "minor_holy_spells"] },
		{ name = "Crusader", rep = 2000, perks = ["light_armor_set", "holy_aura"] },
		{ name = "Paladin", rep = 5000, perks = ["holy_mount", "divine_intervention"] },
		{ name = "High Paladin", rep = 10000, perks = ["legendary_holy_weapon", "resurrection"] },
		{ name = "Lightbringer", rep = 20000, perks = ["mythic_armor_set", "holy_ascension"] }
	])
	
	_add_faction("shadowborn", "Shadowborn", "Secretive assassins drawing power from the void between worlds.", Color(0.6, 0.2, 0.6), [
		{ name = "Shadow", rep = 0, perks = ["access_hq"] },
		{ name = "Shade", rep = 500, perks = ["shadow_cloak", "dagger_mastery"] },
		{ name = "Stalker", rep = 2000, perks = ["shadow_step", "poison_resistance"] },
		{ name = "Assassin", rep = 5000, perks = ["shadow_mount", "death_mark"] },
		{ name = "Nightblade", rep = 10000, perks = ["legendary_daggers", "shadow_form"] },
		{ name = "Void Walker", rep = 20000, perks = ["mythic_armor_set", "void_teleport"] }
	])
	
	_add_faction("arcane_order", "Arcane Order", "Conclave of the most powerful mages in Aetherbound.", Color(0.4, 0.3, 0.8), [
		{ name = "Apprentice", rep = 0, perks = ["access_hq"] },
		{ name = "Adept", rep = 500, perks = ["mana_regeneration", "basic_spells"] },
		{ name = "Mage", rep = 2000, perks = ["spell_empower", "arcane_shield"] },
		{ name = "Archmage", rep = 5000, perks = ["arcane_mount", "teleport_circle"] },
		{ name = "Grand Mage", rep = 10000, perks = ["legendary_staff", "time_dilation"] },
		{ name = "Arcane Lord", rep = 20000, perks = ["mythic_robe_set", "reality_warp"] }
	])
	
	_add_faction("wildhunters", "Wildhunters", "Rangers and druids living in harmony with nature.", Color(0.2, 0.6, 0.2), [
		{ name = "Tracker", rep = 0, perks = ["access_hq"] },
		{ name = "Scout", rep = 500, perks = ["animal_companion", "tracking"] },
		{ name = "Ranger", rep = 2000, perks = ["nature_bow", "camouflage"] },
		{ name = "Druid", rep = 5000, perks = ["wild_mount", "healing_grove"] },
		{ name = "Elder Druid", rep = 10000, perks = ["legendary_bow", "nature_wrath"] },
		{ name = "Wild Lord", rep = 20000, perks = ["mythic_leather_set", "force_of_nature"] }
	])
	
	_add_faction("ironclad", "Ironclad", "Master craftsmen and warriors who believe in strength through craft.", Color(0.6, 0.5, 0.3), [
		{ name = "Apprentice", rep = 0, perks = ["access_hq"] },
		{ name = "Journeyman", rep = 500, perks = ["repair_discount", "basic_forge"] },
		{ name = "Artisan", rep = 2000, perks = ["armor_upgrade", "weapon_upgrade"] },
		{ name = "Master Smith", rep = 5000, perks = ["iron_mount", "sockets"] },
		{ name = "Grand Artificer", rep = 10000, perks = ["legendary_weapon_craft", "enchant_mastery"] },
		{ name = "Iron Lord", rep = 20000, perks = ["mythic_plate_set", "divine_forge"] }
	])

func _add_faction(id: String, name: String, desc: String, color: Color, ranks: Array) -> void:
	var faction = Faction.new()
	faction.id = id
	faction.name = name
	faction.description = desc
	faction.color = color
	faction.ranks = ranks
	factions[id] = faction

func join_faction(faction_id: String) -> bool:
	var faction = factions.get(faction_id)
	if not faction or player_factions.has(faction_id):
		return false
	if player_factions.size() >= 1:
		return false  # Can only join one faction
	
	var player_faction = Faction.new()
	player_faction.id = faction.id
	player_faction.name = faction.name
	player_faction.description = faction.description
	player_faction.color = faction.color
	player_faction.ranks = faction.ranks.duplicate()
	player_faction.reputation = 0
	player_faction.rank = 0
	
	player_factions[faction_id] = player_faction
	faction_joined.emit(faction_id)
	
	# Grant initial perks
	_grant_rank_perks(faction_id, 0)
	return true

func leave_faction(faction_id: String) -> void:
	if not player_factions.has(faction_id):
		return
	_revoke_all_perks(faction_id)
	player_factions.erase(faction_id)
	faction_left.emit(faction_id)

func add_reputation(faction_id: String, amount: float, reason: String = "") -> void:
	var faction = player_factions.get(faction_id)
	if not faction:
		return
	
	# Apply reputation multiplier if exists
	if reputation_multipliers.has(faction_id):
		amount *= reputation_multipliers[faction_id]
	
	var old_rep = faction.reputation
	faction.reputation += amount
	reputation_changed.emit(faction_id, old_rep, faction.reputation)
	
	# Check for rank up
	_check_rank_up(faction_id)

func remove_reputation(faction_id: String, amount: float) -> void:
	add_reputation(faction_id, -amount, "penalty")

func _check_rank_up(faction_id: String) -> void:
	var faction = player_factions.get(faction_id)
	if not faction:
		return
	
	var new_rank = 0
	for i in range(faction.ranks.size()):
		if faction.reputation >= faction.ranks[i].rep:
			new_rank = i
	
	if new_rank > faction.rank:
		var old_rank = faction.rank
		faction.rank = new_rank
		_grant_rank_perks(faction_id, new_rank)
		rank_changed.emit(faction_id, old_rank, new_rank)

func _grant_rank_perks(faction_id: String, rank: int) -> void:
	var faction = player_factions.get(faction_id)
	if not faction or rank >= faction.ranks.size():
		return
	var rank_data = faction.ranks[rank]
	for perk in rank_data.perks:
		if perk not in faction.perks:
			faction.perks.append(perk)

func _revoke_all_perks(faction_id: String) -> void:
	var faction = player_factions.get(faction_id)
	if faction:
		faction.perks.clear()

func get_faction(faction_id: String) -> Faction:
	return factions.get(faction_id)

func get_player_faction(faction_id: String) -> Faction:
	return player_factions.get(faction_id)

func get_player_factions() -> Array:
	var list = []
	for fid in player_factions:
		list.append(player_factions[fid])
	return list

func get_reputation(faction_id: String) -> float:
	var f = player_factions.get(faction_id)
	return f.reputation if f else 0.0

func get_rank(faction_id: String) -> int:
	var f = player_factions.get(faction_id)
	return f.rank if f else 0

func get_rank_name(faction_id: String) -> String:
	var f = player_factions.get(faction_id)
	if not f or f.rank >= f.ranks.size():
		return "None"
	return f.ranks[f.rank].name

func has_perk(faction_id: String, perk_name: String) -> bool:
	var f = player_factions.get(faction_id)
	return perk_name in f.perks if f else false

func has_any_perk(perk_name: String) -> bool:
	for fid in player_factions:
		if has_perk(fid, perk_name):
			return true
	return false

func get_next_rank_progress(faction_id: String) -> Dictionary:
	var f = player_factions.get(faction_id)
	if not f or f.rank >= f.ranks.size() - 1:
		return { current = 0, required = 0, percentage = 100.0, rank_name = "MAX" }
	
	var next_rank = f.ranks[f.rank + 1]
	var current_rep = f.reputation - f.ranks[f.rank].rep
	var required_rep = next_rank.rep - f.ranks[f.rank].rep
	var percentage = (current_rep / required_rep) * 100.0 if required_rep > 0 else 100.0
	
	return {
		current = current_rep,
		required = required_rep,
		percentage = percentage,
		rank_name = next_rank.name
	}

func set_reputation_multiplier(faction_id: String, target_id: String, multiplier: float) -> void:
	if not reputation_multipliers.has(faction_id):
		reputation_multipliers[faction_id] = {}
	reputation_multipliers[faction_id][target_id] = multiplier

func save() -> Dictionary:
	var data = {}
	for fid in player_factions:
		var f = player_factions[fid]
		data[fid] = {
			reputation = f.reputation,
			rank = f.rank,
			perks = f.perks.duplicate()
		}
	return data

func load_data(data: Dictionary) -> void:
	player_factions.clear()
	for fid in data:
		var f_data = data[fid]
		var template = factions.get(fid)
		if template:
			var f = Faction.new()
			f.id = template.id
			f.name = template.name
			f.description = template.description
			f.color = template.color
			f.ranks = template.ranks.duplicate()
			f.reputation = f_data.reputation
			f.rank = f_data.rank
			f.perks = f_data.perks
			player_factions[fid] = f
