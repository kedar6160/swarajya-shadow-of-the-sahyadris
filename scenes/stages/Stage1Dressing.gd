extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const TREES: Array[String] = ["bananaTree.fbx", "coconutTree.fbx", "mediumTree.fbx", "smallTree.fbx", "tallPineTree.fbx"]
const VILLAGERS: Array[String] = [
	"res://assets/characters/npc_female_1/base_basic_pbr.fbx",
	"res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx",
	"res://assets/characters/npc_old_male_1/base_basic_pbr.fbx",
	"res://assets/characters/npc_sadhu/base_basic_pbr.fbx",
]
const VILLAGER_TINTS: Array[Color] = [
	Color.WHITE,
	Color(0.58, 0.74, 0.52),
	Color.WHITE,
	Color.WHITE,
]

const TREE_GREENS: Array[Color] = [
	Color(0.14, 0.27, 0.11),
	Color(0.18, 0.31, 0.13),
	Color(0.11, 0.23, 0.10),
	Color(0.21, 0.33, 0.14),
]
var _bark_noise: NoiseTexture2D
var _foliage_noise: NoiseTexture2D

func _ready() -> void:
	_init_nature_noises()
	_place_trees()
	_place_prop("drum_converted.glb", Vector3(-6.0, 0.0, 3.0), 0.0, 0.35)
	_place_prop("Small_Cannon.FBX", Vector3(1.0, 5.0, -40.0), 180.0)
	_place_prop("Round_shot.FBX", Vector3(3.0, 5.0, -40.0), 0.0)
	for index: int in range(VILLAGERS.size()):
		var villager: Villager = VILLAGER_SCENE.instantiate() as Villager
		villager.model_path = VILLAGERS[index]
		villager.model_tint = VILLAGER_TINTS[index]
		villager.position = Vector3(-8.0 + index * 3.0, 0.0, 3.0)
		villager.behavior = Villager.Behavior.WANDER if index >= 1 else Villager.Behavior.IDLE
		add_child(villager)

func _place_trees() -> void:
	for index: int in range(10):
		var path: String = "res://assets/environment/nature/" + TREES[index % TREES.size()]
		if not ResourceLoader.exists(path):
			push_warning("Stage 1 tree was not imported: " + path)
			continue
		var packed: PackedScene = load(path) as PackedScene
		if packed == null:
			push_warning("Could not load Stage 1 tree: " + path)
			continue
		var tree: Node3D = packed.instantiate() as Node3D
		_sanitize_tree_materials(tree, true, index)
		var side: float = -1.0 if index % 2 == 0 else 1.0
		tree.position = Vector3(side * (9.0 + float(index % 3)), 0.0, 7.0 - float(index) * 4.0)
		tree.rotation.y = float(index) * 1.7
		add_child(tree)

func _init_nature_noises() -> void:
	var bark := FastNoiseLite.new()
	bark.frequency = 0.08
	_bark_noise = NoiseTexture2D.new()
	_bark_noise.noise = bark
	_bark_noise.as_normal_map = true
	_bark_noise.bump_strength = 4.0
	var leaf := FastNoiseLite.new()
	leaf.frequency = 0.14
	_foliage_noise = NoiseTexture2D.new()
	_foliage_noise.noise = leaf
	_foliage_noise.as_normal_map = true
	_foliage_noise.bump_strength = 2.5

func _sanitize_tree_materials(root_node: Node3D, tint_untextured: bool = true, variant_index: int = 0) -> void:
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var lower_name: String = mesh_inst.name.to_lower()
		if lower_name.begins_with("ucx_") or lower_name.contains("ground"):
			mesh_inst.hide()
			continue
		for surface: int in range(mesh_inst.mesh.get_surface_count()):
			var mat: Material = mesh_inst.get_active_material(surface)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.emission_enabled = false
				std.metallic_specular = 0.12
				var mat_name: String = (mesh_inst.name + " " + std.resource_name).to_lower()
				var is_bark: bool = mat_name.contains("trunk") or mat_name.contains("bark") or mat_name.contains("stem") or mat_name.contains("tree") and not mat_name.contains("leaf") and not mat_name.contains("leaves")
				if std.albedo_texture == null:
					if tint_untextured:
						std.albedo_color = Color(0.22, 0.16, 0.11) if is_bark else TREE_GREENS[variant_index % TREE_GREENS.size()]
						std.roughness = 0.9 if is_bark else 0.75
						std.normal_enabled = true
						std.normal_texture = _bark_noise if is_bark else _foliage_noise
					else:
						std.albedo_color = Color(0.32, 0.20, 0.12)
						std.roughness = 0.85
				else:
					std.roughness = maxf(std.roughness, 0.75)
				mesh_inst.set_surface_override_material(surface, std)

func _place_prop(filename: String, location: Vector3, yaw_degrees: float, prop_scale: float = 1.0) -> void:
	var path: String = "res://assets/environment/props/" + filename
	if not ResourceLoader.exists(path):
		push_warning("Stage 1 prop was not imported: " + path)
		return
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_warning("Could not load Stage 1 prop: " + path)
		return
	var prop: Node3D = packed.instantiate() as Node3D
	_sanitize_tree_materials(prop, false)
	prop.position = location
	prop.scale = Vector3.ONE * prop_scale
	prop.rotation_degrees.y = yaw_degrees
	add_child(prop)