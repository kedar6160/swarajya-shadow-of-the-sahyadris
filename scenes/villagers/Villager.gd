class_name Villager
extends CharacterBody3D

const NPCDatabase = preload("res://scenes/shared/NPCDatabase.gd")
const AudioBank = preload("res://scenes/shared/AudioBank.gd")
enum Behavior { IDLE, WANDER, DANCE }

@export var npc_id: String = "NM_VIL_R0_01"
@export_file("*.fbx", "*.glb") var model_path: String = "res://assets/characters/NM_VIL_R0_01/npcNormalMaleIdle.fbx"
@export var model_tint: Color = Color.WHITE
@export var behavior: Behavior = Behavior.IDLE
@export var wander_radius: float = 4.5
@export var wander_speed: float = 1.35
@export var market_waypoints: Array[Vector3] = []
@onready var visual: PlayerModelLoader = $Visual
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree
@onready var combat: CombatComponent = $CombatComponent
var display_name: String = "Rayat"
var allegiance: String = "N"
var troop_cap: int = 0
var max_hp: float = 60.0
var current_hp: float = 60.0
var reaction_text: String = ""
var _origin: Vector3
var _target: Vector3
var _waiting: float = 0.0
var _paused: bool = false
var _waypoint_idx: int = 0
var _flee_until: float = 0.0
var _gesture_timer: float = 0.0
var _chatter_timer: float = 0.0
var _voice_audio: AudioStreamPlayer3D
var _dead: bool = false

func _ready() -> void:
	_origin = global_position
	_target = market_waypoints[0] if not market_waypoints.is_empty() else (_origin + Vector3(wander_radius, 0.0, 0.0) if behavior == Behavior.WANDER else _origin)
	var data: Dictionary = NPCDatabase.get_npc_data(npc_id)
	display_name = String(data["title"])
	allegiance = String(data["allegiance"])
	troop_cap = int(data["troop_cap"])
	max_hp = float(data["max_hp"])
	current_hp = max_hp
	combat.apply_npc_data(data)
	visual.model_stage_1 = model_path
	visual.model_fort = model_path
	visual.model_tint = model_tint
	var player: AnimationPlayer = visual.load_for_stage(&"stage1")
	animation_driver.bind_model(visual.model_instance, player)
	combat.defeated.connect(die)
	_gesture_timer = randf_range(0.5, 3.0)
	_chatter_timer = randf_range(2.0, 7.0)
	_voice_audio = AudioBank.make_player_3d(self, "VillagerVoiceAudio", 10.0, -8.0)
	if behavior == Behavior.DANCE:
		animation_driver.set_state(&"dance_1")

func react_to_harassment(source_pos: Vector3) -> void:
	if _dead or is_in_group("ironsmith"): return
	_flee_until = Time.get_ticks_msec() * 0.001 + 4.5
	_waiting = 0.0
	var away: Vector3 = global_position - source_pos
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3(1.0, 0.0, 0.0)
	_target = _origin + away * clampf(wander_radius + 3.0, 4.0, 10.0)
	var lines: PackedStringArray = ["Forgive us, Huzoor!", "I am leaving, sir!", "Do not strike!"]
	reaction_text = lines[randi() % lines.size()]
	AudioBank.play_3d(_voice_audio, PackedStringArray(["village/chatter_1", "village/chatter_2"]), 0.10)
	animation_driver.set_state(&"impact")

func _physics_process(delta: float) -> void:
	if _dead: return
	current_hp = combat.health
	combat.stamina = minf(combat.stamina + 6.0 * delta, combat.max_stamina)
	if animation_driver.is_action_playing():
		velocity = Vector3.ZERO; animation_driver.set_speed_scale(1.0); return
	var now_s: float = Time.get_ticks_msec() * 0.001
	_chatter_timer -= delta
	if _chatter_timer <= 0.0:
		_chatter_timer = randf_range(5.5, 11.5)
		if is_instance_valid(_voice_audio) and not _voice_audio.playing:
			AudioBank.play_3d(_voice_audio, PackedStringArray(["village/chatter_1", "village/chatter_2"]), 0.08)
	var fleeing: bool = now_s < _flee_until
	if not fleeing: reaction_text = ""
	if behavior != Behavior.WANDER and not fleeing:
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		_gesture_timer -= delta
		if behavior == Behavior.IDLE:
			animation_driver.set_state(&"look" if fmod(absf(_gesture_timer), 5.0) < 2.6 else &"idle")
		elif behavior == Behavior.DANCE and animation_driver._action_state == &"":
			animation_driver.set_state(&"dance_1")
		return
	if global_position.distance_to(_target) < 0.45:
		if not _paused:
			_paused = true
			_waiting = randf_range(1.6, 3.6)
		_waiting -= delta
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		animation_driver.set_state(&"look" if fmod(maxf(_waiting, 0.0), 2.2) < 1.3 else &"idle")
		if _waiting <= 0.0:
			_paused = false
			if not market_waypoints.is_empty():
				_waypoint_idx = (_waypoint_idx + 1) % market_waypoints.size()
				_target = market_waypoints[_waypoint_idx]
			else:
				_target = _origin + Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))
		return
	_paused = false
	var offset: Vector3 = _target - global_position
	offset.y = 0.0
	if offset.length() > 0.1:
		var direction: Vector3 = offset.normalized()
		var spd: float = wander_speed * (1.35 if fleeing else 1.0)
		velocity = direction * spd
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
		animation_driver.set_speed_scale(clampf(velocity.length() / maxf(wander_speed, 0.1), 0.7, 1.6))
		animation_driver.set_state(&"walk")
	else:
		velocity = Vector3.ZERO; animation_driver.set_speed_scale(1.0); animation_driver.set_state(&"idle")
	move_and_slide()

func die() -> void:
	if _dead: return
	_dead = true
	remove_from_group("combatant")
	animation_driver.play_random_death()
	velocity = Vector3.ZERO; collision_layer = 0; collision_mask = 0
	$CollisionShape3D.set_deferred("disabled", true)
	combat.health = 0.0; current_hp = 0.0; combat.publish_stats()
