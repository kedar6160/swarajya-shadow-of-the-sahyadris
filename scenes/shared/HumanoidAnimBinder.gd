class_name HumanoidAnimBinder
extends RefCounted

const SHARED_LIBRARY: StringName = &"shared"
const IMPORTED_CLIP: StringName = &"mixamo_com"
const ANIMATION_DIRECTORY: String = "res://assets/animations/shared/"
const CLIP_FILES: Dictionary[StringName, String] = {
	&"idle": "idle",
	&"walk": "walk",
	&"run": "run",
	&"crouch": "crouch",
	&"climb": "climb",
	&"jump": "jump",
	&"run_jump": "runJump",
	&"combat_idle": "swordAndShieldIdle",
	&"attack": "attack",
	&"attack_1": "swordAndShieldAttack",
	&"attack_2": "swordAndShieldSlash",
	&"heavy_combo": "twoHandSwordCombo",
	&"punch_combo": "punchCombo",
	&"knee_fly": "kneePunchFly",
	&"impact": "swordAndShieldImpact",
	&"death_1": "swordAndShieldDeath",
	&"death_2": "twoHandedSwordDeath",
	&"dance_1": "dance1",
	&"dance_2": "dance2",
	&"dance_3": "dance3",
	&"dance_4": "dance4",
	&"talking": "talking",
	&"talking_2": "talking_2",
	&"telling_secret": "telling_secret",
	&"praying": "praying",
	&"terrified": "terrified",
	&"child_walk": "child_walk",
	&"happy_walk": "happy_walk",
	&"silly_dance": "silly_dance",
	&"sitting_pose": "sitting_pose",
	&"look": "res://assets/characters/NM_VIL_R0_01/npcNormalMaleLooking.fbx",
}
const LOOPING_STATES: Array[StringName] = [
	&"idle", &"walk", &"run", &"crouch", &"climb", &"combat_idle", &"look",
	&"dance_1", &"dance_2", &"dance_3", &"dance_4",
	&"talking", &"talking_2", &"telling_secret", &"praying", &"child_walk", &"happy_walk", &"silly_dance", &"sitting_pose",
]

static func state_names() -> Array[StringName]:
	var names: Array[StringName] = []
	for state: StringName in CLIP_FILES:
		names.append(state)
	return names

static func bind_shared(player: AnimationPlayer, skeleton: Skeleton3D, requested_states: Array[StringName] = []) -> PackedStringArray:
	var bound: PackedStringArray = []
	if not is_instance_valid(player) or not is_instance_valid(skeleton):
		return bound
	var animation_root: Node = player.get_node_or_null(player.root_node)
	if animation_root == null:
		push_warning("Humanoid animation player has no valid root node: %s" % player.get_path())
		return bound
	var skeleton_path: NodePath = animation_root.get_path_to(skeleton)
	var library := AnimationLibrary.new()
	for state: StringName in CLIP_FILES:
		if not requested_states.is_empty() and not requested_states.has(state):
			continue
		var clip: Animation = _load_remapped_clip(str(CLIP_FILES[state]), state, skeleton_path, skeleton)
		if clip == null:
			continue
		var add_error: Error = library.add_animation(state, clip)
		if add_error == OK:
			bound.append(String(state))
		else:
			push_warning("Could not bind animation state '%s' (%s)" % [state, error_string(add_error)])
	if player.has_animation_library(SHARED_LIBRARY):
		player.remove_animation_library(SHARED_LIBRARY)
	if library.get_animation_list().size() > 0:
		player.add_animation_library(SHARED_LIBRARY, library)
	return bound

static func _load_remapped_clip(file_stem: String, state: StringName, skeleton_path: NodePath, skeleton: Skeleton3D) -> Animation:
	var scene_path: String = file_stem if file_stem.begins_with("res://") else ANIMATION_DIRECTORY + file_stem + ".fbx"
	var packed_scene: PackedScene = load(scene_path) as PackedScene
	if packed_scene == null:
		push_warning("Shared humanoid clip is missing: %s" % scene_path)
		return null
	var clip_root: Node = packed_scene.instantiate()
	var source_player: AnimationPlayer = clip_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if source_player == null or not source_player.has_animation(IMPORTED_CLIP):
		push_warning("No '%s' animation found in %s" % [IMPORTED_CLIP, scene_path])
		clip_root.free()
		return null
	var clip: Animation = source_player.get_animation(IMPORTED_CLIP).duplicate(true) as Animation
	clip.resource_name = String(state)
	clip.loop_mode = Animation.LOOP_LINEAR if LOOPING_STATES.has(state) else Animation.LOOP_NONE
	_remap_tracks(clip, skeleton_path, skeleton)
	clip_root.free()
	if clip.get_track_count() == 0:
		return null
	return clip

static func _remap_tracks(clip: Animation, skeleton_path: NodePath, skeleton: Skeleton3D) -> void:
	for track_index: int in range(clip.get_track_count() - 1, -1, -1):
		var original_path: NodePath = clip.track_get_path(track_index)
		var remapped_path: String = String(skeleton_path)
		var is_hips_pos: bool = clip.track_get_type(track_index) == Animation.TYPE_POSITION_3D
		var found_hips: bool = false
		var missing_bone: bool = false
		for subname_index: int in range(original_path.get_subname_count()):
			var subname: StringName = original_path.get_subname(subname_index)
			if skeleton.find_bone(String(subname)) == -1:
				missing_bone = true
				break
			if String(subname).to_lower().ends_with("hips"):
				found_hips = true
			remapped_path += ":" + String(subname)
		if missing_bone:
			clip.remove_track(track_index)
			continue
		clip.track_set_path(track_index, NodePath(remapped_path))
		if is_hips_pos and found_hips:
			for key_index: int in range(clip.track_get_key_count(track_index)):
				var pos: Vector3 = clip.track_get_key_value(track_index, key_index) as Vector3
				clip.track_set_key_value(track_index, key_index, Vector3(0.0, pos.y, 0.0))
