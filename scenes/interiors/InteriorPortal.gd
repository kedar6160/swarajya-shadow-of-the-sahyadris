class_name InteriorPortal
extends Area3D

@export var room_name: String = "Interior"
@export var target_scene: String = ""
@export var prompt_text: String = "[E] Enter"
@export var return_zone: String = "Village"
@export var is_exit: bool = false
@export var exit_offset: Vector3 = Vector3(0.0, 0.0, 1.5)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	add_to_group("interior_portal")
