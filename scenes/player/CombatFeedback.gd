class_name CombatFeedback
extends Node

static var _hitstop_token: int = 0

var _camera: Camera3D
var _shake_amp: float = 0.0
var _shake_left: float = 0.0
var _shake_dur: float = 0.01


func _ready() -> void:
	add_to_group("player_combat_feedback")
	call_deferred("_cache_camera")


func _cache_camera() -> void:
	var parent_n: Node = get_parent()
	if is_instance_valid(parent_n):
		_camera = parent_n.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	if is_instance_valid(_camera):
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0


func _process(delta: float) -> void:
	if _shake_left <= 0.0:
		return
	if not is_instance_valid(_camera):
		_cache_camera()
	if not is_instance_valid(_camera):
		_shake_left = 0.0
		return
	var dt: float = minf(delta / maxf(Engine.time_scale, 0.05), 0.05)
	_shake_left = maxf(_shake_left - dt, 0.0)
	if _shake_left <= 0.0:
		_camera.h_offset = 0.0
		_camera.v_offset = 0.0
		return
	var decay: float = _shake_left / maxf(_shake_dur, 0.01)
	var amp: float = _shake_amp * decay
	_camera.h_offset = randf_range(-1.0, 1.0) * amp
	_camera.v_offset = randf_range(-1.0, 1.0) * amp


func shake_camera(amplitude: float = 0.09, duration: float = 0.14) -> void:
	_shake_amp = maxf(_shake_amp * (_shake_left / maxf(_shake_dur, 0.01)), amplitude)
	_shake_dur = maxf(duration, 0.05)
	_shake_left = _shake_dur


static func pulse_player_shake(tree: SceneTree, amplitude: float = 0.09, duration: float = 0.14) -> void:
	if tree == null:
		return
	var node: Node = tree.get_first_node_in_group("player_combat_feedback")
	if is_instance_valid(node) and node.has_method("shake_camera"):
		node.call("shake_camera", amplitude, duration)


static func trigger_hitstop(tree: SceneTree, duration: float = 0.06, time_scale: float = 0.08) -> void:
	if tree == null:
		return
	_hitstop_token += 1
	var token: int = _hitstop_token
	Engine.time_scale = clampf(time_scale, 0.02, 1.0)
	tree.create_timer(duration, true, false, true).timeout.connect(func() -> void:
		if token == _hitstop_token:
			Engine.time_scale = 1.0)


static func spawn_parry_sparks(target: Node3D) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var origin: Vector3 = target.global_position + Vector3(0.0, 1.15, 0.0)
	_emit_burst(target.get_tree(), origin, Vector3.UP, Color(1.0, 0.78, 0.18), Color(1.0, 0.48, 0.08), 22, 0.28, true, true)


static func spawn_hit_burst(target: Node3D, attacker: Node3D, is_heavy: bool, blocked: bool) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	var dir: Vector3 = Vector3(0.0, 0.35, 1.0)
	if is_instance_valid(attacker):
		var delta: Vector3 = target.global_position - attacker.global_position
		if delta.length_squared() > 0.01:
			dir = (delta.normalized() + Vector3(0.0, 0.35, 0.0)).normalized()
	var origin: Vector3 = target.global_position + Vector3(0.0, 1.1, 0.0)
	if blocked or is_heavy:
		var spark_col: Color = Color(0.75, 0.88, 1.0) if blocked else Color(1.0, 0.65, 0.20)
		var glow_col: Color = Color(0.45, 0.70, 1.0) if blocked else Color(1.0, 0.36, 0.06)
		_emit_burst(target.get_tree(), origin, dir, spark_col, glow_col, 18 if is_heavy else 12, 0.24, true, is_heavy)
	_emit_burst(target.get_tree(), origin - Vector3(0, 0.25, 0), dir, Color(0.58, 0.48, 0.34), Color.BLACK, 10, 0.34, false, false)


static func on_hit_landed(target: Node3D, attacker: Node3D, damage: float, is_heavy: bool, blocked: bool, shake_player: bool) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	spawn_hit_burst(target, attacker, is_heavy, blocked)
	var drift: Vector3 = (target.global_position - attacker.global_position).normalized() if is_instance_valid(attacker) else Vector3.UP
	var txt: String = ("BLOCKED -%d" % int(roundf(damage))) if blocked else (("-%d!" % int(roundf(damage))) if is_heavy else "-%d" % int(roundf(damage)))
	var col: Color = Color(0.65, 0.85, 1.0) if blocked else (Color(1.0, 0.72, 0.20) if is_heavy else Color(1.0, 0.94, 0.82))
	spawn_floating_indicator(target, txt, col, drift, 1.2 if is_heavy else 1.0)
	if shake_player:
		pulse_player_shake(target.get_tree(), 0.11 if is_heavy else 0.06, 0.14)
	if is_heavy:
		trigger_hitstop(target.get_tree(), 0.06, 0.08)


static func _emit_burst(tree: SceneTree, pos: Vector3, dir: Vector3, albedo: Color, glow: Color, count: int, life: float, bright: bool, with_flash: bool) -> void:
	if tree == null:
		return
	var host: Node = tree.current_scene if tree.current_scene != null else tree.root
	var pts := GPUParticles3D.new()
	pts.one_shot = true; pts.explosiveness = 1.0; pts.amount = count; pts.lifetime = life
	var pm := ParticleProcessMaterial.new()
	pm.direction = dir; pm.spread = 65.0
	pm.particle_flag_align_y = bright
	pm.initial_velocity_min = 3.2 if bright else 1.1
	pm.initial_velocity_max = 6.5 if bright else 2.5
	pm.gravity = Vector3(0.0, -5.5 if bright else -1.2, 0.0)
	pts.process_material = pm
	var mesh: Mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = albedo; mat.roughness = 0.9
	if bright:
		var bx := BoxMesh.new(); bx.size = Vector3(0.016, 0.095, 0.016); mesh = bx
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled = true; mat.emission = glow; mat.emission_energy_multiplier = 3.5
	else:
		var sm := SphereMesh.new(); sm.radius = 0.038; sm.height = 0.076; mesh = sm
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.albedo_color.a = 0.34
	mesh.surface_set_material(0, mat); pts.draw_pass_1 = mesh
	host.add_child(pts); pts.global_position = pos; pts.emitting = true
	tree.create_timer(life + 0.15).timeout.connect(func() -> void:
		if is_instance_valid(pts): pts.queue_free())
	if with_flash:
		var flash := OmniLight3D.new()
		flash.light_color = albedo; flash.light_energy = 3.2; flash.omni_range = 4.6
		host.add_child(flash); flash.global_position = pos
		tree.create_timer(0.11).timeout.connect(func() -> void:
			if is_instance_valid(flash): flash.queue_free())


static func spawn_floating_indicator(anchor: Node3D, text: String, color: Color, drift_dir: Vector3, scale_mult: float = 1.0) -> void:
	if not is_instance_valid(anchor) or not anchor.is_inside_tree():
		return
	var host: Node = anchor.get_tree().current_scene if anchor.get_tree().current_scene != null else anchor.get_tree().root
	var lbl := Label3D.new()
	lbl.text = text; lbl.modulate = color
	lbl.font_size = int(36.0 * scale_mult)
	lbl.outline_size = 8; lbl.outline_modulate = Color(0.03, 0.03, 0.05, 0.98)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
	host.add_child(lbl)
	var is_status: bool = text.contains("PARRY") or text.contains("STAGGER")
	var base_y: float = 2.18 if is_status else 1.58
	var start_pos: Vector3 = anchor.global_position + Vector3(randf_range(-0.18, 0.18), base_y, randf_range(-0.18, 0.18))
	lbl.global_position = start_pos
	var drift: Vector3 = (drift_dir.normalized() * 0.72 if drift_dir.length_squared() > 0.01 else Vector3.ZERO) + Vector3(0.0, 0.95, 0.0)
	var tw: Tween = lbl.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "global_position", start_pos + drift, 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.62).set_delay(0.18)
	tw.chain().tween_callback(lbl.queue_free)
