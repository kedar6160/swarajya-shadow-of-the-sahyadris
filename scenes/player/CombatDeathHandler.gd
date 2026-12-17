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
