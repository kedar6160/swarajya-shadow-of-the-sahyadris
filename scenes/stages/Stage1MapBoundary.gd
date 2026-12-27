extends Node

const PLAYER_MARGIN := 0.4
const SAMPLE_INTERVAL := 0.5

var _player: CharacterBody3D
var _terrain_data: Object
var _last_valid: Vector2


func _ready() -> void:
	_player = get_parent() as CharacterBody3D
	var terrain: Node = _player.get_parent().get_node_or_null("Terrain3D")
	if terrain == null or terrain.get("data") == null:
		push_error("Stage 1 map boundary requires initialized Terrain3D data")
		set_physics_process(false)
		return
	_terrain_data = terrain.get("data")
	var height: float = _terrain_data.call("get_height", _player.global_position)
	if not is_finite(height):
		push_error("Stage 1 player spawn is outside the terrain")
		set_physics_process(false)
		return
	_player.global_position.y = height + 0.05
	_last_valid = Vector2(_player.global_position.x, _player.global_position.z)
	if not _is_inside_map(_last_valid):
		push_error("Stage 1 player spawn is too close to the terrain boundary")
		set_physics_process(false)


func _physics_process(_delta: float) -> void:
	var position := _player.global_position
	var target := Vector2(position.x, position.z)
	if target == _last_valid:
		return
	var steps := maxi(1, ceili(_last_valid.distance_to(target) / SAMPLE_INTERVAL))
	var safe := _last_valid
	for step in range(1, steps + 1):
		var point := _last_valid.lerp(target, float(step) / float(steps))
		if not _is_inside_map(point):
			_player.global_position = Vector3(safe.x, position.y, safe.y)
			_player.velocity.x = 0.0
			_player.velocity.z = 0.0
			_last_valid = safe
			return
		safe = point
	_last_valid = target


func _is_inside_map(point: Vector2) -> bool:
	for offset in [
		Vector2.ZERO,
		Vector2(-PLAYER_MARGIN, 0.0), Vector2(PLAYER_MARGIN, 0.0),
		Vector2(0.0, -PLAYER_MARGIN), Vector2(0.0, PLAYER_MARGIN),
		Vector2(-PLAYER_MARGIN, -PLAYER_MARGIN), Vector2(-PLAYER_MARGIN, PLAYER_MARGIN),
		Vector2(PLAYER_MARGIN, -PLAYER_MARGIN), Vector2(PLAYER_MARGIN, PLAYER_MARGIN),
	]:
		var sample: Vector2 = point + offset
		var height: float = _terrain_data.call("get_height", Vector3(sample.x, 0.0, sample.y))
		if not is_finite(height):
			return false
	return true
