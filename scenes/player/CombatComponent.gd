class_name CombatComponent
extends Node

signal defeated
signal animation_requested(state_name: StringName)

@export var player_controlled: bool = false
@export var faction: int = 0
@export var max_health: float = 100.0
@export var max_posture: float = 100.0
@export var max_stamina: float = 100.0
@export var attack_range: float = 2.2
@export var light_damage: float = 22.0
@export var sweep_damage: float = 34.0
@export var posture_damage: float = 28.0

var health: float
var posture: float
var stamina: float
var combo_step: int = 0
var weapon_dandpatta: bool = false
var weapon_drawn: bool = true
var blocking: bool = false
var posture_broken: bool = false
var _parry_until: float = 0.0
var _attack_ready_at: float = 0.0
var _combo_reset_at: float = 0.0
var _hitstop_id: int = 0
func _ready() -> void:
	health = max_health
	posture = max_posture
	stamina = max_stamina
	get_parent().add_to_group("combatant")
	publish_stats()
func _unhandled_input(event: InputEvent) -> void:
	if not player_controlled:
		return
	if event.is_action_pressed("weapon_1") or event.is_action_pressed("weapon_3") or event.is_action_pressed("weapon_4") or event.is_action_pressed("weapon_5"):
		weapon_drawn = true
		weapon_dandpatta = false
	elif event.is_action_pressed("weapon_2"):
		weapon_drawn = true
		weapon_dandpatta = true
	elif event.is_action_pressed("weapon_0"):
		weapon_drawn = false
	elif event.is_action_pressed("attack_light"):
		attack()
	elif event.is_action_pressed("attack_heavy"):
		animation_requested.emit(&"heavy_combo")
	elif event.is_action_pressed("attack_punch"):
		animation_requested.emit(&"punch_combo")
	elif event.is_action_pressed("attack_knee"):
		animation_requested.emit(&"knee_fly")
	elif event.is_action_pressed("parry_block"):
		weapon_drawn = true
		weapon_dandpatta = false
		blocking = true
		_parry_until = _now() + 0.25
	elif event.is_action_released("parry_block"):
		blocking = false

func attack() -> void:
	if _now() < _attack_ready_at or health <= 0.0 or posture_broken:
		return
	var sweep: bool = weapon_dandpatta
	if stamina < (28.0 if sweep else 8.0):
		return
	stamina -= 28.0 if sweep else 8.0
	if _now() > _combo_reset_at:
		combo_step = 0
	combo_step = combo_step % 3 + 1
	_combo_reset_at = _now() + 0.9
	animation_requested.emit(_attack_animation())
	_attack_ready_at = _now() + (0.85 if sweep else 0.42)
	var hit_count: int = 0
	for node: Node in get_tree().get_nodes_in_group("combatant"):
		var target: CombatComponent = node.get_node_or_null("CombatComponent") as CombatComponent
		if not is_instance_valid(target) or target == self or target.faction == faction:
			continue
		var target_body: Node3D = target.get_parent() as Node3D
		var owner_body: Node3D = get_parent() as Node3D
		var offset: Vector3 = target_body.global_position - owner_body.global_position
		if offset.length() > (attack_range * 1.7 if sweep else attack_range):
			continue
		var visual: Node3D = owner_body.get_node_or_null("Visual") as Node3D
		var forward_dir: Vector3 = -(visual.global_transform.basis.z if visual != null else owner_body.global_transform.basis.z)
		var facing: float = forward_dir.dot(offset.normalized())
		if not sweep and facing < 0.15:
			continue
		var damage: float = sweep_damage if sweep else light_damage + float(combo_step - 1) * 4.0
		if target.posture_broken:
			damage *= 1.5
		target.receive_attack(self, damage, posture_damage)
		hit_count += 1
		if not sweep and hit_count >= 1:
			break
	publish_stats()

func attack_target(target: CombatComponent) -> void:
	if is_instance_valid(target):
		target.receive_attack(self, light_damage, posture_damage)
func receive_attack(attacker: CombatComponent, damage: float, impact: float) -> void:
	if health <= 0.0 or not is_instance_valid(attacker):
		return
	var forward: Vector3 = -(get_parent() as Node3D).global_transform.basis.z
	var toward_attacker: Vector3 = (
		(attacker.get_parent() as Node3D).global_position - (get_parent() as Node3D).global_position
	).normalized()
	var directional_block: bool = blocking and forward.dot(toward_attacker) > 0.25
	if directional_block and _now() <= _parry_until:
		_spawn_parry_sparks()
		attacker.break_posture()
		attacker.animation_requested.emit(&"impact")
		_trigger_hitstop()
		publish_stats()
		return
	if directional_block:
		damage *= 0.25
		impact *= 0.4
	animation_requested.emit(&"impact")
	health = maxf(health - damage, 0.0)
	posture = maxf(posture - impact, 0.0)
	if posture <= 0.0 and health > 0.0:
		posture_broken = true
	publish_stats()
	if health <= 0.0:
		defeated.emit()
		return
	if posture_broken:
		await get_tree().create_timer(1.6).timeout
		if is_instance_valid(self) and health > 0.0:
			posture = max_posture * 0.5
			posture_broken = false
			publish_stats()

func break_posture() -> void:
	if posture_broken:
		return
	posture = 0.0
	posture_broken = true
	publish_stats()
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(self):
		posture = max_posture * 0.5
		posture_broken = false
		publish_stats()

func _spawn_parry_sparks() -> void:
	var sparks := GPUParticles3D.new()
	sparks.one_shot = true
	sparks.explosiveness = 1.0
	sparks.amount = 18
	sparks.lifetime = 0.24
	var process_material := ParticleProcessMaterial.new()
	process_material.direction = Vector3(0.0, 0.3, -1.0)
	process_material.spread = 65.0
	process_material.initial_velocity_min = 2.5
	process_material.initial_velocity_max = 5.0
	process_material.gravity = Vector3(0.0, -4.0, 0.0)
	sparks.process_material = process_material
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.035
	spark_mesh.height = 0.07
	var spark_material := StandardMaterial3D.new()
	spark_material.albedo_color = Color(1.0, 0.62, 0.12)
	spark_material.emission_enabled = true
	spark_material.emission = Color(1.0, 0.35, 0.04)
	spark_mesh.material = spark_material
	sparks.draw_pass_1 = spark_mesh
	get_tree().current_scene.add_child(sparks)
	sparks.global_position = (get_parent() as Node3D).global_position + Vector3.UP
	sparks.emitting = true
	get_tree().create_timer(0.5).timeout.connect(sparks.queue_free)
func _trigger_hitstop() -> void:
	_hitstop_id += 1
	var id: int = _hitstop_id
	Engine.time_scale = 0.1
	await get_tree().create_timer(0.08, true, false, true).timeout
	if id == _hitstop_id:
		Engine.time_scale = 1.0
func publish_stats() -> void:
	Events.combat_stats_changed.emit(get_parent(), health, posture, stamina)
	if player_controlled:
		Events.health_changed.emit(health, max_health)
		Events.posture_changed.emit(posture, max_posture)
		Events.stamina_changed.emit(stamina, max_stamina)
func sync_stamina(value: float) -> void:
	stamina = clampf(value, 0.0, max_stamina)
	publish_stats()
func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
func _attack_animation() -> StringName:
	if not weapon_drawn:
		return &"punch_combo" if combo_step % 2 == 1 else &"knee_fly"
	match combo_step:
		1: return &"attack_1"
		2: return &"attack_2"
		_: return &"heavy_combo"
