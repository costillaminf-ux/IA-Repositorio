class_name MiniBossSpawner
extends Node3D
const Globals = preload("res://scripts/core/globals.gd")

@export var region_name: String = "Everbright Fields"
@export var mini_boss_type: String = ""
@export var respawn_time: float = 300.0
@export var spawn_on_ready: bool = true
@export var difficulty_scale: int = 1

var boss_instance: Node = null
var respawn_timer: float = 0.0
var is_alive: bool = false
var current_boss_data: Dictionary = {}

signal mini_boss_spawned(boss_type: String, position: Vector3)
signal mini_boss_defeated(boss_type: String, region: String)
signal mini_boss_respawning(boss_type: String, time_remaining: float)

func _ready() -> void:
	if spawn_on_ready:
		spawn_boss()
	
	# Determine boss type based on region if not set
	if mini_boss_type == "":
		mini_boss_type = _get_boss_type_for_region()

func _process(delta: float) -> void:
	if not is_alive and respawn_timer > 0:
		respawn_timer -= delta
		if respawn_timer <= 0:
			spawn_boss()
		elif int(respawn_timer) % 30 == 0:
			mini_boss_respawning.emit(mini_boss_type, respawn_timer)

func _get_boss_type_for_region() -> String:
	match region_name:
		"Everbright Fields": return "forest_titan"
		"Verdant Forest": return "ancient_ent"
		"Scorched Desert": return "sand_wyrm"
		"Frostpeak Mountains": return "frost_giant"
		"Murkmire Swamp": return "swamp_king"
		"Ashlands": return "fire_elemental"
		"Sunken Shores": return "sea_serpent"
		"Frozen Tundra": return "ice_queen"
		_: return "forest_titan"

func spawn_boss() -> void:
	if boss_instance and boss_instance.is_instance_valid():
		return
	
	var boss_scene = _get_boss_scene()
	if not boss_scene:
		return
	
	boss_instance = boss_scene.instantiate()
	if not boss_instance:
		return
	
	boss_instance.global_position = global_position + Vector3(0, 0.5, 0)
	boss_instance.difficulty = difficulty_scale
	get_tree().root.add_child(boss_instance)
	boss_instance.add_to_group("enemies")
	boss_instance.add_to_group("mini_bosses")
	
	# Connect death signal
	if boss_instance.has_signal("died"):
		boss_instance.died.connect(_on_boss_defeated)
	elif boss_instance.has_method("died"):
		boss_instance.died = _on_boss_defeated
	
	# Connect took_damage for enrage mechanics
	if boss_instance.has_signal("took_damage"):
		boss_instance.took_damage.connect(_on_boss_took_damage)
	
	is_alive = true
	current_boss_data = {
		type = mini_boss_type,
		region = region_name,
		health = _get_boss_health(),
		spawn_time = Time.get_ticks_msec() / 1000.0
	}
	
	mini_boss_spawned.emit(mini_boss_type, global_position)

func _get_boss_scene() -> PackedScene:
	match mini_boss_type:
		"forest_titan": return preload("res://scenes/entities/elite_enemy.tscn")
		"ancient_ent": return preload("res://scenes/entities/elite_enemy.tscn")
		"sand_wyrm": return preload("res://scenes/entities/elite_enemy.tscn")
		"frost_giant": return preload("res://scenes/entities/elite_enemy.tscn")
		"swamp_king": return preload("res://scenes/entities/elite_enemy.tscn")
		"fire_elemental": return preload("res://scenes/entities/wizard_enemy.tscn")
		"sea_serpent": return preload("res://scenes/entities/elite_enemy.tscn")
		"ice_queen": return preload("res://scenes/entities/wizard_enemy.tscn")
	return preload("res://scenes/entities/elite_enemy.tscn")

func _get_boss_health() -> float:
	var base_health = 500.0
	var scale = 1.0 + (difficulty_scale - 1) * 0.5
	return base_health * scale

func _on_boss_defeated() -> void:
	is_alive = false
	respawn_timer = respawn_time
	mini_boss_defeated.emit(mini_boss_type, region_name)
	
	# Drop loot
	_spawn_loot()

func _on_boss_took_damage(amount: float, attacker: Node) -> void:
	if current_boss_data.has("health"):
		current_boss_data.health -= amount

func _spawn_loot() -> void:
	var loot_table = preload("res://scripts/items/loot_table.gd").new()
	
	# Add region-specific loot
	match region_name:
		"Everbright Fields":
			loot_table.add_item("material_wood", 5, 15, 0.8, 1.0)
		"Frostpeak Mountains":
			loot_table.add_item("material_ore", 3, 10, 0.9, 1.0)
		"Scorched Desert":
			loot_table.add_item("gem_fire", 1, 3, 0.7, 2.0)
	
	loot_table.set_gold_range(50, 200, 1.0)
	
	var loot = loot_table.get_loot(Globals.Rarity.EPIC)
	
	# Spawn loot on ground
	for item in loot:
		var drop = _create_loot_drop(item)
		if drop:
			var offset = Vector3(randf_range(-2.0, 2.0), 0.5, randf_range(-2.0, 2.0))
			drop.global_position = global_position + offset
			get_tree().root.add_child(drop)

func _create_loot_drop(item_data: Dictionary) -> Node3D:
	var drop = MeshInstance3D.new()
	var mesh = SphereMesh.new()
	mesh.radius = 0.15
	mesh.height = 0.3
	drop.mesh = mesh
	
	var mat = StandardMaterial3D.new()
	var rarity_colors = {
		COMMON = Color(0.7, 0.7, 0.7),
		UNCOMMON = Color(0.2, 0.8, 0.2),
		RARE = Color(0.2, 0.4, 1.0),
		EPIC = Color(0.6, 0.2, 1.0),
		LEGENDARY = Color(1.0, 0.6, 0.0),
		MYTHIC = Color(1.0, 0.1, 0.1)
	}
	mat.albedo_color = rarity_colors.get(item_data.get("rarity", "COMMON"), Color.WHITE)
	mat.emission = mat.albedo_color
	mat.emission_energy = 0.3
	drop.material_override = mat
	
	# Add label
	var label = Label3D.new()
	label.text = item_data.get("name", item_data.get("id", "Item"))
	label.font_size = 12
	label.position.y = 0.3
	drop.add_child(label)
	
	return drop

func is_boss_alive() -> bool:
	return is_alive

func get_respawn_time_remaining() -> float:
	return max(0, respawn_timer)

func force_respawn() -> void:
	if is_alive:
		return
	spawn_boss()

func set_difficulty(level: int) -> void:
	difficulty_scale = level
