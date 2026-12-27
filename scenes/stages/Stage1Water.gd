extends Node3D

const WATER_SHADER: Shader = preload("res://scenes/stages/Stage1Water.gdshader")
const LAKE_CENTER: Vector3 = Vector3(460.0, 0.0, 788.0)
const LAKE_HEIGHT: float = 17.1


func _ready() -> void:
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = WATER_SHADER
	var lake: MeshInstance3D = MeshInstance3D.new()
	lake.name = "WaterLake"
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2(40, 30)
	plane.material = material
	lake.mesh = plane
	add_child(lake)
	lake.global_position = Vector3(LAKE_CENTER.x, LAKE_HEIGHT, LAKE_CENTER.z)
	_create_stream(material)


func _create_stream(material: Material) -> void:
	var data: Object = get_parent().get_node("Terrain3D").get("data")
	var surface: SurfaceTool = SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.set_material(material)
	for z: int in range(760, 775):
		var start: float = data.call("get_height", Vector3(460, 0, z))
		var end: float = data.call("get_height", Vector3(460, 0, z + 1))
		if not is_finite(start) or not is_finite(end):
			push_error("The Stage 1 stream crosses missing terrain")
			return
		var a: Vector3 = to_local(Vector3(459.2, maxf(start + 0.1, LAKE_HEIGHT - 0.05), z))
		var b: Vector3 = to_local(Vector3(460.8, maxf(start + 0.1, LAKE_HEIGHT - 0.05), z))
		var c: Vector3 = to_local(Vector3(459.2, maxf(end + 0.1, LAKE_HEIGHT - 0.05), z + 1))
		var d: Vector3 = to_local(Vector3(460.8, maxf(end + 0.1, LAKE_HEIGHT - 0.05), z + 1))
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		for vertex: Vector3 in [a, c, b, b, c, d]:
			surface.set_normal(normal)
			surface.set_uv(Vector2(vertex.x, vertex.z) * 0.1)
			surface.add_vertex(vertex)
	var stream: MeshInstance3D = MeshInstance3D.new()
	stream.name = "Stream"
	stream.mesh = surface.commit()
	add_child(stream)
