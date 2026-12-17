extends CharacterBody3D

@export var model_stage_1: String = "res://assets/characters/ragho_s1.glb"
@export var model_fort: String = "res://assets/characters/ragho_s3.glb"
@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.0
@export var crouch_speed: float = 2.2
@export var jump_velocity: float = 5.5
@export var mouse_sensitivity: float = 0.002
@export var gravity_scale: float = 1.0
@export var model_turn_speed: float = 10.0
@export var camera_damping: float = 14.0
@export var dodge_speed: float = 9.0
@export var climb_speed: float = 2.0
@export var climb_stamina_drain: float = 22.0

var health: float = 100.0
var stamina: float = 100.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/SpringArm3D
@onready var model_root: Node3D = $Visual
@onready var wall_ray: RayCast3D = $WallRay
@onready var ledge_ray: RayCast3D = $LedgeRay
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var animation_tree: AnimationTree = $AnimationTree

enum PlayerState { GROUND, CROUCH, CLIMB, DODGE, ATTACK, PARRY }

var state: PlayerState = PlayerState.GROUND
var _dodge_direction: Vector3 = Vector3.ZERO
var _dodge_remaining: float = 0.0
var _climb_target: Vector3 = Vector3.ZERO
var _target_camera_yaw: float = 0.0
var _target_camera_pitch: float = deg_to_rad(-12.0)
var _model_missing_reported: bool = false


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_load_model_for_stage()
	_setup_animation_state_machine()
	Events.health_changed.emit(health, 100.0)
	Events.stamina_changed.emit(stamina, 100.0)


func _setup_animation_state_machine() -> void:
	var library := AnimationLibrary.new()
	var state_names: Array[String] = ["Idle", "Walk", "Run", "Crouch", "Climb", "Attack", "Parry"]
	for state_name in state_names:
		var placeholder := Animation.new()
		placeholder.length = 0.001
		library.add_animation(state_name, placeholder)
	animation_player.add_animation_library("Placeholder", library)

	var state_machine := animation_tree.tree_root as AnimationNodeStateMachine
	for state_name in state_names:
		var animation_node := AnimationNodeAnimation.new()
		animation_node.animation = "Placeholder/" + state_name
		state_machine.add_node(state_name, animation_node)

	state_machine.set_node_position("Idle", Vector2(100, 100))
	state_machine.set_node_position("Walk", Vector2(300, 100))
	state_machine.set_node_position("Run", Vector2(500, 100))
	state_machine.set_node_position("Crouch", Vector2(300, 220))
	state_machine.set_node_position("Climb", Vector2(500, 220))
	state_machine.set_node_position("Attack", Vector2(300, 340))
	state_machine.set_node_position("Parry", Vector2(500, 340))
	animation_tree.active = true
	_set_animation_state("Idle")


func _set_animation_state(animation_name: String) -> void:
	if not is_instance_valid(animation_tree):
		return
	var playback: AnimationNodeStateMachinePlayback = animation_tree.get("parameters/playback")
	if is_instance_valid(playback):
		playback.travel(animation_name)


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
		_target_camera_yaw -= event.relative.x * mouse_sensitivity
		_target_camera_pitch = clamp(
			_target_camera_pitch - event.relative.y * mouse_sensitivity,
			deg_to_rad(-70.0),
			deg_to_rad(35.0)
		)
	if event.is_action_pressed("dodge_roll") and state != PlayerState.CLIMB and stamina >= 20.0:
		_start_dodge()
	if event.is_action_pressed("attack_light") and state == PlayerState.GROUND:
		state = PlayerState.ATTACK
		_set_animation_state("Attack")
		await get_tree().create_timer(0.35).timeout
		if state == PlayerState.ATTACK:
			state = PlayerState.GROUND
	if event.is_action_pressed("parry_block") and state == PlayerState.GROUND:
		state = PlayerState.PARRY
		_set_animation_state("Parry")
	if event.is_action_released("parry_block") and state == PlayerState.PARRY:
		state = PlayerState.GROUND
	if event.is_action_pressed("ui_cancel"):
		Input.set_mouse_mode(
			Input.MOUSE_MODE_VISIBLE
			if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _physics_process(delta: float) -> void:
	camera_pivot.rotation.y = lerp_angle(
		camera_pivot.rotation.y,
		_target_camera_yaw,
		1.0 - exp(-camera_damping * delta)
	)
	camera_pivot.rotation.x = lerp(
		camera_pivot.rotation.x,
		_target_camera_pitch,
		1.0 - exp(-camera_damping * delta)
	)

	if state == PlayerState.DODGE:
		_process_dodge(delta)
		move_and_slide()
		_update_stamina(delta)
		return

	if state == PlayerState.CLIMB:
		_process_climb(delta)
		move_and_slide()
		_update_stamina(delta)
		return

	if not is_on_floor():
		velocity.y -= ProjectSettings.get_setting("physics/3d/default_gravity") * gravity_scale * delta
	else:
		if Input.is_action_just_pressed("jump_climb"):
			if _try_begin_climb():
				pass
			else:
				velocity.y = jump_velocity

	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var camera_forward: Vector3 = -camera_pivot.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var camera_right: Vector3 = camera_pivot.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var move_direction: Vector3 = (
		camera_right * input_vector.x
		+ camera_forward * -input_vector.y
	).normalized()
	var speed: float = walk_speed
	var sprinting: bool = Input.is_action_pressed("sprint") and stamina > 0.0 and not Input.is_action_pressed("crouch")
	if Input.is_action_pressed("crouch"):
		speed = crouch_speed
		state = PlayerState.CROUCH
		_set_animation_state("Crouch")
	elif sprinting:
		speed = sprint_speed
		stamina = maxf(stamina - 18.0 * delta, 0.0)
		state = PlayerState.GROUND
		_set_animation_state("Run")
	else:
		state = PlayerState.GROUND
		stamina = minf(stamina + 12.0 * delta, 100.0)
		if move_direction.length_squared() > 0.01:
			_set_animation_state("Walk")
		else:
			_set_animation_state("Idle")

	velocity.x = move_direction.x * speed
	velocity.z = move_direction.z * speed
	if move_direction.length_squared() > 0.01:
		var target_yaw: float = atan2(move_direction.x, move_direction.z)
		model_root.rotation.y = lerp_angle(model_root.rotation.y, target_yaw, 1.0 - exp(-model_turn_speed * delta))
	move_and_slide()
	Events.stamina_changed.emit(stamina, 100.0)


func _update_stamina(delta: float) -> void:
	stamina = minf(stamina + 8.0 * delta, 100.0)
	Events.stamina_changed.emit(stamina, 100.0)


func _start_dodge() -> void:
	var forward: Vector3 = -camera_pivot.global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	if forward.length_squared() < 0.01:
		forward = -global_transform.basis.z
	_dodge_direction = forward
	_dodge_remaining = 0.32
	stamina = maxf(stamina - 20.0, 0.0)
	state = PlayerState.DODGE
	_set_animation_state("Walk")


func _process_dodge(delta: float) -> void:
	_dodge_remaining -= delta
	velocity = _dodge_direction * dodge_speed
	velocity.y = 0.0
	if _dodge_remaining <= 0.0:
		state = PlayerState.GROUND


func _try_begin_climb() -> bool:
	if stamina < 10.0:
		Events.context_prompt_changed.emit("LOW STAMINA")
		return false
	if not wall_ray.is_colliding() and not ledge_ray.is_colliding():
		return false
	_climb_target = global_position + Vector3(0.0, 2.2, 0.0)
	state = PlayerState.CLIMB
	_set_animation_state("Climb")
	Events.context_prompt_changed.emit("CLIMBING")
	return true


func _process_climb(delta: float) -> void:
	stamina = maxf(stamina - climb_stamina_drain * delta, 0.0)
	if stamina <= 0.0:
		state = PlayerState.GROUND
		Events.context_prompt_changed.emit("")
		velocity.y = 0.0
		return
	var climb_direction: Vector3 = (_climb_target - global_position).normalized()
	velocity = climb_direction * climb_speed
	if global_position.distance_to(_climb_target) < 0.25:
		global_position = _climb_target
		velocity = Vector3.ZERO
		state = PlayerState.GROUND
		Events.context_prompt_changed.emit("Vault")
		await get_tree().create_timer(0.35).timeout
		if is_instance_valid(self):
			Events.context_prompt_changed.emit("")
