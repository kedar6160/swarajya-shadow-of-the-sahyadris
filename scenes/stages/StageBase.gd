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
	var env := Environment.new()
	if stage_id == &"stage1":
		var sky_mat := ProceduralSkyMaterial.new()
		sky_mat.sky_top_color = Color(0.32, 0.42, 0.50)
		sky_mat.sky_horizon_color = Color(0.58, 0.64, 0.66)
		sky_mat.ground_bottom_color = Color(0.18, 0.20, 0.16)
		sky_mat.ground_horizon_color = Color(0.36, 0.40, 0.38)
		sky_mat.energy_multiplier = 0.90
		var sky := Sky.new()
		sky.sky_material = sky_mat
		env.background_mode = Environment.BG_SKY
		env.sky = sky
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.34, 0.40, 0.42)
		env.ambient_light_energy = 0.42
	else:
		env.background_mode = Environment.BG_COLOR
		env.background_color = stage_tone
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = stage_tone
		env.ambient_light_energy = 0.35
	env.fog_enabled = true
	env.fog_light_color = Color(0.45, 0.51, 0.53) if stage_id == &"stage1" else stage_tone.lightened(0.25)
	env.fog_density = 0.005 if stage_id == &"stage1" else 0.010
	env.fog_sky_affect = 0.20
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.adjustment_enabled = true
	env.adjustment_brightness = 1.00
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.05
	environment.environment = env
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 1.25 if stage_id == &"stage1" else 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	sun.light_color = Color(0.95, 0.96, 0.94) if stage_id == &"stage1" else Color.WHITE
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
	ground_material.albedo_color = Color(0.68, 0.64, 0.58) if stage_id == &"stage1" else stage_tone
	ground_material.roughness = 1.0
	ground_material.metallic_specular = 0.0
	if stage_id == &"stage1":
		_apply_pbr_textures(ground_material, "muddy_ground")
		ground_material.roughness = 1.0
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
		material.albedo_color = Color(0.66, 0.62, 0.56)
		material.roughness = 0.98
		material.metallic_specular = 0.0
		_apply_pbr_textures(material, "muddy_ground")
		material.uv1_scale = Vector3(6.0, 3.0, 1.0)
		mesh.material = material
		step.mesh = mesh
		add_child(step)


func _create_climbable_cliff() -> void:
	var shape_size := Vector3(12.0, 5.0, 2.5)
	var cliff: StaticBody3D = _make_pbr_box(Vector3(-1.0, 2.5, -38.0), shape_size, "mossy_rock", Color(0.68, 0.72, 0.65), Vector3(6.0, 3.0, 1.0))
	cliff.set_meta("ledge", true)
	cliff.add_to_group("climbable_ledge")
	cliff.set_meta("climb_top_y", cliff.global_position.y + shape_size.y * 0.5)
	cliff.set_meta("climb_depth", shape_size.z)

func _create_fort_silhouette() -> void:
	_make_pbr_box(Vector3(-1.0, 3.5, -47.0), Vector3(46.0, 8.0, 12.0), "mossy_rock", Color(0.56, 0.60, 0.54), Vector3(14.0, 3.0, 1.0))
	var fort_tops: Array[Vector3] = [
		Vector3(-18.0, 11.5, -53.0), Vector3(-10.0, 13.0, -55.0),
		Vector3(-1.0, 14.2, -56.0), Vector3(8.0, 13.2, -55.0), Vector3(16.0, 11.8, -53.0),
	]
	for top_pos: Vector3 in fort_tops:
		var height: float = top_pos.y + 0.5
		_make_pbr_box(Vector3(top_pos.x, height * 0.5 - 0.5, top_pos.z), Vector3(8.0, height, 6.0), "mossy_rock", Color(0.62, 0.65, 0.59), Vector3(4.0, 6.0, 1.0))

func _make_pbr_box(pos: Vector3, box_size: Vector3, mat_set: String, tint: Color, uv_scale: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = pos
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = box_size
	col.shape = shape
	body.add_child(col)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.98
	mat.metallic_specular = 0.06
	_apply_pbr_textures(mat, mat_set)
	mat.uv1_scale = uv_scale
	mesh.material = mat
	mi.mesh = mesh
	body.add_child(mi)
	add_child(body)
	return body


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
