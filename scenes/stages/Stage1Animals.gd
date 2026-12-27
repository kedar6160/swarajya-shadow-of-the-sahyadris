extends Node3D

const AnimalScript = preload("res://scenes/villagers/VillageAnimal.gd")
const ANIMALS: Array[Dictionary] = [
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-17.5, 0, 2.5), "radius": 4.2, "speed": 1.45},
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-6.5, 0, 17.0), "radius": 4.0, "speed": 1.40},
	{"species": AnimalScript.Species.CAT, "pos": Vector3(6.5, 0, 9.2), "radius": 2.6, "speed": 0.90},
	{"species": AnimalScript.Species.COW, "pos": Vector3(12.0, 0, 21.5), "radius": 3.0, "speed": 0.55},
	{"species": AnimalScript.Species.BULL, "pos": Vector3(22.0, 0, 21.0), "radius": 2.8, "speed": 0.50},
]
const WILDLIFE: Array[Dictionary] = [
	{"species": AnimalScript.Species.HORSE, "pos": Vector3(-11.5, 0, -15.5), "radius": 0.0, "speed": 0.0, "yaw": -35.0},
	{"species": AnimalScript.Species.PEACOCK, "pos": Vector3(31.0, 0, -8.0), "radius": 2.2, "speed": 0.65, "yaw": -90.0},
	{"species": AnimalScript.Species.BOAR, "pos": Vector3(172.0, 0, 10.0), "radius": 6.0, "speed": 1.35},
	{"species": AnimalScript.Species.FOX, "pos": Vector3(195.0, 0, -24.0), "radius": 7.5, "speed": 1.65},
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
