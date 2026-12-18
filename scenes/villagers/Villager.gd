class_name Villager
extends CharacterBody3D

enum Behavior { IDLE, WANDER, DANCE }

@export_file("*.fbx", "*.glb") var model_path: String = "res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx"
@export var model_tint: Color = Color(0.82, 0.78, 0.72)
@export var behavior: Behavior = Behavior.IDLE
@export var wander_radius: float = 2.0
@export var wander_speed: float = 0.8
@onready var visual: PlayerModelLoader = $Visual
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree
var _origin: Vector3
var _target: Vector3
var _waiting: float = 0.0

func _ready() -> void:
	_origin = global_position
	_target = _origin + Vector3(wander_radius, 0.0, 0.0) if behavior == Behavior.WANDER else _origin
	visual.model_stage_1 = model_path
	visual.model_fort = model_path
	visual.model_tint = model_tint
	var player: AnimationPlayer = visual.load_for_stage(&"stage1")
	animation_driver.bind_model(visual.model_instance, player)
	if behavior == Behavior.DANCE:
		animation_driver.set_state(&"dance_1")

func _physics_process(delta: float) -> void:
	if behavior != Behavior.WANDER:
		if behavior == Behavior.IDLE:
			animation_driver.set_state(&"idle")
		elif behavior == Behavior.DANCE and animation_driver._action_state == &"":
			animation_driver.set_state(&"dance_1")
		return
	if global_position.distance_to(_target) < 0.3:
		_waiting -= delta
		animation_driver.set_speed_scale(1.0)
		animation_driver.set_state(&"idle")
		if _waiting <= 0.0:
			_target = _origin + Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))
			_waiting = randf_range(1.0, 3.0)
		return
	var offset: Vector3 = _target - global_position
	offset.y = 0.0
	if offset.length() > 0.1:
		var direction: Vector3 = offset.normalized()
		velocity = direction * wander_speed
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
		animation_driver.set_speed_scale(Vector2(velocity.x, velocity.z).length() / 1.4)
		animation_driver.set_state(&"walk")
		if not is_instance_valid(visual.animation_player):
			visual.position.y = absf(sin(float(Time.get_ticks_msec()) * 0.008)) * 0.04
	else:
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		animation_driver.set_state(&"idle")
		visual.position.y = 0.0
	move_and_slide()