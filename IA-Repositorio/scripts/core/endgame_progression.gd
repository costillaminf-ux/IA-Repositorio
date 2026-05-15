class_name EndgameProgression
extends Node

class PrestigeLevel:
	var level: int = 0
	var stats_bonus: Dictionary = {}
	var title: String = ""
	var icon: String = ""
	var requirements: Dictionary = {}  # { type: value }

class RebirthData:
	var rebirth_count: int = 0
	var total_levels: int = 0
	var permanent_bonuses: Dictionary = {}
	var titles_unlocked: Array = []

class Relic:
	var id: String
	var name: String
	var description: String
	var rarity: int = 0
	var stats: Dictionary = {}
	var set_bonus: String = ""
	var set_pieces: int = 1
	var level: int = 1
	var exp: int = 0
	var is_equipped: bool = false

class ArmorSet:
	var id: String
	var name: String
	var pieces: Array = []  # slot names
	var bonuses: Dictionary = {}  # { pieces_required: { stat: value } }
	var pieces_equipped: int = 0

var prestige: PrestigeLevel = PrestigeLevel.new()
var rebirth: RebirthData = RebirthData.new()
var relics: Dictionary = {}  # relic_id -> Relic
var equipped_relics: Array = []  # max 3 equipped
var armor_sets: Dictionary = {}  # set_id -> ArmorSet
var active_set_bonuses: Dictionary = {}  # set_id -> bool
var total_play_time: float = 0.0

signal prestige_level_up(old_level: int, new_level: int)
signal rebirth_completed(count: int, bonuses: Dictionary)
signal relic_unlocked(relic_id: String, name: String)
signal relic_level_up(relic_id: String, new_level: int)
signal relic_equipped(relic_id: String, slot: int)
signal relic_unequipped(relic_id: String)
signal armor_set_completed(set_id: String, set_name: String)
signal armor_set_bonus_activated(set_id: String, pieces: int)

func _ready() -> void:
	_register_relics()
	_register_armor_sets()

func _register_relics() -> void:
	_add_relic("relic_phoenix", "Phoenix Feather", "Revive once per day with 50% HP", 3,
		{ vitality = 20, fire_resistance = 0.1 }, "solar")
	_add_relic("relic_dragon_scale", "Dragon Scale", "Reduce incoming damage by 10%", 4,
		{ defense = 30, fire_damage = 15 }, "draconic")
	_add_relic("relic_void_crystal", "Void Crystal", "Teleport to any discovered location", 5,
		{ magic_power = 25, dark_resistance = 0.15 }, "void")
	_add_relic("relic_titan_heart", "Titan Heart", "Double max health", 6,
		{ vitality = 50, strength = 20 }, "primordial")
	_add_relic("relic_timeless_sand", "Timeless Sand", "Reduce skill cooldowns by 20%", 4,
		{ wisdom = 20, cast_speed = 0.15 }, "temporal")
	_add_relic("relic_lunar_tear", "Lunar Tear", "Increases all stats by 10% at night", 5,
		{ luck = 25, spirit = 20 }, "celestial")
	_add_relic("relic_abyssal_core", "Abyssal Core", "Chance to deal double damage", 7,
		{ attack_power = 40, crit_damage = 0.3 }, "abyssal")
	_add_relic("relic_guardian_stone", "Guardian Stone", "Share 30% of damage taken with party", 3,
		{ defense = 25, vitality = 15 }, "guardian")

func _register_armor_sets() -> void:
	_add_armor_set("set_lightbringer", "Lightbringer's Valor", 
		["head", "chest", "legs", "feet", "hands"],
		{ 2: { holy_damage = 0.1, defense = 10 }, 
		  3: { holy_resistance = 0.3, hp_regen = 5 },
		  4: { holy_aura = true, divine_protection = 0.15 },
		  5: { resurrection = true, holy_ascension = true } })
	
	_add_armor_set("set_shadowstalker", "Shadowstalker's Guile",
		["head", "chest", "legs", "feet", "hands"],
		{ 2: { crit_chance = 0.05, move_speed = 0.1 },
		  3: { shadow_resistance = 0.3, stealth = true },
		  4: { backstab_multiplier = 0.5, shadow_step = true },
		  5: { shadow_form = true, assassination = true } })
	
	_add_armor_set("set_arcanist", "Arcanist's Wisdom",
		["head", "chest", "legs", "feet", "hands"],
		{ 2: { mana_regen = 10, spell_power = 0.08 },
		  3: { arcane_resistance = 0.3, spell_haste = 0.1 },
		  4: { mana_shield = true, double_cast = 0.2 },
		  5: { reality_warp = true, arcane_ascension = true } })

func prestige_up() -> bool:
	var req = _prestige_requirements(prestige.level + 1)
	if not _check_requirements(req):
		return false
	
	var old = prestige.level
	prestige.level += 1
	prestige.title = _prestige_title(prestige.level)
	prestige.stats_bonus = _prestige_stats(prestige.level)
	
	prestige_level_up.emit(old, prestige.level)
	return true

func _prestige_requirements(level: int) -> Dictionary:
	return {
		player_level = 50 + (level - 1) * 25,
		gold = 10000 * level,
		quests_completed = 10 * level,
		dungeons_cleared = 5 * level,
		bosses_defeated = 3 * level
	}

func _check_requirements(req: Dictionary) -> bool:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return false
	return true

func _prestige_title(level: int) -> String:
	var titles = ["Novice", "Veteran", "Champion", "Hero", "Legend", "Myth", "Divine", "Transcendent"]
	return titles[clamp(level - 1, 0, titles.size() - 1)]

func _prestige_stats(level: int) -> Dictionary:
	return {
		all_stats = 1 + (level - 1) * 0.05,
		exp_bonus = 0.1 * level,
		gold_bonus = 0.1 * level,
		luck_bonus = level
	}

func rebirth_player() -> bool:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return false
	
	var attr = player.get_node_or_null("AttributeSystem")
	if not attr or attr.level < 100:
		return false
	
	rebirth.rebirth_count += 1
	rebirth.total_levels += attr.level - 1
	
	var bonus = _rebirth_bonus(rebirth.rebirth_count)
	rebirth.permanent_bonuses = _merge_bonuses(rebirth.permanent_bonuses, bonus)
	
	# Reset player to level 1 with bonuses
	attr.level = 1
	attr.experience = 0
	for a in attr.attributes:
		attr.attributes[a] = 10
	
	# Add permanent stat bonus
	if bonus.has("stat_points"):
		attr.attribute_points += bonus.stat_points * 10
	
	rebirth_completed.emit(rebirth.rebirth_count, bonus)
	return true

func _rebirth_bonus(count: int) -> Dictionary:
	return {
		stat_points = 5 + count * 2,
		exp_multiplier = 1.0 + count * 0.1,
		gold_multiplier = 1.0 + count * 0.05,
		loot_quality = 0.05 * count,
		max_level_increase = 10 * count,
		title = "Reborn %s" % _roman_numeral(count)
	}

func _merge_bonuses(current: Dictionary, new: Dictionary) -> Dictionary:
	var merged = current.duplicate()
	for key in new:
		merged[key] = merged.get(key, 0) + new[key]
	return merged

func _roman_numeral(n: int) -> String:
	var vals = [100, 90, 50, 40, 10, 9, 5, 4, 1]
	var romans = ["C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var result = ""
	for i in range(vals.size()):
		while n >= vals[i]:
			result += romans[i]
			n -= vals[i]
	return result

func _add_relic(id: String, name: String, desc: String, rarity: int, stats: Dictionary, set: String) -> void:
	var relic = Relic.new()
	relic.id = id
	relic.name = name
	relic.description = desc
	relic.rarity = rarity
	relic.stats = stats
	relic.set_bonus = set
	relics[id] = relic

func _add_armor_set(id: String, name: String, pieces: Array, bonuses: Dictionary) -> void:
	var set = ArmorSet.new()
	set.id = id
	set.name = name
	set.pieces = pieces
	set.bonuses = bonuses
	armor_sets[id] = set

func unlock_relic(relic_id: String) -> bool:
	var relic = relics.get(relic_id)
	if not relic or relic.level > 0:
		return false
	relic.level = 1
	relic_unlocked.emit(relic_id, relic.name)
	return true

func level_relic(relic_id: String, exp_amount: int) -> bool:
	var relic = relics.get(relic_id)
	if not relic or relic.level <= 0:
		return false
	relic.exp += exp_amount
	var exp_needed = relic.level * 100
	if relic.exp >= exp_needed:
		relic.level += 1
		relic.exp -= exp_needed
		relic_level_up.emit(relic_id, relic.level)
	return true

func equip_relic(relic_id: String, slot: int) -> bool:
	if slot < 0 or slot >= 3:
		return false
	var relic = relics.get(relic_id)
	if not relic or relic.level <= 0:
		return false
	
	# Unequip existing in slot
	if slot < equipped_relics.size() and equipped_relics[slot]:
		unequip_relic(equipped_relics[slot])
	
	# Unequip if already equipped elsewhere
	if relic.is_equipped:
		var old_slot = equipped_relics.find(relic_id)
		if old_slot >= 0:
			equipped_relics[old_slot] = ""
	
	relic.is_equipped = true
	while equipped_relics.size() <= slot:
		equipped_relics.append("")
	equipped_relics[slot] = relic_id
	relic_equipped.emit(relic_id, slot)
	return true

func unequip_relic(relic_id: String) -> void:
	var relic = relics.get(relic_id)
	if not relic:
		return
	relic.is_equipped = false
	for i in range(equipped_relics.size()):
		if equipped_relics[i] == relic_id:
			equipped_relics[i] = ""
	relic_unequipped.emit(relic_id)

func check_armor_set(equipped_slots: Dictionary) -> void:
	for set_id in armor_sets:
		var set = armor_sets[set_id]
		var count = 0
		for piece in set.pieces:
			if equipped_slots.get(piece, "") == set_id:
				count += 1
		
		set.pieces_equipped = count
		var was_active = active_set_bonuses.get(set_id, false)
		var is_active = count >= 2
		
		if is_active and not was_active:
			active_set_bonuses[set_id] = true
			armor_set_completed.emit(set_id, set.name)
			armor_set_bonus_activated.emit(set_id, count)
		elif not is_active and was_active:
			active_set_bonuses.erase(set_id)

func get_relic_stats() -> Dictionary:
	var total = {}
	for relic_id in equipped_relics:
		var relic = relics.get(relic_id)
		if relic:
			for stat in relic.stats:
				total[stat] = total.get(stat, 0) + relic.stats[stat] * relic.level
	return total

func get_rebirth_bonus() -> Dictionary:
	return rebirth.permanent_bonuses.duplicate()

func get_prestige_bonus() -> Dictionary:
	return prestige.stats_bonus.duplicate()

func get_set_bonuses() -> Dictionary:
	var active = {}
	for set_id in active_set_bonuses:
		active[set_id] = armor_sets[set_id].bonuses.get(armor_sets[set_id].pieces_equipped, {})
	return active

func save() -> Dictionary:
	var data = {
		prestige = { level = prestige.level, stats = prestige.stats_bonus, title = prestige.title },
		rebirth = { count = rebirth.rebirth_count, levels = rebirth.total_levels,
			bonuses = rebirth.permanent_bonuses, titles = rebirth.titles_unlocked },
		relics = {}, equipped = [], sets = {}
	}
	for rid in relics:
		var r = relics[rid]
		if r.level > 0:
			data.relics[rid] = { level = r.level, exp = r.exp }
	data.equipped = equipped_relics.duplicate()
	for sid in armor_sets:
		var s = armor_sets[sid]
		data.sets[sid] = { pieces = s.pieces_equipped }
	return data

func load_data(data: Dictionary) -> void:
	var p = data.get("prestige", {})
	prestige.level = p.get("level", 0)
	prestige.stats_bonus = p.get("stats", {})
	prestige.title = p.get("title", "")
	
	var r = data.get("rebirth", {})
	rebirth.rebirth_count = r.get("count", 0)
	rebirth.total_levels = r.get("levels", 0)
	rebirth.permanent_bonuses = r.get("bonuses", {})
	rebirth.titles_unlocked = r.get("titles", [])
	
	for rid in data.get("relics", {}):
		var rd = data.relics[rid]
		var relic = relics.get(rid)
		if relic:
			relic.level = rd.level; relic.exp = rd.exp
	
	equipped_relics = data.get("equipped", [])
	for eid in equipped_relics:
		var relic = relics.get(eid)
		if relic: relic.is_equipped = true
