class_name SkillTree
extends Node

class Skill:
	var id: String
	var name: String
	var description: String
	var max_level: int = 10
	var current_level: int = 0
	var requirements: Dictionary = {}
	var modifiers: Dictionary = {}
	var icon_path: String
	var cooldown: float = 0.0
	var mana_cost: float = 0.0
	var skill_type: String = "active"
	
	func is_unlocked(tree: SkillTree) -> bool:
		for req_skill in requirements:
			var req = tree.get_skill(req_skill)
			if not req or req.current_level < requirements[req_skill]:
				return false
		return true

var skills: Dictionary = {}
var skill_points: int = 0
var max_skill_points: int = 100

signal skill_learned(skill_id: String, level: int)
signal skill_points_changed(points: int)

func _ready() -> void:
	_initialize_skill_tree()

func _initialize_skill_tree() -> void:
	_add_skill("power_strike", {
		name = "Power Strike",
		description = "A powerful melee strike that deals 150% damage",
		max_level = 10,
		cooldown = 3.0,
		mana_cost = 10,
		skill_type = "active",
		modifiers = { damage_mult = 1.5, damage_per_level = 0.1 }
	})
	_add_skill("whirlwind", {
		name = "Whirlwind",
		description = "Spin attack damaging all nearby enemies",
		max_level = 8,
		cooldown = 6.0,
		mana_cost = 25,
		skill_type = "active",
		modifiers = { damage_mult = 0.8, damage_per_level = 0.08, radius = 3.0, radius_per_level = 0.15 },
		requirements = { "power_strike": 3 }
	})
	_add_skill("dash_strike", {
		name = "Dash Strike",
		description = "Quick dash forward striking enemies in path",
		max_level = 8,
		cooldown = 4.0,
		mana_cost = 15,
		skill_type = "active",
		modifiers = { damage_mult = 1.2, damage_per_level = 0.08, distance = 5.0 },
		requirements = { "power_strike": 2 }
	})
	_add_skill("heal", {
		name = "Heal",
		description = "Restore health to self and nearby allies",
		max_level = 10,
		cooldown = 8.0,
		mana_cost = 30,
		skill_type = "active",
		modifiers = { heal_percent = 0.3, heal_per_level = 0.03, radius = 5.0 }
	})
	_add_skill("fireball", {
		name = "Fireball",
		description = "Launch a fireball that explodes on impact",
		max_level = 10,
		cooldown = 4.0,
		mana_cost = 20,
		skill_type = "active",
		modifiers = { damage_mult = 2.0, damage_per_level = 0.12, radius = 2.5, radius_per_level = 0.1 }
	})
	_add_skill("ice_barrier", {
		name = "Ice Barrier",
		description = "Create a barrier of ice reducing incoming damage",
		max_level = 8,
		cooldown = 15.0,
		mana_cost = 35,
		skill_type = "active",
		modifiers = { damage_reduction = 0.5, reduction_per_level = 0.03, duration = 5.0, dur_per_level = 0.5 }
	})
	_add_skill("summon_spirit", {
		name = "Summon Spirit",
		description = "Summon a spirit ally to fight alongside you",
		max_level = 10,
		cooldown = 30.0,
		mana_cost = 50,
		skill_type = "active",
		modifiers = { spirit_damage = 0.5, damage_per_level = 0.08, duration = 20.0, dur_per_level = 2.0 }
	})
	_add_skill("berserk", {
		name = "Berserk",
		description = "Enter a berserker rage increasing damage but reducing defense",
		max_level = 7,
		cooldown = 40.0,
		mana_cost = 0,
		skill_type = "active",
		modifiers = { damage_buff = 1.5, buff_per_level = 0.08, defense_penalty = 0.3, penalty_per_level = -0.02, duration = 8.0, dur_per_level = 0.5 }
	})
	_add_skill("toughness", {
		name = "Toughness",
		description = "Permanently increases max health",
		max_level = 15,
		skill_type = "passive",
		modifiers = { health_bonus = 25, health_per_level = 15 }
	})
	_add_skill("mana_surge", {
		name = "Mana Surge",
		description = "Permanently increases max mana",
		max_level = 15,
		skill_type = "passive",
		modifiers = { mana_bonus = 15, mana_per_level = 10 }
	})
	_add_skill("critical_mastery", {
		name = "Critical Mastery",
		description = "Increases critical hit chance and damage",
		max_level = 10,
		skill_type = "passive",
		modifiers = { crit_chance = 0.02, crit_chance_per_level = 0.01, crit_damage = 0.1, crit_damage_per_level = 0.05 }
	})

func _add_skill(id: String, data: Dictionary) -> void:
	var skill = Skill.new()
	skill.id = id
	skill.name = data.get("name", id)
	skill.description = data.get("description", "")
	skill.max_level = data.get("max_level", 10)
	skill.current_level = 0
	skill.requirements = data.get("requirements", {})
	skill.modifiers = data.get("modifiers", {})
	skill.icon_path = data.get("icon_path", "")
	skill.cooldown = data.get("cooldown", 0.0)
	skill.mana_cost = data.get("mana_cost", 0.0)
	skill.skill_type = data.get("skill_type", "active")
	skills[id] = skill

func get_skill(id: String) -> Skill:
	return skills.get(id)

func learn_skill(skill_id: String) -> bool:
	var skill = skills.get(skill_id)
	if not skill or skill.current_level >= skill.max_level or not skill.is_unlocked(self):
		return false
	if skill_points <= 0:
		return false
	skill.current_level += 1
	skill_points -= 1
	skill_learned.emit(skill_id, skill.current_level)
	skill_points_changed.emit(skill_points)
	return true

func can_learn(skill_id: String) -> bool:
	var skill = skills.get(skill_id)
	if not skill:
		return false
	return skill.current_level < skill.max_level and skill.is_unlocked(self) and skill_points > 0

func get_skill_modifier(skill_id: String, modifier_key: String) -> float:
	var skill = skills.get(skill_id)
	if not skill or skill.current_level <= 0:
		return 0.0
	var base = skill.modifiers.get(modifier_key, 0.0)
	var per_level = skill.modifiers.get(modifier_key + "_per_level", 0.0)
	return base + per_level * (skill.current_level - 1)

func add_skill_points(amount: int) -> void:
	skill_points = min(skill_points + amount, max_skill_points)
	skill_points_changed.emit(skill_points)

func get_all_skills() -> Array:
	return skills.values()

func get_unlocked_skills() -> Array:
	return skills.values().filter(func(s): return s.current_level > 0)

func save() -> Dictionary:
	var data = {}
	for sid in skills:
		if skills[sid].current_level > 0:
			data[sid] = skills[sid].current_level
	return { skills = data, points = skill_points }

func load_data(data: Dictionary) -> void:
	skill_points = data.get("points", 0)
	for sid in data.get("skills", {}):
		if sid in skills:
			skills[sid].current_level = data.skills[sid]
