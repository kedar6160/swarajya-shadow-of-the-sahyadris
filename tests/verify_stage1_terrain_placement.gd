extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var menu_scene := load("res://ui/MainMenu.tscn") as PackedScene
	if menu_scene == null:
		_fail("Main menu did not load")
		return
	var menu := menu_scene.instantiate()
	root.add_child(menu)
	current_scene = menu
	menu.get_node("Buttons/Stage1").pressed.emit()
	await scene_changed
	var stage := current_scene
	if stage == null or stage.scene_file_path != "res://scenes/stages/Stage1_MonsoonTrail.tscn":
		_fail("Main menu did not start Stage 1")
		return
	var terrain: Node3D = stage.get_node("Terrain3D")
	var data: Object = terrain.get("data")
	var player := get_first_node_in_group("player") as CharacterBody3D
	if player == null:
		_fail("Stage 1 player did not spawn")
		return
	var boundary_attached := false
	for child in player.get_children():
		if child.get_script() != null and child.get_script().resource_path == "res://scenes/stages/Stage1MapBoundary.gd":
			boundary_attached = true
	if not boundary_attached:
		_fail("Stage 1 player has no map boundary")
		return
	var spawn_height: float = data.call("get_height", player.global_position)
	if not is_finite(spawn_height) or absf(player.global_position.y - spawn_height - 0.05) > 0.01:
		_fail("Player did not spawn at the terrain surface")
		return
	for i in 90:
		await physics_frame

	if terrain.global_position != Vector3.ZERO:
		_fail("Terrain moved with the Stage 1 starting area")
		return
	if player == null or not _near_surface(player, data) or not player.is_on_floor():
		_fail("Player did not land on the terrain")
		return

	var combat_setup: Node = stage.get_node("CombatSetup")
	var guard_count := 0
	for node in combat_setup.get_children():
		if node is CharacterBody3D:
			guard_count += 1
			var guard := node as CharacterBody3D
			if not _near_surface(guard, data):
				print("Guard floor: ", guard.is_on_floor(), " normal: ", guard.get_floor_normal(), " collisions: ", guard.get_slide_collision_count())
				for index: int in range(guard.get_slide_collision_count()):
					var hit: KinematicCollision3D = guard.get_slide_collision(index)
					print("Collision: ", hit.get_collider(), " at ", hit.get_position(), " normal ", hit.get_normal())
				_fail("Guard or ally is not on the terrain: %s, position %s, height %s" % [guard.get("npc_id"), guard.global_position, data.call("get_height", guard.global_position)])
				return
			var post: Vector3 = guard.get("_post") as Vector3
			if post.distance_to(guard.global_position) > 2.0:
				_fail("Guard moved away from its village post")
				return
	if guard_count != 4:
		_fail("Expected four Stage 1 guards and allies")
		return

	var villagers := stage.get_node("Dressing").get_children().filter(
		func(node: Node) -> bool: return node is CharacterBody3D
	)
	if villagers.size() != 8:
		_fail("Expected eight Stage 1 villagers")
		return
	var female_count: int = 0
	var male_count: int = 0
	var walkers: int = 0
	for villager in villagers:
		if not _near_surface(villager, data):
			_fail("Villager is not on the terrain")
			return
		if String(villager.get("npc_id")).begins_with("NF_"):
			female_count += 1
		elif String(villager.get("npc_id")).begins_with("NM_"):
			male_count += 1
		if int(villager.get("behavior")) == 1:
			walkers += 1
	if female_count != 4 or male_count != 4 or walkers < 2:
		_fail("Expected four female, four male and at least two walking villagers")
		return
	var builder: Node = stage.get_node("VillageBuilder")
	for landmark: String in ["PatilsWada", "Cottage1", "Cottage2", "Cottage3", "Cottage4", "Cottage5", "Cottage6", "VillageWell", "BullockCart", "OldTempleRuin", "FortBoundary"]:
		var node: Node3D = builder.get_node_or_null(landmark) as Node3D
		if node == null or not _near_surface(node, data):
			_fail("Missing or unsnapped landmark: " + landmark)
			return
	if stage.get_node_or_null("Water/WaterLake") == null or stage.get_node_or_null("Water/Stream") == null:
		_fail("Stage 1 water features are missing")
		return
	var probe := CharacterBody3D.new()
	stage.add_child(probe)
	probe.global_position = Vector3(1020.0, 0.0, 800.0)
	var boundary: Node = load("res://scenes/stages/Stage1MapBoundary.gd").new()
	probe.add_child(boundary)
	boundary.set_physics_process(false)
	probe.global_position.x = 1021.0
	boundary.call("_physics_process", 0.0)
	if not is_equal_approx(probe.global_position.x, 1021.0):
		_fail("Map boundary blocked movement inside the terrain")
		return
	probe.velocity = Vector3(5.0, 0.0, 0.0)
	probe.global_position.x = 1025.0
	boundary.call("_physics_process", 0.0)
	if probe.global_position.x + 0.4 >= 1024.0 or not is_zero_approx(probe.velocity.x):
		_fail("Map boundary did not stop movement beyond the terrain: position=%s velocity=%s" % [probe.global_position, probe.velocity])
		return
	var gap_probe := CharacterBody3D.new()
	stage.add_child(gap_probe)
	gap_probe.global_position = Vector3(384.0, 0.0, 1020.0)
	var gap_boundary: Node = load("res://scenes/stages/Stage1MapBoundary.gd").new()
	gap_probe.add_child(gap_boundary)
	gap_boundary.set_physics_process(false)
	gap_probe.global_position.z = 1800.0
	gap_boundary.call("_physics_process", 0.0)
	if gap_probe.global_position.z + 0.4 >= 1024.0:
		_fail("Map boundary allowed movement across a missing terrain region")
		return
	print("PASS: Stage 1 spawn, characters, landmarks and map boundary")
	stage.queue_free()
	await process_frame
	quit(0)


func _near_surface(body: Node3D, data: Object) -> bool:
	var height: float = data.call("get_height", body.global_position)
	return is_finite(height) and absf(body.global_position.y - height) < 0.5


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
