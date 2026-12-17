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


func _create_world() -> void:
	var environment := WorldEnvironment.new()
	var environment_resource := Environment.new()
	environment_resource.background_mode = Environment.BG_COLOR
	environment_resource.background_color = stage_tone
	environment_resource.fog_enabled = true
	environment_resource.fog_light_color = stage_tone.lightened(0.25)
	environment_resource.fog_density = 0.012
	environment.environment = environment_resource
	add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -28.0, 0.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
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
	add_child(player)


func _create_hud() -> void:
	var hud: CanvasLayer = HUD_SCENE.instantiate()
	add_child(hud)
