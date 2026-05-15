class_name CombatSystem
extends Node
const Globals = preload("res://scripts/core/globals.gd")
const WeaponSystem = preload("res://scripts/combat/weapon_system.gd")
const AttributeSystem = preload("res://scripts/core/attribute_system.gd")

@export var max_health: float = 100.0
@export var current_health: float = 100.0
@export var max_mana: float = 50.0
@export var current_mana: float = 50.0
@export var defense: float = 0.0
@export var is_blocking: bool = false
@export var is_dodging: bool = false
@export var is_invulnerable: bool = false
@export var invulnerability_time: float = 0.3

var state: Globals.EntityState = Globals.EntityState.IDLE
var combo_count: int = 0
var combos: Dictionary = {}
var last_attack_time: float = 0.0
var combo_window: float = 0.6
var dodge_timer: float = 0.0
var stun_timer: float = 0.0
var status_effects: Array = []
var damage_modifiers: Dictionary = {}

signal health_changed(old_hp: float, new_hp: float, max_hp: float)
signal mana_changed(old_mp: float, new_mp: float, max_mp: float)
signal took_damage(amount: float, attacker: Node)
signal died()
signal dodged()
signal blocked(amount: float)
signal combo_advanced(combo_level: int)
signal state_changed(old_state: Globals.EntityState, new_state: Globals.EntityState)

func _process(delta: float) -> void:
	dodge_timer = max(0, dodge_timer - delta)
	stun_timer = max(0, stun_timer - delta)
	if dodge_timer <= 0 and is_dodging:
		is_dodging = false
	if stun_timer <= 0 and state == Globals.EntityState.STUNNED:
		set_state(Globals.EntityState.IDLE)
	_process_status_effects(delta)

func take_damage(amount: float, attacker: Node = null, damage_type: Globals.DamageType = Globals.DamageType.PHYSICAL) -> float:
	if is_invulnerable or state == Globals.EntityState.DEAD:
		return 0.0
	var final_damage = amount
	if is_dodging:
		dodged.emit()
		return 0.0
	if is_blocking:
		final_damage *= (1.0 - Globals.BLOCK_DAMAGE_REDUCTION)
		blocked.emit(final_damage)
	final_damage = Globals.damage_after_defense(final_damage, defense)
	for modifier in damage_modifiers.values():
		final_damage *= modifier
	var old_hp = current_health
	current_health = max(0, current_health - final_damage)
	health_changed.emit(old_hp, current_health, max_health)
	if current_health <= 0:
		set_state(Globals.EntityState.DEAD)
		died.emit()
	trigger_invulnerability()
	return final_damage

func heal(amount: float) -> float:
	var old_hp = current_health
	current_health = min(max_health, current_health + amount)
	health_changed.emit(old_hp, current_health, max_health)
	return current_health - old_hp

func use_mana(amount: float) -> bool:
	if current_mana < amount:
		return false
	var old_mp = current_mana
	current_mana -= amount
	mana_changed.emit(old_mp, current_mana, max_mana)
	return true

func restore_mana(amount: float) -> void:
	var old_mp = current_mana
	current_mana = min(max_mana, current_mana + amount)
	mana_changed.emit(old_mp, current_mana, max_mana)

func dodge() -> bool:
	if is_dodging or dodge_timer > 0:
		return false
	is_dodging = true
	dodge_timer = Globals.DODGE_COOLDOWN
	set_state(Globals.EntityState.DODGING)
	return true

func block(active: bool) -> void:
	is_blocking = active
	if active:
		set_state(Globals.EntityState.BLOCKING)
	elif state == Globals.EntityState.BLOCKING:
		set_state(Globals.EntityState.IDLE)

func attack(weapon: WeaponSystem) -> Dictionary:
	if state == Globals.EntityState.STUNNED or state == Globals.EntityState.DEAD:
		return {}
	set_state(Globals.EntityState.ATTACKING)
	var now = Time.get_unix_time_from_system()
	if now - last_attack_time <= combo_window:
		combo_count += 1
		combo_advanced.emit(combo_count)
	else:
		combo_count = 0
	last_attack_time = now
	return _calculate_attack(weapon)

func _calculate_attack(weapon: WeaponSystem) -> Dictionary:
	var base_damage = weapon.get_damage_output(_get_attribute_system())
	var crit = randf() < weapon.get_stat("crit_chance")
	var final_damage = base_damage * (weapon.get_stat("crit_damage") if crit else 1.0)
	final_damage *= 1.0 + (combo_count * 0.1)
	return {
		damage = final_damage,
		is_crit = crit,
		damage_type = weapon.damage_type,
		element = weapon.element,
		penetration = weapon.get_stat("penetration"),
		combo = combo_count
	}

func trigger_invulnerability() -> void:
	is_invulnerable = true
	await get_tree().create_timer(invulnerability_time).timeout
	is_invulnerable = false

func add_status_effect(effect: Dictionary) -> void:
	status_effects.append(effect)

func _process_status_effects(delta: float) -> void:
	var to_remove = []
	for effect in status_effects:
		effect.duration -= delta
		if effect.duration <= 0:
			to_remove.append(effect)
			continue
		match effect.type:
			"poison":
				take_damage(effect.damage * delta, null, Globals.DamageType.PURE)
			"burn":
				take_damage(effect.damage * delta, null, Globals.DamageType.PURE)
			"slow":
				pass
			"stun":
				set_state(Globals.EntityState.STUNNED)
				stun_timer = effect.duration
	for effect in to_remove:
		status_effects.erase(effect)

func apply_damage_modifier(key: String, multiplier: float) -> void:
	damage_modifiers[key] = multiplier

func remove_damage_modifier(key: String) -> void:
	damage_modifiers.erase(key)

func set_state(new_state: Globals.EntityState) -> void:
	if state == new_state:
		return
	var old = state
	state = new_state
	state_changed.emit(old, new_state)

func _get_attribute_system() -> AttributeSystem:
	var parent = get_parent()
	while parent:
		if parent.has_node("AttributeSystem"):
			return parent.get_node("AttributeSystem")
		parent = parent.get_parent()
	return null

func is_alive() -> bool:
	return current_health > 0

func reset() -> void:
	current_health = max_health
	current_mana = max_mana
	is_blocking = false
	is_dodging = false
	is_invulnerable = false
	status_effects.clear()
	damage_modifiers.clear()
	combo_count = 0
	set_state(Globals.EntityState.IDLE)
