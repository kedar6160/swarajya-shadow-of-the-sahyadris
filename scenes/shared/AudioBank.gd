class_name AudioBank
extends RefCounted

const AUDIO_ROOT: String = "res://assets/audio/"
const SOUNDZA_ROOT: String = "res://addons/soundza_game_sfx_starter/"
const SOUNDZA_MAP: Dictionary[String, String] = {
	"village/footstep_1": "footsteps/mud_steps_5.wav",
	"village/footstep_2": "footsteps/soil_steps.wav",
	"village/footstep_sprint": "footsteps/running_footsteps_on_wet_grass.wav",
	"village/anvil_clank": "swords_melee/metal_hammer_hit_1.wav",
	"village/anvil_clank_2": "swords_melee/metal_hammer_hit_2.wav",
	"village/chatter_1": "ui_menu/soft_ui_tap.wav",
	"village/chatter_2": "ui_menu/mouse_click_warm.wav",
	"village/market_call": "doors_switches/wood_door_knock.wav",
	"combat/sword_slash": "swords_melee/sword_slash.wav",
	"combat/sword_slash_2": "swords_melee/sword_attack_3.wav",
	"combat/parry_clang": "swords_melee/sword_clash_1.wav",
	"combat/hit_impact": "swords_melee/sword_slash_hit.wav",
	"combat/hit_impact_2": "swords_melee/sword_hits_body.wav",
	"ambience/stream_water": "footsteps/wet_footstep_1.wav",
	"ambience/forest_wind": "whooshes_swings/fast_air_whoosh.wav",
	"ambience/birds_day": "jingles_stingers/seashell_wind_chime.wav",
	"ambience/crickets_night": "ui_menu/button_tick.wav",
	"ambience/owls_night": "magic/soft_poof.wav",
	"animals/dog_bark": "hits_impacts/cartoon_thud_impact.wav",
	"animals/cat_meow": "ui_menu/mouth_pop_click.wav",
	"animals/cow_moo": "hits_impacts/deep_bonk_hit.wav",
	"animals/horse_hoof": "footsteps/hiking_boot_footsteps_on_stone.wav",
	"animals/horse_gallop": "footsteps/footstep_on_dirt_and_gravel.wav",
	"ui/voice_blip": "ui_menu/soft_ui_tap.wav",
	"combat/fire_ignite": "explosions/fire_burst_explosion.wav",
	"village/door_open": "doors_switches/wooden_door_creak.wav",
	"village/pickup_wood": "doors_switches/wood_door_knock.wav",
}


static func load_stream(stem_or_path: String, loop: bool = false) -> AudioStream:
	if stem_or_path.is_empty():
		return null
	var candidates: PackedStringArray = []
	if stem_or_path.begins_with("res://"):
		candidates.append(stem_or_path)
	else:
		candidates.append(AUDIO_ROOT + stem_or_path + ".ogg")
		candidates.append(AUDIO_ROOT + stem_or_path + ".wav")
		if SOUNDZA_MAP.has(stem_or_path):
			candidates.append(SOUNDZA_ROOT + SOUNDZA_MAP[stem_or_path])
	for path: String in candidates:
		if ResourceLoader.exists(path):
			var stream: AudioStream = load(path) as AudioStream
			if stream == null:
				continue
			if loop and stream is AudioStreamWAV:
				var wav: AudioStreamWAV = (stream as AudioStreamWAV).duplicate() as AudioStreamWAV
				wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
				wav.loop_begin = 0
				wav.loop_end = maxi(1, int(wav.get_length() * float(wav.mix_rate)))
				return wav
			return stream
	return null


static func make_player_3d(parent: Node3D, node_name: String, max_dist: float, volume_db: float = -4.0) -> AudioStreamPlayer3D:
	var existing: AudioStreamPlayer3D = parent.get_node_or_null(node_name) as AudioStreamPlayer3D
	if is_instance_valid(existing):
		existing.max_distance = max_dist
		existing.volume_db = volume_db
		return existing
	var player := AudioStreamPlayer3D.new()
	player.name = node_name
	player.max_distance = max_dist
	player.unit_size = maxf(2.0, max_dist * 0.25)
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
	player.volume_db = volume_db
	parent.add_child(player)
	return player


static func play_3d(player: AudioStreamPlayer3D, stems: PackedStringArray, pitch_jitter: float = 0.08, loop: bool = false) -> void:
	if not is_instance_valid(player) or stems.is_empty():
		return
	var loaded: Array[AudioStream] = []
	for s: String in stems:
		var st: AudioStream = load_stream(s, loop)
		if st != null:
			loaded.append(st)
	if loaded.is_empty():
		return
	player.stream = loaded[randi() % loaded.size()]
	player.pitch_scale = randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
	player.play()


static func play_one_shot(parent: Node3D, node_name: String, stems: PackedStringArray, max_dist: float = 16.0, pitch_jitter: float = 0.08, volume_db: float = -4.0) -> void:
	if not is_instance_valid(parent):
		return
	var player: AudioStreamPlayer3D = make_player_3d(parent, node_name, max_dist, volume_db)
	play_3d(player, stems, pitch_jitter)
