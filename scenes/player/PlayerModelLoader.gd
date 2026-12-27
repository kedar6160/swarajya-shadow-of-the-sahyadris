class_name PlayerModelLoader
extends Node3D

const AutoSkinBinder = preload("res://scenes/shared/AutoSkinBinder.gd")

@export var model_stage_1: String = "res://assets/characters/ragho.fbx"
@export var model_fort: String = "res://assets/characters/ragho.fbx"
@export var model_scale: Vector3 = Vector3.ONE
@export var model_y_rotation_degrees: float = 0.0
@export var model_tint: Color = Color.WHITE
@export var warn_missing_skeleton: bool = false
var animation_states: Array[StringName] = []

var model_instance: Node3D
var animation_player: AnimationPlayer


func load_for_stage(stage_id: StringName) -> AnimationPlayer:
	var model_path: String = model_fort if stage_id in [&"stage3", &"stage4"] else model_stage_1
	if not ResourceLoader.exists(model_path):
		if not model_path.contains("ragho"):
			return null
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
	for extra: Node in model_instance.find_children("*", "Light3D", true, false) + model_instance.find_children("*", "Camera3D", true, false):
		if extra.get_parent() != null:
			extra.get_parent().remove_child(extra)
		extra.free()
	model_instance.scale = model_scale
	model_instance.rotation_degrees.y = model_y_rotation_degrees
	add_child(model_instance)
	animation_player = model_instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var skeleton: Skeleton3D = null
	var skeletons: Array[Node] = model_instance.find_children("*", "Skeleton3D", true, false)
	if not skeletons.is_empty():
		skeleton = skeletons[0] as Skeleton3D
	else:
		skeleton = AutoSkinBinder.rig_from_companion(model_instance, model_path)
		if skeleton == null and warn_missing_skeleton:
			push_warning("Character model has no Skeleton3D; shared animations unavailable: " + model_path)
	if is_instance_valid(skeleton) and not is_instance_valid(animation_player):
		animation_player = AnimationPlayer.new()
		animation_player.name = "AnimationPlayer"
		model_instance.add_child(animation_player)
	if is_instance_valid(animation_player) and is_instance_valid(skeleton):
		HumanoidAnimBinder.bind_shared(animation_player, skeleton, animation_states)
	_apply_material_polish(model_instance, model_tint)
	return animation_player

func _apply_material_polish(root_node: Node3D, tint: Color) -> void:
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		for surface: int in range(mesh_inst.mesh.get_surface_count()):
			var mat: Material = mesh_inst.get_active_material(surface)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.metallic_specular = 0.10
				std.roughness = maxf(std.roughness, 0.82)
				if std.emission_texture == null:
					std.emission_enabled = false
					std.albedo_color = tint if tint != Color.WHITE else Color(0.84, 0.84, 0.84)
				else:
					std.emission_energy_multiplier = 0.80
					if tint != Color.WHITE:
						std.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
						std.emission = tint
						std.emission_energy_multiplier = 0.75
				mesh_inst.set_surface_override_material(surface, std)
