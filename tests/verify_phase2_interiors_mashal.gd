extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	for sp: String in ["res://scenes/interiors/FarmhouseInterior.tscn", "res://scenes/interiors/PatilWadaInterior.tscn", "res://scenes/interiors/GothaInterior.tscn"]:
		var ps: PackedScene = load(sp) as PackedScene
		_check(ps != null, "Interior scene failed load: " + sp)
		var inst: Node = ps.instantiate()
		_check(inst.get_node_or_null("EntrySpawn") != null and inst.get_node_or_null("ExitPortal") != null, "Missing EntrySpawn/ExitPortal in " + sp)
		inst.free()

	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for _i: int in range(18):
		await physics_frame
		await process_frame

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var im: Node = stage.get_node_or_null("InteriorManager")
	var tm: Node = stage.get_node_or_null("TaskManager")
	var hud: CanvasLayer = stage.get_node("HUD") as CanvasLayer
	_check(im != null and tm != null, "InteriorManager / TaskManager missing")

	# 1. Wood pickup & Prompt + Mashal First-Person Ignition + Off-hand LeftHand Torch
	var woods: Array[Node] = get_nodes_in_group("wood_pickup")
	_check(woods.size() >= 5, "Expected >= 5 collectible Dry Wood pickups, got %d" % woods.size())
	var w0: Node3D = woods[0] as Node3D
	player.global_position = w0.global_position + Vector3(0.0, 0.0, 1.2)
	await physics_frame
	await process_frame
	var prompt_lbl: Label = hud.get_node("Root/PromptBar/Prompt") as Label
	_check(prompt_lbl.text.contains("Dry Wood"), "HUD PromptBar missing Dry Wood prompt: " + prompt_lbl.text)
	await _tap("interact_takedown")
	var ms: Node = player.get_node_or_null("MashalSystem")
	_check(ms != null and int(ms.get("wood_count")) == 1, "Pressing [E] must collect Dry Wood (count=1)")
	await _tap("craft_mashal")
	_check(bool(ms.get("is_igniting")) and int(ms.get("wood_count")) == 0, "[F] must consume wood and start First-Person ignition")
	var fp_cam: Camera3D = player.get_node_or_null("FirstPersonCamera") as Camera3D
	_check(fp_cam != null and fp_cam.current, "FirstPersonCamera must become active during Mashal ignition")
	for _f: int in range(240):
		await physics_frame
		await process_frame
		if not bool(ms.get("is_igniting")): break
	_check(not bool(ms.get("is_igniting")) and bool(ms.get("has_mashal")) and bool(ms.get("mashal_lit")), "Mashal must finish igniting and stay lit")
	var tp_cam: Camera3D = player.get_node("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	_check(tp_cam.current, "Third-person camera must resume after First-Person ignition")
	_check(ms.get("_torch_attach") != null and (ms.get("_torch_root") as Node3D).visible and (ms.get("_torch_light") as OmniLight3D).visible, "Lit Mashal must be attached to LeftHand with light visible")
	await _tap("craft_mashal")
	_check(not bool(ms.get("mashal_lit")), "[F] again must toggle/extinguish Mashal")
	await _tap("craft_mashal")
	_check(bool(ms.get("mashal_lit")), "[F] again must relight Mashal")
	print("PASS 1: Wood gathering, First-Person Mashal ignition & off-hand toggle verified")

	# 2. Enterable Interiors & Clean Exterior Culling
	var doors: Array = ["FarmhouseDoor", "PatilWadaDoor", "GothaDoor"]
	for dn: String in doors:
		var door: Area3D = im.get_node_or_null(dn) as Area3D
		_check(door != null, "Missing doorway portal: " + dn)
		player.global_position = door.global_position + Vector3(0.0, -0.8, 0.4)
		for _s: int in range(4): await physics_frame
		_check(prompt_lbl.text.contains("Enter"), "HUD prompt missing Enter near %s: %s" % [dn, prompt_lbl.text])
		await _tap("interact_takedown")
		for _s: int in range(4): await physics_frame; await process_frame
		_check(bool(im.call("is_inside_interior")) and bool(im.call("are_exteriors_hidden")), "Inside %s must cull/hide exterior world" % dn)
		_check(not (stage.get_node("Terrain3D") as Node3D).visible and not (stage.get_node("VillageProps") as Node3D).visible, "Terrain3D & VillageProps must be hidden while inside " + dn)
		var slot: Node = stage.get_node("InteriorSlot")
		_check(slot.get_child_count() == 1, "InteriorSlot must hold active interior room for " + dn)
		var ex_portal: Area3D = slot.get_child(0).get_node("ExitPortal") as Area3D
		player.global_position = ex_portal.global_position + Vector3(0.0, -0.7, -0.3)
		for _s: int in range(4): await physics_frame
		_check(prompt_lbl.text.contains("Exit"), "HUD prompt missing Exit inside %s: %s" % [dn, prompt_lbl.text])
		await _tap("interact_takedown")
		for _s: int in range(4): await physics_frame; await process_frame
		_check(not bool(im.call("is_inside_interior")) and not bool(im.call("are_exteriors_hidden")), "Exiting %s must restore exterior world" % dn)
		_check((stage.get_node("Terrain3D") as Node3D).visible and (stage.get_node("VillageProps") as Node3D).visible, "Terrain3D & VillageProps must be visible after exit")

	print("PASS 2: Farmhouse, Patil Wada, Gotha interiors, exterior culling & exit restore verified")
	stage.queue_free()
	await process_frame
	quit(0)

func _tap(action: StringName) -> void:
	var ev := InputEventAction.new(); ev.action = action; ev.pressed = true; Input.parse_input_event(ev)
	await process_frame; await physics_frame
	ev.pressed = false; Input.parse_input_event(ev)
	await process_frame; await physics_frame

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg); quit(1)
