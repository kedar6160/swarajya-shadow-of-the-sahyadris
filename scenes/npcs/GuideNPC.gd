class_name GuideNPC
extends CharacterBody3D

const NPCDatabase = preload("res://scenes/shared/NPCDatabase.gd")
const TalkKitHelper = preload("res://scenes/shared/TalkKitHelper.gd")
const STEPS: Array[Dictionary] = [
	{"pos": Vector3(3.0, 0, 3.5), "obj": "Sardar: Grab a blade from the Lohar", "msg": "Sardar: Welcome Ragho! Grab a blade from the Lohar at his forge [E]."},
	{"pos": Vector3(12.5, 0, 7.0), "obj": "Sardar: Defend the villagers!", "msg": "Sardar: Adilshahi soldiers are harassing the village—defend the villagers!"},
	{"pos": Vector3(38.0, 0, -14.0), "obj": "Sardar: Meet me at the Temple Ruins to train", "msg": "Sardar: Meet me at the Temple Ruins to train and reclaim the War Axe [3]!"},
	{"pos": Vector3(345.0, 0, -45.0), "obj": "Sardar: Train here and push toward the Fort Gate!", "msg": "Sardar: Claim the Temple War Axe [3], then infiltrate Fort Gate!"},
]

@export var npc_id: String = "FM_INF_R4_01"
@export var walk_speed: float = 2.6

@onready var visual: PlayerModelLoader = $Visual
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree
@onready var combat: CombatComponent = $CombatComponent

var display_name: String = "Guru Sardar"
var allegiance: String = "F"
var current_step: int = 0
var _stage_root: Node3D
var _terrain_data: Object
var _player: Node3D
var _last_greet_ms: int = -10000
var _target_world: Vector3 = Vector3.ZERO
var _label: Label3D
var _talkkit: NPCTalkKit
var _greeted_once: bool = false


func _ready() -> void:
	var data: Dictionary = NPCDatabase.get_npc_data(npc_id)
	display_name = "Guru Sardar"
	allegiance = String(data["allegiance"])
	combat.apply_npc_data(data)
	combat.display_name = display_name
	combat.invulnerable = true
	combat.weapon_drawn = false
	add_to_group("guide_npc")
	add_to_group("team_F")
	visual.animation_states = [&"idle", &"look", &"talking", &"walk", &"run"]
	var ap: AnimationPlayer = visual.load_for_stage(&"stage1")
	animation_driver.bind_model(visual.model_instance, ap)
	_stage_root = get_parent() as Node3D
	var terrain: Node = _stage_root.get_node_or_null("Terrain3D") if _stage_root != null else null
	if terrain != null: _terrain_data = terrain.get("data")
	_talkkit = TalkKitHelper.attach(self, &"guru_sardar", "Guru Sardar", true, 2.35)
	_label = Label3D.new()
	_label.text = "Guru Sardar\n[E] Speak"; _label.position.y = 2.4; _label.font_size = 26
	_label.modulate = Color(0.55, 0.96, 0.65); _label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; _label.no_depth_test = true
	add_child(_label)
	Events.weapon_unlocked.connect(_on_weapon_unlocked)
	Events.enemy_defeated.connect(_on_enemy_defeated)
	Events.region_changed.connect(_on_region_changed)
	_snap_to_local(STEPS[0]["pos"] as Vector3)
	call_deferred("_announce_current", false)


func _snap_to_local(local_pos: Vector3) -> void:
	var w: Vector3 = _stage_root.to_global(local_pos) if is_instance_valid(_stage_root) else local_pos
	var h: float = _terrain_data.call("get_height", w) if _terrain_data != null else w.y
	if is_finite(h): w.y = h + 0.05
	global_position = w
	_target_world = w


func interact() -> void:
	var now: int = Time.get_ticks_msec()
	if _at_temple_ruins() and QuestManager.is_quest_completed("lohar_knife") and QuestManager.is_quest_completed("village_defended"):
		if not QuestManager.is_quest_completed("sardar_temple_meeting"):
			QuestManager.complete_quest("sardar_temple_meeting")
	if now - _last_greet_ms < 4500 and current_step < STEPS.size() - 1:
		set_step(current_step + 1)
	else:
		_announce_current(true)
	_last_greet_ms = now
	animation_driver.set_state(&"talking")
	TalkKitHelper.say_brief(_talkkit, String(STEPS[current_step]["msg"]), "Guru Sardar", 4.2)


func _at_temple_ruins() -> bool:
	var ruins: Node3D = _stage_root.get_node_or_null("Anchors/RuinsAnchor") as Node3D if is_instance_valid(_stage_root) else null
	return current_step >= 3 or (is_instance_valid(ruins) and global_position.distance_to(ruins.global_position) <= 65.0)


func set_step(step_idx: int) -> void:
	current_step = clampi(step_idx, 0, STEPS.size() - 1)
	var lp: Vector3 = STEPS[current_step]["pos"] as Vector3
	var w: Vector3 = _stage_root.to_global(lp) if is_instance_valid(_stage_root) else lp
	if _terrain_data != null:
		var h: float = _terrain_data.call("get_height", w)
		if is_finite(h): w.y = h + 0.05
	if global_position.distance_to(w) > 90.0: global_position = w
	_target_world = w
	_announce_current(true)


func _announce_current(with_prompt: bool) -> void:
	var step: Dictionary = STEPS[current_step]
	Events.objective_changed.emit(String(step["obj"]))
	if with_prompt:
		Events.context_prompt_changed.emit(String(step["msg"]))


func _on_weapon_unlocked(weapon_id: StringName) -> void:
	if weapon_id == &"knife" and current_step < 1: set_step(1); call_deferred("_announce_current", true)
	elif weapon_id == &"axe" and current_step < 3: set_step(3); call_deferred("_announce_current", true)


func _on_enemy_defeated(actor: Node) -> void:
	if is_instance_valid(actor) and actor.is_in_group("wildlife"): return
	if current_step < 2 and QuestManager.is_quest_completed("village_defended"):
		set_step(3); call_deferred("_announce_current", true)
	elif current_step < 2:
		set_step(2); call_deferred("_announce_current", true)


func _on_region_changed(region_name: String) -> void:
	if region_name == "Temple Ruins — Training" and current_step < 3:
		set_step(3)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player): _player = get_tree().get_first_node_in_group("player") as Node3D
	var to_t: Vector3 = _target_world - global_position; to_t.y = 0.0
	if to_t.length() > 0.7:
		var dir: Vector3 = to_t.normalized()
		velocity = Vector3(dir.x * walk_speed, 0.0, dir.z * walk_speed)
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(6.0 * delta, 0.0, 1.0))
		animation_driver.set_speed_scale(1.0); animation_driver.set_state(&"walk")
		move_and_slide()
		if _terrain_data != null:
			var h: float = _terrain_data.call("get_height", global_position)
			if is_finite(h): global_position.y = h + 0.05
	else:
		velocity = Vector3.ZERO; animation_driver.set_speed_scale(1.0)
		if is_instance_valid(_player):
			var to_p: Vector3 = _player.global_position - global_position; to_p.y = 0.0
			if to_p.length() > 0.2 and to_p.length() < 8.0:
				rotation.y = lerp_angle(rotation.y, atan2(-to_p.x, -to_p.z), clampf(4.0 * delta, 0.0, 1.0))
				if not _greeted_once and to_p.length() < 4.5:
					_greeted_once = true
					TalkKitHelper.say_brief(_talkkit, String(STEPS[current_step]["msg"]), "Guru Sardar", 4.0)
				if to_p.length() < 3.0 and _at_temple_ruins() and QuestManager.is_quest_completed("lohar_knife") and QuestManager.is_quest_completed("village_defended") and not QuestManager.is_quest_completed("sardar_temple_meeting"):
					QuestManager.complete_quest("sardar_temple_meeting")
		animation_driver.set_state(&"talking" if is_instance_valid(_talkkit) and _talkkit.is_running() else (&"look" if fmod(Time.get_ticks_msec() * 0.001, 5.0) < 2.4 else &"idle"))
