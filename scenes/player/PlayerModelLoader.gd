class_name PlayerModelLoader
extends Node3D

@export var model_stage_1: String = "res://assets/characters/ragho_s1.glb"
@export var model_fort: String = "res://assets/characters/ragho_s3.glb"

var _missing_model_reported: bool = false


func load_for_stage(stage_id: StringName) -> void:
	var model_path: String = model_fort if stage_id in [&"stage3", &"stage4"] else model_stage_1
	if not ResourceLoader.exists(model_path):
		if not _missing_model_reported:
			push_warning("Character model not present yet: " + model_path)
			_missing_model_reported = true
		return
	var packed_scene: PackedScene = load(model_path)
	add_child(packed_scene.instantiate())
