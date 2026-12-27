class_name ZoneStreamer
extends Node3D

const ZONES: Array[Dictionary] = [
	{"id": &"Zone_Village", "anchor": "VillageCenter", "scene": "res://scenes/stages/zones/VillageZone.tscn", "load_r": 135.0, "unload_r": 190.0},
	{"id": &"Zone_DenseForest", "anchor": "DenseForestAnchor", "scene": "res://scenes/stages/zones/DenseForestZone.tscn", "load_r": 135.0, "unload_r": 190.0},
	{"id": &"Zone_TempleTraining", "anchor": "TempleTrainingAnchor", "scene": "res://scenes/stages/zones/TempleTrainingZone.tscn", "load_r": 145.0, "unload_r": 200.0},
	{"id": &"Zone_Fort", "anchor": "FortGate", "scene": "res://scenes/stages/zones/FortZone.tscn", "load_r": 155.0, "unload_r": 215.0},
]

var _entries: Array[Dictionary] = []
var _player: Node3D
var _terrain_data: Object


func _ready() -> void:
	var terrain: Node = get_parent().get_node_or_null("Terrain3D")
	if terrain != null:
		_terrain_data = terrain.get("data")
	var anchors: Node = get_parent().get_node_or_null("Anchors")
	for cfg: Dictionary in ZONES:
		var anchor: Marker3D = anchors.get_node_or_null(String(cfg["anchor"])) as Marker3D if anchors != null else null
		if anchor == null:
			continue
		_entries.append({
			"id": cfg["id"],
			"anchor": anchor,
			"scene": String(cfg["scene"]),
			"load_r": float(cfg["load_r"]),
			"unload_r": float(cfg["unload_r"]),
			"loading": false,
			"instance": null,
		})
	call_deferred("_step_streaming")


func _process(_delta: float) -> void:
	_step_streaming()


func _step_streaming() -> void:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Node3D
	if not is_instance_valid(_player):
		return
	var p_pos: Vector3 = _player.global_position
	for entry: Dictionary in _entries:
		var anchor: Marker3D = entry["anchor"] as Marker3D
		if not is_instance_valid(anchor):
			continue
		var dist: float = Vector2(p_pos.x - anchor.global_position.x, p_pos.z - anchor.global_position.z).length()
		var inst: Node3D = entry["instance"] as Node3D
		var path: String = String(entry["scene"])
		if is_instance_valid(inst):
			if dist > float(entry["unload_r"]):
				inst.queue_free()
				entry["instance"] = null
			continue
		if bool(entry["loading"]):
			var st: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(path)
			if st == ResourceLoader.THREAD_LOAD_LOADED:
				entry["loading"] = false
				var packed: PackedScene = ResourceLoader.load_threaded_get(path) as PackedScene
				if packed != null:
					var spawned: Node3D = packed.instantiate() as Node3D
					if spawned != null:
						spawned.name = String(entry["id"]) + "_Content"
						add_child(spawned)
						spawned.global_position = anchor.global_position
						_snap_zone_props(spawned)
						entry["instance"] = spawned
			elif st == ResourceLoader.THREAD_LOAD_FAILED or st == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
				entry["loading"] = false
				push_warning("ZoneStreamer failed loading: " + path)
			continue
		if dist <= float(entry["load_r"]) and ResourceLoader.exists(path):
			if ResourceLoader.load_threaded_request(path) == OK:
				entry["loading"] = true


func _snap_zone_props(zone_root: Node3D) -> void:
	if _terrain_data == null:
		return
	for child: Node in zone_root.get_children():
		if child is Node3D:
			var n: Node3D = child as Node3D
			var h: float = _terrain_data.call("get_height", n.global_position)
			if is_finite(h):
				n.global_position.y = h


func get_loaded_zones() -> Array[StringName]:
	var active: Array[StringName] = []
	for entry: Dictionary in _entries:
		if is_instance_valid(entry["instance"] as Node3D):
			active.append(entry["id"] as StringName)
	return active
