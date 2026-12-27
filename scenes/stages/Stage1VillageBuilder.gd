extends Node3D

const Builder = preload("res://scenes/stages/VillageBuilder.gd")

var _data: Object
var _mats: Dictionary[String, Material] = {}


func _ready() -> void:
	_data = get_parent().get_node("Terrain3D").get("data")
	_mats = {
		"stone": Builder.mat(Color(0.35, 0.34, 0.30)),
		"plaster": Builder.mat(Color(0.62, 0.54, 0.40)),
		"roof": Builder.mat(Color(0.32, 0.18, 0.13)),
		"thatch": Builder.mat(Color(0.46, 0.36, 0.20), 0.95),
		"wood": Builder.mat(Color(0.26, 0.16, 0.09)),
		"water": Builder.mat(Color(0.14, 0.38, 0.48), 0.15, 0.2),
		"sack": Builder.mat(Color(0.58, 0.49, 0.34), 0.94),
	}
	Builder.build_wada(self, _data, self, Vector3(-20, 0, -16), _mats)
	Builder.build_hut(self, _data, self, "Cottage1", Vector3(-26, 0, 2), Vector2(8.5, 7.2), _mats, 90.0)
	Builder.build_hut(self, _data, self, "Cottage2", Vector3(-26, 0, 17), Vector2(8.5, 7.2), _mats, 90.0)
	Builder.build_hut(self, _data, self, "Cottage3", Vector3(12, 0, -21), Vector2(8.5, 7.2), _mats, 0.0)
	Builder.build_hut(self, _data, self, "Cottage4", Vector3(27, 0, -21), Vector2(8.5, 7.2), _mats, 0.0)
	Builder.build_hut(self, _data, self, "Cottage5", Vector3(-11, 0, 20), Vector2(8.0, 6.8), _mats, 180.0)
	Builder.build_hut(self, _data, self, "Cottage6", Vector3(28, 0, 3), Vector2(8.0, 6.8), _mats, -90.0)
	Builder.build_well(self, _data, self, Vector3(-4, 0, -13), _mats)
	Builder.build_bullock_cart(self, _data, self, Vector3(14, 0, 21), _mats, -35.0)
	_fences()
	_ruin()
	_fort_gate()


func _fences() -> void:
	var fences := Node3D.new(); fences.name = "VillageFences"; add_child(fences)
	for z: float in [-28.0, 26.0]:
		for x: int in range(-30, 31, 5):
			if x >= -5 and x <= 10: continue
			var post: Node3D = Builder.grounded(fences, _data, self, "FencePost", Vector3(x, 0, z))
			if post != null:
				Builder.box(post, Vector3(0.25, 1.4, 0.25), Vector3(0, 0.7, 0), _mats["wood"])
				Builder.box(post, Vector3(4.5, 0.15, 0.15), Vector3(2.5, 0.8, 0), _mats["wood"])


func _ruin() -> void:
	var marker: Marker3D = get_parent().get_node("Anchors/RuinsAnchor") as Marker3D
	var ruin: Node3D = Builder.grounded(self, _data, self, "OldTempleRuin", to_local(marker.global_position))
	if ruin == null: return
	Builder.box(ruin, Vector3(11.5, 1.0, 9.0), Vector3(0, 0.5, 0), _mats["stone"])
	for x: float in [-3.8, 3.8]:
		for z: float in [-2.6, 2.6]:
			var h: float = 3.2 if x == z else 4.4
			Builder.box(ruin, Vector3(0.85, h, 0.85), Vector3(x, 1.0 + h * 0.5, z), _mats["stone"])


func _fort_gate() -> void:
	var marker: Marker3D = get_parent().get_node("Anchors/FortGate") as Marker3D
	var gate: Node3D = Builder.grounded(self, _data, self, "FortBoundary", to_local(marker.global_position))
	if gate == null: return
	for side: int in [-1, 1]:
		Builder.box(gate, Vector3(15.0, 7.5, 2.2), Vector3(side * 11.0, 3.75, 0), _mats["stone"])
		Builder.box(gate, Vector3(2.8, 9.0, 2.8), Vector3(side * 4.4, 4.5, 0), _mats["stone"])
