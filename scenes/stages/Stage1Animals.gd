extends Node3D

const AnimalScript = preload("res://scenes/villagers/VillageAnimal.gd")
const ANIMALS: Array[Dictionary] = [
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-17.5, 0, 2.5), "radius": 4.2, "speed": 1.45},
	{"species": AnimalScript.Species.DOG, "pos": Vector3(-6.5, 0, 17.0), "radius": 4.0, "speed": 1.40},
	{"species": AnimalScript.Species.CAT, "pos": Vector3(6.5, 0, 9.2), "radius": 2.6, "speed": 0.90},
	{"species": AnimalScript.Species.COW, "pos": Vector3(12.0, 0, 21.5), "radius": 3.0, "speed": 0.60},
	{"species": AnimalScript.Species.COW, "pos": Vector3(22.0, 0, 21.0), "radius": 3.2, "speed": 0.65},
]


func _ready() -> void:
	var terrain: Node = get_parent().get_node_or_null("Terrain3D")
	var data: Object = terrain.get("data") if terrain != null else null
	for cfg: Dictionary in ANIMALS:
		var animal: CharacterBody3D = AnimalScript.new() as CharacterBody3D
		animal.set("species", cfg["species"])
		animal.set("roam_radius", float(cfg["radius"]))
		animal.set("move_speed", float(cfg["speed"]))
		animal.set("terrain_data", data)
		var local_pos: Vector3 = cfg["pos"] as Vector3
		var h: float = data.call("get_height", to_global(local_pos)) if data != null else 0.0
		local_pos.y = (h - global_position.y + 0.02) if is_finite(h) else 0.02
		animal.position = local_pos
		add_child(animal)
