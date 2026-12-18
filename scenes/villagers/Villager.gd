class_name Villager
extends CharacterBody3D

const NPCDatabase = preload("res://scenes/shared/NPCDatabase.gd")
enum Behavior { IDLE, WANDER, DANCE }

@export var npc_id: String = "NM_VIL_R0_01"
@export_file("*.fbx", "*.glb") var model_path: String = "res://assets/characters/NM_VIL_R0_01/npcNormalMaleIdle.fbx"
@export var model_tint: Color = Color.WHITE
@export var behavior: Behavior = Behavior.IDLE
@export var wander_radius: float = 2.5
@export var wander_speed: float = 1.3
@onready var visual: PlayerModelLoader = $Visual
@onready var animation_driver: PlayerAnimationDriver = $AnimationTree
@onready var combat: CombatComponent = $CombatComponent
var display_name: String = "Rayat"
var allegiance: String = "N"
var troop_cap: int = 0
var max_hp: float = 60.0
var current_hp: float = 60.0
var _origin: Vector3
var _target: Vector3
var _waiting: float = 0.0
var _dead: bool = false

func _ready() -> void:
	_origin = global_position
	_target = _origin + Vector3(wander_radius, 0.0, 0.0) if behavior == Behavior.WANDER else _origin
	var data: Dictionary = NPCDatabase.get_npc_data(npc_id)
	display_name = String(data["title"])
	allegiance = String(data["allegiance"])
	troop_cap = int(data["troop_cap"])
	max_hp = float(data["max_hp"])
	current_hp = max_hp
	combat.apply_npc_data(data)
	visual.model_stage_1 = model_path
	visual.model_fort = model_path
	visual.model_tint = model_tint
	var player: AnimationPlayer = visual.load_for_stage(&"stage1")
	animation_driver.bind_model(visual.model_instance, player)
	combat.defeated.connect(die)
	if behavior == Behavior.DANCE:
		animation_driver.set_state(&"dance_1")

func _physics_process(delta: float) -> void:
	if _dead: return
	current_hp = combat.health
	combat.stamina = minf(combat.stamina + 6.0 * delta, combat.max_stamina)
	if animation_driver.is_action_playing():
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		return
	if behavior != Behavior.WANDER:
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		if behavior == Behavior.IDLE:
			animation_driver.set_state(&"idle")
		elif behavior == Behavior.DANCE and animation_driver._action_state == &"":
			animation_driver.set_state(&"dance_1")
		return
	if global_position.distance_to(_target) < 0.35:
		_waiting -= delta
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		animation_driver.set_state(&"idle")
		if _waiting <= 0.0:
			_target = _origin + Vector3(randf_range(-wander_radius, wander_radius), 0.0, randf_range(-wander_radius, wander_radius))
			_waiting = randf_range(0.8, 2.0)
		return
	var offset: Vector3 = _target - global_position
	offset.y = 0.0
	if offset.length() > 0.1:
		var direction: Vector3 = offset.normalized()
		velocity = direction * wander_speed
		visual.rotation.y = lerp_angle(visual.rotation.y, atan2(-direction.x, -direction.z), clampf(6.0 * delta, 0.0, 1.0))
		animation_driver.set_speed_scale(clampf(velocity.length() / maxf(wander_speed, 0.1), 0.7, 1.6))
		animation_driver.set_state(&"walk")
	else:
		velocity = Vector3.ZERO
		animation_driver.set_speed_scale(1.0)
		animation_driver.set_state(&"idle")
	move_and_slide()

func die() -> void:
	if _dead:
		return
	_dead = true
	remove_from_group("combatant")
	animation_driver.play_random_death()
	velocity = Vector3.ZERO
	collision_layer = 0
	collision_mask = 0
	$CollisionShape3D.set_deferred("disabled", true)
	combat.health = 0.0
	current_hp = 0.0
	combat.publish_stats()