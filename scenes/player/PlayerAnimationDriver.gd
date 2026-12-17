class_name PlayerAnimationDriver
extends AnimationTree

@onready var fallback_player: AnimationPlayer = get_node("../AnimationPlayer") as AnimationPlayer


func _ready() -> void:
	bind_model(null, fallback_player)


func bind_model(model_root: Node3D, source_player: AnimationPlayer) -> void:
	if not is_instance_valid(source_player):
		source_player = fallback_player
	var names: Array[String] = ["Idle", "Walk", "Run", "Crouch", "Climb", "Attack", "Parry", "Death"]
	var fallback_library := AnimationLibrary.new()
	var machine := AnimationNodeStateMachine.new()
	tree_root = machine
	for animation_name: String in names:
		var clip := StringName("Ragho/" + animation_name)
		if not source_player.has_animation(clip):
			clip = _find_clip(source_player, _keywords(animation_name))
		if clip.is_empty():
			var placeholder := Animation.new()
			placeholder.length = 0.001
			fallback_library.add_animation(animation_name, placeholder)
			clip = StringName("Fallback/" + animation_name)
		var animation_node := AnimationNodeAnimation.new()
		animation_node.animation = clip
		machine.add_node(animation_name, animation_node)
	machine.add_transition("Start", "Idle", AnimationNodeStateMachineTransition.new())
	for source: String in names:
		for destination: String in names:
			if source != destination:
				var transition := AnimationNodeStateMachineTransition.new()
				transition.xfade_time = 0.15
				machine.add_transition(source, destination, transition)
	if fallback_library.get_animation_list().size() > 0:
		if source_player.has_animation_library("Fallback"):
			source_player.remove_animation_library("Fallback")
		source_player.add_animation_library("Fallback", fallback_library)
	anim_player = get_path_to(source_player)
	root_node = get_path_to(model_root) if is_instance_valid(model_root) else NodePath("..")
	active = true
	set_state("Idle")


func _find_clip(source_player: AnimationPlayer, keywords: PackedStringArray) -> StringName:
	if not is_instance_valid(source_player):
		return &""
	for clip: StringName in source_player.get_animation_list():
		var clip_name: String = String(clip).to_lower()
		for keyword: String in keywords:
			if clip_name.contains(keyword):
				return clip
	return &""


func _keywords(state_name: String) -> PackedStringArray:
	match state_name:
		"Idle": return PackedStringArray(["idle", "stand"])
		"Walk": return PackedStringArray(["walk"])
		"Run": return PackedStringArray(["run", "sprint"])
		"Crouch": return PackedStringArray(["crouch", "sneak"])
		"Climb": return PackedStringArray(["climb"])
		"Attack": return PackedStringArray(["attack", "slash", "sword"])
		"Parry": return PackedStringArray(["parry", "block", "defend"])
		"Death": return PackedStringArray(["death", "die"])
	return PackedStringArray()


func set_state(animation_name: String) -> void:
	var playback: AnimationNodeStateMachinePlayback = get("parameters/playback")
	if is_instance_valid(playback):
		playback.travel(animation_name)
