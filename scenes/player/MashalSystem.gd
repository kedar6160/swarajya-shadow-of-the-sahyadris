class_name MashalSystem
extends Node

const AudioBank = preload("res://scenes/shared/AudioBank.gd")

@export var wood_count: int = 0
var has_mashal: bool = false
var mashal_lit: bool = false
var is_igniting: bool = false

var _player: CharacterBody3D
var _skeleton: Skeleton3D
var _torch_attach: BoneAttachment3D
var _torch_root: Node3D
var _torch_light: OmniLight3D
var _flame_mesh: MeshInstance3D
var _flame_particles: GPUParticles3D
var _fp_rig: Node3D
var _fp_right_arm: Node3D
var _fp_camera: Camera3D
var _tp_camera: Camera3D
var _model_root: Node3D
var _ignite_remaining: float = 0.0


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	call_deferred("_setup")


func _setup() -> void:
	if not is_instance_valid(_player): return
	_model_root = _player.get_node_or_null("Visual") as Node3D
	_tp_camera = _player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	_fp_camera = Camera3D.new(); _fp_camera.name = "FirstPersonCamera"
	_fp_camera.fov = 68.0; _fp_camera.near = 0.04; _fp_camera.far = 500.0
	_fp_camera.current = false
	_player.add_child(_fp_camera)
	_build_fp_rig()
	var skels: Array[Node] = _model_root.find_children("*", "Skeleton3D", true, false) if _model_root != null else []
	if not skels.is_empty():
		_skeleton = skels[0] as Skeleton3D
		var left_bone: String = ""
		for i: int in range(_skeleton.get_bone_count()):
			var b: String = _skeleton.get_bone_name(i)
			if b.to_lower().ends_with("lefthand"): left_bone = b; break
		if not left_bone.is_empty():
			_torch_attach = BoneAttachment3D.new(); _torch_attach.name = "LeftHandAttachment"
			_torch_attach.bone_name = left_bone; _skeleton.add_child(_torch_attach)
			_build_torch(_torch_attach)
	if _torch_root == null and _model_root != null:
		var fb := Node3D.new(); fb.position = Vector3(-0.32, 1.05, -0.25); _model_root.add_child(fb)
		_build_torch(fb)
	Events.wood_count_changed.emit(wood_count)
	Events.mashal_state_changed.emit(mashal_lit, wood_count)


func _build_torch(parent_node: Node3D) -> void:
	_torch_root = Node3D.new(); _torch_root.name = "Mashal"; _torch_root.visible = false
	_torch_root.position = Vector3(-0.04, 0.06, 0.0)
	_torch_root.basis = Basis(Quaternion(Vector3.UP, Vector3(-0.85, -0.45, -0.27).normalized()))
	parent_node.add_child(_torch_root)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1.0, 0.58, 0.14); fm.emission_enabled = true
	fm.emission = Color(1.0, 0.45, 0.08); fm.emission_energy_multiplier = 3.2; fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_populate_torch_meshes(_torch_root, fm, true)


func _populate_torch_meshes(target: Node3D, fm: Material, bind_refs: bool) -> void:
	var wood_m := StandardMaterial3D.new(); wood_m.albedo_color = Color(0.28, 0.16, 0.08); wood_m.roughness = 0.90
	var stick := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.024; cm.bottom_radius = 0.028; cm.height = 0.56; cm.material = wood_m
	stick.mesh = cm; stick.position.y = 0.18; target.add_child(stick)
	var rag_m := StandardMaterial3D.new(); rag_m.albedo_color = Color(0.18, 0.12, 0.08); rag_m.roughness = 0.95
	var head := MeshInstance3D.new(); var hm := CylinderMesh.new(); hm.top_radius = 0.048; hm.bottom_radius = 0.036; hm.height = 0.16; hm.material = rag_m
	head.mesh = hm; head.position.y = 0.48; target.add_child(head)
	var f_mesh := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.065; sm.height = 0.16; sm.material = fm
	f_mesh.mesh = sm; f_mesh.position.y = 0.60; f_mesh.visible = not bind_refs; target.add_child(f_mesh)
	var lgt := OmniLight3D.new(); lgt.position.y = 0.64; lgt.light_color = Color(1.0, 0.56, 0.18)
	lgt.light_energy = 3.2; lgt.omni_range = 14.0; lgt.omni_attenuation = 1.15; lgt.visible = not bind_refs; target.add_child(lgt)
	var pts := _make_particles(Color(1.0, 0.55, 0.12), 20, 0.95); pts.position.y = 0.60; pts.emitting = not bind_refs; target.add_child(pts)
	if bind_refs: _flame_mesh = f_mesh; _torch_light = lgt; _flame_particles = pts


func _build_fp_rig() -> void:
	_fp_rig = Node3D.new(); _fp_rig.name = "FirstPersonIgnitionRig"; _fp_rig.visible = false
	_fp_rig.position = Vector3(0.0, -0.18, -0.52); _fp_camera.add_child(_fp_rig)
	var skin_m := StandardMaterial3D.new(); skin_m.albedo_color = Color(0.56, 0.38, 0.27); skin_m.roughness = 0.78
	var cloth_m := StandardMaterial3D.new(); cloth_m.albedo_color = Color(0.84, 0.80, 0.72); cloth_m.roughness = 0.88
	var l_arm := MeshInstance3D.new(); var am := BoxMesh.new(); am.size = Vector3(0.09, 0.09, 0.36); am.material = cloth_m
	l_arm.mesh = am; l_arm.position = Vector3(-0.15, -0.04, 0.08); l_arm.rotation_degrees = Vector3(12.0, -24.0, 0.0); _fp_rig.add_child(l_arm)
	var l_hand := MeshInstance3D.new(); var hm := BoxMesh.new(); hm.size = Vector3(0.08, 0.08, 0.11); hm.material = skin_m
	l_hand.mesh = hm; l_hand.position = Vector3(-0.07, 0.01, -0.08); _fp_rig.add_child(l_hand)
	var fp_torch := Node3D.new(); fp_torch.position = Vector3(-0.06, -0.08, -0.10); fp_torch.rotation_degrees = Vector3(-18.0, 0.0, -22.0)
	var fm := StandardMaterial3D.new(); fm.albedo_color = Color(1.0, 0.62, 0.16); fm.emission_enabled = true
	fm.emission = Color(1.0, 0.48, 0.10); fm.emission_energy_multiplier = 3.6; fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_populate_torch_meshes(fp_torch, fm, false); _fp_rig.add_child(fp_torch)
	_fp_right_arm = Node3D.new(); _fp_right_arm.position = Vector3(0.14, 0.02, -0.02); _fp_rig.add_child(_fp_right_arm)
	var r_arm := MeshInstance3D.new(); r_arm.mesh = am; r_arm.position = Vector3(0.04, -0.04, 0.12); r_arm.rotation_degrees = Vector3(8.0, 26.0, 0.0)
	_fp_right_arm.add_child(r_arm)
	var r_hand := MeshInstance3D.new(); r_hand.mesh = hm; r_hand.position = Vector3(-0.04, 0.01, -0.05); _fp_right_arm.add_child(r_hand)


func _make_particles(col: Color, amt: int, spd: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.emitting = false; p.amount = amt; p.lifetime = 0.55
	var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0, 1, 0); pm.spread = 35.0
	pm.initial_velocity_min = spd * 0.5; pm.initial_velocity_max = spd; pm.gravity = Vector3(0, 0.4, 0)
	p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.05, 0.05)
	var bm := StandardMaterial3D.new(); bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.albedo_color = col; bm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; q.material = bm
	p.draw_pass_1 = q; return p


func add_wood(amount: int) -> void:
	wood_count = maxi(0, wood_count + amount)
	Events.wood_count_changed.emit(wood_count)
	Events.mashal_state_changed.emit(mashal_lit, wood_count)
	if not has_mashal and wood_count >= 1:
		Events.context_prompt_changed.emit("Collected Dry Wood (%d)! Press [F] to Light Mashal" % wood_count)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("craft_mashal") and trigger_mashal():
		get_viewport().set_input_as_handled()


func trigger_mashal() -> bool:
	if is_igniting: return false
	if has_mashal:
		mashal_lit = not mashal_lit; _sync_flame(); return true
	if wood_count < 1:
		Events.context_prompt_changed.emit("Need Dry Wood ([E] sticks) to craft & light Mashal"); return false
	wood_count -= 1; has_mashal = true; is_igniting = true; _ignite_remaining = 2.0
	AudioBank.play_one_shot(_player, "MashalIgniteAudio", PackedStringArray(["combat/fire_ignite"]), 14.0, 0.06)
	_enter_fp_view()
	Events.wood_count_changed.emit(wood_count); Events.mashal_state_changed.emit(false, wood_count)
	Events.context_prompt_changed.emit("Lighting Mashal...")
	return true


func _enter_fp_view() -> void:
	if is_instance_valid(_model_root): _model_root.visible = false
	if is_instance_valid(_fp_rig): _fp_rig.visible = true
	_update_fp_cam_pose()
	if is_instance_valid(_fp_camera): _fp_camera.make_current()


func _exit_fp_view() -> void:
	if is_instance_valid(_fp_rig): _fp_rig.visible = false
	if is_instance_valid(_model_root): _model_root.visible = true
	if is_instance_valid(_tp_camera): _tp_camera.make_current()


func _update_fp_cam_pose() -> void:
	if not is_instance_valid(_fp_camera) or not is_instance_valid(_model_root): return
	var fwd: Vector3 = -_model_root.global_transform.basis.z
	fwd.y = 0.0; fwd = fwd.normalized() if fwd.length_squared() > 0.01 else Vector3.FORWARD
	_fp_camera.global_position = _player.global_position + Vector3(0, 1.56, 0) + fwd * 0.10
	_fp_camera.look_at(_player.global_position + Vector3(0, 1.18, 0) + fwd * 0.85, Vector3.UP)


func _process(delta: float) -> void:
	if is_igniting:
		_update_fp_cam_pose()
		if is_instance_valid(_fp_right_arm): _fp_right_arm.position.x = 0.10 + 0.05 * sin(_ignite_remaining * 14.0)
		_ignite_remaining -= delta
		if _ignite_remaining <= 0.0:
			is_igniting = false; mashal_lit = true
			_exit_fp_view(); _sync_flame()
	elif mashal_lit and is_instance_valid(_torch_light):
		var t: float = Time.get_ticks_msec() * 0.001
		_torch_light.light_energy = 3.2 * (0.9 + 0.1 * sin(t * 11.0))


func _sync_flame() -> void:
	if is_instance_valid(_torch_root): _torch_root.visible = has_mashal
	if is_instance_valid(_torch_light): _torch_light.visible = mashal_lit
	if is_instance_valid(_flame_mesh): _flame_mesh.visible = mashal_lit
	if is_instance_valid(_flame_particles): _flame_particles.emitting = mashal_lit
	Events.mashal_state_changed.emit(mashal_lit, wood_count)
	if has_mashal:
		Events.context_prompt_changed.emit("Mashal Lit! [F] Toggle Flame" if mashal_lit else "Mashal Extinguished ([F] Relight)")
