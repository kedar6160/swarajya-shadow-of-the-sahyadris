class_name TacticalMapHUD
extends Control

const StageMapData = preload("res://ui/StageMapData.gd")

@onready var minimap_canvas: Control = get_parent().get_node("MinimapPanel/MinimapCanvas")
@onready var minimap_zone: Label = get_parent().get_node("MinimapPanel/ZoneLabel")
@onready var task_list: VBoxContainer = $HBox/TaskPanel/Margin/VBox/TaskList
@onready var full_map_canvas: Control = $HBox/MapPanel/Margin/VBox/FullMapCanvas

var _tasks: Array[Dictionary] = []
var _story_tasks: Array[Dictionary] = []
var _player: Node3D
var _heading_rad: float = 0.0


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap_canvas.draw.connect(_on_draw_minimap)
	full_map_canvas.draw.connect(_on_draw_full_map)
	Events.tasks_updated.connect(_on_tasks_updated)
	Events.story_quest_updated.connect(func(_id: String, q: Array[Dictionary]) -> void: _story_tasks = q; _rebuild_task_list())
	Events.weapon_unlocked.connect(func(_w: StringName) -> void: _rebuild_task_list())


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_map_tasks"):
		visible = not visible
		for n: String in ["BottomLeft", "ObjectiveBar", "ZoneBadge"]:
			var ctrl: Control = get_parent().get_node_or_null(n) as Control
			if ctrl != null: ctrl.visible = not visible
		_rebuild_task_list()
		get_viewport().set_input_as_handled()


func is_overlay_open() -> bool:
	return visible


func _on_tasks_updated(tasks: Array[Dictionary]) -> void:
	_tasks = tasks
	_rebuild_task_list()


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(_player):
		return
	var pivot: Node3D = _player.get_node_or_null("CameraPivot") as Node3D
	var basis_src: Node3D = pivot if pivot != null else _player
	var fwd: Vector3 = -basis_src.global_transform.basis.z
	_heading_rad = atan2(fwd.x, -fwd.z)
	minimap_zone.text = "%s  [Tab] Map" % _current_section_name(Vector2(_player.global_position.x, _player.global_position.z))
	minimap_canvas.queue_redraw()
	if visible:
		full_map_canvas.queue_redraw()


func _on_draw_minimap() -> void:
	var c_w: Vector2 = Vector2(_player.global_position.x, _player.global_position.z) if is_instance_valid(_player) else Vector2(64.0, 800.0)
	_draw_map_view(minimap_canvas, c_w, 1.35, -_heading_rad, false)
	var half: Vector2 = minimap_canvas.size * 0.5
	var n_dir: Vector2 = Vector2(0.0, -1.0).rotated(-_heading_rad)
	var n_pos: Vector2 = half + n_dir * (minf(half.x, half.y) - 12.0)
	minimap_canvas.draw_circle(n_pos, 8.0, Color(0.08, 0.10, 0.12, 0.9))
	minimap_canvas.draw_string(ThemeDB.fallback_font, n_pos + Vector2(-4.0, 4.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.82, 0.25))


func _on_draw_full_map() -> void:
	var rect: Rect2 = StageMapData.WORLD_RECT
	var s: Vector2 = full_map_canvas.size
	if s.x < 20.0 or s.y < 20.0:
		return
	var ppm: float = minf((s.x - 24.0) / rect.size.x, (s.y - 24.0) / rect.size.y)
	_draw_map_view(full_map_canvas, rect.get_center(), ppm, 0.0, true)
	var rose: Vector2 = Vector2(s.x - 28.0, 28.0)
	full_map_canvas.draw_circle(rose, 16.0, Color(0.06, 0.08, 0.10, 0.85))
	full_map_canvas.draw_line(rose + Vector2(0, 10), rose + Vector2(0, -12), Color(1.0, 0.84, 0.30), 2.0)
	full_map_canvas.draw_string(ThemeDB.fallback_font, rose + Vector2(-4, -5), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(1.0, 0.84, 0.30))


func _draw_map_view(canvas: Control, center_w: Vector2, ppm: float, rot: float, show_labels: bool) -> void:
	var half: Vector2 = canvas.size * 0.5
	var font: Font = ThemeDB.fallback_font
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.05, 0.08, 0.07, 0.92), true)
	for sec: Dictionary in StageMapData.SECTIONS:
		var r: Rect2 = sec["rect"] as Rect2
		var poly := PackedVector2Array([
			_to_px(r.position, half, center_w, ppm, rot),
			_to_px(Vector2(r.end.x, r.position.y), half, center_w, ppm, rot),
			_to_px(r.end, half, center_w, ppm, rot),
			_to_px(Vector2(r.position.x, r.end.y), half, center_w, ppm, rot),
		])
		canvas.draw_colored_polygon(poly, sec["color"] as Color)
	var trail_pts := PackedVector2Array()
	for wp: Vector2 in StageMapData.TRAIL_POINTS:
		trail_pts.append(_to_px(wp, half, center_w, ppm, rot))
	canvas.draw_polyline(trail_pts, Color(0.68, 0.58, 0.40, 0.72), maxf(2.0, 3.0 * ppm))
	for b: Rect2 in StageMapData.BUILDINGS:
		var bp := PackedVector2Array([
			_to_px(b.position, half, center_w, ppm, rot),
			_to_px(Vector2(b.end.x, b.position.y), half, center_w, ppm, rot),
			_to_px(b.end, half, center_w, ppm, rot),
			_to_px(Vector2(b.position.x, b.end.y), half, center_w, ppm, rot),
		])
		canvas.draw_colored_polygon(bp, Color(0.72, 0.66, 0.56, 0.92))
	_draw_units(canvas, half, center_w, ppm, rot, show_labels, font)
	_draw_active_objective(canvas, half, center_w, ppm, rot)
	if show_labels:
		for sec: Dictionary in StageMapData.SECTIONS:
			var sp: Vector2 = _to_px(sec["center"] as Vector2, half, center_w, ppm, rot)
			canvas.draw_string(font, sp + Vector2(-58.0, 4.0), String(sec["short"]), HORIZONTAL_ALIGNMENT_CENTER, 120.0, 11, Color(0.95, 0.95, 0.92, 0.92))
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.78, 0.66, 0.34, 0.70), false, 1.5)


func _draw_units(canvas: Control, half: Vector2, center_w: Vector2, ppm: float, rot: float, show_labels: bool, font: Font) -> void:
	for n: Node in get_tree().get_nodes_in_group("team_N"):
		if n is Node3D and is_instance_valid(n):
			var p: Vector2 = _to_px(Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z), half, center_w, ppm, rot)
			var is_forge: bool = n.is_in_group("ironsmith")
			canvas.draw_circle(p, 5.0 if is_forge else 3.0, Color(1.0, 0.68, 0.22) if is_forge else Color(0.45, 0.76, 1.0))
	for f: Node in get_tree().get_nodes_in_group("team_F"):
		if f is Node3D and is_instance_valid(f) and not f.is_in_group("player"):
			var fp: Vector2 = _to_px(Vector2((f as Node3D).global_position.x, (f as Node3D).global_position.z), half, center_w, ppm, rot)
			canvas.draw_circle(fp, 4.0, Color(0.24, 0.90, 0.48))
	for e: Node in get_tree().get_nodes_in_group("team_E"):
		var en: Node3D = e as Node3D
		if not is_instance_valid(en): continue
		var comp: Node = en.get_node_or_null("CombatComponent")
		if comp != null and float(comp.get("health")) <= 0.0: continue
		var ep: Vector2 = _to_px(Vector2(en.global_position.x, en.global_position.z), half, center_w, ppm, rot)
		var f3: Vector3 = -en.global_transform.basis.z
		var f2: Vector2 = Vector2(f3.x, f3.z).normalized().rotated(rot)
		var cone_len: float = clampf(16.0 * ppm, 12.0, 34.0)
		var st: int = int(en.get("state")) if en.get("state") != null else 0
		var col: Color = Color(1.0, 0.20, 0.20, 0.36) if st == 2 else (Color(1.0, 0.65, 0.15, 0.32) if st == 1 else Color(0.95, 0.28, 0.22, 0.24))
		canvas.draw_colored_polygon(PackedVector2Array([ep, ep + f2.rotated(-0.48) * cone_len, ep + f2.rotated(0.48) * cone_len]), col)
		canvas.draw_circle(ep, 4.2, Color(0.98, 0.22, 0.20))
	if is_instance_valid(_player):
		var pp: Vector2 = _to_px(Vector2(_player.global_position.x, _player.global_position.z), half, center_w, ppm, rot)
		var pdir: Vector2 = Vector2(sin(_heading_rad), -cos(_heading_rad)).rotated(rot)
		var side := Vector2(-pdir.y, pdir.x)
		canvas.draw_colored_polygon(PackedVector2Array([pp + pdir * 7.5, pp - pdir * 5.0 + side * 5.0, pp - pdir * 5.0 - side * 5.0]), Color(1.0, 0.96, 0.65))


func _draw_active_objective(canvas: Control, half: Vector2, center_w: Vector2, ppm: float, rot: float) -> void:
	for t: Dictionary in _tasks:
		if not bool(t.get("done", false)) and t.has("world_pos"):
			var wp: Vector3 = t["world_pos"] as Vector3
			var op: Vector2 = _to_px(Vector2(wp.x, wp.z), half, center_w, ppm, rot)
			canvas.draw_arc(op, 8.0, 0.0, TAU, 20, Color(1.0, 0.86, 0.22, 0.95), 2.0)
			return


func _rebuild_task_list() -> void:
	for child: Node in task_list.get_children():
		child.queue_free()
	for sq: Dictionary in _story_tasks:
		var done_q: bool = bool(sq.get("done", false))
		var sl := Label.new(); sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sl.text = "%s %s\n   Reward: %s" % ["[DONE]" if done_q else "[STORY]", String(sq["title"]), String(sq["reward"])]
		sl.add_theme_font_size_override("font_size", 12)
		sl.add_theme_color_override("font_color", Color(0.55, 0.90, 0.60) if done_q else Color(0.65, 0.90, 1.0))
		task_list.add_child(sl)
	var active_found: bool = false
	for t: Dictionary in _tasks:
		var done: bool = bool(t.get("done", false))
		var mark: String = "[DONE]" if done else ("[ACTIVE]" if not active_found else "[TODO]")
		if not done: active_found = true
		var lbl := Label.new()
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "%s %s\n   Area: %s  |  Weapon: %s" % [mark, String(t["title"]), String(t["section"]), String(t["reward"])]
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 0.60) if done else (Color(1.0, 0.88, 0.35) if mark == "[ACTIVE]" else Color(0.84, 0.86, 0.84)))
		task_list.add_child(lbl)


func _to_px(world_xz: Vector2, half: Vector2, center_w: Vector2, ppm: float, rot: float) -> Vector2:
	return half + ((world_xz - center_w) * ppm).rotated(rot)


func _current_section_name(world_xz: Vector2) -> String:
	for i: int in range(StageMapData.SECTIONS.size() - 1, -1, -1):
		var sec: Dictionary = StageMapData.SECTIONS[i]
		if (sec["rect"] as Rect2).has_point(world_xz):
			return String(sec["short"])
	return "Sahyadri Trail"
