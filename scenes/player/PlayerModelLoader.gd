class_name PlayerModelLoader
extends Node3D

@export var model_stage_1: String = "res://assets/characters/ragho.fbx"
@export var model_fort: String = "res://assets/characters/ragho.fbx"
@export var model_scale: Vector3 = Vector3.ONE
@export var model_y_rotation_degrees: float = 0.0

var model_instance: Node3D
var animation_player: AnimationPlayer


func load_for_stage(stage_id: StringName) -> AnimationPlayer:
	var model_path: String = model_fort if stage_id in [&"stage3", &"stage4"] else model_stage_1
	if not ResourceLoader.exists(model_path):
		var legacy_path: String = (
			"res://assets/characters/ragho_s3.glb"
			if stage_id in [&"stage3", &"stage4"]
			else "res://assets/characters/ragho_s1.glb"
		)
		if not ResourceLoader.exists(legacy_path):
			return null
		model_path = legacy_path
	var packed_scene: PackedScene = load(model_path) as PackedScene
	if packed_scene == null:
		return null
	model_instance = packed_scene.instantiate() as Node3D
	if model_instance == null:
		return null
	model_instance.scale = model_scale
	model_instance.rotation_degrees.y = model_y_rotation_degrees
	add_child(model_instance)
	animation_player = model_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skeleton: Skeleton3D = model_instance.find_child("Skeleton3D", true, false) as Skeleton3D
	if is_instance_valid(animation_player) and is_instance_valid(skeleton):
		HumanoidAnimBinder.bind_shared(animation_player, skeleton)
	return animation_player
