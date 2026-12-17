extends CharacterBody3D

@export var model_stage_1: String = "res://assets/characters/ragho_s1.glb"
@export var model_fort: String = "res://assets/characters/ragho_s3.glb"
@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.0
@export var crouch_speed: float = 2.2
@export var jump_velocity: float = 5.5
@export var mouse_sensitivity: float = 0.002
@export var gravity_scale: float = 1.0

var health: float = 100.0
var stamina: float = 100.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var model_root: Node3D = $Visual

var _pitch: float = 0.0
var _model_missing_reported: bool = false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_load_model_for_stage()
	Events.health_changed.emit(health, 100.0)
	Events.stamina_changed.emit(stamina, 100.0)


func _load_model_for_stage() -> void:
	var model_path: String = model_stage_1
	if GameManager.current_stage in [&"stage3", &"stage4"]:
		model_path = model_fort
	if not ResourceLoader.exists(model_path):
		if not _model_missing_reported:
			push_warning("Character model not present yet: " + model_path)
			_model_missing_reported = true
		return
	var packed: PackedScene = load(model_path)
	var instance: Node3D = packed.instantiate()
	model_root.add_child(instance)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		camera_pivot.rotation.x = clamp(camera_pivot.rotation.x, deg_to_rad(-70.0), deg_to_rad(35.0))
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(
			Input.MOUSE_MODE_VISIBLE
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_scale * delta
	else:
		if Input.is_action_just_pressed("jump_climb"):
			velocity.y = jump_velocity

	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var move_direction: Vector3 = (transform.basis * Vector3(input_vector.x, 0.0, input_vector.y)).normalized()
	var speed: float = walk_speed
	var sprinting: bool = Input.is_action_pressed("sprint") and stamina > 0.0 and not Input.is_action_pressed("crouch")
	if Input.is_action_pressed("crouch"):
		speed = crouch_speed
	elif sprinting:
		speed = sprint_speed
		stamina = maxf(stamina - 18.0 * delta, 0.0)
	else:
		stamina = minf(stamina + 12.0 * delta, 100.0)

	velocity.x = move_direction.x * speed
	velocity.z = move_direction.z * speed
	move_and_slide()
	Events.stamina_changed.emit(stamina, 100.0)
