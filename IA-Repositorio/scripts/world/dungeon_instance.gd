class_name DungeonInstance
extends Node3D

@export var dungeon_id: int = 0
@export var difficulty: int = 1
@export var dungeon_type: String = "ruins"
@export var generator: DungeonGenerator
@export var boss_defeated: bool = false
@export var all_chests_opened: bool = false
@export var enemies_alive: int = 0
@export var boss_alive: bool = true

var players: Array = []
var spawned_enemies: Array = []
var spawned_chests: Array = []
var spawned_traps: Array = []
var spawned_doors: Array = []
var exit_spawned: bool = false
var time_elapsed: float = 0.0
var dungeon_state: String = "active"

signal instance_cleared()
signal instance_failed()
signal player_entered(player: Node)
signal player_exited(player: Node)

func _process(delta: float) -> void:
	if dungeon_state == "active":
		time_elapsed += delta
		_check_conditions()
		_cleanup_dead_enemies()

func add_player(player: Node) -> void:
	if player not in players:
		players.append(player)
		player_entered.emit(player)

func remove_player(player: Node) -> void:
	players.erase(player)
	player_exited.emit(player)
	if players.is_empty():
		dungeon_state = "abandoned"

func _check_conditions() -> void:
	if boss_defeated and enemies_alive <= 0 and not exit_spawned:
		spawn_exit()
	
	if boss_alive == false and boss_defeated:
		instance_cleared.emit()

func _cleanup_dead_enemies() -> void:
	var alive = []
	for enemy in spawned_enemies:
		if enemy and enemy.is_instance_valid() and not enemy.is_queued_for_deletion():
			if enemy.has_method("is_alive") and enemy.is_alive():
				alive.append(enemy)
			else:
				enemy.queue_free()
		else:
			if enemy:
				enemy.queue_free()
	spawned_enemies = alive
	enemies_alive = spawned_enemies.size()

func spawn_exit() -> void:
	if exit_spawned:
		return
	exit_spawned = true
	dungeon_state = "cleared"

func register_enemy(enemy: Node) -> void:
	spawned_enemies.append(enemy)
	enemies_alive = spawned_enemies.size()

func register_chest(chest: Node) -> void:
	spawned_chests.append(chest)

func register_door(door: Node) -> void:
	spawned_doors.append(door)

func register_trap(trap: Node) -> void:
	spawned_traps.append(trap)

func get_state() -> String:
	return dungeon_state

func get_time_elapsed() -> float:
	return time_elapsed

func clear_all_enemies() -> void:
	for enemy in spawned_enemies:
		if enemy and enemy.is_instance_valid():
			enemy.queue_free()
	spawned_enemies.clear()
	enemies_alive = 0

func clear_all_entities() -> void:
	clear_all_enemies()
	for chest in spawned_chests:
		if chest and chest.is_instance_valid():
			chest.queue_free()
	for trap in spawned_traps:
		if trap and trap.is_instance_valid():
			trap.queue_free()
	for door in spawned_doors:
		if door and door.is_instance_valid():
			door.queue_free()
	
	spawned_chests.clear()
	spawned_traps.clear()
	spawned_doors.clear()
