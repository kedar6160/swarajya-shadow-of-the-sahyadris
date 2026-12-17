class_name PlayerModelLoader
extends Node3D

@export var model_stage_1: String = "res://assets/characters/ragho.fbx"
@export var model_fort: String = "res://assets/characters/ragho.fbx"
@export var model_scale: Vector3 = Vector3.ONE
@export var model_y_rotation_degrees: float = 0.0

const ANIMATION_PATHS := {
	"Idle": "res://assets/characters/anims/idle.fbx",
	"Walk": "res://assets/characters/anims/walk.fbx",
	"Run": "res://assets/characters/anims/run.fbx",
	"Crouch": "res://assets/characters/anims/crouch.fbx",
	"Climb": "res://assets/characters/anims/climb.fbx",
	"Attack": "res://assets/characters/anims/attack.fbx",
}
const IMPORTED_ANIMATION_NAME: StringName = &"mixamo_com"
const ANIMATION_LIBRARY_NAME: StringName = &"Ragho"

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
	var packed_scene: PackedScene = load(model_path)
	model_instance = packed_scene.instantiate() as Node3D
	model_instance.scale = model_scale
	model_instance.rotation_degrees.y = model_y_rotation_degrees
	add_child(model_instance)
	animation_player = model_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	_load_animation_library()
	return animation_player


func _load_animation_library() -> void:
	if not is_instance_valid(animation_player):
		push_warning("Ragho model has no AnimationPlayer; using state fallbacks.")
		return
	var library := AnimationLibrary.new()
	for animation_name: String in ANIMATION_PATHS:
		var animation_scene: PackedScene = load(ANIMATION_PATHS[animation_name]) as PackedScene
		if not is_instance_valid(animation_scene):
			push_warning("Could not load Ragho animation scene: %s" % ANIMATION_PATHS[animation_name])
			continue
		var animation_root := animation_scene.instantiate()
		var imported_player := animation_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		if is_instance_valid(imported_player) and imported_player.has_animation(IMPORTED_ANIMATION_NAME):
			var animation := imported_player.get_animation(IMPORTED_ANIMATION_NAME).duplicate(true) as Animation
			animation.loop_mode = (
				Animation.LOOP_NONE if animation_name == "Attack" else Animation.LOOP_LINEAR
			)
			library.add_animation(animation_name, animation)
		else:
			push_warning("No '%s' clip found in %s" % [IMPORTED_ANIMATION_NAME, ANIMATION_PATHS[animation_name]])
		animation_root.free()
	if library.get_animation_list().size() > 0:
		if animation_player.has_animation_library(ANIMATION_LIBRARY_NAME):
			animation_player.remove_animation_library(ANIMATION_LIBRARY_NAME)
		animation_player.add_animation_library(ANIMATION_LIBRARY_NAME, library)
