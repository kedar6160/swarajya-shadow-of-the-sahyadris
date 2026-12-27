extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const VILLAGER_SCRIPT: GDScript = preload("res://scenes/stages/Stage1Villager.gd")
const KIDS: Array[Dictionary] = [
	{"id": "NF_VIL_R0_01", "name": "Village Girl", "model": "NF_CHD_R0_01", "walk": &"child_walk", "pos": Vector3(-16.0, 0, 5.5), "spd": 1.40, "poses": [&"talking", &"idle", &"praying"], "line": "Come race us around the cottages!"},
	{"id": "NM_VIL_R0_01", "name": "Village Boy", "model": "NM_CHD_R0_01", "walk": &"happy_walk", "pos": Vector3(2.0, 0, 9.5), "spd": 1.48, "poses": [&"talking_2", &"idle", &"silly_dance"], "line": "I want to wield a Talwar like Sardar!"},
	{"id": "NF_VIL_R0_01", "name": "Village Girl", "model": "NF_CHD_R0_01", "walk": &"child_walk", "pos": Vector3(-9.0, 0, -9.0), "spd": 1.35, "poses": [&"telling_secret", &"talking", &"idle"], "line": "Have you visited the temple ruins yet?"},
	{"id": "NM_VIL_R0_01", "name": "Village Boy", "model": "NM_CHD_R0_01", "walk": &"happy_walk", "pos": Vector3(13.5, 0, 4.0), "spd": 1.45, "poses": [&"idle", &"talking_2", &"silly_dance"], "line": "Watch out for the Adilshahi scouts!"},
]


func _ready() -> void:
	call_deferred("_spawn_kids")


func _spawn_kids() -> void:
	var stage: Node = get_tree().current_scene
	if stage == null or stage.get_node_or_null("Terrain3D") == null:
		stage = get_parent().get_parent().get_parent()
	var terrain: Node = stage.get_node_or_null("Terrain3D") if stage != null else null
	var data: Object = terrain.get("data") if terrain != null else null
	var ref: Node3D = stage as Node3D if stage is Node3D else self
	for cfg: Dictionary in KIDS:
		var kid: Villager = VILLAGER_SCENE.instantiate() as Villager
		kid.set_script(VILLAGER_SCRIPT)
		kid.npc_id = String(cfg["id"])
		kid.display_name = String(cfg["name"])
		kid.model_path = "res://assets/characters/%s/base_basic_pbr.fbx" % String(cfg["model"])
		kid.behavior = Villager.Behavior.WANDER
		kid.wander_radius = 5.5
		kid.wander_speed = float(cfg["spd"])
		kid.walk_state = cfg["walk"] as StringName
		kid.proximity_lines = PackedStringArray([String(cfg["line"])])
		var loc: Vector3 = cfg["pos"] as Vector3
		var world_pos: Vector3 = ref.to_global(loc)
		var h: float = data.call("get_height", world_pos) if data != null else world_pos.y
		if data != null and not is_finite(h):
			kid.free(); continue
		world_pos.y = (h if is_finite(h) else world_pos.y) + 0.05
		kid.position = to_local(world_pos)
		kid.idle_states.assign(cfg["poses"])
		kid.set("terrain_data", data)
		var visual: PlayerModelLoader = kid.get_node("Visual") as PlayerModelLoader
		visual.model_scale = Vector3(0.74, 0.74, 0.74)
		visual.position.y = 0.09
		visual.animation_states = [&"idle", &"look", &"walk", &"child_walk", &"happy_walk", &"talking", &"talking_2", &"telling_secret", &"praying", &"terrified", &"silly_dance"]
		add_child(kid)
		kid._origin = kid.global_position
		kid._target = kid._origin + Vector3(2.2, 0.0, 1.5)
