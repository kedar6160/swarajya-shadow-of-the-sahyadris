class_name PlayerAnimationDriver
extends AnimationTree

const ACTION_STATES: Array[StringName] = [
	&"jump", &"run_jump", &"attack", &"attack_1", &"attack_2", &"heavy_combo",
	&"punch_combo", &"knee_fly", &"impact", &"terrified", &"death_1", &"death_2",
	&"dance_1", &"dance_2", &"dance_3", &"dance_4", &"silly_dance",
]
const LOOP_STATES: Array[StringName] = [
	&"idle", &"combat_idle", &"look", &"walk", &"run", &"crouch", &"climb",
	&"talking", &"talking_2", &"telling_secret", &"praying", &"child_walk", &"happy_walk", &"sitting_pose",
]

@onready var fallback_player: AnimationPlayer = get_node("../AnimationPlayer") as AnimationPlayer

@export_range(0.0, 1.0, 0.01) var crossfade_seconds: float = 0.18
@export var player_emotes_enabled: bool = false
var _combat: CombatComponent
var _playback: AnimationNodeStateMachinePlayback
var _action_state: StringName = &""
var _resume_state: StringName = &"idle"
var _action_elapsed: float = 0.0
var _action_duration: float = 0.0
var _death_locked: bool = false
var _dance_index: int = 0
var _bound_states: Dictionary[StringName, bool] = {}


func _ready() -> void:
	bind_model(null, fallback_player)


func bind_model(model_root: Node3D, source_player: AnimationPlayer) -> void:
	var active_player: AnimationPlayer = source_player if is_instance_valid(source_player) else fallback_player
	if not is_instance_valid(active_player):
		return
	var fallback_library := AnimationLibrary.new()
	var machine := AnimationNodeStateMachine.new()
	_bound_states.clear()
	var states: Array[StringName] = []
	for state: StringName in HumanoidAnimBinder.state_names():
		var clip: StringName = StringName("shared/" + String(state))
		if active_player.has_animation(clip) or state in [&"idle", &"walk", &"run"]:
			states.append(state)
			_bound_states[state] = true
			if not active_player.has_animation(clip):
				var fallback := Animation.new(); fallback.length = 0.1
				fallback_library.add_animation(String(state), fallback)
				clip = StringName("Fallback/" + String(state))
			var animation_node := AnimationNodeAnimation.new(); animation_node.animation = clip
			machine.add_node(String(state), animation_node)
	machine.add_transition("Start", "idle", AnimationNodeStateMachineTransition.new())
	for source: StringName in states:
		for destination: StringName in states:
			if source == destination:
				continue
			var transition := AnimationNodeStateMachineTransition.new()
			transition.xfade_time = crossfade_seconds
			machine.add_transition(String(source), String(destination), transition)
	if fallback_library.get_animation_list().size() > 0:
		if active_player.has_animation_library(&"Fallback"):
			active_player.remove_animation_library(&"Fallback")
		active_player.add_animation_library(&"Fallback", fallback_library)
	var blend_tree := AnimationNodeBlendTree.new()
	var time_scale := AnimationNodeTimeScale.new()
	blend_tree.add_node(&"StateMachine", machine)
	blend_tree.add_node(&"TimeScale", time_scale)
	blend_tree.connect_node(&"TimeScale", 0, &"StateMachine")
	blend_tree.connect_node(&"output", 0, &"TimeScale")
	tree_root = blend_tree
	anim_player = get_path_to(active_player)
	root_node = get_path_to(model_root) if is_instance_valid(model_root) else NodePath("..")
	active = true
	_playback = get("parameters/StateMachine/playback") as AnimationNodeStateMachinePlayback
	set_speed_scale(1.0)
	_bind_combat()
	set_state(&"idle")

func set_speed_scale(scale_value: float) -> void:
	set("parameters/TimeScale/scale", clampf(scale_value, 0.25, 2.5))


func is_action_playing() -> bool:
	return _action_state != &"" or _death_locked

func set_state(state_name: StringName) -> void:
	if _death_locked or not is_instance_valid(_playback):
		return
	if _action_state != &"" and LOOP_STATES.has(state_name):
		_resume_state = _combat_idle_or(state_name)
		return
	var requested: StringName = _combat_idle_or(state_name)
	if not _bound_states.is_empty() and not _bound_states.has(requested):
		requested = &"walk" if (requested == &"child_walk" or requested == &"happy_walk") else &"idle"
	if ACTION_STATES.has(requested):
		set_speed_scale(1.0)
		_play_action(requested)
	elif _playback.get_current_node() != String(requested):
		_playback.travel(String(requested))


func play_random_death() -> void:
	_play_action(&"death_1" if randi_range(0, 1) == 0 else &"death_2")


func _play_action(state_name: StringName) -> void:
	if not is_instance_valid(_playback):
		return
	if _action_state == &"" and _playback.get_current_node() != "":
		_resume_state = StringName(_playback.get_current_node())
	_action_state = state_name
	_action_elapsed = 0.0
	var player: AnimationPlayer = get_node_or_null(anim_player) as AnimationPlayer
	var clip_name := StringName("shared/" + String(state_name))
	_action_duration = player.get_animation(clip_name).length if is_instance_valid(player) and player.has_animation(clip_name) else 0.5
	_death_locked = state_name == &"death_1" or state_name == &"death_2"
	_playback.travel(String(state_name))


func _process(delta: float) -> void:
	if _action_state == &"" or _death_locked:
		return
	set_speed_scale(1.0)
	_action_elapsed += delta
	if _action_elapsed >= _action_duration:
		if player_emotes_enabled and String(_action_state).begins_with("dance_") and (Input.is_action_pressed("emote_dance") or Input.is_key_pressed(KEY_G)):
			_action_elapsed = 0.0
			return
		_action_state = &""
		set_state(_resume_state)


func _unhandled_input(event: InputEvent) -> void:
	if not player_emotes_enabled:
		return
	if event.is_action_pressed("emote_idle"):
		_action_state = &""
		var idle_target: StringName = _combat_idle_or(&"idle")
		if is_instance_valid(_playback):
			_playback.start(String(idle_target))
		return
	if event.is_action_pressed("emote_dance"):
		if _action_state == &"" and not _death_locked:
			_dance_index = _dance_index % 4 + 1
			_play_action(StringName("dance_%d" % _dance_index))
		return
	if not event is InputEventKey or not (event as InputEventKey).pressed or (event as InputEventKey).echo:
		return
	var key: InputEventKey = event as InputEventKey
	if (key.physical_keycode != KEY_G and key.keycode != KEY_G) or _action_state != &"" or _death_locked:
		return
	_dance_index = _dance_index % 4 + 1
	_play_action(StringName("dance_%d" % _dance_index))


func _bind_combat() -> void:
	_combat = get_node_or_null("../CombatComponent") as CombatComponent
	if is_instance_valid(_combat) and not _combat.animation_requested.is_connected(_on_combat_animation_requested):
		_combat.animation_requested.connect(_on_combat_animation_requested)


func _on_combat_animation_requested(state_name: StringName) -> void:
	_play_action(state_name)


func _combat_idle_or(state_name: StringName) -> StringName:
	if state_name == &"idle" and is_instance_valid(_combat) and _combat.weapon_drawn:
		return &"combat_idle"
	return state_name
