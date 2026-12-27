extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	var guard: CharacterBody3D = get_first_node_in_group("guards") as CharacterBody3D
	guard.set_physics_process(false)
	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	player.set_physics_process(false)
	player.get_node("FallSafety").set_physics_process(false)
	for child: Node in player.get_children():
		if child.get_script() != null and child.get_script().resource_path.ends_with("Stage1MapBoundary.gd"):
			child.set_physics_process(false)
	guard.global_position = Vector3(60, 0.1, 770)
	guard.rotation.y = 0.0
	player.global_position = Vector3(60, 0.1, 765)
	guard.set("_player", player)
	for index: int in range(3):
		await physics_frame
	if not bool(guard.call("_can_see_player")):
		_fail("The guard could not see a player directly in front")
		return
	var blocker: StaticBody3D = StaticBody3D.new()
	var collision: CollisionShape3D = CollisionShape3D.new()
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(3, 3, 0.5)
	collision.shape = shape
	blocker.add_child(collision)
	stage.add_child(blocker)
	blocker.global_position = Vector3(60, 1.5, 767.5)
	for index: int in range(3):
		await physics_frame
	if bool(guard.call("_can_see_player")):
		_fail("The guard saw through a solid wall")
		return
	blocker.queue_free()
	guard.call("_update_detection", 10.0, true)
	if bool(guard.get("_arguing")):
		_fail("The guard reacted at exactly 10 seconds")
		return
	guard.call("_update_detection", 0.01, true)
	if not bool(guard.get("_arguing")) or int(guard.get("state")) != 1:
		_fail("The guard did not start an argument after 10 seconds")
		return
	guard.call("_update_detection", 1.5, true)
	if int(guard.get("state")) != 2:
		_fail("The guard did not fight after the argument")
		return
	guard.call("_update_detection", 4.99, false)
	if int(guard.get("state")) != 2:
		_fail("The guard stopped chasing too early")
		return
	guard.call("_update_detection", 0.01, false)
	if int(guard.get("state")) != 0:
		_fail("The guard did not stop after 5 seconds without sight")
		return
	guard.call("_update_detection", 9.0, true)
	guard.call("_update_detection", 0.01, false)
	guard.call("_update_detection", 2.0, true)
	if bool(guard.get("_arguing")):
		_fail("Interrupted sight incorrectly carried over toward detection")
		return
	print("PASS: guard line of sight, argument, combat and disengagement timing")
	stage.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
