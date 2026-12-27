extends "res://scenes/enemies/GuardAI.gd"

const DETECTION_SECONDS: float = 10.0
const LOST_SIGHT_SECONDS: float = 5.0
const ARGUMENT_SECONDS: float = 1.5

var _post: Vector3
var _visible_time: float = 0.0
var _lost_time: float = 0.0
var _argument_time: float = 0.0
var _arguing: bool = false
var _speech: Label3D


func _ready() -> void:
	super._ready()
	_post = global_position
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
	if allegiance != "E":
		_stand(delta)
		return
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(_player):
		_return_to_post(delta)
		return
	_update_detection(delta, _can_see_player())
	if state == GuardState.COMBAT:
		_fight(delta)
	elif _arguing or _visible_time > 0.0:
		_face_player(delta)
		_stand(delta)
	else:
		_return_to_post(delta)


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
	_visible_time = 0.0
	_lost_time = 0.0
	_arguing = false
	_speech.text = ""
	_set_state(GuardState.PATROL)


func die() -> void:
	_speech.text = ""
	super.die()


func _fight(delta: float) -> void:
	var player_combat: CombatComponent = _player.get_node_or_null("CombatComponent") as CombatComponent
	if not is_instance_valid(player_combat) or player_combat.health <= 0.0:
		_reset_alert()
		return
	if animation_driver.is_action_playing():
		_stand(delta)
		return
	var direction: Vector3 = _player.global_position - global_position
	direction.y = 0.0
	if direction.length() > 1.7:
		_walk_towards(_player.global_position, chase_speed, delta)
	else:
		_engage_target(_player, player_combat, delta)


func _return_to_post(delta: float) -> void:
	if Vector2(global_position.x - _post.x, global_position.z - _post.z).length() > 0.5:
		_walk_towards(_post, patrol_speed, delta)
	else:
		_stand(delta)


func _walk_towards(target: Vector3, speed: float, delta: float) -> void:
	var direction: Vector3 = target - global_position
	direction.y = 0.0
	direction = direction.normalized()
	velocity.x = direction.x * speed
	velocity.z = direction.z * speed
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else 0.0
	rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
	animation_driver.set_state(&"run" if speed > patrol_speed else &"walk")
	move_and_slide()


func _stand(delta: float) -> void:
	velocity.x = 0.0
	velocity.z = 0.0
	velocity.y = velocity.y - 9.8 * delta if not is_on_floor() else 0.0
	if not animation_driver.is_action_playing():
		animation_driver.set_state(&"idle")
	move_and_slide()
