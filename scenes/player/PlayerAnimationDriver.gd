class_name PlayerAnimationDriver
extends AnimationTree

@onready var animation_player: AnimationPlayer = get_node("../AnimationPlayer") as AnimationPlayer


func _ready() -> void:
	var library := AnimationLibrary.new()
	var names: Array[String] = ["Idle", "Walk", "Run", "Crouch", "Climb", "Attack", "Parry"]
	for animation_name: String in names:
		var placeholder := Animation.new()
		placeholder.length = 0.001
		library.add_animation(animation_name, placeholder)
	animation_player.add_animation_library("Placeholder", library)
	var machine: AnimationNodeStateMachine = tree_root as AnimationNodeStateMachine
	for animation_name: String in names:
		var animation_node := AnimationNodeAnimation.new()
		animation_node.animation = "Placeholder/" + animation_name
		machine.add_node(animation_name, animation_node)
	machine.add_transition("Start", "Idle", AnimationNodeStateMachineTransition.new())
	for source: String in names:
		for destination: String in names:
			if source != destination:
				machine.add_transition(source, destination, AnimationNodeStateMachineTransition.new())
	active = true
	set_state("Idle")


func set_state(animation_name: String) -> void:
	var playback: AnimationNodeStateMachinePlayback = get("parameters/playback")
	if is_instance_valid(playback):
		playback.travel(animation_name)
