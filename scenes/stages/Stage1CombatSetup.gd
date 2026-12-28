extends Node3D

const GUARD_SCENE: PackedScene = preload("res://scenes/enemies/Guard.tscn")
const VILLAGE_GUARD: GDScript = preload("res://scenes/stages/Stage1VillageGuard.gd")
const GUARDS: Array[Dictionary] = [
	{"id": "FM_INF_R0_01", "model": "FM_GRD_R1_V1", "pos": Vector3(-2, 0, -24), "yaw": 0.0, "patrol": []},
	{"id": "FM_INF_R4_01", "model": "FM_GRD_R1_V2", "pos": Vector3(40, 0, -20), "yaw": -90.0, "patrol": []},
	{"id": "EM_GRD_R0_01", "model": "EM_GRD_R1_V1", "pos": Vector3(16, 0, 44), "yaw": 45.0, "patrol": [Vector3(10, 0, 20), Vector3(-2, 0, 0), Vector3(6, 0, 8), Vector3(16, 0, 44)]},
	{"id": "EM_INF_R1_01", "model": "EM_GRD_R1_V2", "pos": Vector3(22, 0, 42), "yaw": 90.0, "patrol": [Vector3(12, 0, 6), Vector3(0, 0, 10), Vector3(14, 0, 26), Vector3(22, 0, 42)]},
]


func _ready() -> void:
	var terrain: Node = get_parent().get_node("Terrain3D")
	var data: Object = terrain.get("data")
	for config: Dictionary in GUARDS:
		var guard: GuardAI = GUARD_SCENE.instantiate() as GuardAI
		guard.set_script(VILLAGE_GUARD)
		guard.npc_id = String(config["id"])
		var visual: PlayerModelLoader = guard.get_node("Visual") as PlayerModelLoader
		visual.animation_states = [&"idle", &"look", &"combat_idle", &"walk", &"run", &"attack_1", &"attack_2", &"heavy_combo", &"impact", &"death_1", &"death_2"]
		visual.model_stage_1 = "res://assets/characters/%s/base_basic_pbr.fbx" % String(config["model"])
		visual.model_fort = visual.model_stage_1
		var position_on_map: Vector3 = config["pos"] as Vector3
		var height: float = data.call("get_height", to_global(position_on_map))
		if not is_finite(height):
			push_error("Stage 1 guard is outside the terrain: %s" % guard.npc_id)
			guard.free()
			continue
		position_on_map.y = height - global_position.y + 0.05
		guard.position = position_on_map
		guard.rotation_degrees.y = float(config["yaw"])
		var world_patrol: Array[Vector3] = []
		for p: Vector3 in config["patrol"] as Array:
			world_patrol.append(to_global(p))
		guard.patrol_points = world_patrol
		guard.set("_terrain_data", data)
		add_child(guard)
