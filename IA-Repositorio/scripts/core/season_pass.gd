class_name SeasonPass
extends Node

class Season:
	var id: int
	var name: String
	var duration_days: int = 90
	var start_time: float = 0.0
	var end_time: float = 0.0
	var is_active: bool = false
	var tiers: Array = []  # [{ level, free_reward, premium_reward }]
	var premium_cost: int = 1000

class PlayerSeasonData:
	var season_id: int = 0
	var level: int = 0
	var experience: int = 0
	var is_premium: bool = false
	var claimed_free: Array = []
	var claimed_premium: Array = []
	var total_exp_earned: int = 0

var current_season: Season = null
var player_data: PlayerSeasonData = PlayerSeasonData.new()
var seasons_history: Array = []  # List of season IDs completed

signal season_started(season_id: int, name: String)
signal season_ended(season_id: int)
signal season_level_up(old_level: int, new_level: int)
signal season_reward_claimed(tier: int, is_premium: bool, reward: Dictionary)
signal season_premium_unlocked()
signal season_exp_gained(amount: int, source: String)

const EXP_PER_TIER: int = 1000
const MAX_TIERS: int = 100
const FREE_TIERS: int = 50
const PREMIUM_TIERS: int = 100

func _ready() -> void:
	_start_season(1, "Season of Origins", 90)

func _start_season(season_id: int, name: String, duration_days: int) -> void:
	current_season = Season.new()
	current_season.id = season_id
	current_season.name = name
	current_season.duration_days = duration_days
	current_season.start_time = Time.get_ticks_msec() / 1000.0
	current_season.end_time = current_season.start_time + duration_days * 86400.0
	current_season.is_active = true
	
	_generate_tiers()
	
	player_data.season_id = season_id
	player_data.level = 0
	player_data.experience = 0
	
	season_started.emit(season_id, name)

func _generate_tiers() -> void:
	current_season.tiers.clear()
	for i in range(MAX_TIERS):
		var tier = { level = i + 1 }
		
		# Free track rewards (first 50 tiers)
		if i < FREE_TIERS:
			tier.free_reward = _generate_free_reward(i)
		else:
			tier.free_reward = null
		
		# Premium track rewards (all 100 tiers)
		tier.premium_reward = _generate_premium_reward(i)
		
		current_season.tiers.append(tier)

func _generate_free_reward(tier_index: int) -> Dictionary:
	var rewards = []
	if tier_index % 5 == 0:
		rewards.append({ type = "gold", amount = 500 + tier_index * 50 })
	if tier_index % 10 == 0:
		rewards.append({ type = "exp", amount = 1000 + tier_index * 100 })
	if tier_index % 25 == 0:
		rewards.append({ type = "item", id = "season_token", count = 5 })
	return { items = rewards if rewards.size() > 0 else [{ type = "gold", amount = 100 }] }

func _generate_premium_reward(tier_index: int) -> Dictionary:
	var rewards = []
	if tier_index % 5 == 0:
		rewards.append({ type = "gold", amount = 2000 + tier_index * 100 })
	if tier_index % 10 == 0:
		rewards.append({ type = "item", id = "premium_essence", count = 1 })
	if tier_index % 25 == 0:
		rewards.append({ type = "item", id = "cosmetic_token", count = 1 })
	if tier_index == 49:  # Tier 50
		rewards.append({ type = "item", id = "legendary_weapon_season", count = 1 })
	if tier_index == 99:  # Tier 100
		rewards.append({ type = "title", id = "season_champion" })
		rewards.append({ type = "item", id = "mythic_armor_set", count = 1 })
	return { items = rewards if rewards.size() > 0 else [{ type = "gold", amount = 500 }] }

func add_exp(amount: int, source: String = "general") -> void:
	if not current_season or not current_season.is_active:
		return
	
	player_data.experience += amount
	player_data.total_exp_earned += amount
	
	while player_data.experience >= EXP_PER_TIER and player_data.level < MAX_TIERS:
		player_data.experience -= EXP_PER_TIER
		player_data.level += 1
		var old = player_data.level - 1
		season_level_up.emit(old, player_data.level)
	
	season_exp_gained.emit(amount, source)

func unlock_premium() -> bool:
	if player_data.is_premium:
		return false
	
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return false
	
	var inv = player.get_node_or_null("InventorySystem")
	if not inv or not inv.remove_gold(current_season.premium_cost):
		return false
	
	player_data.is_premium = true
	season_premium_unlocked.emit()
	return true

func claim_reward(tier: int, premium: bool = false) -> bool:
	if tier < 1 or tier > player_data.level:
		return false
	
	var tier_data = _get_tier_data(tier)
	if not tier_data:
		return false
	
	if not premium:
		if tier in player_data.claimed_free or tier > FREE_TIERS:
			return false
		if tier_data.free_reward == null:
			return false
		
		player_data.claimed_free.append(tier)
		_grant_rewards(tier_data.free_reward)
		season_reward_claimed.emit(tier, false, tier_data.free_reward)
		
	elif player_data.is_premium:
		if tier in player_data.claimed_premium or tier > PREMIUM_TIERS:
			return false
		if tier_data.premium_reward == null:
			return false
		
		player_data.claimed_premium.append(tier)
		_grant_rewards(tier_data.premium_reward)
		season_reward_claimed.emit(tier, true, tier_data.premium_reward)
	
	return true

func claim_all_available() -> void:
	for tier in range(1, player_data.level + 1):
		claim_reward(tier, false)
		if player_data.is_premium:
			claim_reward(tier, true)

func _get_tier_data(tier: int) -> Dictionary:
	if not current_season or tier < 1 or tier > current_season.tiers.size():
		return {}
	return current_season.tiers[tier - 1]

func _grant_rewards(reward_data: Dictionary) -> void:
	var player = get_tree().root.find_child("PlayerEntity", true, false)
	if not player:
		return
	
	for item in reward_data.get("items", []):
		match item.get("type", ""):
			"gold":
				var inv = player.get_node_or_null("InventorySystem")
				if inv: inv.add_gold(item.amount)
			"exp":
				var attr = player.get_node_or_null("AttributeSystem")
				if attr: attr.add_experience(item.amount)
			"item":
				var inv = player.get_node_or_null("InventorySystem")
				if inv: inv.add_item(item.id, item.get("count", 1))

func get_tier_progress(tier: int) -> Dictionary:
	var current_exp = player_data.experience
	var exp_needed = EXP_PER_TIER
	var progress = float(current_exp) / float(exp_needed) * 100.0 if player_data.level < tier else 100.0
	return {
		level = player_data.level,
		current_exp = current_exp,
		exp_needed = exp_needed,
		progress_percent = progress,
		total_exp = player_data.total_exp_earned
	}

func get_total_tiers() -> int:
	return FREE_TIERS + PREMIUM_TIERS

func get_remaining_time() -> float:
	if not current_season:
		return 0.0
	return current_season.end_time - Time.get_ticks_msec() / 1000.0

func is_season_active() -> bool:
	return current_season and current_season.is_active and get_remaining_time() > 0

func get_season_info() -> Dictionary:
	if not current_season:
		return {}
	return {
		id = current_season.id,
		name = current_season.name,
		level = player_data.level,
		exp = player_data.experience,
		exp_per_tier = EXP_PER_TIER,
		is_premium = player_data.is_premium,
		max_tiers = MAX_TIERS,
		time_remaining = get_remaining_time(),
		claimed_free = player_data.claimed_free.size(),
		claimed_premium = player_data.claimed_premium.size()
	}

func save() -> Dictionary:
	return {
		player = {
			level = player_data.level, exp = player_data.experience,
			is_premium = player_data.is_premium,
			claimed_free = player_data.claimed_free.duplicate(),
			claimed_premium = player_data.claimed_premium.duplicate(),
			total_exp = player_data.total_exp_earned
		},
		season = {
			id = current_season.id if current_season else 0,
			start = current_season.start_time if current_season else 0,
			name = current_season.name if current_season else ""
		} if current_season else {}
	}

func load_data(data: Dictionary) -> void:
	var sd = data.get("season", {})
	if sd.get("id", 0) > 0:
		_start_season(sd.id, sd.get("name", "Unknown"), 90)
		current_season.start_time = sd.get("start", Time.get_ticks_msec() / 1000.0)
		current_season.end_time = current_season.start_time + 90 * 86400.0
	
	var pd = data.get("player", {})
	player_data.level = pd.get("level", 0)
	player_data.experience = pd.get("exp", 0)
	player_data.is_premium = pd.get("is_premium", false)
	player_data.claimed_free = pd.get("claimed_free", [])
	player_data.claimed_premium = pd.get("claimed_premium", [])
	player_data.total_exp_earned = pd.get("total_exp", 0)
