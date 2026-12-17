extends Node3D

@export var stage_id: StringName = &"stage1"
@export var objective_text: String = "Explore the area"
@export var stage_tone: Color = Color(0.35, 0.48, 0.32)

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/HUD.tscn")

var _anvil: Area3D
var _cliff: StaticBody3D
var _anvil_claimed: bool = false
var _stage1_player: CharacterBody3D


func _ready() -> void:
	GameManager.current_stage = stage_id
	_create_world()
	_create_player()
	_create_hud()
	Events.objective_changed.emit(objective_text)
	Events.context_prompt_changed.emit("")

	if stage_id == &"stage1":
		_create_stage1_features()


func _process(_delta: float) -> void:
	if stage_id == &"stage1" and is_instance_valid(_anvil) and is_instance_valid(_stage1_player):
		if is_instance_valid(_cliff):
			var cliff_distance: float = _stage1_player.global_position.distance_to(_cliff.global_position)
			if cliff_distance < 6.0 and _stage1_player.state != 2:
				Events.context_prompt_changed.emit("Hold [X] to Climb Ledge")
		var distance: float = _stage1_player.global_position.distance_to(_anvil.global_position)
		if not _anvil_claimed and distance < 2.5:
			Events.context_prompt_changed.emit("[E] Reclaim Father's Anvil")
			if Input.is_action_just_pressed("interact_takedown"):
				_anvil_claimed = true
				Events.context_prompt_changed.emit("ANVIL RECOVERED")
				Events.objective_changed.emit("Climb the basalt ledge toward Torna foothills")
		elif not _anvil_claimed and not _stage1_player.state == 2:
			Events.context_prompt_changed.emit("")


func _create_world() -> void:
	var environment := WorldEnvironment.new()
	var environment_resource := Environment.new()
	environment_resource.background_mode = Environment.BG_COLOR
	environment_resource.background_color = stage_tone
	environment_resource.fog_enabled = true
	environment_resource.fog_light_color = stage_tone.lightened(0.25)
	environment_resource.fog_density = 0.012
	if stage_id == &"stage1":
		environment_resource.background_color = Color(0.46, 0.54, 0.58)
		environment_resource.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		environment_resource.ambient_light_color = Color(0.58, 0.64, 0.66)
		environment_resource.ambient_light_energy = 0.55
		environment_resource.fog_enabled = true
		environment_resource.fog_light_color = Color(0.52, 0.60, 0.62)
		environment_resource.fog_density = 0.018
		environment_resource.fog_sky_affect = 0.72
		environment_resource.volumetric_fog_enabled = true
		environment_resource.volumetric_fog_density = 0.025
		environment_resource.volumetric_fog_albedo = Color(0.74, 0.78, 0.78)
		environment_resource.volumetric_fog_length = 96.0
	environment.environment = environment_resource
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 0.72 if stage_id == &"stage1" else 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.light_color = Color(0.78, 0.82, 0.82) if stage_id == &"stage1" else Color.WHITE
	add_child(sun)

	var ground_body := StaticBody3D.new()
	var ground_shape := CollisionShape3D.new()
	var ground_shape_resource := BoxShape3D.new()
	ground_shape_resource.size = Vector3(120.0, 1.0, 120.0)
	ground_shape.shape = ground_shape_resource
	ground_shape.position.y = -0.5
	ground_body.add_child(ground_shape)

	var ground_mesh_instance := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(120.0, 1.0, 120.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = stage_tone
	ground_material.roughness = 0.92
	ground_mesh.material = ground_material
	ground_mesh_instance.mesh = ground_mesh
	ground_mesh_instance.position.y = -0.5
	ground_body.add_child(ground_mesh_instance)
	add_child(ground_body)


func _create_player() -> void:
	var player: CharacterBody3D = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.0, 8.0)
	player.add_to_group("player")
	if stage_id == &"stage1":
		_stage1_player = player
	add_child(player)


func _create_hud() -> void:
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)


func _create_stage1_features() -> void:
	_create_sloped_trail()
	_create_climbable_cliff()
	_create_fort_silhouette()
	_create_anvil()


func _create_sloped_trail() -> void:
	for index in range(8):
		var step := StaticBody3D.new()
		var height: float = float(index) * 0.42
		var depth: float = float(index) * 3.0
		step.position = Vector3(-2.0 + float(index % 3), height - 0.35, -12.0 - depth)

		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(12.0, 0.6, 4.2)
		collision.shape = shape
		step.add_child(collision)

		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = shape.size
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.30, 0.28, 0.23)
		material.roughness = 0.88
		mesh.material = material
		mesh_instance.mesh = mesh
		step.add_child(mesh_instance)
		add_child(step)


func _create_climbable_cliff() -> void:
	var cliff := StaticBody3D.new()
	_cliff = cliff
	cliff.position = Vector3(10.0, 4.8, -38.0)
	cliff.set_meta("ledge", true)
	cliff.add_to_group("climbable_ledge")

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(11.0, 5.0, 2.5)
	collision.shape = shape
	cliff.add_child(collision)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.21, 0.20)
	material.roughness = 0.95
	mesh.material = material
	mesh_instance.mesh = mesh
	cliff.add_child(mesh_instance)
	add_child(cliff)


func _create_fort_silhouette() -> void:
	var fort_positions: Array[Vector3] = [
		Vector3(-18.0, 9.0, -52.0),
		Vector3(-10.0, 10.5, -56.0),
		Vector3(-2.0, 11.5, -58.0),
		Vector3(8.0, 10.8, -56.0),
		Vector3(16.0, 9.2, -52.0),
	]
	for position in fort_positions:
		var tower := StaticBody3D.new()
		tower.position = position
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(7.0, 6.0, 5.0)
		collision.shape = shape
		tower.add_child(collision)
		var mesh_instance := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = shape.size
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.34, 0.31, 0.27)
		material.roughness = 1.0
		mesh.material = material
		mesh_instance.mesh = mesh
		tower.add_child(mesh_instance)
		add_child(tower)


func _create_anvil() -> void:
	_anvil = Area3D.new()
	_anvil.position = Vector3(-8.0, 1.1, -4.0)

	var collision := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 2.5
	collision.shape = shape
	_anvil.add_child(collision)

	var anvil_body := MeshInstance3D.new()
	var anvil_mesh := BoxMesh.new()
	anvil_mesh.size = Vector3(1.5, 0.35, 0.55)
	var anvil_material := StandardMaterial3D.new()
	anvil_material.albedo_color = Color(0.12, 0.12, 0.11)
	anvil_material.metallic = 0.85
	anvil_material.roughness = 0.38
	anvil_mesh.material = anvil_material
	anvil_body.mesh = anvil_mesh
	_anvil.add_child(anvil_body)
	add_child(_anvil)
