extends CharacterBody3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")

@export var walk_speed: float = 4.2
@export var sprint_speed: float = 7.0
@export var crouch_speed: float = 2.2
@export var jump_velocity: float = 6.8
@export var gravity: float = 20.0
@export var mouse_sensitivity: float = 0.002
@export var gravity_scale: float = 1.0
@export var model_turn_speed: float = 10.0
@export var camera_damping: float = 14.0
@export var dodge_speed: float = 9.0
@export var climb_speed: float = 2.0
@export var climb_stamina_drain: float = 22.0

var stamina: float = 100.0
var is_crouching: bool = false

@onready var camera_pivot: Node3D = $CameraPivot
@onready var model_root: PlayerModelLoader = $Visual
@onready var wall_ray: RayCast3D = $WallRay
@onready var ledge_ray: RayCast3D = $LedgeRay
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree
@onready var combat_component: CombatComponent = $CombatComponent
@onready var horse_mount: Node3D = $HorseMount

enum PlayerState { GROUND, CROUCH, CLIMB, DODGE, ATTACK, PARRY }

var state: PlayerState = PlayerState.GROUND
var _dodge_direction: Vector3 = Vector3.ZERO
var _dodge_remaining: float = 0.0
var _climb_target: Vector3 = Vector3.ZERO
var _target_camera_yaw: float = 0.0
var _target_camera_pitch: float = deg_to_rad(-12.0)
var _cursor_released: bool = false
var _step_timer: float = 0.0

func _ready() -> void:
	floor_max_angle = deg_to_rad(45.0)
	camera_pivot.position = Vector3(0.0, 1.65, 0.0)
	var spring: SpringArm3D = $CameraPivot/SpringArm3D as SpringArm3D
	if spring != null:
		spring.position.x = 0.45; spring.spring_length = 3.0; spring.margin = 0.24
		spring.add_excluded_object(get_rid())
	var cam: Camera3D = $CameraPivot/SpringArm3D/Camera3D as Camera3D
	if cam != null: cam.fov = 64.0; cam.near = 0.08
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	var model_animation_player: AnimationPlayer = model_root.load_for_stage(GameManager.current_stage)
	animation_driver.bind_model(model_root.model_instance, model_animation_player)
	stamina = combat_component.stamina
	Events.stamina_changed.emit(stamina, 100.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_cursor_released = false
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED: Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if event is InputEventMouseMotion and (not _cursor_released or Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED):
		_target_camera_yaw -= event.relative.x * mouse_sensitivity
		_target_camera_pitch = clamp(_target_camera_pitch - event.relative.y * mouse_sensitivity, deg_to_rad(-70.0), deg_to_rad(35.0))
	var mounted: bool = is_instance_valid(horse_mount) and horse_mount.is_mounted
	if event.is_action_pressed("dodge_roll") and not mounted and state != PlayerState.CLIMB and stamina >= 20.0:
		_start_dodge()
	if (event.is_action_pressed("attack_light") or event.is_action_pressed("attack_heavy")) and not mounted and state == PlayerState.GROUND:
		model_root.rotation.y = camera_pivot.rotation.y
		var is_heavy: bool = event.is_action_pressed("attack_heavy")
		combat_component.attack(is_heavy); state = PlayerState.ATTACK
		await get_tree().create_timer(0.50 if is_heavy else 0.35).timeout
		if state == PlayerState.ATTACK: state = PlayerState.GROUND
	if event.is_action_pressed("parry_block") and not mounted and state == PlayerState.GROUND:
		model_root.rotation.y = camera_pivot.rotation.y; state = PlayerState.PARRY; animation_driver.set_state(&"combat_idle")
	if event.is_action_released("parry_block") and state == PlayerState.PARRY:
		state = PlayerState.GROUND
	if event.is_action_pressed("ui_cancel"):
		_cursor_released = not _cursor_released
		Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE if _cursor_released else Input.MOUSE_MODE_CAPTURED)

func _physics_process(delta: float) -> void:
	camera_pivot.rotation.y = lerp_angle(camera_pivot.rotation.y, _target_camera_yaw, 1.0 - exp(-camera_damping * delta))
	camera_pivot.rotation.x = lerp(camera_pivot.rotation.x, _target_camera_pitch, 1.0 - exp(-camera_damping * delta))
	if is_instance_valid(horse_mount) and horse_mount.is_mounted:
		horse_mount.process_riding(delta); stamina = minf(stamina + 14.0 * delta, 100.0); combat_component.sync_stamina(stamina); return
	if state == PlayerState.DODGE or state == PlayerState.CLIMB:
		if state == PlayerState.DODGE: _process_dodge(delta)
		else: _process_climb(delta)
		move_and_slide(); return
	if state == PlayerState.ATTACK or state == PlayerState.PARRY:
		if state == PlayerState.PARRY:
			model_root.rotation.y = lerp_angle(model_root.rotation.y, camera_pivot.rotation.y, clampf(model_turn_speed * delta, 0.0, 1.0))
		if not is_on_floor(): velocity.y -= gravity * gravity_scale * delta
		velocity.x = 0.0; velocity.z = 0.0; move_and_slide(); return
	if not is_on_floor():
		velocity.y -= gravity * gravity_scale * delta
	elif Input.is_action_just_pressed("jump_climb") and not _try_begin_climb():
		velocity.y = jump_velocity
		var running_jump: bool = Input.is_action_pressed("sprint") and not Input.is_action_pressed("crouch")
		animation_driver.set_state(&"run_jump" if running_jump else &"jump")
	if state == PlayerState.CLIMB:
		_process_climb(delta); move_and_slide(); return
	var input_vector: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_fwd: Vector3 = -camera_pivot.global_transform.basis.z; cam_fwd.y = 0.0; cam_fwd = cam_fwd.normalized()
	var cam_right: Vector3 = camera_pivot.global_transform.basis.x; cam_right.y = 0.0; cam_right = cam_right.normalized()
	var raw_move: Vector3 = cam_right * input_vector.x + cam_fwd * -input_vector.y; raw_move.y = 0.0
	var move_length: float = raw_move.length()
	var move_direction: Vector3 = raw_move / move_length if move_length > 0.1 else Vector3.ZERO
	var speed: float = walk_speed
	is_crouching = Input.is_action_pressed("crouch")
	var sprinting: bool = Input.is_action_pressed("sprint") and not is_crouching and move_length > 0.1
	if is_crouching:
		speed = crouch_speed; state = PlayerState.CROUCH; animation_driver.set_state(&"crouch")
	elif sprinting:
		speed = sprint_speed; stamina = minf(stamina + 12.0 * delta, 100.0)
		state = PlayerState.GROUND; animation_driver.set_state(&"run")
	else:
		state = PlayerState.GROUND; stamina = minf(stamina + 12.0 * delta, 100.0)
		animation_driver.set_state(&"walk" if move_length > 0.1 else &"idle")
	velocity.x = move_direction.x * speed; velocity.z = move_direction.z * speed
	if move_length > 0.1:
		model_root.rotation.y = lerp_angle(model_root.rotation.y, atan2(-move_direction.x, -move_direction.z), clampf(model_turn_speed * delta, 0.0, 1.0))
	_update_footsteps(delta, move_length, sprinting)
	move_and_slide(); combat_component.sync_stamina(stamina)

func _update_footsteps(delta: float, move_length: float, sprinting: bool) -> void:
	if not is_on_floor() or move_length <= 0.1:
		_step_timer = 0.08; return
	_step_timer -= delta
	if _step_timer <= 0.0:
		_step_timer = 0.56 if is_crouching else (0.29 if sprinting else 0.44)
		AudioBank.play_one_shot(self, "FootstepAudio", PackedStringArray(["village/footstep_1", "village/footstep_2"]), 14.0, 0.12)

func _start_dodge() -> void:
	var forward: Vector3 = -camera_pivot.global_transform.basis.z; forward.y = 0.0; forward = forward.normalized()
	if forward.length_squared() < 0.01: forward = -global_transform.basis.z
	_dodge_direction = forward; _dodge_remaining = 0.32
	stamina = maxf(stamina - 20.0, 0.0); combat_component.sync_stamina(stamina)
	state = PlayerState.DODGE; animation_driver.set_state(&"walk")

func _process_dodge(delta: float) -> void:
	_dodge_remaining -= delta
	velocity = _dodge_direction * dodge_speed; velocity.y = 0.0
	if _dodge_remaining <= 0.0: state = PlayerState.GROUND

func _try_begin_climb() -> bool:
	if stamina < 10.0: Events.context_prompt_changed.emit("LOW STAMINA"); return false
	if not wall_ray.is_colliding() and not ledge_ray.is_colliding(): return false
	_climb_target = global_position + Vector3(0.0, 2.2, 0.0)
	var ray: RayCast3D = wall_ray if wall_ray.is_colliding() else ledge_ray
	var ledge: Node3D = ray.get_collider() as Node3D
	if is_instance_valid(ledge) and ledge.has_meta("climb_top_y"):
		_climb_target = ray.get_collision_point() - ray.get_collision_normal() * (float(ledge.get_meta("climb_depth")) + 0.42)
		_climb_target.y = float(ledge.get_meta("climb_top_y")) + 0.05
	state = PlayerState.CLIMB; animation_driver.set_state(&"climb")
	Events.context_prompt_changed.emit("CLIMBING"); return true

func _process_climb(delta: float) -> void:
	stamina = maxf(stamina - climb_stamina_drain * delta, 0.0); combat_component.sync_stamina(stamina)
	if stamina <= 0.0:
		state = PlayerState.GROUND; Events.context_prompt_changed.emit(""); velocity.y = 0.0; return
	var climb_direction: Vector3 = Vector3.UP if global_position.y < _climb_target.y - 0.01 else (_climb_target - global_position).normalized()
	velocity = climb_direction * climb_speed
	if global_position.distance_to(_climb_target) < 0.25:
		global_position = _climb_target; velocity = Vector3.ZERO; state = PlayerState.GROUND
		Events.context_prompt_changed.emit("Vault")
		await get_tree().create_timer(0.35).timeout
		if is_instance_valid(self): Events.context_prompt_changed.emit("")
