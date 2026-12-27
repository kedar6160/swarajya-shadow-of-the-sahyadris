class_name VillageAnimal
extends CharacterBody3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
enum Species { DOG, CAT, COW }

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
	collision_layer = 2
	collision_mask = 1
	_add_collider()
	if not _try_load_external():
		_build_placeholder()
	_pause_time = randf_range(0.4, 2.0)
	_animal_audio = AudioBank.make_player_3d(self, "AnimalAudio", 15.0, -6.0)
	_call_timer = randf_range(3.0, 8.0)


func _add_collider() -> void:
	var col := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(0.45, 0.45, 0.75) if species == Species.DOG else (Vector3(0.3, 0.3, 0.5) if species == Species.CAT else Vector3(0.95, 1.25, 1.9))
	col.shape = sh
	col.position.y = sh.size.y * 0.5
	add_child(col)


func _try_load_external() -> bool:
	var stem: String = "dog" if species == Species.DOG else ("cat" if species == Species.CAT else "cow")
	display_name = "Village Dog" if species == Species.DOG else ("Village Cat" if species == Species.CAT else "Village Bullock")
	for ext: String in [".fbx", ".glb"]:
		var path: String = model_directory + stem + ext
		if ResourceLoader.exists(path):
			var packed: PackedScene = load(path) as PackedScene
			if packed != null:
				_model_anchor = packed.instantiate() as Node3D
				if _model_anchor != null:
					add_child(_model_anchor)
					_ext_player = _model_anchor.find_child("AnimationPlayer", true, false) as AnimationPlayer
					return true
	return false


func _build_placeholder() -> void:
	_model_anchor = Node3D.new(); _model_anchor.name = "ModelAnchor"; add_child(_model_anchor)
	var coat: Color = Color(0.54, 0.36, 0.20) if species == Species.DOG else (Color(0.72, 0.44, 0.22) if species == Species.CAT else Color(0.84, 0.80, 0.72))
	var mat := StandardMaterial3D.new(); mat.albedo_color = coat; mat.roughness = 0.88
	var leg_h: float = 0.24 if species == Species.DOG else (0.14 if species == Species.CAT else 0.58)
	var torso_sz: Vector3 = Vector3(0.24, 0.24, 0.58) if species == Species.DOG else (Vector3(0.16, 0.16, 0.38) if species == Species.CAT else Vector3(0.68, 0.66, 1.45))
	var torso := _part(torso_sz, Vector3(0, leg_h + torso_sz.y * 0.5, 0), mat)
	_model_anchor.add_child(torso)
	_head_pivot = Node3D.new(); _head_pivot.position = Vector3(0, leg_h + torso_sz.y * 0.8, -torso_sz.z * 0.52)
	_model_anchor.add_child(_head_pivot)
	var h_sz: Vector3 = torso_sz * Vector3(0.72, 0.72, 0.36)
	_head_pivot.add_child(_part(h_sz, Vector3(0, 0.04, -h_sz.z * 0.4), mat))
	if species == Species.COW:
		var horn_mat := StandardMaterial3D.new(); horn_mat.albedo_color = Color(0.92, 0.90, 0.84); horn_mat.roughness = 0.6
		for s: int in [-1, 1]: _head_pivot.add_child(_part(Vector3(0.06, 0.22, 0.06), Vector3(s * 0.22, 0.24, -0.1), horn_mat))
	_tail_pivot = Node3D.new(); _tail_pivot.position = Vector3(0, leg_h + torso_sz.y * 0.7, torso_sz.z * 0.5)
	_model_anchor.add_child(_tail_pivot)
	_tail_pivot.add_child(_part(Vector3(0.06, 0.06, torso_sz.z * 0.55), Vector3(0, 0.06, torso_sz.z * 0.25), mat))
	var leg_thick: float = 0.07 if species == Species.DOG else (0.045 if species == Species.CAT else 0.14)
	for lx: float in [-torso_sz.x * 0.36, torso_sz.x * 0.36]:
		for lz: float in [-torso_sz.z * 0.36, torso_sz.z * 0.36]:
			var lp := Node3D.new(); lp.position = Vector3(lx, leg_h, lz); _model_anchor.add_child(lp)
			lp.add_child(_part(Vector3(leg_thick, leg_h, leg_thick), Vector3(0, -leg_h * 0.5, 0), mat))
			_legs.append(lp)


func _part(sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz; bm.material = mat
	mi.mesh = bm; mi.position = pos; return mi


func _physics_process(delta: float) -> void:
	_call_timer -= delta
	if _call_timer <= 0.0:
		_call_timer = randf_range(4.5, 9.5)
		var stem: String = "animals/dog_bark" if species == Species.DOG else ("animals/cat_meow" if species == Species.CAT else "animals/cow_moo")
		AudioBank.play_3d(_animal_audio, PackedStringArray([stem]), 0.10)
	_walk_phase += delta * (7.0 if velocity.length() > 0.1 else 2.5)
	if is_instance_valid(_tail_pivot):
		_tail_pivot.rotation.y = sin(_walk_phase * (2.5 if species == Species.DOG else 1.2)) * 0.45
	if _pause_time > 0.0:
		_pause_time -= delta
		velocity = Vector3.ZERO
		if is_instance_valid(_head_pivot):
			_head_pivot.rotation.x = sin(_walk_phase * 0.7) * (0.45 if species == Species.COW else 0.12)
		_animate_legs(0.0)
		_play_ext("idle")
		return
	var offset: Vector3 = _target - global_position; offset.y = 0.0
	if offset.length() < 0.35:
		_pause_time = randf_range(1.8, 4.2)
		_target = _origin + Vector3(randf_range(-roam_radius, roam_radius), 0.0, randf_range(-roam_radius, roam_radius))
		return
	var dir: Vector3 = offset.normalized()
	velocity = Vector3(dir.x * move_speed, 0.0, dir.z * move_speed)
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(5.0 * delta, 0.0, 1.0))
	if is_instance_valid(_head_pivot): _head_pivot.rotation.x = 0.0
	_animate_legs(sin(_walk_phase) * 0.4)
	_play_ext("walk")
	move_and_slide()
	if terrain_data != null:
		var h: float = terrain_data.call("get_height", global_position)
		if is_finite(h): global_position.y = h + 0.02


func _animate_legs(swing: float) -> void:
	for i: int in range(_legs.size()):
		if is_instance_valid(_legs[i]): _legs[i].rotation.x = swing if (i == 0 or i == 3) else -swing


func _play_ext(clip: StringName) -> void:
	if is_instance_valid(_ext_player) and _ext_player.has_animation(clip) and _ext_player.current_animation != clip:
		_ext_player.play(clip)
