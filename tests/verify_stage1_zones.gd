extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var hud: CanvasLayer = stage.get_node("HUD") as CanvasLayer
	var title: Label = hud.get_node("Root/RegionTitle") as Label
	for index: int in range(5):
		await physics_frame
	if title.text != "Sahyadri Base Village":
		_fail("Entering the village did not announce the region")
		return
	var combat: Node = player.get_node("CombatComponent")
	player.set_physics_process(false)
	player.get_node("FallSafety").set_physics_process(false)
	for child: Node in player.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("Stage1MapBoundary.gd"):
			child.set_physics_process(false)
	var regions: Array[Dictionary] = [
		{"position": Vector3(242, 19, 768), "title": "Forest Trail"},
		{"position": Vector3(465, 20, 768), "title": "Sahyadri Plateau"},
		{"position": Vector3(660, 110, 650), "title": "Fort Ridge"},
	]
	for region: Dictionary in regions:
		player.global_position = region["position"] as Vector3
		for index: int in range(5):
			await physics_frame
		if title.text != String(region["title"]):
			_fail("Region did not announce: " + String(region["title"]))
			return
	player.global_position.y = -512.0
	for index: int in range(5):
		await physics_frame
	if float(combat.get("health")) != 0.0:
		_fail("Cliff kill zone did not defeat the player")
		return
	print("PASS: four region titles and cliff kill zone")
	stage.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
