extends Node

@export var attack_range: float = 2.0

var is_attacking: bool = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("attack_light") and not is_attacking:
		_perform_light_attack()
	elif event.is_action_pressed("parry_block"):
		Events.context_prompt_changed.emit("Deflect Parry")
	elif event.is_action_released("parry_block"):
		Events.context_prompt_changed.emit("")


func _perform_light_attack() -> void:
	is_attacking = true
	await get_tree().create_timer(0.35).timeout
	is_attacking = false
