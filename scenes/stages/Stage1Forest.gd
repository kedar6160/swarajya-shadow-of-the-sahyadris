extends Node3D

const TREE_COUNTS: Array[int] = [28, 8, 28]
const TREE_NAMES: Array[String] = ["Small Tree", "Medium Tree", "Tall Pine"]


func _ready() -> void:
	var terrain: Node = get_parent().get_node("Terrain3D")
	var data: Object = terrain.get("data")
	var assets: Resource = terrain.get("assets") as Resource
	var meshes: Array = assets.get("mesh_list")
	var random: RandomNumberGenerator = RandomNumberGenerator.new()
	random.seed = 1680
	for index: int in range(TREE_COUNTS.size()):
		_add_instances(_find_mesh(meshes, TREE_NAMES[index]), TREE_COUNTS[index], data, random, false)
	_add_instances(_find_mesh(meshes, "Monsoon Grass"), 220, data, random, true)


func _find_mesh(meshes: Array, asset_name: String) -> Mesh:
	for item: Variant in meshes:
		var asset: Resource = item as Resource
		if asset != null and String(asset.get("name")) == asset_name:
			return asset.call("get_mesh", 0) as Mesh
	push_error("Missing Terrain3D vegetation asset: " + asset_name)
	return null


func _add_instances(mesh: Mesh, count: int, data: Object, random: RandomNumberGenerator, grass: bool) -> void:
	if mesh == null:
		push_error("Stage 1 forest is missing a vegetation mesh")
		return
	var transforms: Array[Transform3D] = []
	for attempt: int in range(count * 8):
		if transforms.size() == count:
			break
		var x: float = random.randf_range(115.0, 315.0)
		var z: float = random.randf_range(685.0, 875.0)
		var path_z: float = 796.0 - (x - 88.0) * 0.16
		if absf(z - path_z) < 11.0:
			continue
		var height: float = data.call("get_height", Vector3(x, 0, z))
		var next_height: float = data.call("get_height", Vector3(x + 1.0, 0, z))
		if not is_finite(height) or not is_finite(next_height) or absf(height - next_height) > 0.6:
			continue
		var scale_factor: float = random.randf_range(0.7, 1.2) if grass else random.randf_range(0.75, 1.1)
		var basis: Basis = Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3.ONE * scale_factor)
		transforms.append(Transform3D(basis, to_local(Vector3(x, height, z))))
	if transforms.size() != count:
		push_warning("Only %d of %d forest instances fit the terrain" % [transforms.size(), count])
	var multimesh: MultiMesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = transforms.size()
	for index: int in range(transforms.size()):
		multimesh.set_instance_transform(index, transforms[index])
	var instance: MultiMeshInstance3D = MultiMeshInstance3D.new()
	instance.name = "Grass" if grass else "Trees"
	instance.multimesh = multimesh
	add_child(instance)
