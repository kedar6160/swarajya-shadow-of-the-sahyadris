class_name CombatComponent
extends Node

const CombatFeedbackScript = preload("res://scenes/player/CombatFeedback.gd")
const AudioBank = preload("res://scenes/shared/AudioBank.gd")

signal defeated
signal animation_requested(state_name: StringName)

@export var player_controlled: bool = false
@export var faction: int = 0
@export var allegiance: String = "F"
@export var display_name: String = ""
@export var troop_cap: int = 0
@export var invulnerable: bool = false
@export var max_health: float = 100.0
@export var max_posture: float = 100.0
@export var max_stamina: float = 100.0
@export var attack_range: float = 2.5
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
var player_targeted: bool = false
var _parry_until: float = 0.0
var _attack_ready_at: float = 0.0
var _combo_reset_at: float = 0.0
var _hitstop_id: int = 0
func _ready() -> void:
	health = max_health; posture = max_posture; stamina = max_stamina
	var owner_node: Node = get_parent()
	owner_node.add_to_group("combatant")
	if player_controlled: allegiance = "F"; display_name = "Ragho"; weapon_drawn = false; owner_node.add_to_group("team_F")
	publish_stats()
func apply_npc_data(data: Dictionary) -> void:
	allegiance = String(data.get("allegiance", "N"))
	display_name = String(data.get("title", "Rayat"))
	troop_cap = int(data.get("troop_cap", 0))
	max_health = float(data.get("max_hp", max_health))
	health = max_health
	faction = 0 if allegiance == "F" else (1 if allegiance == "E" else 2)
	invulnerable = allegiance == "N" or String(data.get("class", "")) == "VIL"
	weapon_drawn = not invulnerable and allegiance == "E"
	var owner_node: Node = get_parent()
	for grp: String in ["team_F", "team_E", "team_N"]:
		if owner_node.is_in_group(grp): owner_node.remove_from_group(grp)
	owner_node.add_to_group("team_" + allegiance)
func can_damage(target: CombatComponent) -> bool:
	if not is_instance_valid(target) or target == self or target.health <= 0.0 or target.invulnerable:
		return false
	var tgt_node: Node = target.get_parent()
	if target.allegiance == "N" or target.faction == 2 or (is_instance_valid(tgt_node) and tgt_node.is_in_group("team_N")):
		return false
	var my_node: Node = get_parent()
	var my_f: bool = allegiance == "F" or faction == 0 or (is_instance_valid(my_node) and my_node.is_in_group("team_F"))
	var tgt_f: bool = target.allegiance == "F" or target.faction == 0 or (is_instance_valid(tgt_node) and tgt_node.is_in_group("team_F"))
	if my_f and tgt_f:
		return false
	return target.allegiance != allegiance and target.faction != faction
func _unhandled_input(event: InputEvent) -> void:
	if not player_controlled:
		return
	var hm: Node = get_parent().get_node_or_null("HorseMount")
	if hm != null and bool(hm.get("is_mounted")):
		return
	if event.is_action_pressed("attack_punch"):
		animation_requested.emit(&"punch_combo")
	elif event.is_action_pressed("attack_knee"):
		animation_requested.emit(&"knee_fly")
	elif event.is_action_pressed("parry_block"):
		var eq: Node = get_parent().get_node_or_null("EquipmentComponent")
		var unlocked: Array = eq.get("unlocked_weapons") as Array if eq != null else []
		if unlocked.is_empty():
			Events.context_prompt_changed.emit("Unarmed: Speak to Lohar (village ironsmith) for a weapon")
			return
		if eq.get("equipped_weapon") == &"":
			eq.call("equip", unlocked[0])
		weapon_drawn = true
		weapon_dandpatta = eq.get("equipped_weapon") == &"dandpatta"
		blocking = true
		_parry_until = _now() + 0.25
	elif event.is_action_released("parry_block"):
		blocking = false

func attack(heavy: bool = false) -> void:
	if _now() < _attack_ready_at or health <= 0.0 or posture_broken:
		return
	var sweep: bool = weapon_dandpatta or heavy
	if stamina < (24.0 if sweep else 8.0):
		return
	stamina -= 24.0 if sweep else 8.0
	if _now() > _combo_reset_at:
		combo_step = 0
	combo_step = 3 if heavy else (combo_step % 3 + 1)
	_combo_reset_at = _now() + 0.9
	animation_requested.emit(&"heavy_combo" if heavy and weapon_drawn else _attack_animation())
	AudioBank.play_one_shot(get_parent() as Node3D, "CombatSlashAudio", PackedStringArray(["combat/sword_slash", "combat/sword_slash_2"]), 18.0, 0.10)
	_attack_ready_at = _now() + (0.68 if sweep else 0.42)
	var candidates: Array[Dictionary] = []
	var owner_body: Node3D = get_parent() as Node3D
	var visual: Node3D = owner_body.get_node_or_null("Visual") as Node3D
	var forward_dir: Vector3 = -(visual.global_transform.basis.z if visual != null else owner_body.global_transform.basis.z)
	forward_dir.y = 0.0
	for node: Node in get_tree().get_nodes_in_group("combatant"):
		var target: CombatComponent = node.get_node_or_null("CombatComponent") as CombatComponent
		if not can_damage(target): continue
		var target_body: Node3D = target.get_parent() as Node3D
		var offset: Vector3 = target_body.global_position - owner_body.global_position
		offset.y = 0.0
		var dist: float = offset.length()
		if dist > (attack_range * 1.55 if weapon_dandpatta else attack_range): continue
		var facing: float = forward_dir.normalized().dot(offset.normalized()) if dist > 0.05 else 1.0
		if not weapon_dandpatta and facing < -0.2: continue
		candidates.append({"target": target, "dist": dist})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["dist"]) < float(b["dist"]))
	for entry: Dictionary in candidates:
		var target: CombatComponent = entry["target"] as CombatComponent
		var damage: float = sweep_damage if sweep else light_damage + float(combo_step - 1) * 4.0
		var imp: float = posture_damage * (1.45 if sweep else 1.0)
		if target.posture_broken: damage *= 1.5
		target.receive_attack(self, damage, imp)
		if not weapon_dandpatta: break
	publish_stats()

func attack_target(target: CombatComponent) -> void:
	if can_damage(target): target.receive_attack(self, light_damage, posture_damage)
func receive_attack(attacker: CombatComponent, damage: float, impact: float) -> void:
	if health <= 0.0 or invulnerable or not is_instance_valid(attacker) or not attacker.can_damage(self): return
	if attacker.player_controlled:
		for n: Node in get_tree().get_nodes_in_group("combatant"):
			var c: CombatComponent = n.get_node_or_null("CombatComponent") as CombatComponent
			if is_instance_valid(c): c.player_targeted = false
		player_targeted = true
	var body: Node3D = get_parent() as Node3D
	var att_body: Node3D = attacker.get_parent() as Node3D
	var forward: Vector3 = -body.global_transform.basis.z
	var toward_attacker: Vector3 = (att_body.global_position - body.global_position).normalized()
	var directional_block: bool = blocking and forward.dot(toward_attacker) > 0.25
	if directional_block and _now() <= _parry_until:
		CombatFeedbackScript.spawn_parry_sparks(body)
		CombatFeedbackScript.spawn_floating_indicator(body, "PARRY!", Color(1.0, 0.88, 0.25), -toward_attacker, 1.3)
		CombatFeedbackScript.spawn_floating_indicator(att_body, "STAGGERED!", Color(1.0, 0.48, 0.18), toward_attacker, 1.2)
		AudioBank.play_one_shot(body, "CombatParryAudio", PackedStringArray(["combat/parry_clang"]), 18.0, 0.06)
		attacker.break_posture(); attacker.animation_requested.emit(&"impact")
		CombatFeedbackScript.trigger_hitstop(get_tree(), 0.06, 0.08)
		CombatFeedbackScript.pulse_player_shake(get_tree(), 0.14, 0.18)
		publish_stats(); return
	if directional_block: damage *= 0.25; impact *= 0.4
	var is_heavy: bool = impact >= 32.0 or attacker.weapon_dandpatta or attacker.combo_step == 3
	AudioBank.play_one_shot(body, "CombatHitAudio", PackedStringArray(["combat/hit_impact", "combat/hit_impact_2"]), 18.0, 0.10)
	CombatFeedbackScript.on_hit_landed(body, att_body, damage, is_heavy, directional_block, attacker.player_controlled or player_controlled)
	health = maxf(health - damage, 0.0)
	if health < 0.5: health = 0.0
	posture = maxf(posture - impact, 0.0)
	if posture <= 0.0 and health > 0.0 and not posture_broken:
		posture_broken = true
		CombatFeedbackScript.spawn_floating_indicator(body, "STAGGERED!", Color(1.0, 0.45, 0.18), -toward_attacker, 1.18)
	if health <= 0.0:
		body.remove_from_group("combatant"); publish_stats()
		if allegiance == "E" or faction == 1: Events.enemy_defeated.emit(body)
		defeated.emit(); return
	animation_requested.emit(&"impact"); publish_stats()
	if posture_broken:
		await get_tree().create_timer(1.6).timeout
		if is_instance_valid(self) and health > 0.0:
			posture = max_posture * 0.5; posture_broken = false; publish_stats()

func break_posture() -> void:
	if posture_broken: return
	posture = 0.0; posture_broken = true; publish_stats()
	await get_tree().create_timer(2.0).timeout
	if is_instance_valid(self):
		posture = max_posture * 0.5; posture_broken = false; publish_stats()

func publish_stats() -> void:
	Events.combat_stats_changed.emit(get_parent(), health, posture, stamina)
	if player_controlled:
		Events.health_changed.emit(health, max_health)
		Events.posture_changed.emit(posture, max_posture)
		Events.stamina_changed.emit(stamina, max_stamina)
func sync_stamina(value: float) -> void:
	stamina = clampf(value, 0.0, max_stamina); publish_stats()
func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
func _attack_animation() -> StringName:
	if not weapon_drawn: return &"punch_combo" if combo_step % 2 == 1 else &"knee_fly"
	return &"attack_1" if combo_step == 1 else (&"attack_2" if combo_step == 2 else &"heavy_combo")
