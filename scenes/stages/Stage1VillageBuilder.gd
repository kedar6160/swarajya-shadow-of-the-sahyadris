extends Node3D

var _data: Object
var _stone: StandardMaterial3D
var _plaster: StandardMaterial3D
var _roof: StandardMaterial3D
var _wood: StandardMaterial3D


func _ready() -> void:
	_data = get_parent().get_node("Terrain3D").get("data")
	_stone = _material(Color(0.35, 0.34, 0.30))
	_plaster = _material(Color(0.60, 0.53, 0.40))
	_roof = _material(Color(0.30, 0.18, 0.14))
	_wood = _material(Color(0.25, 0.16, 0.09))
	_house("PatilsWada", Vector3(-20, 0, -16), Vector2(11, 8))
	_house("Cottage1", Vector3(-24, 0, 0), Vector2(7, 6))
	_house("Cottage2", Vector3(-24, 0, 16), Vector2(7, 6))
	_house("Cottage3", Vector3(12, 0, -20), Vector2(7, 6))
	_house("Cottage4", Vector3(26, 0, -20), Vector2(7, 6))
	_fences()
	_ruin()
	_fort_gate()


func _material(color: Color) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material


func _grounded(parent: Node3D, node_name: String, local_pos: Vector3) -> Node3D:
	var height: float = _data.call("get_height", to_global(local_pos))
	if not is_finite(height):
		push_error("Stage 1 landmark is outside terrain: %s" % node_name)
		return null
	var node: Node3D = Node3D.new()
	node.name = node_name
	parent.add_child(node)
	node.global_position = to_global(local_pos)
	node.global_position.y = height
	return node


func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, angle: float = 0.0) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.position = pos
	body.rotation.z = angle
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = material
	var visual: MeshInstance3D = MeshInstance3D.new()
	visual.mesh = mesh
	body.add_child(visual)
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	var collision: CollisionShape3D = CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _house(node_name: String, position_on_map: Vector3, footprint: Vector2) -> void:
	var house: Node3D = _grounded(self, node_name, position_on_map)
	if house == null:
		return
	var width: float = footprint.x
	var depth: float = footprint.y
	_box(house, Vector3(width, 0.4, depth), Vector3(0, 0.2, 0), _stone)
	_box(house, Vector3(0.35, 3.0, depth), Vector3(-width * 0.5, 1.9, 0), _plaster)
	_box(house, Vector3(0.35, 3.0, depth), Vector3(width * 0.5, 1.9, 0), _plaster)
	_box(house, Vector3(width, 3.0, 0.35), Vector3(0, 1.9, -depth * 0.5), _plaster)
	var panel: float = (width - 1.6) * 0.5
	for side: int in [-1, 1]:
		_box(house, Vector3(panel, 3.0, 0.35), Vector3(side * (0.8 + panel * 0.5), 1.9, depth * 0.5), _plaster)
		_box(house, Vector3(width * 0.58, 0.25, depth + 1.0), Vector3(side * width * 0.25, 3.7, 0), _roof, -side * deg_to_rad(20.0))
	_box(house, Vector3(1.6, 0.7, 0.35), Vector3(0, 3.05, depth * 0.5), _wood)


func _fences() -> void:
	var fences: Node3D = Node3D.new()
	fences.name = "VillageFences"
	add_child(fences)
	for z: float in [-28.0, 26.0]:
		for x: int in range(-30, 31, 5):
			if x >= -5 and x <= 10:
				continue
			var post: Node3D = _grounded(fences, "FencePost", Vector3(x, 0, z))
			if post != null:
				_box(post, Vector3(0.25, 1.4, 0.25), Vector3(0, 0.7, 0), _wood)
				_box(post, Vector3(4.5, 0.15, 0.15), Vector3(2.5, 0.8, 0), _wood)


func _ruin() -> void:
	var marker: Marker3D = get_parent().get_node("Anchors/RuinsAnchor") as Marker3D
	var ruin: Node3D = _grounded(self, "OldTempleRuin", to_local(marker.global_position))
	if ruin == null:
		return
	_box(ruin, Vector3(9, 0.8, 7), Vector3(0, 0.4, 0), _stone)
	for x: float in [-3.0, 3.0]:
		for z: float in [-2.0, 2.0]:
			var height: float = 2.5 if x == z else 3.5
			_box(ruin, Vector3(0.65, height, 0.65), Vector3(x, 0.8 + height * 0.5, z), _stone)


func _fort_gate() -> void:
	var marker: Marker3D = get_parent().get_node("Anchors/FortGate") as Marker3D
	var gate: Node3D = _grounded(self, "FortBoundary", to_local(marker.global_position))
	if gate == null:
		return
	for side: int in [-1, 1]:
		_box(gate, Vector3(12, 6, 1.5), Vector3(side * 9.0, 3, 0), _stone)
		_box(gate, Vector3(2, 7, 2), Vector3(side * 3.5, 3.5, 0), _stone)
