extends Node

@onready var body: CharacterBody3D = get_parent() as CharacterBody3D
@onready var combat: CombatComponent = $"../CombatComponent"
@onready var animation_driver: PlayerAnimationDriver = $"../AnimationTree"
@onready var collision: CollisionShape3D = $"../CollisionShape3D"


func _ready() -> void:
	combat.defeated.connect(_on_defeated)


func _on_defeated() -> void:
	animation_driver.play_random_death()
	body.set_physics_process(false)
	body.velocity = Vector3.ZERO
	body.collision_layer = 0
	body.collision_mask = 0
	collision.set_deferred("disabled", true)

static func spawn_parry_sparks(anchor: Node3D) -> void:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree():
		return
	var sparks := GPUParticles3D.new()
	sparks.one_shot = true; sparks.explosiveness = 1.0; sparks.amount = 18; sparks.lifetime = 0.24
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0.0, 0.3, -1.0); pm.spread = 65.0
	pm.initial_velocity_min = 2.5; pm.initial_velocity_max = 5.0; pm.gravity = Vector3(0.0, -4.0, 0.0)
	sparks.process_material = pm
	var sm := SphereMesh.new()
	sm.radius = 0.035; sm.height = 0.07
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.62, 0.12); mat.emission_enabled = true; mat.emission = Color(1.0, 0.35, 0.04)
	sm.material = mat
	sparks.draw_pass_1 = sm
	anchor.get_tree().current_scene.add_child(sparks)
	sparks.global_position = anchor.global_position + Vector3.UP
	sparks.emitting = true
	anchor.get_tree().create_timer(0.5).timeout.connect(sparks.queue_free)
