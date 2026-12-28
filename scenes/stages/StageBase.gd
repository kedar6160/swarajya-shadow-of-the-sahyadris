extends Node3D

@export var stage_id: StringName = &"stage1"
@export var objective_text: String = "Explore the area"
@export var stage_tone: Color = Color(0.35, 0.48, 0.32)

const PLAYER_SCENE: PackedScene = preload("res://scenes/player/Player.tscn")
const HUD_SCENE: PackedScene = preload("res://ui/HUD.tscn")

var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var sky_material: ProceduralSkyMaterial

func _ready() -> void:
	GameManager.current_stage = stage_id
	_create_world()
	_create_player()
	_create_hud()
	Events.objective_changed.emit(objective_text)
	Events.context_prompt_changed.emit("")


func _create_world() -> void:
	var environment := WorldEnvironment.new()
	environment.name = "WorldEnvironment"
	var env := Environment.new()
	if stage_id == &"stage1":
		sky_material = ProceduralSkyMaterial.new()
		sky_material.sky_top_color = Color(0.32, 0.42, 0.50)
		sky_material.sky_horizon_color = Color(0.58, 0.64, 0.66)
		sky_material.ground_bottom_color = Color(0.18, 0.20, 0.16)
		sky_material.ground_horizon_color = Color(0.36, 0.40, 0.38)
		sky_material.energy_multiplier = 0.90
		var sky := Sky.new()
		sky.sky_material = sky_material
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
	world_env = environment
	add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 1.25 if stage_id == &"stage1" else 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	sun.light_color = Color(0.95, 0.96, 0.94) if stage_id == &"stage1" else Color.WHITE
	sun_light = sun
	add_child(sun)
	var terrain: Node = get_node_or_null("Terrain3D")
	if terrain != null:
		terrain.set("light_target", sun)
		return
	var ground_body := StaticBody3D.new()
	var ground_shape := CollisionShape3D.new()
	var ground_shape_resource := BoxShape3D.new()
	ground_shape_resource.size = Vector3(120.0, 1.0, 120.0)
	ground_shape.shape = ground_shape_resource; ground_shape.position.y = -0.5
	ground_body.add_child(ground_shape)
	var ground_mesh_instance := MeshInstance3D.new()
	var ground_mesh := BoxMesh.new()
	ground_mesh.size = Vector3(120.0, 1.0, 120.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color(0.68, 0.64, 0.58) if stage_id == &"stage1" else stage_tone
	ground_material.roughness = 1.0; ground_material.metallic_specular = 0.0
	ground_mesh.material = ground_material; ground_mesh_instance.mesh = ground_mesh
	ground_mesh_instance.position.y = -0.5
	ground_body.add_child(ground_mesh_instance); add_child(ground_body)
func _create_player() -> void:
	var player: CharacterBody3D = PLAYER_SCENE.instantiate()
	var terrain: Node = get_node_or_null("Terrain3D")
	var spawn: Marker3D = get_node_or_null("Anchors/PlayerSpawn") as Marker3D
	player.position = to_local(spawn.global_position) + Vector3.UP * 0.05 if spawn != null else Vector3(0.0, 1.0, 8.0)
	player.add_to_group("player")
	add_child(player)
	if terrain != null:
		terrain.set("collision_target", player); terrain.set("clipmap_target", player)
		if stage_id == &"stage1":
			player.add_child(preload("res://scenes/stages/Stage1MapBoundary.gd").new())
	var ss: Node = get_node_or_null("/root/SaveSystem")
	if ss != null:
		ss.call_deferred("apply_pending_restore", self)
func _create_hud() -> void:
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)
