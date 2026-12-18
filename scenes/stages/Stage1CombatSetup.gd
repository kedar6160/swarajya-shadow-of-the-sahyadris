extends Node3D

const GUARD_SCENE: PackedScene = preload("res://scenes/enemies/Guard.tscn")
const ALLY_W1_SCENE: PackedScene = preload("res://scenes/enemies/SoldierAllyW1.tscn")
const ALLY_W2_SCENE: PackedScene = preload("res://scenes/enemies/SoldierAllyW2.tscn")

var _anvil: Area3D
var _anvil_claimed: bool = false
var _player: CharacterBody3D


func _ready() -> void:
	_create_navigation_region()
	_create_guards()
	_create_tall_grass(Vector3(-1.0, 0.1, -17.0))
	_create_tall_grass(Vector3(5.0, 0.1, -29.0))
	_create_anvil()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as CharacterBody3D
		if not is_instance_valid(_player):
			return
	var available_guard: GuardAI
	for node: Node in get_tree().get_nodes_in_group("guards"):
		var guard: GuardAI = node as GuardAI
		if guard.can_player_takedown(_player):
			available_guard = guard
			break
	if is_instance_valid(available_guard):
		Events.context_prompt_changed.emit("[E] Silent Takedown")
		if Input.is_action_just_pressed("interact_takedown"):
			available_guard.perform_takedown()
		return
	if not _anvil_claimed and _player.global_position.distance_to(_anvil.global_position) < 2.5:
		Events.context_prompt_changed.emit("[E] Reclaim Father's Anvil")
		if Input.is_action_just_pressed("interact_takedown"):
			_anvil_claimed = true
			_anvil.visible = false
			Events.context_prompt_changed.emit("ANVIL RECOVERED")
			Events.objective_changed.emit("Climb the basalt ledge toward Torna foothills")
		return
	var cliff: Node3D = get_tree().get_first_node_in_group("climbable_ledge") as Node3D
	if is_instance_valid(cliff) and _player.global_position.distance_to(cliff.global_position) < 6.0:
		Events.context_prompt_changed.emit("Hold [X] to Climb Ledge")
	else:
		Events.context_prompt_changed.emit("")


func _create_navigation_region() -> void:
	var region := NavigationRegion3D.new()
	var navigation_mesh := NavigationMesh.new()
	navigation_mesh.vertices = PackedVector3Array([
		Vector3(-60, 0, -60), Vector3(60, 0, -60),
		Vector3(60, 0, 60), Vector3(-60, 0, 60)
	])
	navigation_mesh.add_polygon(PackedInt32Array([0, 1, 2, 3]))
	region.navigation_mesh = navigation_mesh
	add_child(region)


func _create_guards() -> void:
	var configs: Array[Dictionary] = [
		{"id": "EM_GRD_R0_01", "model": "res://assets/characters/EM_GRD_R1_V1/base_basic_pbr.fbx", "pos": Vector3(-12, 0, -6), "weapon": &"talwar"},
		{"id": "EM_INF_R1_01", "model": "res://assets/characters/EM_GRD_R1_V2/base_basic_pbr.fbx", "pos": Vector3(-3, 0, -8), "weapon": &""},
	]
	for cfg: Dictionary in configs:
		var guard: GuardAI = GUARD_SCENE.instantiate() as GuardAI
		guard.npc_id = String(cfg["id"])
		var visual: PlayerModelLoader = guard.get_node("Visual") as PlayerModelLoader
		visual.model_stage_1 = String(cfg["model"])
		visual.model_fort = visual.model_stage_1
		visual.model_tint = Color.WHITE
		var equip: EquipmentComponent = guard.get_node_or_null("EquipmentComponent") as EquipmentComponent
		if equip != null: equip.initial_weapon = cfg["weapon"] as StringName
		var pos: Vector3 = cfg["pos"] as Vector3
		guard.position = pos
		guard.patrol_points = [pos + Vector3(-2.0, 0, -2.0), pos + Vector3(2.0, 0, 2.0)]
		add_child(guard)
	var ally: GuardAI = ALLY_W1_SCENE.instantiate() as GuardAI
	ally.npc_id = "FM_INF_R0_01"
	ally.position = Vector3(4.0, 0.0, 3.0)
	ally.patrol_points = [Vector3(4.0, 0.0, 3.0), Vector3(6.5, 0.0, 1.5)]
	add_child(ally)
	var commander: GuardAI = ALLY_W2_SCENE.instantiate() as GuardAI
	commander.npc_id = "FM_INF_R4_01"
	var cmd_visual: PlayerModelLoader = commander.get_node("Visual") as PlayerModelLoader
	cmd_visual.model_scale = Vector3(1.04, 1.04, 1.04)
	commander.position = Vector3(2.0, 0.0, 1.0)
	commander.patrol_points = [Vector3(2.0, 0.0, 1.0), Vector3(0.0, 0.0, -2.0)]
	add_child(commander)


func _create_tall_grass(position: Vector3) -> void:
	var grass := Area3D.new()
	grass.position = position
	grass.add_to_group("tall_grass")
	grass.collision_layer = 0
	grass.collision_mask = 1
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 3.2
	shape.height = 2.2
	collision.shape = shape
	grass.add_child(collision)
	var mat_dark := StandardMaterial3D.new()
	mat_dark.albedo_color = Color(0.14, 0.27, 0.09); mat_dark.roughness = 0.92; mat_dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mat_mid := StandardMaterial3D.new()
	mat_mid.albedo_color = Color(0.20, 0.34, 0.13); mat_mid.roughness = 0.90; mat_mid.cull_mode = BaseMaterial3D.CULL_DISABLED
	for index: int in range(44):
		var blade := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		var h: float = 0.85 + float(index % 4) * 0.14
		mesh.size = Vector3(0.36, h, 0.04)
		mesh.material = mat_dark if index % 2 == 0 else mat_mid
		blade.mesh = mesh
		var radius: float = sqrt((float(index) + 0.5) / 44.0) * 2.5
		var angle: float = float(index) * 2.39996
		blade.position = Vector3(cos(angle) * radius, h * 0.45, sin(angle) * radius)
		blade.rotation = Vector3(0.18 + 0.06 * float(index % 3), angle, 0.14 * float((index % 3) - 1))
		grass.add_child(blade)
	add_child(grass)


func _create_anvil() -> void:
	_anvil = Area3D.new()
	_anvil.position = Vector3(-8.0, 1.1, -4.0)
	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 2.5
	collision.shape = shape
	_anvil.add_child(collision)
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(1.5, 0.35, 0.55)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.12, 0.12, 0.11)
	material.metallic = 0.85
	material.roughness = 0.38
	mesh.material = material
	mesh_instance.mesh = mesh
	_anvil.add_child(mesh_instance)
	add_child(_anvil)
