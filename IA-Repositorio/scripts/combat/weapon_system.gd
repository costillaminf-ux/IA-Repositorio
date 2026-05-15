class_name WeaponSystem
extends Node
const Globals = preload("res://scripts/core/globals.gd")
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")

@export var weapon_name: String = "Starter Sword"
@export var weapon_type: Globals.WeaponType = Globals.WeaponType.SWORD
@export var rarity: Globals.Rarity = Globals.Rarity.COMMON
@export var tier: int = 1
@export var base_damage: float = 10.0
@export var damage_type: Globals.DamageType = Globals.DamageType.PHYSICAL
@export var element: Globals.Element = Globals.Element.PHYSICAL
@export var attack_speed: float = 1.0
@export var range: float = 2.0
@export var durability: float = 100.0
@export var max_durability: float = 100.0
@export var upgrade_level: int = 0
@export var sockets: int = 0
@export var runes: Array = []

var visual_effects := {}
var weapon_stats := {}

func _ready() -> void:
	calculate_stats()
	update_visuals()

func calculate_stats() -> void:
	var tier_mult = Globals.WEAPON_TIER_MULTIPLIERS[min(tier - 1, len(Globals.WEAPON_TIER_MULTIPLIERS) - 1)]
	var rarity_mult = _rarity_multiplier()
	var upgrade_mult = 1.0 + (upgrade_level * 0.1)
	var base = base_damage * tier_mult * rarity_mult * upgrade_mult
	
	weapon_stats = {
		damage = base,
		attack_speed = attack_speed,
		range = range,
		crit_chance = _base_crit_chance(),
		crit_damage = _base_crit_damage(),
		penetration = _base_penetration()
	}

func _rarity_multiplier() -> float:
	match rarity:
		Globals.Rarity.UNCOMMON: return 1.3
		Globals.Rarity.RARE: return 1.7
		Globals.Rarity.EPIC: return 2.2
		Globals.Rarity.LEGENDARY: return 3.0
		Globals.Rarity.MYTHIC: return 4.5
		_: return 1.0

func _base_crit_chance() -> float:
	match rarity:
		Globals.Rarity.RARE: return 0.05
		Globals.Rarity.EPIC: return 0.08
		Globals.Rarity.LEGENDARY: return 0.12
		Globals.Rarity.MYTHIC: return 0.18
		_: return 0.02

func _base_crit_damage() -> float:
	match rarity:
		Globals.Rarity.RARE: return 1.2
		Globals.Rarity.EPIC: return 1.4
		Globals.Rarity.LEGENDARY: return 1.7
		Globals.Rarity.MYTHIC: return 2.0
		_: return 1.0

func _base_penetration() -> float:
	match rarity:
		Globals.Rarity.RARE: return 0.05
		Globals.Rarity.EPIC: return 0.1
		Globals.Rarity.LEGENDARY: return 0.18
		Globals.Rarity.MYTHIC: return 0.3
		_: return 0.0

func get_stat(stat: String) -> float:
	return weapon_stats.get(stat, 0.0)

func upgrade() -> void:
	upgrade_level += 1
	calculate_stats()
	update_visuals()

func apply_rune(rune_data: Dictionary) -> void:
	if sockets > len(runes):
		runes.append(rune_data)
		calculate_stats()

func get_damage_output(attribute_system: AttributeSystem) -> float:
	var base = get_stat("damage")
	var attr_bonus = 0.0
	match weapon_type:
		Globals.WeaponType.SWORD, Globals.WeaponType.AXE, Globals.WeaponType.FLAIL:
			attr_bonus = attribute_system.get_attribute("strength") * 0.5
		Globals.WeaponType.DAGGER, Globals.WeaponType.BOW:
			attr_bonus = attribute_system.get_attribute("dexterity") * 0.5
		Globals.WeaponType.STAFF, Globals.WeaponType.TOME, Globals.WeaponType.SCEPTER:
			attr_bonus = attribute_system.get_attribute("intelligence") * 0.5
	return base + attr_bonus

func update_visuals() -> void:
	var parent = get_parent()
	if not parent or not parent is Node3D:
		return
	for effect in visual_effects.values():
		effect.queue_free()
	visual_effects.clear()
	if upgrade_level >= 1:
		_add_glow_effect(parent)
	if upgrade_level >= 3:
		_add_particle_effect(parent)
	if upgrade_level >= 5:
		_add_rune_effect(parent)
	if upgrade_level >= 7:
		_add_trail_effect(parent)

func _add_glow_effect(parent: Node3D) -> void:
	var glow = OmniLight3D.new()
	glow.light_color = _rarity_color()
	glow.omni_range = 2.0 + upgrade_level * 0.3
	glow.light_energy = 0.5 + upgrade_level * 0.1
	parent.add_child(glow)
	visual_effects["glow"] = glow

func _add_particle_effect(parent: Node3D) -> void:
	var particles = GPUParticles3D.new()
	particles.amount = 8 + upgrade_level * 2
	particles.lifetime = 0.6
	particles.one_shot = false
	particles.explosiveness = 0.5
	var material = ParticleProcessMaterial.new()
	material.color = _rarity_color()
	material.velocity_min = 0.3
	material.velocity_max = 0.8
	particles.process_material = material
	parent.add_child(particles)
	visual_effects["particles"] = particles

func _add_rune_effect(parent: Node3D) -> void:
	pass

func _add_trail_effect(parent: Node3D) -> void:
	pass

func _rarity_color() -> Color:
	match rarity:
		Globals.Rarity.UNCOMMON: return Color.GREEN
		Globals.Rarity.RARE: return Color.BLUE
		Globals.Rarity.EPIC: return Color(0.6, 0.2, 1.0)
		Globals.Rarity.LEGENDARY: return Color.ORANGE
		Globals.Rarity.MYTHIC: return Color(1.0, 0.2, 0.2)
		_: return Color.WHITE

func get_description() -> String:
	return "%s [Tier %d] [Upgrade +%d]\n%s\nDamage: %.1f\nRarity: %s" % [
		weapon_name, tier, upgrade_level,
		Globals.WeaponType.keys()[weapon_type],
		get_stat("damage"),
		Globals.Rarity.keys()[rarity]
	]

func save() -> Dictionary:
	return {
		name = weapon_name,
		type = weapon_type,
		rarity = rarity,
		tier = tier,
		base_damage = base_damage,
		damage_type = damage_type,
		element = element,
		upgrade_level = upgrade_level,
		sockets = sockets,
		runes = runes.duplicate()
	}

func load_data(data: Dictionary) -> void:
	weapon_name = data.get("name", weapon_name)
	weapon_type = data.get("type", weapon_type)
	rarity = data.get("rarity", rarity)
	tier = data.get("tier", tier)
	base_damage = data.get("base_damage", base_damage)
	damage_type = data.get("damage_type", damage_type)
	element = data.get("element", element)
	upgrade_level = data.get("upgrade_level", 0)
	sockets = data.get("sockets", 0)
	runes = data.get("runes", []).duplicate()
	calculate_stats()
