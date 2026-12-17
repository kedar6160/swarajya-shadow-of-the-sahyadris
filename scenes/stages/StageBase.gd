extends Node3D

@export var stage_id: StringName = &"stage1"
@export var objective_text: String = "Explore the area"
@export var stage_tone: Color = Color(0.35, 0.48, 0.32)

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/HUD.tscn")

func _ready() -> void:
	GameManager.current_stage = stage_id
	_create_world()
	_create_player()
	_create_hud()
	Events.objective_changed.emit(objective_text)
	Events.context_prompt_changed.emit("")

	if stage_id == &"stage1":
		_create_stage1_features()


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
		environment_resource.tonemap_mode = Environment.TONE_MAPPER_ACES
		environment_resource.glow_enabled = true
		environment_resource.glow_intensity = 0.18
		environment_resource.glow_bloom = 0.06
	environment.environment = environment_resource
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 0.72 if stage_id == &"stage1" else 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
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
	ground_material.albedo_color = Color.WHITE if stage_id == &"stage1" else stage_tone
	ground_material.roughness = 0.92
	if stage_id == &"stage1":
		_apply_pbr_textures(ground_material, "muddy_ground")
		ground_material.uv1_scale = Vector3(36.0, 36.0, 1.0)
	ground_mesh.material = ground_material
	ground_mesh_instance.mesh = ground_mesh
	ground_mesh_instance.position.y = -0.5
	ground_body.add_child(ground_mesh_instance)
	add_child(ground_body)


func _create_player() -> void:
	var player: CharacterBody3D = PLAYER_SCENE.instantiate()
	player.position = Vector3(0.0, 1.0, 8.0)
	player.add_to_group("player")
	add_child(player)


func _create_hud() -> void:
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)


func _create_stage1_features() -> void:
	_create_sloped_trail()
	_create_climbable_cliff()
	_create_fort_silhouette()


func _create_sloped_trail() -> void:
	var trail := StaticBody3D.new()
	trail.position = Vector3(-1.0, 1.4325, -24.375)
	trail.rotation.x = atan(2.94 / 21.0)
	var trail_collision := CollisionShape3D.new()
	var trail_shape := BoxShape3D.new()
	trail_shape.size = Vector3(12.0, 0.6, 24.75)
	trail_collision.shape = trail_shape
	trail.add_child(trail_collision)
	add_child(trail)

	for index in range(8):
		var step := MeshInstance3D.new()
		var height: float = float(index) * 0.42
		step.position = Vector3(-2.0 + float(index % 3), height - 0.3, -12.0 - float(index) * 3.0)
		var mesh := BoxMesh.new()
		mesh.size = Vector3(12.0, 0.6, 4.2)
		var material := StandardMaterial3D.new()
		material.albedo_color = Color.WHITE
		material.roughness = 0.88
		_apply_pbr_textures(material, "muddy_ground")
		material.uv1_scale = Vector3(6.0, 3.0, 1.0)
		mesh.material = material
		step.mesh = mesh
		add_child(step)


func _create_climbable_cliff() -> void:
	var cliff := StaticBody3D.new()
	cliff.position = Vector3(-1.0, 2.5, -38.0)
	cliff.set_meta("ledge", true)
	cliff.add_to_group("climbable_ledge")

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(12.0, 5.0, 2.5)
	collision.shape = shape
	cliff.add_child(collision)

	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = shape.size
	var material := StandardMaterial3D.new()
	material.albedo_color = Color.WHITE
	material.roughness = 0.95
	_apply_pbr_textures(material, "mossy_rock")
	material.uv1_scale = Vector3(6.0, 3.0, 1.0)
	mesh.material = material
	mesh_instance.mesh = mesh
	cliff.add_child(mesh_instance)
	add_child(cliff)
	cliff.set_meta("climb_top_y", cliff.global_position.y + shape.size.y * 0.5)
	cliff.set_meta("climb_depth", shape.size.z)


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
		material.albedo_color = Color.WHITE
		material.roughness = 1.0
		_apply_pbr_textures(material, "mossy_rock")
		material.uv1_scale = Vector3(4.0, 4.0, 1.0)
		mesh.material = material
		mesh_instance.mesh = mesh
		tower.add_child(mesh_instance)
		add_child(tower)


func _apply_pbr_textures(material: StandardMaterial3D, material_set: String) -> void:
	var maps: Dictionary
	match material_set:
		"muddy_ground":
			maps = {
				"albedo": "res://assets/textures/muddy_ground/brown_mud_03_diff_2k.png",
				"normal": "res://assets/textures/muddy_ground/brown_mud_03_nor_gl_2k.png",
				"roughness": "res://assets/textures/muddy_ground/brown_mud_03_rough_2k.png",
			}
		"mossy_rock":
			maps = {
				"albedo": "res://assets/textures/mossy_rock/mossy_rock_diff_2k.jpg",
				"normal": "res://assets/textures/mossy_rock/mossy_rock_nor_gl_2k.png",
				"roughness": "res://assets/textures/mossy_rock/mossy_rock_rough_2k.png",
				"ao": "res://assets/textures/mossy_rock/mossy_rock_ao_2k.jpg",
			}
		_:
			push_warning("Unknown Stage 1 PBR material set: %s" % material_set)
			return
	material.albedo_texture = load(maps["albedo"]) as Texture2D
	material.normal_enabled = true
	material.normal_texture = load(maps["normal"]) as Texture2D
	material.roughness_texture = load(maps["roughness"]) as Texture2D
	if maps.has("ao"):
		material.ao_enabled = true
		material.ao_texture = load(maps["ao"]) as Texture2D
