extends "res://scenes/enemies/GuardAI.gd"

const DETECTION_SECONDS: float = 10.0
const LOST_SIGHT_SECONDS: float = 5.0
const ARGUMENT_SECONDS: float = 1.5
const TAUNTS: PackedStringArray = ["Pay the levy, Rayat!", "Out of my way, villager!", "Keep your eyes down!"]

var _post: Vector3
var _terrain_data: Object
var _visible_time: float = 0.0
var _lost_time: float = 0.0
var _argument_time: float = 0.0
var _arguing: bool = false
var _spawn_grace: float = 2.0
var _harass_target: Node3D
var _harass_until: float = 0.0
var _harass_cooldown: float = 3.0
var _idle_phase: float = 0.0
var _speech: Label3D


func _ready() -> void:
	super._ready()
	_post = global_position
	combat.weapon_drawn = false
	_idle_phase = randf_range(0.0, 4.0)
	_speech = Label3D.new()
	_speech.position.y = 2.4
	_speech.font_size = 28
	_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_speech.no_depth_test = true
	add_child(_speech)


func _physics_process(delta: float) -> void:
	if state == GuardState.DEAD:
		return
	current_hp = combat.health
	combat.stamina = minf(combat.stamina + 8.0 * delta, combat.max_stamina)
	combat.weapon_drawn = state == GuardState.COMBAT or _arguing
	_idle_phase += delta
	if allegiance != "E":
		_stand(delta)
		return
	if _spawn_grace > 0.0:
		_spawn_grace -= delta
		_stand(delta)
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(_player):
		_village_patrol(delta)
		return
	_update_detection(delta, _can_see_player())
	if state == GuardState.COMBAT:
		_harass_target = null
		_fight(delta)
	elif _arguing or _visible_time > 0.0:
		_harass_target = null
		_face_player(delta)
		_stand(delta)
	else:
		_village_patrol(delta)


func _update_detection(delta: float, visible: bool) -> void:
	if visible:
		_lost_time = 0.0
		if state != GuardState.COMBAT and not _arguing:
			_visible_time += delta
			if _visible_time > DETECTION_SECONDS:
				_arguing = true
				_argument_time = 0.0
				_speech.text = "Stop! What are you doing here?"
				_set_state(GuardState.SUSPICIOUS)
	else:
		_lost_time += delta
		if not _arguing and state != GuardState.COMBAT:
			_visible_time = 0.0
		if _lost_time >= LOST_SIGHT_SECONDS:
			_reset_alert()
			return
	if _arguing:
		_argument_time += delta
		if _argument_time >= ARGUMENT_SECONDS:
			_arguing = false
			_speech.text = ""
			_set_state(GuardState.COMBAT)


func _reset_alert() -> void:
	_visible_time = 0.0; _lost_time = 0.0; _arguing = false
	_speech.text = ""; _set_state(GuardState.PATROL)


func die() -> void:
	_speech.text = ""
	super.die()


func _fight(delta: float) -> void:
	var player_combat: CombatComponent = _player.get_node_or_null("CombatComponent") as CombatComponent
	if not is_instance_valid(player_combat) or player_combat.health <= 0.0:
		_reset_alert(); return
	if animation_driver.is_action_playing():
		_stand(delta); return
	var direction: Vector3 = _player.global_position - global_position
	direction.y = 0.0
	if direction.length() > 1.7:
		_walk_towards(_player.global_position, chase_speed, delta)
	else:
		_engage_target(_player, player_combat, delta)


func _village_patrol(delta: float) -> void:
	var now_s: float = Time.get_ticks_msec() * 0.001
	if _harass_until > now_s and is_instance_valid(_harass_target):
		var to_v: Vector3 = _harass_target.global_position - global_position
		to_v.y = 0.0
		if to_v.length() > 0.1:
			rotation.y = lerp_angle(rotation.y, atan2(-to_v.x, -to_v.z), clampf(6.0 * delta, 0.0, 1.0))
		_stand(delta)
		return
	if not _arguing:
		_speech.text = ""
	_harass_cooldown = maxf(_harass_cooldown - delta, 0.0)
	if _harass_cooldown <= 0.0:
		if not is_instance_valid(_harass_target):
			_harass_target = _pick_villager()
		if is_instance_valid(_harass_target):
			var dist: float = Vector2(global_position.x - _harass_target.global_position.x, global_position.z - _harass_target.global_position.z).length()
			if dist > 2.2:
				_walk_towards(_harass_target.global_position, patrol_speed, delta)
				return
			_speech.text = TAUNTS[randi() % TAUNTS.size()]
			_harass_target.call("react_to_harassment", global_position)
			_harass_until = now_s + 2.2
			_harass_cooldown = 7.0
			_stand(delta)
			return
	if not patrol_points.is_empty():
		var wp: Vector3 = patrol_points[_patrol_index]
		if Vector2(global_position.x - wp.x, global_position.z - wp.z).length() < 1.2:
			_patrol_index = (_patrol_index + 1) % patrol_points.size()
			wp = patrol_points[_patrol_index]
		_walk_towards(wp, patrol_speed, delta)
	elif Vector2(global_position.x - _post.x, global_position.z - _post.z).length() > 0.5:
		_walk_towards(_post, patrol_speed, delta)
	else:
		_stand(delta)


func _pick_villager() -> Node3D:
	var best: Node3D = null; var best_d: float = 12.0
	for n: Node in get_tree().get_nodes_in_group("team_N"):
		var v: Node3D = n as Node3D
		if not is_instance_valid(v) or v.is_in_group("ironsmith") or bool(v.get("_dead")): continue
		var d: float = Vector2(global_position.x - v.global_position.x, global_position.z - v.global_position.z).length()
		if d < best_d: best_d = d; best = v
	return best


func _walk_towards(target: Vector3, speed: float, delta: float) -> void:
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	if direction.length() <= 0.1:
		_stand(delta); return
	var horiz_before: Vector2 = Vector2(velocity.x, velocity.z)
	direction = direction.normalized()
	var desired: Vector2 = Vector2(direction.x, direction.z) * speed
	var next_vel: Vector2 = horiz_before.move_toward(desired, maxf(speed * 7.5, 8.0) * delta)
	velocity.x = next_vel.x; velocity.z = next_vel.y
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else 0.0
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
	var actual_spd: float = next_vel.length()
	animation_driver.set_speed_scale(clampf(actual_spd / maxf(patrol_speed, 0.1), 0.75, 1.55))
	animation_driver.set_state(&"run" if actual_spd > patrol_speed * 1.15 else &"walk")
	move_and_slide()
	_snap_terrain()


func _stand(delta: float) -> void:
	velocity.x = 0.0; velocity.z = 0.0
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else 0.0
	animation_driver.set_speed_scale(1.0)
	if not animation_driver.is_action_playing():
		animation_driver.set_state(&"combat_idle" if combat.weapon_drawn else (&"look" if fmod(_idle_phase, 4.5) < 2.2 else &"idle"))
	move_and_slide()
	_snap_terrain()


func _snap_terrain() -> void:
	if _terrain_data == null: return
	var h: float = _terrain_data.call("get_height", global_position)
	if is_finite(h): global_position.y = h + 0.05
