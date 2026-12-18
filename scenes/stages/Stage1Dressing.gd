extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const TREES: Array[String] = ["bananaTree.fbx", "coconutTree.fbx", "mediumTree.fbx", "smallTree.fbx", "tallPineTree.fbx"]
const VILLAGERS: Array[String] = [
	"res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx",
	"res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx",
	"res://assets/characters/npc_male_1/npcNormalMaleIdle.fbx",
]
const VILLAGER_TINTS: Array[Color] = [
	Color(0.82, 0.62, 0.72),
	Color(0.76, 0.84, 0.72),
	Color(0.72, 0.76, 0.86),
]

func _ready() -> void:
	_place_trees()
	_place_prop("drum_converted.glb", Vector3(-6.0, 0.0, 3.0), 0.0)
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
		_sanitize_tree_materials(tree)
		var side: float = -1.0 if index % 2 == 0 else 1.0
		tree.position = Vector3(side * (9.0 + float(index % 3)), 0.0, 7.0 - float(index) * 4.0)
		tree.rotation.y = float(index) * 1.7
		add_child(tree)

func _sanitize_tree_materials(root_node: Node3D, tint_untextured: bool = true) -> void:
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
				std.metallic_specular = 0.1
				std.roughness = 0.95
				if tint_untextured and std.albedo_texture == null:
					var lower: String = (mesh_inst.name + " " + std.resource_name).to_lower()
					if lower.contains("trunk") or lower.contains("bark") or lower.contains("stem"):
						std.albedo_color = Color(0.26, 0.19, 0.13)
					else:
						std.albedo_color = Color(0.20, 0.34, 0.15)
				mesh_inst.set_surface_override_material(surface, std)

func _place_prop(filename: String, location: Vector3, yaw_degrees: float) -> void:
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
	prop.rotation_degrees.y = yaw_degrees
	add_child(prop)