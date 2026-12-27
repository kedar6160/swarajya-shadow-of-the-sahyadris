class_name SpatialAudioSetup
extends Node3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")

var water_player: AudioStreamPlayer3D
var forest_player: AudioStreamPlayer3D
var village_ambience_player: AudioStreamPlayer3D
var _is_night: bool = false
var _env_timer: float = 0.0
var _shop_timer: float = 1.5


func _ready() -> void:
	Events.time_phase_changed.connect(_on_time_phase_changed)
	call_deferred("_setup_emitters")


func _setup_emitters() -> void:
	var stage: Node3D = get_parent() as Node3D
	var water_anchor := Node3D.new(); water_anchor.name = "WaterStreamEmitter"; add_child(water_anchor)
	water_anchor.global_position = Vector3(460.0, 17.5, 788.0)
	water_player = AudioBank.make_player_3d(water_anchor, "WaterStreamAudio", 25.0, -14.0)
	var forest_marker: Marker3D = stage.get_node_or_null("Anchors/DenseForestAnchor") as Marker3D
	var forest_anchor := Node3D.new(); forest_anchor.name = "ForestWindEmitter"; add_child(forest_anchor)
	forest_anchor.global_position = forest_marker.global_position + Vector3(0.0, 3.0, 0.0) if forest_marker != null else Vector3(242.0, 22.0, 768.0)
	forest_player = AudioBank.make_player_3d(forest_anchor, "ForestWindAudio", 35.0, -16.0)
	var v_marker: Marker3D = stage.get_node_or_null("Anchors/VillageCenter") as Marker3D
	var v_anchor := Node3D.new(); v_anchor.name = "VillageAmbienceEmitter"; add_child(v_anchor)
	v_anchor.global_position = v_marker.global_position + Vector3(0.0, 3.0, 0.0) if v_marker != null else Vector3(64.0, 3.0, 800.0)
	village_ambience_player = AudioBank.make_player_3d(v_anchor, "VillageAmbienceAudio", 45.0, -18.0)
	_play_ambience()
	AudioBank.play_3d(water_player, PackedStringArray(["ambience/stream_water"]), 0.04, true)
	AudioBank.play_3d(forest_player, PackedStringArray(["ambience/forest_wind"]), 0.05, true)


func _on_time_phase_changed(is_night: bool) -> void:
	if _is_night == is_night and is_instance_valid(village_ambience_player) and village_ambience_player.playing:
		return
	_is_night = is_night
	_play_ambience()


func _play_ambience() -> void:
	if not is_instance_valid(village_ambience_player):
		return
	var stems: PackedStringArray = PackedStringArray(["ambience/crickets_night", "ambience/owls_night"]) if _is_night else PackedStringArray(["ambience/birds_day"])
	AudioBank.play_3d(village_ambience_player, stems, 0.05, true)


func _process(delta: float) -> void:
	_env_timer -= delta
	if _env_timer <= 0.0:
		_env_timer = 4.5
		if is_instance_valid(water_player) and not water_player.playing:
			AudioBank.play_3d(water_player, PackedStringArray(["ambience/stream_water"]), 0.04, true)
		if is_instance_valid(forest_player) and not forest_player.playing:
			AudioBank.play_3d(forest_player, PackedStringArray(["ambience/forest_wind"]), 0.05, true)
		if is_instance_valid(village_ambience_player) and not village_ambience_player.playing:
			_play_ambience()
	_shop_timer -= delta
	if _shop_timer <= 0.0:
		_shop_timer = randf_range(3.5, 6.5)
		_pulse_village_shops()


func _pulse_village_shops() -> void:
	var vz: Node = get_parent().get_node_or_null("ZoneStreamer/Zone_Village_Content")
	if vz == null:
		return
	var forge_audio: AudioStreamPlayer3D = vz.get_node_or_null("LoharForgeShop/ForgeAudio") as AudioStreamPlayer3D
	if is_instance_valid(forge_audio) and not forge_audio.playing:
		AudioBank.play_3d(forge_audio, PackedStringArray(["village/anvil_clank", "village/anvil_clank_2"]), 0.10)
	var stall_audio: AudioStreamPlayer3D = vz.get_node_or_null("BhajiwaliStall/BhajiwaliAudio") as AudioStreamPlayer3D
	if is_instance_valid(stall_audio) and not stall_audio.playing:
		AudioBank.play_3d(stall_audio, PackedStringArray(["village/market_call"]), 0.07)
