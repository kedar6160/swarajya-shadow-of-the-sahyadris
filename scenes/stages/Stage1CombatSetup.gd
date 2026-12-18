extends Node3D

const GUARD_SCENE: PackedScene = preload("res://scenes/enemies/Guard.tscn")
const ALLY_W1_SCENE: PackedScene = preload("res://scenes/enemies/SoldierAllyW1.tscn")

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
	var positions: Array[Vector3] = [Vector3(-12, 0, -6), Vector3(-3, 0, -8)]
	var models: Array[String] = [
		"res://assets/characters/soldier_h1/base_basic_pbr.fbx",
		"res://assets/characters/soldier_h2/base_basic_pbr.fbx",
	]
	for index: int in range(positions.size()):
		var guard: GuardAI = GUARD_SCENE.instantiate() as GuardAI
		var visual: PlayerModelLoader = guard.get_node("Visual") as PlayerModelLoader
		visual.model_stage_1 = models[index]
		visual.model_fort = models[index]
		visual.model_tint = Color.WHITE
		var equip: EquipmentComponent = guard.get_node_or_null("EquipmentComponent") as EquipmentComponent
		if equip != null:
			equip.initial_weapon = &"talwar" if index == 0 else &""
		guard.position = positions[index]
		guard.rotation.y = 0.0
		guard.patrol_points = [
			positions[index] + Vector3(-2.0, 0, -2.0),
			positions[index] + Vector3(2.0, 0, 2.0),
		]
		add_child(guard)
	var ally: GuardAI = ALLY_W1_SCENE.instantiate() as GuardAI
	ally.position = Vector3(4.0, 0.0, 3.0)
	ally.patrol_points = [Vector3(4.0, 0.0, 3.0), Vector3(6.5, 0.0, 1.5)]
	add_child(ally)
	var commander: GuardAI = ALLY_W1_SCENE.instantiate() as GuardAI
	var cmd_visual: PlayerModelLoader = commander.get_node("Visual") as PlayerModelLoader
	cmd_visual.model_stage_1 = "res://assets/characters/high_rank_male_w1/base_basic_pbr.fbx"
	cmd_visual.model_fort = cmd_visual.model_stage_1
	cmd_visual.model_tint = Color.WHITE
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
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.18, 0.29, 0.12)
	material.roughness = 1.0
	for index: int in range(18):
		var blade := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.12, 0.8 + float(index % 3) * 0.18, 0.12)
		mesh.material = material
		blade.mesh = mesh
		blade.position = Vector3(cos(float(index) * 2.4) * 2.3, 0.5, sin(float(index) * 2.4) * 2.3)
		blade.rotation.z = 0.12 * float(index % 3)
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
