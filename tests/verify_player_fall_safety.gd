extends SceneTree


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var player: CharacterBody3D = (load("res://scenes/player/Player.tscn") as PackedScene).instantiate()
	root.add_child(player)
	player.set_physics_process(false)
	var safety: Node = player.get_node("FallSafety")
	safety.set_physics_process(false)
	var combat: Node = player.get_node("CombatComponent")
	if not is_equal_approx(player.floor_max_angle, deg_to_rad(45.0)):
		_fail("Player slope limit is not 45 degrees")
		return
	player.global_position.y = 20.0
	safety.call("_physics_process", 0.0)
	player.global_position.y = 24.0
	safety.call("_physics_process", 0.0)
	player.global_position.y = 14.0
	safety.call("_physics_process", 0.0)
	if float(combat.get("health")) <= 0.0:
		_fail("A 10 metre fall must not be lethal")
		return
	player.global_position.y = 13.99
	player.set_physics_process(true)
	safety.call("_physics_process", 0.0)
	if float(combat.get("health")) != 0.0 or player.is_physics_processing() or player.collision_layer != 0:
		_fail("A fall over 10 metres did not use the player defeat path")
		return
	print("PASS: player slope limit and fall defeat")
	player.queue_free()
	await process_frame
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
