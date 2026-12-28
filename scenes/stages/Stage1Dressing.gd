extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const VILLAGER_SCRIPT: GDScript = preload("res://scenes/stages/Stage1Villager.gd")
const MARKET_LOOP: Array[Vector3] = [
	Vector3(-3, 0, 4), Vector3(3.8, 0, 9.5), Vector3(4.2, 0, 20),
	Vector3(0, 0, -10), Vector3(-10, 0, -6),
]
const VILLAGERS: Array[Dictionary] = [
	{"id": "NM_VIL_R3_01", "model": "NM_VIL_R0_01", "pos": Vector3(-10, 0, -15), "yaw": 160.0, "talk": 0.0, "poses": [&"idle", &"talking", &"look"]},
	{"id": "NM_VIL_R0_02", "model": "NM_VIL_R0_02", "pos": Vector3(-7.5, 0, -14.5), "yaw": -90.0, "talk": 2.0, "wander": true, "poses": [&"idle", &"talking_2", &"praying"]},
	{"id": "NF_VIL_R0_01", "model": "NF_VIL_R0_01", "pos": Vector3(-5, 0, 4), "yaw": -90.0, "talk": 1.0, "wander": true, "poses": [&"idle", &"talking", &"telling_secret"]},
	{"id": "NF_VIL_R0_02", "model": "NF_VIL_R0_02", "pos": Vector3(-3, 0, 4), "yaw": 90.0, "talk": 3.0, "poses": [&"idle", &"praying", &"talking_2"]},
	{"id": "NM_VIL_R0_01", "model": "NM_VIL_R0_01", "pos": Vector3(2.5, 0, 6), "yaw": -90.0, "talk": 2.0, "wander": true, "poses": [&"idle", &"talking", &"happy_walk"]},
	{"id": "NF_VIL_R0_01", "model": "NF_VIL_R0_01", "pos": Vector3(8.3, 0, 9.5), "yaw": -90.0, "talk": 0.5, "vendor": true, "poses": [&"talking", &"idle", &"look"]},
	{"id": "NM_VIL_R0_02", "model": "NM_VIL_R0_02", "pos": Vector3(4.2, 0, 17.0), "wander": true, "offset": 2, "poses": [&"idle", &"talking", &"look"]},
	{"id": "NF_VIL_R0_02", "model": "NF_VIL_R0_02", "pos": Vector3(4.2, 0, 24.5), "wander": true, "offset": 4, "poses": [&"idle", &"telling_secret", &"talking_2"]},
]


func _ready() -> void:
	var terrain: Node = get_parent().get_node("Terrain3D")
	var data: Object = terrain.get("data")
	for config: Dictionary in VILLAGERS:
		var villager: Villager = VILLAGER_SCENE.instantiate() as Villager
		villager.set_script(VILLAGER_SCRIPT)
		villager.npc_id = String(config["id"])
		var mod_name: String = String(config["model"])
		villager.model_path = "res://assets/characters/NM_VIL_R0_01/npcNormalMaleIdle.fbx" if mod_name == "NM_VIL_R0_01" else "res://assets/characters/%s/base_basic_pbr.fbx" % mod_name
		var location: Vector3 = config["pos"] as Vector3
		var height: float = data.call("get_height", to_global(location))
		if not is_finite(height):
			push_error("Stage 1 villager is outside the terrain: %s" % villager.npc_id)
			villager.free()
			continue
		location.y = height - global_position.y + 0.05
		villager.position = location
		villager.behavior = Villager.Behavior.WANDER if bool(config.get("wander", false)) else Villager.Behavior.IDLE
		villager.wander_radius = 6.0
		if config.has("poses"):
			var p_arr: Array[StringName] = []
			for pn: StringName in config["poses"]: p_arr.append(pn)
			villager.idle_states = p_arr
		var wps: Array[Vector3] = []
		var off: int = int(config.get("offset", 0))
		for k: int in range(MARKET_LOOP.size()):
			wps.append(to_global(MARKET_LOOP[(k + off) % MARKET_LOOP.size()]))
		villager.market_waypoints = wps
		villager.set("terrain_data", data)
		villager.set("talk_phase", float(config.get("talk", -1.0)))
		var visual: PlayerModelLoader = villager.get_node("Visual") as PlayerModelLoader
		visual.animation_states = [&"idle", &"look", &"walk", &"talking", &"talking_2", &"telling_secret", &"praying", &"terrified", &"happy_walk", &"impact", &"death_1", &"death_2"]
		visual.rotation_degrees.y = float(config.get("yaw", 0.0))
		if bool(config.get("vendor", false)):
			villager.display_name = "Bhajiwali (Vendor)"
			villager.proximity_lines = PackedStringArray(["Fresh Sahyadri greens and chilies!", "Step up for turmeric and gourds, Ragho!"])
		add_child(villager)
		if bool(config.get("vendor", false)):
			villager.get_node("CombatComponent").set("display_name", "Bhajiwali (Vendor)")
			var lbl := Label3D.new()
			lbl.text = "Bhajiwali (Produce)"; lbl.position.y = 2.4; lbl.font_size = 24
			lbl.modulate = Color(0.58, 0.95, 0.45); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
			villager.add_child(lbl)
