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
		animation_driver.set_state(&"idle")
		if _waiting <= 0.0:
			_target = _origin + Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))
			_waiting = randf_range(1.0, 3.0)
		return
	var direction: Vector3 = (_target - global_position).normalized()
	velocity = direction * wander_speed
	visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), 6.0 * delta)
	animation_driver.set_state(&"walk")
	move_and_slide()