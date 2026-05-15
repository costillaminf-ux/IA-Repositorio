class_name AudioEmitter3D
extends AudioStreamPlayer3D

@export var emitter_id: String = ""
@export var sound_type: String = "ambient"
@export var min_distance: float = 2.0
@export var max_distance: float = 30.0
@export var attenuation_model: int = AudioStreamPlayer3D.ATTENUATION_INVERSE_SQUARE
@export var auto_play: bool = false
@export var trigger_on_enter: bool = false
@export var trigger_on_exit: bool = false
@export var trigger_radius: float = 5.0
@export var emit_once: bool = false
@export var random_pitch: bool = false
@export var pitch_min: float = 0.8
@export var pitch_max: float = 1.2
@export var random_offset: bool = false
@export var offset_radius: float = 1.0

var has_been_triggered: bool = false
var is_within_range: bool = false
var trigger_area: Area3D = null

func _ready() -> void:
	bus = "SFX"
	attenuation = attenuation_model
	if auto_play:
		play_emitter()

func play_emitter() -> void:
	if emit_once and has_been_triggered:
		return
	
	if random_pitch:
		pitch_scale = randf_range(pitch_min, pitch_max)
	
	var pos = global_position
	if random_offset:
		var offset = Vector3(
			randf_range(-offset_radius, offset_radius),
			randf_range(-offset_radius, offset_radius),
			randf_range(-offset_radius, offset_radius)
		)
		pos += offset
		global_position = pos
	
	play()
	has_been_triggered = true

func stop_emitter(fade_time: float = 0.0) -> void:
	if fade_time > 0:
		var tween = create_tween()
		tween.tween_property(self, "volume_db", -80, fade_time)
		tween.tween_callback(stop)
	else:
		stop()

func set_sound(stream: AudioStream) -> void:
	self.stream = stream

func set_emitter_id(new_id: String) -> void:
	emitter_id = new_id

func setup_area() -> void:
	if not trigger_on_enter and not trigger_on_exit:
		return
	
	trigger_area = Area3D.new()
	trigger_area.name = "TriggerArea"
	var collision = CollisionShape3D.new()
	var shape = SphereShape3D.new()
	shape.radius = trigger_radius
	collision.shape = shape
	trigger_area.add_child(collision)
	add_child(trigger_area)
	
	trigger_area.body_entered.connect(_on_body_entered)
	trigger_area.body_exited.connect(_on_body_exited)

func _on_body_entered(body: Node) -> void:
	if body.is_in_group("players"):
		is_within_range = true
		if trigger_on_enter:
			play_emitter()

func _on_body_exited(body: Node) -> void:
	if body.is_in_group("players"):
		is_within_range = false
		if trigger_on_exit:
			play_emitter()

func set_range(min_r: float, max_r: float) -> void:
	min_distance = min_r
	max_distance = max_r

static func create_emitter(sound_id: String, position: Vector3, parent: Node, stream: AudioStream = null) -> AudioEmitter3D:
	var emitter = AudioEmitter3D.new()
	emitter.emitter_id = sound_id
	emitter.global_position = position
	emitter.name = "AudioEmitter_%s" % sound_id
	
	if stream:
		emitter.stream = stream
	
	parent.add_child(emitter)
	return emitter
