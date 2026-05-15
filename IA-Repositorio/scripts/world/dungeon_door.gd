class_name DungeonDoor
extends StaticBody3D

@export var door_type: String = "normal"  # normal, boss, key, puzzle
@export var required_key: String = ""
@export var is_locked: bool = true
@export var is_sealed: bool = false
@export var open_speed: float = 2.0
@export var auto_close: bool = false
@export var auto_close_delay: float = 3.0

var is_open: bool = false
var is_opening: bool = false
var is_closing: bool = false
var target_position: Vector3
var initial_position: Vector3
var players_nearby: int = 0
var auto_close_timer: float = 0.0

signal door_opened(door: DungeonDoor)
signal door_closed(door: DungeonDoor)
signal door_unlocked(door: DungeonDoor)

func _ready() -> void:
	initial_position = global_position
	target_position = initial_position + Vector3(0, 2.5, 0)
	add_to_group("dungeon_doors")
	
	# Setup collision
	var shape = CollisionShape3D.new()
	var box = BoxShape3D.new()
	box.size = Vector3(1.2, 2.8, 0.2)
	shape.shape = box
	add_child(shape)

func _process(delta: float) -> void:
	if is_opening:
		global_position = global_position.lerp(target_position, open_speed * delta)
		if global_position.distance_to(target_position) < 0.05:
			global_position = target_position
			is_opening = false
			is_open = true
			door_opened.emit(self)
			
			if auto_close:
				auto_close_timer = auto_close_delay
	
	if is_closing:
		global_position = global_position.lerp(initial_position, open_speed * delta)
		if global_position.distance_to(initial_position) < 0.05:
			global_position = initial_position
			is_closing = false
			is_open = false
			door_closed.emit(self)
	
	if auto_close and is_open:
		if players_nearby <= 0:
			auto_close_timer -= delta
			if auto_close_timer <= 0:
				close()

func open() -> void:
	if is_locked or is_sealed:
		return
	if is_open or is_opening:
		return
	is_opening = true
	is_closing = false

func close() -> void:
	if is_closing:
		return
	is_closing = true
	is_opening = false

func try_open(player: Node) -> bool:
	if not is_locked:
		open()
		return true
	
	# Check if player has the key
	if required_key != "":
		var inventory = player.get_node_or_null("InventorySystem")
		if inventory:
			if inventory.has_item(required_key):
				is_locked = false
				door_unlocked.emit(self)
				open()
				return true
	
	return false

func lock(key_id: String = "") -> void:
	is_locked = true
	if key_id != "":
		required_key = key_id

func unlock() -> void:
	is_locked = false
	door_unlocked.emit(self)

func seal() -> void:
	is_sealed = true

func unseal() -> void:
	is_sealed = false

func set_auto_close(should_auto_close: bool, delay: float = 3.0) -> void:
	auto_close = should_auto_close
	auto_close_delay = delay

func interact(player: Node) -> void:
	if is_open:
		close()
	else:
		try_open(player)
