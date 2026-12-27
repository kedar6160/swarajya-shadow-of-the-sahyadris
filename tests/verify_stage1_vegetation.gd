extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var assets: Resource = load("res://assets/terrain/stage1/assets.tres")
	var meshes: Array = assets.get("mesh_list")
	if meshes.size() < 6:
		_fail("Terrain3D is missing vegetation brush assets")
		return
	var names: Array[String] = ["Small Tree", "Medium Tree", "Tall Pine", "Monsoon Grass"]
	for index: int in range(names.size()):
		var asset: Resource = meshes[index + 2] as Resource
		var scene: PackedScene = asset.get("scene_file") as PackedScene
		var mesh: Mesh = asset.call("get_mesh", 0) as Mesh
		if String(asset.get("name")) != names[index] or scene == null or mesh == null or mesh.get_surface_count() == 0:
			_fail("Invalid Terrain3D vegetation brush: %s name=%s scene=%s mesh=%s" % [names[index], asset.get("name"), scene, mesh])
			return
		if mesh.get_aabb().size.y < 0.3:
			_fail("Vegetation brush mesh has invalid dimensions: " + names[index])
			return
		print(names[index], ": ", mesh.get_faces().size() / 3, " triangles")
	print("PASS: terrain tree and grass brush assets")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
