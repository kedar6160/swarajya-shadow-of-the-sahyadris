class_name CompassHUD
extends Control

const CARDINALS: Array[Dictionary] = [
	{"deg": 0.0, "label": "N"},
	{"deg": 45.0, "label": "NE"},
	{"deg": 90.0, "label": "E"},
	{"deg": 135.0, "label": "SE"},
	{"deg": 180.0, "label": "S"},
	{"deg": 225.0, "label": "SW"},
	{"deg": 270.0, "label": "W"},
	{"deg": 315.0, "label": "NW"},
]
const HALF_FOV_DEG: float = 85.0

var heading_deg: float = 0.0
var heading_text: String = "N 000"
var _target_world_pos: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _player: Node3D
var _camera: Node3D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	Events.tasks_updated.connect(_on_tasks_updated)


func _on_tasks_updated(tasks: Array[Dictionary]) -> void:
	_has_target = false
	for task: Dictionary in tasks:
		if not bool(task.get("done", false)) and task.has("world_pos"):
			_target_world_pos = task["world_pos"] as Vector3
			_has_target = true
			return


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(_player):
		return
	var source: Node3D = _player.get_node_or_null("CameraPivot") as Node3D
	if source == null:
		source = get_viewport().get_camera_3d()
	if source == null:
		source = _player
	_camera = source
	var fwd: Vector3 = -source.global_transform.basis.z
	heading_deg = fposmod(rad_to_deg(atan2(fwd.x, -fwd.z)), 360.0)
	heading_text = "%s %03d" % [_cardinal_name(heading_deg), int(roundf(heading_deg)) % 360]
	queue_redraw()


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w < 10.0 or h < 10.0:
		return
	var font: Font = ThemeDB.fallback_font
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.09, 0.72), true)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.82, 0.68, 0.36, 0.55), false, 1.0)
	var center_x: float = w * 0.5
	var max_label_x: float = w - 76.0
	for tick: int in range(0, 360, 15):
		var delta_deg: float = _signed_delta_deg(float(tick), heading_deg)
		if absf(delta_deg) > HALF_FOV_DEG:
			continue
		var x: float = center_x + (delta_deg / HALF_FOV_DEG) * (center_x - 24.0)
		if x < 10.0 or x > max_label_x:
			continue
		var major: bool = tick % 45 == 0
		draw_line(Vector2(x, 2.0), Vector2(x, 8.0 if major else 5.0), Color(0.75, 0.78, 0.76, 0.55), 1.0)
	for entry: Dictionary in CARDINALS:
		var delta_deg: float = _signed_delta_deg(float(entry["deg"]), heading_deg)
		if absf(delta_deg) > HALF_FOV_DEG:
			continue
		var x: float = center_x + (delta_deg / HALF_FOV_DEG) * (center_x - 24.0)
		if x < 18.0 or x > max_label_x:
			continue
		var lbl: String = String(entry["label"])
		var col: Color = Color(0.98, 0.80, 0.32, 1.0) if lbl == "N" else Color(0.92, 0.94, 0.90, 0.95)
		var fsize: int = 14 if lbl.length() == 1 else 11
		var str_w: float = font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
		draw_string(font, Vector2(x - str_w * 0.5, 22.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)
	if _has_target and is_instance_valid(_player):
		var to_tgt: Vector3 = _target_world_pos - _player.global_position
		var tgt_deg: float = fposmod(rad_to_deg(atan2(to_tgt.x, -to_tgt.z)), 360.0)
		var d: float = clampf(_signed_delta_deg(tgt_deg, heading_deg), -HALF_FOV_DEG, HALF_FOV_DEG)
		var tx: float = clampf(center_x + (d / HALF_FOV_DEG) * (center_x - 24.0), 14.0, max_label_x - 6.0)
		var diamond := PackedVector2Array([Vector2(tx, 10.0), Vector2(tx + 5.0, 16.0), Vector2(tx, 22.0), Vector2(tx - 5.0, 16.0)])
		draw_colored_polygon(diamond, Color(1.0, 0.84, 0.20, 0.95))
	draw_colored_polygon(PackedVector2Array([Vector2(center_x, 26.0), Vector2(center_x - 5.0, 32.0), Vector2(center_x + 5.0, 32.0)]), Color(0.98, 0.85, 0.42, 0.95))
	draw_rect(Rect2(Vector2(w - 70.0, 2.0), Vector2(68.0, h - 4.0)), Color(0.08, 0.11, 0.14, 0.94), true)
	draw_string(font, Vector2(w - 64.0, 22.0), heading_text, HORIZONTAL_ALIGNMENT_RIGHT, 58.0, 11, Color(0.92, 0.94, 0.88, 0.95))


static func _signed_delta_deg(target_deg: float, origin_deg: float) -> float:
	return fposmod(target_deg - origin_deg + 540.0, 360.0) - 180.0


static func _cardinal_name(deg: float) -> String:
	var names: PackedStringArray = PackedStringArray(["N", "NE", "E", "SE", "S", "SW", "W", "NW"])
	return names[int(floorf((deg + 22.5) / 45.0)) % 8]
