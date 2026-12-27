extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var hud: CanvasLayer = stage.get_node("HUD") as CanvasLayer
	var title: Label = hud.get_node("Root/RegionTitle") as Label
	var zone_badge: Label = hud.get_node("Root/ZoneBadge/ZoneName") as Label
	var streamer: Node = stage.get_node_or_null("ZoneStreamer")
	if streamer == null:
		_fail("ZoneStreamer missing on Stage 1")
		return
	for index: int in range(15):
		await physics_frame
		await process_frame
	if title.text != "Village" or zone_badge.text != "ZONE: Village":
		_fail("Entering the village did not update RegionTitle/ZoneBadge: %s / %s" % [title.text, zone_badge.text])
		return
	if not (streamer.call("get_loaded_zones") as Array).has(&"Zone_Village"):
		_fail("ZoneStreamer did not stream Zone_Village near spawn")
		return
	var combat: Node = player.get_node("CombatComponent")
	player.set_physics_process(false)
	player.get_node("FallSafety").set_physics_process(false)
	for child: Node in player.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("Stage1MapBoundary.gd"):
			child.set_physics_process(false)
	var regions: Array[Dictionary] = [
		{"position": Vector3(50, 1, 862), "title": "Ragho's Farm & Farmhouse", "zone": &""},
		{"position": Vector3(20, 1, 832), "title": "Tabela / Gotha", "zone": &""},
		{"position": Vector3(208, 19, 774), "title": "Dense Forest", "zone": &"Zone_DenseForest"},
		{"position": Vector3(396, 17, 756), "title": "Temple Ruins — Training", "zone": &"Zone_TempleTraining"},
		{"position": Vector3(565, 110, 578), "title": "Fort", "zone": &"Zone_Fort"},
	]
	for region: Dictionary in regions:
		player.global_position = region["position"] as Vector3
		for index: int in range(18):
			await physics_frame
			await process_frame
		if title.text != String(region["title"]) or zone_badge.text != "ZONE: " + String(region["title"]):
			_fail("Region did not announce cleanly: %s / %s" % [title.text, zone_badge.text])
			return
		var z_id: StringName = region["zone"] as StringName
		if z_id != &"":
			var loaded: Array = streamer.call("get_loaded_zones") as Array
			if not loaded.has(z_id):
				_fail("ZoneStreamer failed to stream zone: " + String(z_id))
				return
	if (streamer.call("get_loaded_zones") as Array).has(&"Zone_Village"):
		_fail("ZoneStreamer failed to unload distant Zone_Village at Fort")
		return
	player.global_position.y = -512.0
	for index: int in range(5):
		await physics_frame
	if float(combat.get("health")) != 0.0:
		_fail("Cliff kill zone did not defeat the player")
		return
	print("PASS: four region titles, ZoneStreamer threaded load/unload, and cliff kill zone")
	stage.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
