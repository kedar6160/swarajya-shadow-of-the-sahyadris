class_name AudioBank
extends RefCounted

const AUDIO_ROOT: String = "res://assets/audio/"


static func load_stream(stem_or_path: String) -> AudioStream:
	if stem_or_path.is_empty():
		return null
	var candidates: PackedStringArray = []
	if stem_or_path.begins_with("res://"):
		candidates.append(stem_or_path)
	else:
		candidates.append(AUDIO_ROOT + stem_or_path + ".ogg")
		candidates.append(AUDIO_ROOT + stem_or_path + ".wav")
	for path: String in candidates:
		if ResourceLoader.exists(path):
			return load(path) as AudioStream
	return null


static func make_player_3d(parent: Node3D, node_name: String, max_dist: float, volume_db: float = -4.0) -> AudioStreamPlayer3D:
	var existing: AudioStreamPlayer3D = parent.get_node_or_null(node_name) as AudioStreamPlayer3D
	if is_instance_valid(existing):
		existing.max_distance = max_dist
		return existing
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	player.max_distance = max_dist
	player.unit_size = maxf(2.0, max_dist * 0.25)
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.volume_db = volume_db
	parent.add_child(player)
	return player


static func play_3d(player: AudioStreamPlayer3D, stems: PackedStringArray, pitch_jitter: float = 0.08) -> void:
	if not is_instance_valid(player) or stems.is_empty():
		return
	var loaded: Array[AudioStream] = []
	for s: String in stems:
		var st: AudioStream = load_stream(s)
		if st != null:
			loaded.append(st)
	if loaded.is_empty():
		return
	player.stream = loaded[randi() % loaded.size()]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


static func play_one_shot(parent: Node3D, node_name: String, stems: PackedStringArray, max_dist: float = 16.0, pitch_jitter: float = 0.08) -> void:
	if not is_instance_valid(parent):
		return
	var player: AudioStreamPlayer3D = make_player_3d(parent, node_name, max_dist)
	play_3d(player, stems, pitch_jitter)
