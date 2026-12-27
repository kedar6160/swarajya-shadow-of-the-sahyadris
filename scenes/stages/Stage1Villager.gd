extends "res://scenes/villagers/Villager.gd"

var terrain_data: Object
var talk_phase: float = -1.0
var _speech: Label3D
var _talk_time: float = 0.0


func _ready() -> void:
	super._ready()
	if talk_phase >= 0.0:
		_speech = Label3D.new()
		_speech.position.y = 2.2
		_speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_speech.font_size = 24
		_speech.no_depth_test = true
		add_child(_speech)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _dead:
		return
	if behavior == Behavior.WANDER:
		var height: float = terrain_data.call("get_height", global_position)
		if is_finite(height):
			global_position.y = height + 0.05
		else:
			push_error("A Stage 1 villager wandered outside terrain")
			set_physics_process(false)
	if is_instance_valid(_speech):
		_talk_time += delta
		_speech.text = "..." if fmod(_talk_time + talk_phase, 4.0) < 1.8 else ""
