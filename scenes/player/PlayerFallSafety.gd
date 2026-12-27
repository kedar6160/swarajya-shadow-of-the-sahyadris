extends Node

const MAX_FALL_DISTANCE: float = 10.0

@onready var player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var combat: CombatComponent = $"../CombatComponent"
var fall_start_y: float = NAN


func _physics_process(_delta: float) -> void:
	if combat.health <= 0.0:
		return
	if is_nan(fall_start_y):
		fall_start_y = player.global_position.y
	fall_start_y = maxf(fall_start_y, player.global_position.y)
	if fall_start_y - player.global_position.y > MAX_FALL_DISTANCE:
		defeat()
	elif player.is_on_floor():
		fall_start_y = player.global_position.y


func defeat() -> void:
	if combat.health <= 0.0:
		return
	combat.health = 0.0
	player.remove_from_group("combatant")
	combat.publish_stats()
	combat.defeated.emit()
