extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const TREES: Array[String] = ["mediumTree.fbx", "smallTree.fbx", "tallPineTree.fbx"]
const VILLAGER_SPECS: Array[Dictionary] = [
	{"id": "NM_VIL_R3_01", "model": "res://assets/characters/NM_VIL_R0_01/base_basic_pbr.fbx", "pos": Vector3(-7.0, 0.0, 3.0)},
	{"id": "NF_VIL_R0_01", "model": "res://assets/characters/NF_VIL_R0_01/base_basic_pbr.fbx", "pos": Vector3(-3.5, 0.0, 3.5)},
	{"id": "NM_VIL_R0_02", "model": "res://assets/characters/NM_VIL_R0_02/base_basic_pbr.fbx", "pos": Vector3(0.5, 0.0, 3.2)},
]

const TREE_GREENS: Array[Color] = [
	Color(0.18, 0.34, 0.14),
	Color(0.22, 0.38, 0.16),
	Color(0.15, 0.30, 0.13),
	Color(0.25, 0.40, 0.18),
]
var _bark_noise: NoiseTexture2D
var _foliage_noise: NoiseTexture2D

func _ready() -> void:
	_init_nature_noises()
	_place_trees()
	_place_prop("drum_converted.glb", Vector3(-9.5, 0.0, 5.5), 0.0, 0.35)
	_place_prop("Small_Cannon.FBX", Vector3(1.0, 5.0, -40.0), 180.0)
	_place_prop("Round_shot.FBX", Vector3(3.0, 5.0, -40.0), 0.0)
	for spec: Dictionary in VILLAGER_SPECS:
		var villager: Villager = VILLAGER_SCENE.instantiate() as Villager
		villager.npc_id = String(spec["id"])
		villager.model_path = String(spec["model"])
		villager.model_tint = Color.WHITE
		villager.position = spec["pos"] as Vector3
		villager.behavior = Villager.Behavior.WANDER
		villager.wander_speed = 1.3
		villager.wander_radius = 2.8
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
	for extra: Node in root_node.find_children("*", "Light3D", true, false) + root_node.find_children("*", "Camera3D", true, false):
		if extra.get_parent() != null:
			extra.get_parent().remove_child(extra)
		extra.free()
	for node: Node in root_node.find_children("*", "MeshInstance3D", true, false):
		var mesh_inst: MeshInstance3D = node as MeshInstance3D
		if mesh_inst == null or mesh_inst.mesh == null:
			continue
		var lower_name: String = mesh_inst.name.to_lower()
		var aabb: AABB = mesh_inst.get_aabb()
		var is_tree_plane: bool = tint_untextured and (mesh_inst.scale.x > 50.0 or (aabb.size.z < 0.002 and aabb.size.x >= 0.01))
		if lower_name.begins_with("ucx_") or lower_name.contains("ground") or lower_name.contains("plane") or lower_name.contains("floor") or lower_name.contains("base") or is_tree_plane:
			mesh_inst.visible = false
			mesh_inst.hide()
			continue
		for surface: int in range(mesh_inst.mesh.get_surface_count()):
			var mat: Material = mesh_inst.get_active_material(surface)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.emission_enabled = false
				std.metallic_specular = 0.05
				var mat_name: String = (mesh_inst.name + " " + std.resource_name).to_lower()
				var is_bark: bool = mat_name.contains("trunk") or mat_name.contains("bark") or mat_name.contains("stem") or (mat_name.contains("tree") and not mat_name.contains("leaf") and not mat_name.contains("leaves"))
				if std.albedo_texture == null:
					if tint_untextured:
						std.albedo_color = Color(0.26, 0.18, 0.12) if is_bark else TREE_GREENS[variant_index % TREE_GREENS.size()]
						std.roughness = 0.90 if is_bark else 0.78
						std.normal_enabled = true
						std.normal_texture = _bark_noise if is_bark else _foliage_noise
					else:
						std.albedo_color = Color(0.38, 0.28, 0.20)
						std.roughness = 0.85
				else:
					std.albedo_color = Color(0.75, 0.73, 0.70)
					std.roughness = 0.88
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