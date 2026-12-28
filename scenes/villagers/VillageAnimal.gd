class_name VillageAnimal
extends CharacterBody3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
enum Species { DOG, CAT, COW, BULL, HORSE, BOAR, FOX, PEACOCK, CHICKEN_BROWN, CHICKEN_WHITE, PIG, HORSE_STANDING, PEACOCK_ANIMATED, KOMODO }

const MODEL_PATHS: Dictionary[int, String] = {
	Species.COW: "res://assets/characters/animals/cow/base_basic_pbr.fbx",
	Species.BULL: "res://assets/characters/animals/bull/base_basic_pbr.fbx",
	Species.HORSE: "res://assets/characters/animals/horse_standing/horse_standing.fbx",
	Species.HORSE_STANDING: "res://assets/characters/animals/horse_standing/horse_standing.fbx",
	Species.BOAR: "res://assets/characters/animals/boar/npcBoar.fbx",
	Species.FOX: "res://assets/characters/animals/fox/npcFox.glb",
	Species.PEACOCK: "res://assets/characters/animals/peacock/M_Merak_HM.fbx",
	Species.PEACOCK_ANIMATED: "res://assets/characters/animals/peacock_animated/peacock_animated.glb",
	Species.CHICKEN_BROWN: "res://assets/characters/animals/chicken_brown/chicken.fbx",
	Species.CHICKEN_WHITE: "res://assets/characters/animals/chicken_white/chicken_white.fbx",
	Species.PIG: "res://assets/characters/animals/pig/pig.glb",
	Species.KOMODO: "res://assets/characters/animals/komodo_dragon/komodo_dragon.glb",
}
const MODEL_SCALES: Dictionary[int, float] = {
	Species.COW: 1.0, Species.BULL: 1.15, Species.HORSE: 0.92, Species.HORSE_STANDING: 0.92,
	Species.BOAR: 0.68, Species.FOX: 0.50, Species.PEACOCK: 0.14, Species.PEACOCK_ANIMATED: 1.25,
	Species.CHICKEN_BROWN: 0.015, Species.CHICKEN_WHITE: 46.0, Species.PIG: 0.88, Species.KOMODO: 0.65,
}
const MODEL_YAW: Dictionary[int, float] = {Species.HORSE: 180.0, Species.HORSE_STANDING: 180.0}
const NAMES: Dictionary[int, String] = {
	Species.DOG: "Village Dog", Species.CAT: "Village Cat", Species.COW: "Village Cow",
	Species.BULL: "Village Bull", Species.HORSE: "Maratha Horse", Species.HORSE_STANDING: "Tabela Horse",
	Species.BOAR: "Wild Boar", Species.FOX: "Sahyadri Fox", Species.PEACOCK: "Peacock",
	Species.PEACOCK_ANIMATED: "Peacock", Species.CHICKEN_BROWN: "Farm Hen",
	Species.CHICKEN_WHITE: "White Hen", Species.PIG: "Village Pig", Species.KOMODO: "Sahyadri Monitor",
}

@export var species: Species = Species.DOG
@export var model_directory: String = "res://assets/characters/animals/"
@export var roam_radius: float = 4.0
@export var move_speed: float = 1.2

var display_name: String = "Village Dog"
var terrain_data: Object
var _origin: Vector3
var _target: Vector3
var _pause_time: float = 0.0
var _walk_phase: float = 0.0
var _breath_phase: float = 0.0
var _base_scale: Vector3 = Vector3.ONE
var _model_anchor: Node3D
var _head_pivot: Node3D
var _tail_pivot: Node3D
var _legs: Array[Node3D] = []
var _ext_player: AnimationPlayer
var _animal_audio: AudioStreamPlayer3D
var _call_timer: float = 0.0

func _ready() -> void:
	_origin = global_position
	_target = _origin + Vector3(randf_range(-1.5, 1.5), 0.0, randf_range(-1.5, 1.5))
	collision_layer = 2; collision_mask = 1; add_to_group("animals")
	if species in [Species.HORSE, Species.HORSE_STANDING]: add_to_group("mountable_horse")
	display_name = String(NAMES.get(species, "Animal"))
	_add_collider()
	if not _try_load_external(): _build_placeholder()
	_pause_time = randf_range(0.4, 2.2); _breath_phase = randf_range(0.0, TAU)
	_animal_audio = AudioBank.make_player_3d(self, "AnimalAudio", 15.0, -8.0)
	_call_timer = randf_range(3.5, 8.5)

func _add_collider() -> void:
	var col := CollisionShape3D.new(); var sh := BoxShape3D.new()
	sh.size = Vector3(0.45, 0.45, 0.75) if species == Species.DOG else (Vector3(0.3, 0.3, 0.5) if species == Species.CAT else (Vector3(0.95, 1.25, 1.9) if species in [Species.COW, Species.BULL, Species.HORSE] else Vector3(0.65, 0.75, 1.1)))
	col.shape = sh; col.position.y = sh.size.y * 0.5; add_child(col)

func _try_load_external() -> bool:
	var candidate: String = String(MODEL_PATHS.get(species, ""))
	if candidate.is_empty() or not ResourceLoader.exists(candidate):
		var stem: String = "dog" if species == Species.DOG else ("cat" if species == Species.CAT else "cow")
		for ext: String in [".fbx", ".glb"]:
			if ResourceLoader.exists(model_directory + stem + ext): candidate = model_directory + stem + ext; break
	if candidate.is_empty() or not ResourceLoader.exists(candidate): return false
	var packed: PackedScene = load(candidate) as PackedScene
	if packed == null: return false
	_model_anchor = packed.instantiate() as Node3D
	if _model_anchor == null: return false
	var s: float = float(MODEL_SCALES.get(species, 1.0))
	_base_scale = Vector3(s, s, s); _model_anchor.scale = _base_scale
	_model_anchor.rotation_degrees.y = float(MODEL_YAW.get(species, 0.0))
	if species in [Species.HORSE, Species.HORSE_STANDING]: _model_anchor.position.z = 1.54
	add_child(_model_anchor)
	_polish_materials(_model_anchor)
	_ext_player = _model_anchor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if not is_instance_valid(_ext_player) or species in [Species.PEACOCK, Species.PEACOCK_ANIMATED, Species.CHICKEN_BROWN, Species.PIG, Species.KOMODO]:
		_snap_model_to_floor()
	if not is_instance_valid(_ext_player):
		for sk: Node in _model_anchor.find_children("*", "Skeleton3D", true, false): sk.queue_free()
	return true

func _polish_materials(root_n: Node3D) -> void:
	for node: Node in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null: continue
		for si: int in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(si)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.roughness = maxf(std.roughness, 0.82); std.metallic_specular = 0.12
				mi.set_surface_override_material(si, std)

func _snap_model_to_floor() -> void:
	var min_y: float = 1e9
	for node: Node in _model_anchor.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null: continue
		var xf: Transform3D = global_transform.affine_inverse() * mi.global_transform
		var a: AABB = mi.mesh.get_aabb()
		for i: int in 8: min_y = minf(min_y, (xf * a.get_endpoint(i)).y)
	if min_y < 1e8 and absf(min_y) > 0.02: _model_anchor.position.y -= min_y

func _build_placeholder() -> void:
	_model_anchor = Node3D.new(); _model_anchor.name = "ModelAnchor"; add_child(_model_anchor)
	var coat: Color = Color(0.54, 0.36, 0.20) if species == Species.DOG else (Color(0.72, 0.44, 0.22) if species == Species.CAT else Color(0.84, 0.80, 0.72))
	var mat := StandardMaterial3D.new(); mat.albedo_color = coat; mat.roughness = 0.88
	var leg_h: float = 0.24 if species == Species.DOG else 0.14
	var t_sz: Vector3 = Vector3(0.24, 0.24, 0.58) if species == Species.DOG else Vector3(0.16, 0.16, 0.38)
	_model_anchor.add_child(_part(t_sz, Vector3(0, leg_h + t_sz.y * 0.5, 0), mat))
	_head_pivot = Node3D.new(); _head_pivot.position = Vector3(0, leg_h + t_sz.y * 0.8, -t_sz.z * 0.52); _model_anchor.add_child(_head_pivot)
	var h_sz: Vector3 = t_sz * Vector3(0.72, 0.72, 0.36)
	_head_pivot.add_child(_part(h_sz, Vector3(0, 0.04, -h_sz.z * 0.4), mat))
	_tail_pivot = Node3D.new(); _tail_pivot.position = Vector3(0, leg_h + t_sz.y * 0.7, t_sz.z * 0.5); _model_anchor.add_child(_tail_pivot)
	_tail_pivot.add_child(_part(Vector3(0.06, 0.06, t_sz.z * 0.55), Vector3(0, 0.06, t_sz.z * 0.25), mat))
	var lt: float = 0.07 if species == Species.DOG else 0.045
	for lx: float in [-t_sz.x * 0.36, t_sz.x * 0.36]:
		for lz: float in [-t_sz.z * 0.36, t_sz.z * 0.36]:
			var lp := Node3D.new(); lp.position = Vector3(lx, leg_h, lz); _model_anchor.add_child(lp)
			lp.add_child(_part(Vector3(lt, leg_h, lt), Vector3(0, -leg_h * 0.5, 0), mat)); _legs.append(lp)

func _part(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
	mi.mesh = bm; mi.position = pos; return mi

func _physics_process(delta: float) -> void:
	_call_timer -= delta; _breath_phase += delta * 2.1
	if _call_timer <= 0.0:
		_call_timer = randf_range(5.5, 11.5)
		var stem: String = "animals/dog_bark" if species == Species.DOG else ("animals/cat_meow" if species == Species.CAT else "animals/cow_moo")
		AudioBank.play_3d(_animal_audio, PackedStringArray([stem]), 0.10)
	var moving: bool = velocity.length() > 0.1
	_walk_phase += delta * (7.0 if moving else 2.2)
	if is_instance_valid(_tail_pivot): _tail_pivot.rotation.y = sin(_walk_phase * (2.5 if species == Species.DOG else 1.2)) * 0.45
	if is_instance_valid(_model_anchor) and not is_instance_valid(_ext_player) and species in [Species.COW, Species.BULL]:
		_model_anchor.scale = _base_scale * Vector3(1.0 + 0.018 * sin(_breath_phase), 1.0 - 0.010 * sin(_breath_phase), 1.0 + 0.010 * sin(_breath_phase))
		_model_anchor.rotation.x = sin(_breath_phase * 0.6) * (0.015 if moving else 0.045)
		_model_anchor.rotation.z = sin(_breath_phase * 0.45) * (0.03 if moving else 0.012)
	if roam_radius <= 0.05 or _pause_time > 0.0:
		_pause_time -= delta; velocity = Vector3.ZERO
		if is_instance_valid(_head_pivot): _head_pivot.rotation.x = sin(_walk_phase * 0.7) * 0.12
		_animate_legs(0.0); _play_ext(true); return
	var offset: Vector3 = _target - global_position; offset.y = 0.0
	if offset.length() < 0.35:
		_pause_time = randf_range(2.2, 4.8)
		_target = _origin + Vector3(randf_range(-roam_radius, roam_radius), 0.0, randf_range(-roam_radius, roam_radius)); return
	var dir: Vector3 = offset.normalized()
	var turn_r: float = 2.2 if species in [Species.COW, Species.BULL, Species.HORSE] else 5.0
	velocity = Vector3(dir.x * move_speed, 0.0, dir.z * move_speed)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(turn_r * delta, 0.0, 1.0))
	if is_instance_valid(_head_pivot): _head_pivot.rotation.x = 0.0
	_animate_legs(sin(_walk_phase) * 0.4); _play_ext(false); move_and_slide()
	if terrain_data != null:
		var h: float = terrain_data.call("get_height", global_position)
		if is_finite(h): global_position.y = h + 0.02

func _animate_legs(swing: float) -> void:
	for i: int in range(_legs.size()):
		if is_instance_valid(_legs[i]): _legs[i].rotation.x = swing if (i == 0 or i == 3) else -swing

func _play_ext(is_idle: bool) -> void:
	if not is_instance_valid(_ext_player): return
	var cands: PackedStringArray = ["idle", "Idle", "Horse|Horse_Idle", "Fox|Fox_Stand", "Eat", "Take 001", "Object_0"] if is_idle else ["walk", "Walk", "Horse|Horse_Walk", "Fox|Fox_WalkFast_F", "idle", "Idle", "Take 001", "Object_0"]
	for c: StringName in cands:
		if _ext_player.has_animation(c):
			var anim: Animation = _ext_player.get_animation(c)
			if anim != null and anim.loop_mode == Animation.LOOP_NONE: anim.loop_mode = Animation.LOOP_LINEAR
			if _ext_player.current_animation != c: _ext_player.play(c)
			return


func set_mounted_state(is_mounted: bool, wpos: Vector3 = Vector3.ZERO, yaw_rad: float = 0.0) -> void:
	visible = not is_mounted; collision_layer = 0 if is_mounted else 2; set_physics_process(not is_mounted)
	if not is_mounted and wpos != Vector3.ZERO:
		global_position = wpos; _origin = wpos; _target = wpos; rotation.y = yaw_rad; _pause_time = 2.5
