extends CharacterBody3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
signal hunted(animal: Node)

@export var species_name: String = "Wild Boar"
@export var model_path: String = "res://assets/characters/animals/boar/npcBoar.fbx"
@export var model_scale: float = 0.72
@export var max_hp: float = 65.0
@export var attack_damage: float = 12.0
@export var move_speed: float = 3.2
@export var aggro_range: float = 12.0
@export var skittish: bool = false

var display_name: String = "Wild Boar"
var terrain_data: Object
var _origin: Vector3
var _target: Vector3
var _combat: CombatComponent
var _anim: AnimationPlayer
var _anchor: Node3D
var _player: Node3D
var _dead: bool = false
var _atk_cd: float = 0.0
var _pause_t: float = 0.0


func _ready() -> void:
	_origin = global_position; _target = _origin
	display_name = species_name
	collision_layer = 2; collision_mask = 1
	add_to_group("combatant"); add_to_group("team_E"); add_to_group("wildlife"); add_to_group("wild_target")
	var col := CollisionShape3D.new(); var bx := BoxShape3D.new()
	bx.size = Vector3(0.7, 0.85, 1.25); col.shape = bx; col.position.y = 0.45; add_child(col)
	_combat = CombatComponent.new(); _combat.name = "CombatComponent"
	_combat.allegiance = "E"; _combat.faction = 1; _combat.weapon_drawn = true
	_combat.max_health = max_hp; _combat.light_damage = attack_damage; _combat.attack_range = 2.0
	_combat.display_name = species_name; _combat.defeated.connect(_die)
	add_child(_combat)
	_spawn_model()
	var lbl := Label3D.new(); lbl.text = species_name; lbl.position.y = 1.35; lbl.font_size = 22
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
	lbl.modulate = Color(1.0, 0.55, 0.35); add_child(lbl)


func _spawn_model() -> void:
	if not ResourceLoader.exists(model_path): return
	var ps: PackedScene = load(model_path) as PackedScene
	if ps == null: return
	_anchor = ps.instantiate() as Node3D
	if _anchor == null: return
	_anchor.scale = Vector3.ONE * model_scale
	add_child(_anchor)
	_anim = _anchor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var min_y: float = 1e9
	for n: Node in _anchor.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null: continue
		var xf: Transform3D = global_transform.affine_inverse() * mi.global_transform
		var a: AABB = mi.mesh.get_aabb()
		for i: int in 8: min_y = minf(min_y, (xf * a.get_endpoint(i)).y)
	if min_y < 1e8 and absf(min_y) > 0.02: _anchor.position.y -= min_y


func _physics_process(delta: float) -> void:
	if _dead: return
	_atk_cd = maxf(0.0, _atk_cd - delta)
	if not is_instance_valid(_player): _player = get_tree().get_first_node_in_group("player") as Node3D
	var goal: Vector3 = _target; var spd: float = move_speed * 0.48
	if is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= aggro_range:
		var d: float = global_position.distance_to(_player.global_position)
		if skittish and _combat.health < max_hp * 0.75:
			goal = global_position + (global_position - _player.global_position).normalized() * 8.0
			spd = move_speed * 1.15
		elif d <= 1.95:
			velocity = Vector3.ZERO; _play_clip(true)
			if _atk_cd <= 0.0:
				_atk_cd = 1.8
				var pc: CombatComponent = _player.get_node_or_null("CombatComponent") as CombatComponent
				if pc != null: _combat.attack_target(pc)
			return
		else:
			goal = _player.global_position; spd = move_speed
	elif _pause_t > 0.0:
		_pause_t -= delta; velocity = Vector3.ZERO; _play_clip(true); return
	elif global_position.distance_to(_target) < 0.6:
		_pause_t = randf_range(1.6, 3.2)
		_target = _origin + Vector3(randf_range(-5.5, 5.5), 0.0, randf_range(-5.5, 5.5)); return
	var off: Vector3 = goal - global_position; off.y = 0.0
	if off.length() > 0.15:
		var dir: Vector3 = off.normalized()
		velocity = Vector3(dir.x * spd, 0.0, dir.z * spd)
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(5.5 * delta, 0.0, 1.0))
		_play_clip(false); move_and_slide()
		if terrain_data != null:
			var h: float = terrain_data.call("get_height", global_position)
			if is_finite(h): global_position.y = h + 0.02


func _play_clip(is_idle: bool) -> void:
	if not is_instance_valid(_anim): return
	var cands: PackedStringArray = ["idle", "Fox|Fox_Stand"] if is_idle else ["run", "walk", "Fox|Fox_WalkFast_F", "idle"]
	for c: StringName in cands:
		if _anim.has_animation(c):
			var a: Animation = _anim.get_animation(c)
			if a != null and a.loop_mode == Animation.LOOP_NONE: a.loop_mode = Animation.LOOP_LINEAR
			if _anim.current_animation != c: _anim.play(c)
			return


func _die() -> void:
	if _dead: return
	_dead = true; collision_layer = 0; collision_mask = 0
	velocity = Vector3.ZERO; _combat.health = 0.0; _combat.publish_stats()
	remove_from_group("combatant"); set_physics_process(false)
	if is_instance_valid(_anim) and _anim.has_animation(&"death"): _anim.play(&"death")
	elif is_instance_valid(_anchor): _anchor.rotation_degrees.z = 90.0
	var p: Node = get_tree().get_first_node_in_group("player")
	var ms: Node = p.get_node_or_null("MashalSystem") if is_instance_valid(p) else null
	if ms != null: ms.call("add_wood", 1)
	QuestManager.add_coins(10)
	hunted.emit(self)
