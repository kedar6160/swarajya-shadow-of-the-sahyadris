class_name HorseMount
extends Node3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
const HORSE_PATH: String = "res://assets/characters/animals/horse_standing/horse_standing.fbx"

@export var trot_speed: float = 9.5
@export var gallop_speed: float = 12.0
@export var turn_speed: float = 3.8
@export var saddle_height: float = 1.36
@export var saddle_z_offset: float = 0.12

var is_mounted: bool = false
var _player: CharacterBody3D
var _model_root: PlayerModelLoader
var _anim_driver: PlayerAnimationDriver
var _camera_pivot: Node3D
var _spring_arm: SpringArm3D
var _horse_pivot: Node3D
var _horse_mesh: Node3D
var _horse_anim: AnimationPlayer
var _mounted_animal: Node3D
var _hoof_audio: AudioStreamPlayer3D
var _terrain_data: Object
var _turn_yaw: float = 0.0
var _hoof_timer: float = 0.0

func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	call_deferred("_setup")

func _setup() -> void:
	if not is_instance_valid(_player): return
	_model_root = _player.get_node_or_null("Visual") as PlayerModelLoader
	_anim_driver = _player.get_node_or_null("AnimationTree") as PlayerAnimationDriver
	_camera_pivot = _player.get_node_or_null("CameraPivot") as Node3D
	_spring_arm = _player.get_node_or_null("CameraPivot/SpringArm3D") as SpringArm3D
	var stage: Node = _player.get_parent()
	var terrain: Node = stage.get_node_or_null("Terrain3D") if stage != null else null
	if terrain != null: _terrain_data = terrain.get("data")
	_horse_pivot = Node3D.new(); _horse_pivot.name = "MountedHorsePivot"; _horse_pivot.visible = false
	_player.add_child(_horse_pivot)
	if ResourceLoader.exists(HORSE_PATH):
		var packed: PackedScene = load(HORSE_PATH) as PackedScene
		if packed != null:
			_horse_mesh = packed.instantiate() as Node3D
			_horse_mesh.scale = Vector3.ONE * 0.92; _horse_mesh.rotation_degrees.y = 180.0
			_horse_mesh.position = Vector3(0.0, 0.0, 1.54); _horse_pivot.add_child(_horse_mesh)
			_horse_anim = _horse_mesh.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_hoof_audio = AudioBank.make_player_3d(_player, "HorseHoofAudio", 22.0, -3.0)

func find_nearby_horse(max_dist: float = 3.8) -> Node3D:
	if not is_instance_valid(_player): return null
	var best: Node3D = null; var best_d: float = max_dist
	for node: Node in get_tree().get_nodes_in_group("mountable_horse"):
		var horse: Node3D = node as Node3D
		if not is_instance_valid(horse) or not horse.visible: continue
		var d: float = _player.global_position.distance_to(horse.global_position)
		if d < best_d: best_d = d; best = horse
	return best

func mount_horse(animal: Node3D = null) -> bool:
	if is_mounted or not is_instance_valid(_player): return false
	var target: Node3D = animal if is_instance_valid(animal) else find_nearby_horse(5.0)
	if not is_instance_valid(target): return false
	var im: Node = _player.get_parent().get_node_or_null("InteriorManager") if _player.get_parent() != null else null
	if im != null and bool(im.call("is_inside_interior")): return false
	_mounted_animal = target; _mounted_animal.call("set_mounted_state", true); is_mounted = true
	_player.global_position = Vector3(target.global_position.x, target.global_position.y + 0.04, target.global_position.z)
	_turn_yaw = target.rotation.y
	if is_instance_valid(_model_root):
		_model_root.rotation.y = _turn_yaw; _model_root.position = Vector3(0.0, saddle_height, saddle_z_offset)
	if is_instance_valid(_horse_pivot):
		_horse_pivot.rotation = Vector3(0.0, _turn_yaw, 0.0); _horse_pivot.visible = true
	if is_instance_valid(_anim_driver):
		_anim_driver.set_speed_scale(1.0); _anim_driver.set_state(&"sitting_pose")
	_apply_camera_framing(true); _play_horse_anim(false, false)
	Events.mount_state_changed.emit(true)
	Events.context_prompt_changed.emit("Mounted! [WASD] Trot | [Shift] Gallop | [E] Dismount")
	return true

func can_dismount() -> bool:
	if not is_mounted or not is_instance_valid(_player): return false
	if _player.is_on_floor(): return _player.get_floor_normal().angle_to(Vector3.UP) <= deg_to_rad(45.0)
	if _terrain_data != null:
		var h: float = _terrain_data.call("get_height", _player.global_position)
		return is_finite(h) and absf(_player.global_position.y - h) <= 0.65
	return false

func dismount() -> bool:
	if not can_dismount():
		Events.context_prompt_changed.emit("Move to flat walkable ground to dismount!"); return false
	is_mounted = false
	var horse_pos: Vector3 = _player.global_position
	var side_dir: Vector3 = -Vector3(cos(_turn_yaw), 0.0, -sin(_turn_yaw))
	var exit_pos: Vector3 = horse_pos + side_dir * 1.25
	if _terrain_data != null:
		var eh: float = _terrain_data.call("get_height", exit_pos)
		if is_finite(eh): exit_pos.y = eh + 0.05
	if is_instance_valid(_mounted_animal):
		_mounted_animal.call("set_mounted_state", false, horse_pos, _turn_yaw)
	_mounted_animal = null
	if is_instance_valid(_horse_pivot): _horse_pivot.visible = false
	_player.global_position = exit_pos; _player.velocity = Vector3.ZERO
	if is_instance_valid(_model_root): _model_root.position = Vector3.ZERO
	if is_instance_valid(_anim_driver):
		_anim_driver.set_speed_scale(1.0); _anim_driver.set_state(&"idle")
	_apply_camera_framing(false); Events.mount_state_changed.emit(false)
	Events.context_prompt_changed.emit("Dismounted Horse"); return true

func process_riding(delta: float) -> void:
	if not is_mounted or not is_instance_valid(_player): return
	var iv: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var fwd: Vector3 = -_camera_pivot.global_transform.basis.z if is_instance_valid(_camera_pivot) else -_player.global_transform.basis.z
	fwd.y = 0.0; fwd = fwd.normalized()
	var right: Vector3 = _camera_pivot.global_transform.basis.x if is_instance_valid(_camera_pivot) else _player.global_transform.basis.x
	right.y = 0.0; right = right.normalized()
	var wish: Vector3 = right * iv.x + fwd * -iv.y; wish.y = 0.0
	var moving: bool = wish.length() > 0.1
	var galloping: bool = moving and Input.is_action_pressed("sprint")
	var target_speed: float = gallop_speed if galloping else (trot_speed if moving else 0.0)
	if moving: _turn_yaw = lerp_angle(_turn_yaw, atan2(-wish.x, -wish.z), clampf(turn_speed * delta, 0.0, 1.0))
	var heading: Vector3 = Vector3(-sin(_turn_yaw), 0.0, -cos(_turn_yaw))
	var next_h: Vector2 = Vector2(_player.velocity.x, _player.velocity.z).move_toward(Vector2(heading.x, heading.z) * target_speed if moving else Vector2.ZERO, (24.0 if moving else 28.0) * delta)
	_player.velocity.x = next_h.x; _player.velocity.z = next_h.y
	if not _player.is_on_floor(): _player.velocity.y -= 20.0 * delta
	elif Input.is_action_just_pressed("jump_climb"): _player.velocity.y = 5.4
	_player.move_and_slide()
	var ride_moving: bool = next_h.length() > 0.5
	if is_instance_valid(_model_root): _model_root.rotation.y = _turn_yaw
	if is_instance_valid(_horse_pivot): _horse_pivot.rotation.y = _turn_yaw; _align_to_slope(delta)
	if is_instance_valid(_anim_driver): _anim_driver.set_state(&"sitting_pose")
	_play_horse_anim(ride_moving, galloping); _update_hoofbeats(delta, ride_moving, galloping)

func _align_to_slope(delta: float) -> void:
	if _terrain_data != null:
		var p: Vector3 = _player.global_position
		var fwd: Vector3 = Vector3(-sin(_turn_yaw), 0.0, -cos(_turn_yaw))
		var h_f: float = _terrain_data.call("get_height", p + fwd * 1.1)
		var h_b: float = _terrain_data.call("get_height", p - fwd * 1.1)
		if is_finite(h_f) and is_finite(h_b):
			_horse_pivot.rotation.x = lerp_angle(_horse_pivot.rotation.x, clampf(atan2(h_f - h_b, 2.2), deg_to_rad(-28.0), deg_to_rad(28.0)), clampf(8.0 * delta, 0.0, 1.0))
			return
	var normal: Vector3 = _player.get_floor_normal() if _player.is_on_floor() else Vector3.UP
	var slope: float = clampf(asin(clampf(-normal.dot(Vector3(-sin(_turn_yaw), 0.0, -cos(_turn_yaw))), -0.45, 0.45)), deg_to_rad(-25.0), deg_to_rad(25.0))
	_horse_pivot.rotation.x = lerp_angle(_horse_pivot.rotation.x, slope, clampf(8.0 * delta, 0.0, 1.0))

func _play_horse_anim(moving: bool, galloping: bool) -> void:
	if not is_instance_valid(_horse_anim): return
	var clip: StringName = &"Horse|Horse_Walk" if moving else &"Horse|Horse_Idle"
	if not _horse_anim.has_animation(clip): return
	var anim: Animation = _horse_anim.get_animation(clip)
	if anim != null and anim.loop_mode == Animation.LOOP_NONE: anim.loop_mode = Animation.LOOP_LINEAR
	if _horse_anim.current_animation != clip: _horse_anim.play(clip)
	_horse_anim.speed_scale = 2.25 if galloping else (1.55 if moving else 1.0)

func _update_hoofbeats(delta: float, moving: bool, galloping: bool) -> void:
	if not moving or not _player.is_on_floor(): _hoof_timer = 0.06; return
	_hoof_timer -= delta
	if _hoof_timer <= 0.0:
		_hoof_timer = 0.22 if galloping else 0.36
		AudioBank.play_3d(_hoof_audio, PackedStringArray(["animals/horse_gallop"] if galloping else ["animals/horse_hoof"]), 0.14)

func _apply_camera_framing(mounted: bool) -> void:
	if is_instance_valid(_camera_pivot): _camera_pivot.position.y = 2.10 if mounted else 1.65
	if is_instance_valid(_spring_arm): _spring_arm.spring_length = 4.2 if mounted else 3.0
