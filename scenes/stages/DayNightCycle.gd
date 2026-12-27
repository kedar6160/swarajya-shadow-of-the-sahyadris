class_name DayNightCycle
extends Node3D

const KEYS: Array[Dictionary] = [
	{"h": 0.0, "p": -38.0, "y": 135.0, "sc": Color(0.72, 0.82, 1.0), "se": 0.46, "ac": Color(0.20, 0.27, 0.40), "ae": 0.34, "st": Color(0.04, 0.07, 0.16), "sh": Color(0.14, 0.20, 0.34), "gh": Color(0.05, 0.08, 0.14), "ske": 0.34, "fc": Color(0.09, 0.13, 0.22), "fd": 0.0048},
	{"h": 4.5, "p": -28.0, "y": 100.0, "sc": Color(0.72, 0.82, 1.0), "se": 0.42, "ac": Color(0.20, 0.26, 0.38), "ae": 0.33, "st": Color(0.05, 0.08, 0.17), "sh": Color(0.15, 0.21, 0.34), "gh": Color(0.06, 0.09, 0.16), "ske": 0.35, "fc": Color(0.10, 0.14, 0.23), "fd": 0.0050},
	{"h": 6.5, "p": -22.0, "y": -55.0, "sc": Color(0.95, 0.72, 0.52), "se": 0.85, "ac": Color(0.32, 0.34, 0.38), "ae": 0.36, "st": Color(0.24, 0.34, 0.44), "sh": Color(0.62, 0.54, 0.50), "gh": Color(0.32, 0.34, 0.34), "ske": 0.72, "fc": Color(0.42, 0.44, 0.46), "fd": 0.0055},
	{"h": 8.5, "p": -42.0, "y": -28.0, "sc": Color(0.95, 0.96, 0.94), "se": 1.25, "ac": Color(0.34, 0.40, 0.42), "ae": 0.42, "st": Color(0.32, 0.42, 0.50), "sh": Color(0.58, 0.64, 0.66), "gh": Color(0.36, 0.40, 0.38), "ske": 0.90, "fc": Color(0.45, 0.51, 0.53), "fd": 0.005},
	{"h": 13.5, "p": -62.0, "y": -45.0, "sc": Color(1.0, 0.97, 0.90), "se": 1.38, "ac": Color(0.38, 0.42, 0.44), "ae": 0.46, "st": Color(0.28, 0.44, 0.58), "sh": Color(0.62, 0.66, 0.64), "gh": Color(0.38, 0.42, 0.38), "ske": 0.96, "fc": Color(0.48, 0.54, 0.54), "fd": 0.0045},
	{"h": 18.2, "p": -18.0, "y": 145.0, "sc": Color(0.96, 0.58, 0.36), "se": 0.65, "ac": Color(0.30, 0.24, 0.28), "ae": 0.32, "st": Color(0.14, 0.16, 0.28), "sh": Color(0.68, 0.40, 0.26), "gh": Color(0.22, 0.17, 0.18), "ske": 0.58, "fc": Color(0.34, 0.25, 0.24), "fd": 0.0055},
	{"h": 20.5, "p": -34.0, "y": 150.0, "sc": Color(0.72, 0.82, 1.0), "se": 0.46, "ac": Color(0.20, 0.27, 0.40), "ae": 0.34, "st": Color(0.04, 0.07, 0.16), "sh": Color(0.14, 0.20, 0.34), "gh": Color(0.05, 0.08, 0.14), "ske": 0.34, "fc": Color(0.09, 0.13, 0.22), "fd": 0.0048},
	{"h": 24.0, "p": -38.0, "y": 135.0, "sc": Color(0.72, 0.82, 1.0), "se": 0.46, "ac": Color(0.20, 0.27, 0.40), "ae": 0.34, "st": Color(0.04, 0.07, 0.16), "sh": Color(0.14, 0.20, 0.34), "gh": Color(0.05, 0.08, 0.14), "ske": 0.34, "fc": Color(0.09, 0.13, 0.22), "fd": 0.0048},
]
const DEBUG_HOURS: Array[float] = [8.5, 14.0, 18.2, 22.5]

@export_range(0.0, 24.0, 0.05) var time_of_day: float = 8.5
@export var day_duration_seconds: float = 360.0
@export var cycle_enabled: bool = true

var _is_night: bool = false
var _sun: DirectionalLight3D
var _world_env: WorldEnvironment
var _sky: ProceduralSkyMaterial
var _moon: MeshInstance3D
var _torches: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _debug_idx: int = 0

func _ready() -> void:
	_spawn_torches()
	_spawn_moon()
	call_deferred("_bind_and_apply")

func _bind_and_apply() -> void:
	var stage: Node = get_parent()
	_sun = stage.get("sun_light") as DirectionalLight3D
	_world_env = stage.get("world_env") as WorldEnvironment
	_sky = stage.get("sky_material") as ProceduralSkyMaterial
	_apply_lighting()
	Events.time_phase_changed.emit(_is_night)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_day_night"):
		_debug_idx = (_debug_idx + 1) % DEBUG_HOURS.size()
		set_time_of_day(DEBUG_HOURS[_debug_idx])
		Events.context_prompt_changed.emit("Time: %02d:%02d (%s)" % [int(time_of_day), int((time_of_day - floorf(time_of_day)) * 60.0), "Night" if _is_night else "Day"])

func _process(delta: float) -> void:
	if cycle_enabled and day_duration_seconds > 0.0:
		time_of_day = fposmod(time_of_day + (24.0 / day_duration_seconds) * delta, 24.0)
	_apply_lighting()
	_flicker_torches()

func set_time_of_day(hour: float) -> void:
	time_of_day = fposmod(hour, 24.0)
	_apply_lighting()

func is_night_time() -> bool:
	return _is_night

func get_torches() -> Array[OmniLight3D]:
	return _torches

func _apply_lighting() -> void:
	var prev_night: bool = _is_night
	_is_night = time_of_day >= 18.0 or time_of_day < 6.0
	var s: Dictionary = _sample(time_of_day)
	if is_instance_valid(_sun):
		_sun.rotation_degrees = Vector3(float(s["p"]), float(s["y"]), 0.0)
		_sun.light_energy = float(s["se"])
		_sun.light_color = s["sc"] as Color
		_sun.shadow_enabled = true
	if is_instance_valid(_world_env) and _world_env.environment != null:
		var e: Environment = _world_env.environment
		e.ambient_light_color = s["ac"] as Color; e.ambient_light_energy = float(s["ae"])
		e.fog_light_color = s["fc"] as Color; e.fog_density = float(s["fd"])
	if is_instance_valid(_sky):
		_sky.sky_top_color = s["st"] as Color; _sky.sky_horizon_color = s["sh"] as Color
		_sky.ground_horizon_color = s["gh"] as Color; _sky.ground_bottom_color = (s["gh"] as Color).darkened(0.50)
		_sky.energy_multiplier = float(s["ske"])
	_update_moon(s)
	for i: int in range(_torches.size()):
		if is_instance_valid(_torches[i]): _torches[i].visible = _is_night
		if i < _flames.size() and is_instance_valid(_flames[i]): _flames[i].visible = _is_night
	if prev_night != _is_night: Events.time_phase_changed.emit(_is_night)

func _update_moon(s: Dictionary) -> void:
	if not is_instance_valid(_moon): return
	_moon.visible = _is_night
	if not _is_night: return
	var cam: Camera3D = get_viewport().get_camera_3d()
	var center: Vector3 = cam.global_position if is_instance_valid(cam) else (get_parent() as Node3D).global_position
	var sun_basis := Basis.from_euler(Vector3(deg_to_rad(float(s["p"])), deg_to_rad(float(s["y"])), 0.0))
	var sky_dir: Vector3 = sun_basis.z
	sky_dir.y = maxf(absf(sky_dir.y), 0.24)
	_moon.global_position = center + sky_dir.normalized() * 440.0

func _spawn_moon() -> void:
	_moon = MeshInstance3D.new(); _moon.name = "Moon"
	_moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sm := SphereMesh.new(); sm.radius = 15.0; sm.height = 30.0; sm.radial_segments = 24; sm.rings = 12
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.disable_fog = true
	mat.albedo_color = Color(0.92, 0.96, 1.0)
	mat.emission_enabled = true; mat.emission = Color(0.84, 0.92, 1.0); mat.emission_energy_multiplier = 2.4
	sm.material = mat; _moon.mesh = sm; _moon.visible = false
	var halo := MeshInstance3D.new(); var hm := SphereMesh.new(); hm.radius = 24.0; hm.height = 48.0
	var hmat := StandardMaterial3D.new(); hmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; hmat.disable_fog = true
	hmat.albedo_color = Color(0.70, 0.82, 1.0, 0.14); hmat.emission_enabled = true
	hmat.emission = Color(0.70, 0.82, 1.0); hmat.emission_energy_multiplier = 0.8
	hm.material = hmat; halo.mesh = hm; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_moon.add_child(halo)
	add_child(_moon)

func _flicker_torches() -> void:
	if not _is_night: return
	var t: float = Time.get_ticks_msec() * 0.001
	for i: int in range(_torches.size()):
		if is_instance_valid(_torches[i]):
			_torches[i].light_energy = 3.2 * (0.88 + 0.10 * sin(t * 9.0 + float(i) * 1.7) + 0.06 * cos(t * 15.0 + float(i)))

func _spawn_torches() -> void:
	var stage: Node3D = get_parent() as Node3D
	var terrain: Node = stage.get_node_or_null("Terrain3D") if stage != null else null
	var data: Object = terrain.get("data") if terrain != null else null
	var spots: Array[Dictionary] = [
		{"name": "PatilsWadaTorch", "pos": stage.to_global(Vector3(-15.5, 0, -10.5))},
		{"name": "LoharForgeTorch", "pos": stage.to_global(Vector3(-13.8, 0, -5.8))},
		{"name": "BhajiwaliStallTorch", "pos": stage.to_global(Vector3(6.8, 0, 10.5))},
	]
	var ruins: Marker3D = stage.get_node_or_null("Anchors/RuinsAnchor") as Marker3D
	if ruins != null: spots.append({"name": "OldTempleRuinTorch", "pos": ruins.global_position + Vector3(-3.2, 0.8, 2.2)})
	var fort: Marker3D = stage.get_node_or_null("Anchors/FortGate") as Marker3D
	if fort != null: spots.append({"name": "FortGateTorch", "pos": fort.global_position + Vector3(-2.6, 0, 1.8)})
	var dark_mat := StandardMaterial3D.new(); dark_mat.albedo_color = Color(0.20, 0.16, 0.12); dark_mat.roughness = 0.92
	var glow_mat := StandardMaterial3D.new(); glow_mat.albedo_color = Color(1.0, 0.55, 0.15); glow_mat.emission_enabled = true
	glow_mat.emission = Color(1.0, 0.45, 0.08); glow_mat.emission_energy_multiplier = 2.6
	for sp: Dictionary in spots:
		var gp: Vector3 = sp["pos"] as Vector3
		var h: float = data.call("get_height", gp) if data != null else gp.y
		var holder := Node3D.new(); holder.name = String(sp["name"]); add_child(holder)
		holder.global_position = Vector3(gp.x, h if is_finite(h) else gp.y, gp.z)
		var post := MeshInstance3D.new(); var pm := CylinderMesh.new(); pm.top_radius = 0.07; pm.bottom_radius = 0.09; pm.height = 1.85; pm.material = dark_mat
		post.mesh = pm; post.position.y = 0.925; holder.add_child(post)
		var bowl := MeshInstance3D.new(); var bm := CylinderMesh.new(); bm.top_radius = 0.24; bm.bottom_radius = 0.14; bm.height = 0.25; bm.material = dark_mat
		bowl.mesh = bm; bowl.position.y = 1.9; holder.add_child(bowl)
		var flame := MeshInstance3D.new(); var fm := SphereMesh.new(); fm.radius = 0.15; fm.height = 0.34; fm.material = glow_mat
		flame.mesh = fm; flame.position.y = 2.15; flame.visible = false; holder.add_child(flame); _flames.append(flame)
		var light := OmniLight3D.new(); light.position.y = 2.3; light.light_color = Color(1.0, 0.58, 0.20)
		light.omni_range = 11.5; light.omni_attenuation = 1.25; light.light_energy = 3.2; light.visible = false
		holder.add_child(light); _torches.append(light)

func _sample(hour: float) -> Dictionary:
	for i: int in range(KEYS.size() - 1):
		var a: Dictionary = KEYS[i]; var b: Dictionary = KEYS[i + 1]
		if hour >= float(a["h"]) and hour <= float(b["h"]):
			var t: float = clampf((hour - float(a["h"])) / maxf(float(b["h"]) - float(a["h"]), 0.001), 0.0, 1.0)
			return {
				"p": lerpf(float(a["p"]), float(b["p"]), t), "y": lerpf(float(a["y"]), float(b["y"]), t),
				"se": lerpf(float(a["se"]), float(b["se"]), t), "sc": (a["sc"] as Color).lerp(b["sc"] as Color, t),
				"ae": lerpf(float(a["ae"]), float(b["ae"]), t), "ac": (a["ac"] as Color).lerp(b["ac"] as Color, t),
				"st": (a["st"] as Color).lerp(b["st"] as Color, t), "sh": (a["sh"] as Color).lerp(b["sh"] as Color, t),
				"gh": (a["gh"] as Color).lerp(b["gh"] as Color, t),
				"ske": lerpf(float(a["ske"]), float(b["ske"]), t), "fc": (a["fc"] as Color).lerp(b["fc"] as Color, t),
				"fd": lerpf(float(a["fd"]), float(b["fd"]), t),
			}
	return KEYS[3]
