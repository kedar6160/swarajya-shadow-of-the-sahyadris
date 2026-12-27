extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var events: Node = root.get_node("Events")
	var phases: Array[bool] = []
	events.connect("time_phase_changed", func(night: bool) -> void: phases.append(night))

	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for _i: int in range(25):
		await physics_frame
		await process_frame

	var day_night: Node = stage.get_node_or_null("DayNight")
	_check(day_night != null, "DayNight node missing on Stage1_MonsoonTrail")
	day_night.set("cycle_enabled", false)
	day_night.call("set_time_of_day", 8.5)
	await process_frame
	_check(not bool(day_night.call("is_night_time")), "Stage1 must start in daytime (~08:30)")

	var torches: Array = day_night.call("get_torches") as Array
	_check(torches.size() == 5, "Expected 5 night torches/braziers, got %d" % torches.size())
	for t: Node in torches:
		_check(t is OmniLight3D and not (t as OmniLight3D).visible, "Torches must be OFF at 08:30")

	day_night.call("set_time_of_day", 18.5)
	await process_frame
	_check(bool(day_night.call("is_night_time")), "18:30 must count as night time")
	for t: Node in torches:
		_check((t as OmniLight3D).visible, "All 5 torches must turn ON at dusk/night")
	_check(phases.has(true), "Events.time_phase_changed(true) did not emit at dusk")

	day_night.call("set_time_of_day", 6.0)
	await process_frame
	_check(not bool(day_night.call("is_night_time")), "06:00 dawn must return to daytime")
	for t: Node in torches:
		_check(not (t as OmniLight3D).visible, "All 5 torches must turn OFF at dawn (06:00)")
	_check(phases.has(false), "Events.time_phase_changed(false) did not emit at dawn")

	for _tap: int in range(3):
		await _tap_action("toggle_day_night")
	_check(bool(day_night.call("is_night_time")), "[T] toggle_day_night did not cycle into night")
	await _tap_action("toggle_day_night")
	_check(not bool(day_night.call("is_night_time")), "[T] toggle_day_night did not wrap back to day")

	var spatial: Node = stage.get_node_or_null("SpatialAudio")
	_check(spatial != null, "SpatialAudio node missing on Stage1")
	_check_audio(spatial.get_node_or_null("WaterStreamEmitter/WaterStreamAudio") as AudioStreamPlayer3D, 25.0, "WaterStreamAudio")
	_check_audio(spatial.get_node_or_null("ForestWindEmitter/ForestWindAudio") as AudioStreamPlayer3D, 35.0, "ForestWindAudio")
	_check_audio(spatial.get_node_or_null("VillageAmbienceEmitter/VillageAmbienceAudio") as AudioStreamPlayer3D, 45.0, "VillageAmbienceAudio")

	var vz: Node = stage.get_node_or_null("ZoneStreamer/Zone_Village_Content")
	_check(vz != null, "Zone_Village_Content must be streamed at start")
	_check_audio(vz.get_node_or_null("LoharForgeShop/ForgeAudio") as AudioStreamPlayer3D, 18.0, "ForgeAudio")
	_check_audio(vz.get_node_or_null("BhajiwaliStall/BhajiwaliAudio") as AudioStreamPlayer3D, 15.0, "BhajiwaliAudio")

	var villager: Node = get_first_node_in_group("team_N")
	_check(villager != null, "Expected a team_N villager in scene")
	_check_audio(villager.get_node_or_null("VillagerVoiceAudio") as AudioStreamPlayer3D, 10.0, "VillagerVoiceAudio")

	var animal_audio: AudioStreamPlayer3D = stage.get_node("Animals").find_child("AnimalAudio", true, false) as AudioStreamPlayer3D
	_check_audio(animal_audio, 15.0, "AnimalAudio")

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var walk_ev := InputEventAction.new(); walk_ev.action = "move_forward"; walk_ev.pressed = true
	Input.parse_input_event(walk_ev)
	for _i: int in range(20):
		await physics_frame
		await process_frame
	walk_ev.pressed = false
	Input.parse_input_event(walk_ev)
	_check_audio(player.get_node_or_null("FootstepAudio") as AudioStreamPlayer3D, 14.0, "FootstepAudio")

	var combat: Node = player.get_node("CombatComponent")
	combat.call("attack")
	_check_audio(player.get_node_or_null("CombatSlashAudio") as AudioStreamPlayer3D, 18.0, "CombatSlashAudio")

	var controls_lbl: Label = stage.get_node_or_null("HUD/Root/ControlsBar/ControlsLabel") as Label
	_check(controls_lbl != null and controls_lbl.text.contains("[T] Time"), "HUD ControlsLabel must show [T] Time")

	print("PASS: Sprint 3 Day/Night cycle, 5 torches, Events.time_phase_changed, and 3D spatial audio verified")
	stage.queue_free()
	await process_frame
	quit(0)


func _check_audio(p: AudioStreamPlayer3D, expected_dist: float, label: String) -> void:
	_check(is_instance_valid(p), label + " AudioStreamPlayer3D missing")
	_check(is_equal_approx(p.max_distance, expected_dist), "%s max_distance expected %.1f got %.1f" % [label, expected_dist, p.max_distance])


func _tap_action(action_name: StringName) -> void:
	var ev := InputEventAction.new()
	ev.action = action_name
	ev.pressed = true
	Input.parse_input_event(ev)
	await process_frame
	ev.pressed = false
	Input.parse_input_event(ev)
	await process_frame


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		quit(1)
		assert(false, msg)
