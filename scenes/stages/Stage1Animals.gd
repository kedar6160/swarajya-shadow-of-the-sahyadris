extends Node3D

const AnimalScript = preload("res://scenes/villagers/VillageAnimal.gd")
const ANIMALS: Array[Dictionary] = [
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-17.5, 0, 4.5), "radius": 4.2, "speed": 1.45},
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-6.5, 0, 17.0), "radius": 4.0, "speed": 1.40},
	{"species": AnimalScript.Species.CAT, "pos": Vector3(4.8, 0, 11.2), "radius": 2.6, "speed": 0.90},
	{"species": AnimalScript.Species.COW, "pos": Vector3(-31.0, 0, 38.0), "radius": 2.4, "speed": 0.55},
	{"species": AnimalScript.Species.BULL, "pos": Vector3(-40.0, 0, 38.0), "radius": 2.4, "speed": 0.50},
]
const WILDLIFE: Array[Dictionary] = [
	{"species": AnimalScript.Species.HORSE, "pos": Vector3(-31.0, 0, 28.0), "radius": 1.8, "speed": 0.85, "yaw": 20.0},
	{"species": AnimalScript.Species.PEACOCK, "pos": Vector3(8.5, 0, -13.5), "radius": 2.2, "speed": 0.65, "yaw": -90.0},
	{"species": AnimalScript.Species.BOAR, "pos": Vector3(132.0, 0, 10.0), "radius": 6.0, "speed": 1.35},
	{"species": AnimalScript.Species.FOX, "pos": Vector3(156.0, 0, -24.0), "radius": 7.5, "speed": 1.65},
]
const FARM_FAUNA: Array[Dictionary] = [
	{"species": AnimalScript.Species.CHICKEN_BROWN, "pos": Vector3(-16.0, 0, 58.0), "radius": 3.0, "speed": 0.85},
	{"species": AnimalScript.Species.CHICKEN_WHITE, "pos": Vector3(-12.5, 0, 62.5), "radius": 3.0, "speed": 0.90},
	{"species": AnimalScript.Species.PIG, "pos": Vector3(-28.0, 0, 56.0), "radius": 3.4, "speed": 0.80},
	{"species": AnimalScript.Species.PEACOCK_ANIMATED, "pos": Vector3(346.0, 0, -52.0), "radius": 2.5, "speed": 0.65},
	{"species": AnimalScript.Species.KOMODO, "pos": Vector3(168.0, 0, -18.0), "radius": 5.0, "speed": 1.15},
]


func _ready() -> void:
	var terrain: Node = get_parent().get_node_or_null("Terrain3D")
	var data: Object = terrain.get("data") if terrain != null else null
	for cfg: Dictionary in ANIMALS:
		_spawn_animal(self, cfg, data)
	var wildlife := Node3D.new(); wildlife.name = "Wildlife"
	get_parent().add_child.call_deferred(wildlife)
	for cfg: Dictionary in WILDLIFE:
		_spawn_animal(wildlife, cfg, data)
	var farm_fauna := Node3D.new(); farm_fauna.name = "FarmFauna"
	get_parent().add_child.call_deferred(farm_fauna)
	for cfg: Dictionary in FARM_FAUNA:
		_spawn_animal(farm_fauna, cfg, data)


func _spawn_animal(parent_node: Node3D, cfg: Dictionary, data: Object) -> void:
	var animal: CharacterBody3D = AnimalScript.new() as CharacterBody3D
	animal.set("species", cfg["species"])
	animal.set("roam_radius", float(cfg["radius"]))
	animal.set("move_speed", float(cfg["speed"]))
	animal.set("terrain_data", data)
	var local_pos: Vector3 = cfg["pos"] as Vector3
	var h: float = data.call("get_height", to_global(local_pos)) if data != null else 0.0
	local_pos.y = (h - global_position.y + 0.02) if is_finite(h) else 0.02
	animal.position = local_pos
	animal.rotation_degrees.y = float(cfg.get("yaw", 0.0))
	parent_node.add_child(animal)
	if cfg["species"] == AnimalScript.Species.HORSE:
		var lbl := Label3D.new()
		lbl.text = "Maratha Horse\n[E] Mount Horse"; lbl.position.y = 2.3; lbl.font_size = 24
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
		lbl.modulate = Color(0.95, 0.88, 0.50); animal.add_child(lbl)
