class_name InteriorManager
extends Node3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
const PORTAL_SCRIPT = preload("res://scenes/interiors/InteriorPortal.gd")
const WoodPickupScript = preload("res://scenes/shared/WoodPickup.gd")
const KEEP_NODES: PackedStringArray = [
	"Player", "HUD", "InteriorManager", "InteriorSlot", "SpatialAudio",
	"Zones", "WorldEnvironment", "SunLight", "Anchors",
]
const DOORS: Array[Dictionary] = [
	{"name": "FarmhouseDoor", "pos": Vector3(-23, 0, 56.8), "room": "Ragho's Farmhouse", "scene": "res://scenes/interiors/FarmhouseInterior.tscn", "prompt": "[E] Enter Farmhouse", "zone": "Ragho's Farm & Farmhouse", "exit_off": Vector3(0, 0, -1.6)},
	{"name": "PatilWadaDoor", "pos": Vector3(-14, 0, -16.8), "room": "Patil Wada", "scene": "res://scenes/interiors/PatilWadaInterior.tscn", "prompt": "[E] Enter Patil Wada", "zone": "Village", "exit_off": Vector3(0, 0, 1.6)},
	{"name": "GothaDoor", "pos": Vector3(-34.5, 0, 38.0), "room": "Gotha Cowshed", "scene": "res://scenes/interiors/GothaInterior.tscn", "prompt": "[E] Enter Gotha", "zone": "Tabela / Gotha", "exit_off": Vector3(0.4, 0, 1.5)},
]

var _slot: Node3D
var _active_interior: Node3D
var _inside: bool = false
var _return_pos: Vector3 = Vector3.ZERO
var _return_zone: String = "Village"
var _hidden_nodes: Array[Node] = []
var _exterior_hidden: bool = false
var _terrain_node: Node
var _streamer_node: Node


func _ready() -> void:
	_slot = Node3D.new(); _slot.name = "InteriorSlot"
	get_parent().call_deferred("add_child", _slot)
	call_deferred("_setup_doorways")


func _setup_doorways() -> void:
	var stage: Node3D = get_parent() as Node3D
	_terrain_node = stage.get_node_or_null("Terrain3D")
	_streamer_node = stage.get_node_or_null("ZoneStreamer")
	var data: Object = _terrain_node.get("data") if _terrain_node != null else null
	for cfg: Dictionary in DOORS:
		var portal: Area3D = Area3D.new()
		portal.set_script(PORTAL_SCRIPT)
		portal.name = String(cfg["name"])
		portal.set("room_name", String(cfg["room"]))
		portal.set("target_scene", String(cfg["scene"]))
		portal.set("prompt_text", String(cfg["prompt"]))
		portal.set("return_zone", String(cfg["zone"]))
		portal.set("exit_offset", cfg["exit_off"] as Vector3)
		var wp: Vector3 = stage.to_global(cfg["pos"] as Vector3)
		var h: float = data.call("get_height", wp) if data != null else wp.y
		portal.position = stage.to_local(Vector3(wp.x, (h if is_finite(h) else wp.y) + 1.0, wp.z))
		var col := CollisionShape3D.new(); var bx := BoxShape3D.new()
		bx.size = Vector3(2.2, 2.2, 2.2); col.shape = bx; portal.add_child(col)
		var lbl := Label3D.new(); lbl.text = String(cfg["prompt"]); lbl.position.y = 1.25
		lbl.font_size = 24; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
		lbl.modulate = Color(1.0, 0.88, 0.45); portal.add_child(lbl)
		add_child(portal)
	WoodPickupScript.spawn_stage1_woods(stage, data)


func is_inside_interior() -> bool:
	return _inside


func are_exteriors_hidden() -> bool:
	return _exterior_hidden


func find_nearby_portal(player: Node3D) -> Area3D:
	if not is_instance_valid(player): return null
	var best: Area3D = null; var best_d: float = 2.85
	for p: Node in get_tree().get_nodes_in_group("interior_portal"):
		var ip: Area3D = p as Area3D
		if not is_instance_valid(ip) or bool(ip.get("is_exit")) != _inside: continue
		var d: float = player.global_position.distance_to(ip.global_position)
		if d < best_d: best_d = d; best = ip
	return best


func trigger_portal(portal: Area3D, player: CharacterBody3D) -> bool:
	if not is_instance_valid(portal) or not is_instance_valid(player): return false
	if not _inside: return _enter(portal, player)
	return _exit(player)


func _enter(portal: Area3D, player: CharacterBody3D) -> bool:
	var t_scene: String = String(portal.get("target_scene"))
	if not ResourceLoader.exists(t_scene): return false
	var ps: PackedScene = load(t_scene) as PackedScene
	if ps == null: return false
	var room: Node3D = ps.instantiate() as Node3D
	if room == null: return false
	var e_off: Vector3 = portal.get("exit_offset") as Vector3
	_return_pos = portal.global_position + e_off; _return_pos.y = maxf(portal.global_position.y - 0.9, 0.05)
	_return_zone = String(portal.get("return_zone"))
	_set_exterior_state(false, player)
	_slot.add_child(room); _active_interior = room
	room.global_position = Vector3(portal.global_position.x, -60.0, portal.global_position.z)
	var spawn: Marker3D = room.get_node_or_null("EntrySpawn") as Marker3D
	player.global_position = spawn.global_position if spawn != null else room.global_position + Vector3(0, 0.2, 1.8)
	player.velocity = Vector3.ZERO; _inside = true
	AudioBank.play_one_shot(player, "DoorAudio", PackedStringArray(["village/door_open"]), 12.0, 0.05)
	var r_name: String = String(portal.get("room_name"))
	Events.interior_changed.emit(true, r_name)
	Events.region_changed.emit(r_name)
	return true


func _exit(player: CharacterBody3D) -> bool:
	if is_instance_valid(_active_interior):
		_active_interior.queue_free(); _active_interior = null
	_inside = false
	_set_exterior_state(true, player)
	var data: Object = _terrain_node.get("data") if _terrain_node != null else null
	var h: float = data.call("get_height", _return_pos) if data != null else _return_pos.y
	player.global_position = Vector3(_return_pos.x, (h if is_finite(h) else _return_pos.y) + 0.08, _return_pos.z)
	player.velocity = Vector3.ZERO
	var safety: Node = player.get_node_or_null("FallSafety")
	if safety != null: safety.set("fall_start_y", player.global_position.y)
	AudioBank.play_one_shot(player, "DoorAudio", PackedStringArray(["village/door_open"]), 12.0, 0.05)
	Events.interior_changed.emit(false, _return_zone)
	Events.region_changed.emit(_return_zone)
	return true


func _set_exterior_state(show: bool, player: CharacterBody3D) -> void:
	_exterior_hidden = not show
	if not show:
		_hidden_nodes.clear()
		for ch: Node in get_parent().get_children():
			if ch is CanvasLayer or KEEP_NODES.has(ch.name): continue
			if ch is Node3D and (ch as Node3D).visible:
				(ch as Node3D).visible = false; _hidden_nodes.append(ch)
	else:
		for ch: Node in _hidden_nodes:
			if is_instance_valid(ch) and ch is Node3D: (ch as Node3D).visible = true
		_hidden_nodes.clear()
	visible = show
	if is_instance_valid(_streamer_node):
		_streamer_node.set_process(show); (_streamer_node as Node3D).visible = show
	for ch: Node in player.get_children():
		if ch.name == "FallSafety" or (ch.get_script() != null and ch.get_script().resource_path.ends_with("Stage1MapBoundary.gd")):
			ch.set_physics_process(show)
	if show:
		var safety: Node = player.get_node_or_null("FallSafety")
		if safety != null: safety.set("fall_start_y", NAN)
