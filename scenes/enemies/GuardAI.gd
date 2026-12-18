class_name GuardAI
extends CharacterBody3D

enum GuardState { PATROL, SUSPICIOUS, COMBAT, DEAD }

@export var patrol_points: Array[Vector3] = [Vector3(-12, 0, -6), Vector3(-3, 0, -8)]
@export var vision_range: float = 18.0
@export var vision_angle_degrees: float = 75.0
@export var detection_rate: float = 0.55
@export var suspicion_threshold: float = 0.25
@export var combat_threshold: float = 1.0
@export var movement_speed: float = 2.4
@export var takedown_range: float = 2.0

@onready var navigation: NavigationAgent3D = $NavigationAgent3D
@onready var vision_ray: RayCast3D = $VisionRay
@onready var combat: CombatComponent = $CombatComponent
@onready var model_root: PlayerModelLoader = $Visual
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree

var state: GuardState = GuardState.PATROL
var suspicion: float = 0.0
var _patrol_index: int = 0
var _attack_ready_at: float = 0.0
var _attack_combo_step: int = 0
var _player: CharacterBody3D
var _reported_alert: bool = false
func _ready() -> void:
	if combat.faction == 1:
		add_to_group("guards")
	var model_animation_player: AnimationPlayer = model_root.load_for_stage(&"stage1")
	animation_driver.bind_model(model_root.model_instance, model_animation_player)
	if is_instance_valid(model_root.model_instance):
		$Visual/Body.hide()
	combat.defeated.connect(die)
	navigation.path_desired_distance = 0.6
	navigation.target_desired_distance = 1.0
	_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
func _physics_process(delta: float) -> void:
	if state == GuardState.DEAD:
		return
	if combat.faction != 1:
		_ally_step(delta)
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		_patrol(delta)
		return
	var visible: bool = _can_see_player()
	if visible:
		var rate: float = detection_rate * (0.3 if _is_hidden_player() else 1.0)
		suspicion = minf(suspicion + rate * delta, combat_threshold)
		if suspicion >= suspicion_threshold and state == GuardState.PATROL:
			_set_state(GuardState.SUSPICIOUS)
		if suspicion >= combat_threshold:
			_set_state(GuardState.COMBAT)
	else:
		suspicion = maxf(suspicion - delta * 0.2, 0.0)
		if suspicion < suspicion_threshold and state == GuardState.SUSPICIOUS:
			_set_state(GuardState.PATROL)
	match state:
		GuardState.PATROL:
			_patrol(delta)
		GuardState.SUSPICIOUS:
			_face_player(delta)
		GuardState.COMBAT:
			_engage_target(_player, _player.get_node_or_null("CombatComponent") as CombatComponent, delta)
func _can_see_player() -> bool:
	var offset: Vector3 = _player.global_position + Vector3.UP - global_position - Vector3.UP
	if offset.length() > vision_range:
		return false
	var facing: Vector3 = -global_transform.basis.z
	if facing.dot(offset.normalized()) < cos(deg_to_rad(vision_angle_degrees * 0.5)):
		return false
	vision_ray.target_position = vision_ray.to_local(_player.global_position + Vector3.UP)
	vision_ray.force_raycast_update()
	return vision_ray.is_colliding() and vision_ray.get_collider() == _player
func _is_hidden_player() -> bool:
	if not bool(_player.get("is_crouching")):
		return false
	for node: Node in get_tree().get_nodes_in_group("tall_grass"):
		var grass: Area3D = node as Area3D
		if is_instance_valid(grass) and grass.overlaps_body(_player):
			return true
	return false
func _ally_step(delta: float) -> void:
	var target_guard: GuardAI = _nearest_enemy_guard()
	if is_instance_valid(target_guard):
		_engage_target(target_guard, target_guard.combat, delta)
	else:
		_patrol(delta)

func _nearest_enemy_guard() -> GuardAI:
	var best: GuardAI = null
	var best_dist: float = vision_range
	for node: Node in get_tree().get_nodes_in_group("guards"):
		var guard: GuardAI = node as GuardAI
		if is_instance_valid(guard) and guard.state != GuardState.DEAD:
			var dist: float = global_position.distance_to(guard.global_position)
			if dist < best_dist:
				best_dist = dist
				best = guard
	return best

func _patrol(delta: float) -> void:
	animation_driver.set_state(&"walk")
	if patrol_points.is_empty():
		return
	var point: Vector3 = patrol_points[_patrol_index]
	if global_position.distance_to(point) < 1.0:
		_patrol_index = (_patrol_index + 1) % patrol_points.size()
		point = patrol_points[_patrol_index]
	navigation.target_position = point
	_move_to_navigation_point(delta)
func _move_to_navigation_point(delta: float, ref_anim_speed: float = 1.6) -> void:
	var next_point: Vector3 = navigation.get_next_path_position()
	var direction: Vector3 = next_point - global_position
	direction.y = 0.0
	if direction.length() <= 0.1:
		velocity.x = 0.0
		velocity.z = 0.0
		animation_driver.set_speed_scale(1.0)
	else:
		direction = direction.normalized()
		velocity.x = direction.x * movement_speed
		velocity.z = direction.z * movement_speed
		var target_yaw: float = atan2(-direction.x, -direction.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(6.0 * delta, 0.0, 1.0))
		animation_driver.set_speed_scale(Vector2(velocity.x, velocity.z).length() / ref_anim_speed)
		if not is_instance_valid(model_root.animation_player):
			model_root.position.y = absf(sin(float(Time.get_ticks_msec()) * 0.009)) * 0.05
	move_and_slide()
func _face_player(delta: float) -> void:
	animation_driver.set_speed_scale(1.0)
	animation_driver.set_state(&"idle")
	var direction: Vector3 = _player.global_position - global_position
	direction.y = 0.0
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))


func _engage_target(target: Node3D, target_combat: CombatComponent, delta: float) -> void:
	var direction: Vector3 = target.global_position - global_position
	direction.y = 0.0
	if direction.length() > 1.7:
		animation_driver.set_state(&"run")
		navigation.target_position = target.global_position
		_move_to_navigation_point(delta, 4.2)
		return
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
	animation_driver.set_speed_scale(1.0)
	velocity = Vector3.ZERO
	if Time.get_ticks_msec() >= _attack_ready_at:
		_attack_combo_step = _attack_combo_step % 3 + 1
		var anim: StringName = &"attack_1" if _attack_combo_step == 1 else (&"attack_2" if _attack_combo_step == 2 else &"heavy_combo")
		animation_driver.set_state(anim)
		combat.attack_target(target_combat)
		_attack_ready_at = Time.get_ticks_msec() + 1300


func can_player_takedown(player: CharacterBody3D) -> bool:
	if state == GuardState.DEAD or not is_instance_valid(player):
		return false
	var offset: Vector3 = player.global_position - global_position
	if offset.length() > takedown_range:
		return false
	var guard_forward: Vector3 = -global_transform.basis.z
	var player_forward: Vector3 = -player.global_transform.basis.z
	return guard_forward.dot(offset.normalized()) < -0.5 and player_forward.dot(-offset.normalized()) > 0.1
func perform_takedown() -> void:
	if state == GuardState.DEAD:
		return
	die()
func die() -> void:
	if state == GuardState.DEAD:
		return
	state = GuardState.DEAD
	remove_from_group("guards")
	animation_driver.play_random_death()
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	$CollisionShape3D.set_deferred("disabled", true)
	combat.health = 0.0
	combat.publish_stats()
	Events.stealth_alert_changed.emit(self, false, "")
func _set_state(new_state: GuardState) -> void:
	if state == new_state:
		return
	state = new_state
	if new_state == GuardState.SUSPICIOUS or new_state == GuardState.COMBAT:
		_reported_alert = true
		Events.stealth_alert_changed.emit(self, true, "GUARD " + ("SUSPICIOUS" if new_state == GuardState.SUSPICIOUS else "ALERT"))
	elif new_state == GuardState.PATROL and _reported_alert:
		_reported_alert = false
		Events.stealth_alert_changed.emit(self, false, "")
