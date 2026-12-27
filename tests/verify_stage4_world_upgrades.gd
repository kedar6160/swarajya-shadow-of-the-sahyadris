extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var AudioBankScript: GDScript = load("res://scenes/shared/AudioBank.gd") as GDScript
	var looped_wind: AudioStream = AudioBankScript.call("load_stream", "ambience/forest_wind", true) as AudioStream
	_check(looped_wind != null and looped_wind is AudioStreamWAV, "Soundza stream must load for ambience/forest_wind")
	_check((looped_wind as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "Ambient WAV must have LOOP_FORWARD enabled")
	var slash: AudioStream = AudioBankScript.call("load_stream", "combat/sword_slash", false) as AudioStream
	_check(slash != null, "Soundza combat/sword_slash WAV must load")

	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for _i: int in range(25):
		await physics_frame
		await process_frame

	var spatial: Node = stage.get_node_or_null("SpatialAudio")
	for p_path: String in ["WaterStreamEmitter/WaterStreamAudio", "ForestWindEmitter/ForestWindAudio", "VillageAmbienceEmitter/VillageAmbienceAudio"]:
		var asp: AudioStreamPlayer3D = spatial.get_node_or_null(p_path) as AudioStreamPlayer3D
		_check(asp != null and asp.stream != null and asp.stream is AudioStreamWAV, "Missing wired stream on " + p_path)
		_check((asp.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD, "Loop disabled on " + p_path)

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var cam_pivot: Node3D = player.get_node("CameraPivot") as Node3D
	var spring: SpringArm3D = cam_pivot.get_node("SpringArm3D") as SpringArm3D
	var cam: Camera3D = spring.get_node("Camera3D") as Camera3D
	_check(cam.near >= 0.05 and cam.near <= 0.12, "Camera3D.near out of range: %.3f" % cam.near)
	_check(spring.margin >= 0.20, "SpringArm3D.margin too tight: %.2f" % spring.margin)

	var guide: Node3D = get_first_node_in_group("guide_npc") as Node3D
	_check(guide != null and guide.get_node_or_null("TalkKit") is NPCTalkKit, "GuideNPC must have NPCTalkKit")
	guide.call("interact")
	await process_frame
	_check(bool((guide.get_node("TalkKit") as NPCTalkKit).is_running()), "GuideNPC NPCTalkKit must run on interact()")

	var lohar: Node3D = get_first_node_in_group("ironsmith") as Node3D
	_check(lohar != null, "Ironsmith_Lohar missing")
	_check(String(lohar.get("model_path")).ends_with("npcNormalMaleIdle.fbx"), "Lohar must use verified male rig npcNormalMaleIdle.fbx")
	_check(lohar.get_node_or_null("TalkKit") is NPCTalkKit, "Ironsmith_Lohar must have NPCTalkKit")

	var vz: Node = stage.get_node_or_null("ZoneStreamer/Zone_Village_Content")
	var kids_root: Node = vz.get_node_or_null("VillageKids")
	_check(kids_root != null and kids_root.get_child_count() >= 4, "VillageZone VillageKids must spawn >= 4 children")
	for k: Node in kids_root.get_children():
		_check(k.is_in_group("team_N") and bool(k.get_node("CombatComponent").get("invulnerable")), "Village kid must be invulnerable team_N")
		var v: Node3D = k.get_node("Visual") as Node3D
		_check(v.scale.y < 0.85 or (v.get("model_scale") as Vector3).y < 0.85, "Village kid must use child scale")
		var ap: AnimationPlayer = v.get("animation_player") as AnimationPlayer
		_check(ap != null and ap.has_animation(&"shared/idle") and (ap.has_animation(&"shared/child_walk") or ap.has_animation(&"shared/happy_walk")), "Kid missing shared movement clips")

	var vb: Node = stage.get_node("VillageBuilder")
	var cart: Node = vb.get_node_or_null("BullockCart")
	_check(cart != null and cart.find_children("*", "StaticBody3D", true, false).size() >= 1 and cart.find_children("*", "MeshInstance3D", true, false).size() >= 1, "BullockCart model/collider invalid")

	var animals: Node = stage.get_node("Animals")
	_check(animals.get_child_count() == 5, "Expected 5 village animals")
	var cow_or_bull_meshes: int = 0
	for a: Node in animals.get_children():
		if int(a.get("species")) in [2, 3]:
			_check(a.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Cow/Bull missing mesh")
			_check(a.get("_ext_player") == null, "Unrigged cow/bull should skip skeleton animation player")
			cow_or_bull_meshes += 1
	_check(cow_or_bull_meshes == 2, "Expected 2 unrigged cow/bull cattle in village")
	var wildlife: Node = stage.get_node_or_null("Wildlife")
	_check(wildlife != null and wildlife.get_child_count() == 4, "Expected 4 wildlife actors (horse, peacock, boar, fox)")

	var day_night: Node = stage.get_node("DayNight")
	day_night.set("cycle_enabled", false)
	day_night.call("set_time_of_day", 8.5)
	await process_frame
	var moon: MeshInstance3D = day_night.get_node_or_null("Moon") as MeshInstance3D
	_check(moon != null and not moon.visible, "Moon must hide during daytime")
	day_night.call("set_time_of_day", 22.5)
	await process_frame
	_check(moon.visible, "Moon must be visible at night (22:30)")
	var sun: DirectionalLight3D = stage.get("sun_light") as DirectionalLight3D
	_check(sun.light_energy >= 0.35 and sun.light_color.b > sun.light_color.r, "Night moonlight must be cool-silver and readable")

	print("PASS: Soundza SFX/loops, TalkKit, kids, bullcart/cattle/wildlife, Moon, Lohar rig & sprint camera fix verified")
	stage.queue_free()
	await process_frame
	quit(0)


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		quit(1)
