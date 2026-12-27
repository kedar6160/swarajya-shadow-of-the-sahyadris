extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var s1_packed: PackedScene = load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene
	_check(s1_packed != null, "Stage1 failed to load")
	var s1: Node = s1_packed.instantiate()
	root.add_child(s1)
	for _i: int in range(12):
		await process_frame
		await physics_frame

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var hud: CanvasLayer = s1.find_children("*", "CanvasLayer", true, false)[0] as CanvasLayer
	var cam_pivot: Node3D = player.get_node("CameraPivot") as Node3D
	var visual: Node3D = player.get_node("Visual") as Node3D
	var combat: Node = player.get_node("CombatComponent")
	var equip: Node = player.get_node("EquipmentComponent")
	var anim: Node = player.get_node("AnimationTree")

	# 1. Verify Terrain3D, PoP Camera, Gravity 20, & HUD mouse pass-through
	var terrain: Node = s1.get_node_or_null("Terrain3D")
	_check(terrain != null and str(terrain.get("data_directory")) == "res://assets/terrain/stage1" and int(terrain.get("collision_mode")) == 3, "Terrain3D node & collision invalid")
	var spring: SpringArm3D = cam_pivot.get_node("SpringArm3D") as SpringArm3D
	var cam3d: Camera3D = spring.get_node("Camera3D") as Camera3D
	_check(is_equal_approx(cam_pivot.position.y, 1.65) and is_equal_approx(spring.position.x, 0.45) and is_equal_approx(spring.spring_length, 3.0) and is_equal_approx(cam3d.fov, 64.0), "PoP/GTA camera framing mismatch")
	_check(is_equal_approx(float(player.get("gravity")), 20.0), "Player cliff gravity must be 20.0")
	var t_assets: Resource = ResourceLoader.load(str((terrain.get("assets") as Resource).resource_path), "", ResourceLoader.CACHE_MODE_IGNORE) as Resource
	var tex_list: Array = t_assets.get("texture_list") as Array
	_check(tex_list.size() == 5 and str((tex_list[0] as Resource).get("name")) == "muddy_ground" and str((tex_list[1] as Resource).get("name")) == "mossy_rock", "Terrain3DAssets slots invalid")
	var t_data: Object = terrain.get("data") as Object
	var ground_height: float = t_data.call("get_height", player.global_position)
	_check(int(t_data.call("get_region_count")) > 0 and is_finite(ground_height), "Terrain3D has no terrain at the player spawn")
	_check(player.global_position.y >= ground_height - 0.05 and player.global_position.y <= ground_height + 1.2, "Player must spawn above the Terrain3D surface")
	_assert_mouse_ignored(hud.get_node("Root"))
	print("PASS 1: Terrain3D setup, collision & HUD mouse_filter verified")

	# 2. Verify mouse motion orbits camera, CompassHUD tracks heading, and Tab opens Tasks/Map
	var compass: Control = hud.get_node("Root/CompassBar") as Control
	var tactical: Control = hud.get_node("Root/TacticalOverlay") as Control
	var tm: Node = s1.get_node("TaskManager")
	var yaw_before: float = cam_pivot.rotation.y
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(120.0, -40.0)
	Input.parse_input_event(motion)
	for _i: int in range(4):
		await physics_frame
	_check(not is_equal_approx(cam_pivot.rotation.y, yaw_before), "Mouse motion must rotate CameraPivot")
	_check(not String(compass.get("heading_text")).is_empty(), "CompassHUD must report heading")
	await _tap_action("toggle_map_tasks", true)
	await _tap_action("toggle_map_tasks", false)
	_check(bool(tactical.call("is_overlay_open")), "Tab/M must open TacticalOverlay")
	await _tap_action("toggle_map_tasks", true)
	await _tap_action("toggle_map_tasks", false)
	_check(not bool(tactical.call("is_overlay_open")), "Tab/M must close TacticalOverlay")
	_check((tm.call("get_tasks") as Array).size() == 5, "Stage1 must publish 5 tasks")
	var v_zone: Node = s1.get_node_or_null("ZoneStreamer/Zone_Village_Content")
	_check(v_zone != null and v_zone.get_node_or_null("LoharForgeShop/EmberLight") != null and v_zone.get_node_or_null("BhajiwaliStall/Table") != null, "VillageZone Lohar & Bhajiwali shops missing")
	_check(s1.get_node("Animals").get_child_count() == 5, "Expected 5 village animals (2 dogs, 1 cat, 2 cows)")
	var guide: Node3D = get_first_node_in_group("guide_npc") as Node3D
	_check(guide != null and guide.is_in_group("team_F") and String(guide.get("npc_id")) == "FM_INF_R4_01", "GuideNPC FM_INF_R4_01 missing")
	var obj_lbl: Label = hud.get_node("Root/ObjectiveBar/Objective") as Label
	_check(obj_lbl.text.contains("Sardar") or obj_lbl.text.contains("Lohar"), "Guide directive must appear in ObjectiveBar")
	player.global_position = guide.global_position + Vector3(0.0, 0.0, 1.8)
	await physics_frame
	await _tap_action("interact_takedown", true); await _tap_action("interact_takedown", false)
	_check(hud.get_node("Root/PromptBar/Prompt").text.contains("Sardar"), "Pressing [E] near GuideNPC must show order in PromptBar")
	print("PASS 2: Mouse camera look, CompassHUD, Tab Map, Shops, Animals & GuideNPC verified")

	# 3. Verify unarmed start, locked weapons, and Lohar Ironsmith knife unlock
	var weapon_lbl: Label = hud.get_node("Root/BottomLeft/VBox/WeaponLabel") as Label
	_check(weapon_lbl.text.contains("Unarmed"), "HUD WeaponLabel must show Unarmed start: " + weapon_lbl.text)
	_check(equip.get("equipped_weapon") == &"" and (equip.get("unlocked_weapons") as Array).is_empty(), "Ragho must start unarmed")
	_check(not bool(combat.get("weapon_drawn")), "Ragho must start with weapon_drawn=false")
	await _tap_action("weapon_1", true)
	_check(equip.get("equipped_weapon") == &"", "Talwar [1] must be locked initially")
	await _tap_action("parry_block", true)
	_check(not bool(combat.get("blocking")) and equip.get("equipped_weapon") == &"", "RMB parry/knife must be locked before Lohar")
	await _tap_action("parry_block", false)
	var lohar: Node3D = get_first_node_in_group("ironsmith") as Node3D
	_check(lohar != null, "Lohar (Ironsmith) must exist in Village Forge")
	player.global_position = lohar.global_position + Vector3(0.0, 0.0, 1.8)
	await physics_frame
	await _tap_action("interact_takedown", true); await _tap_action("interact_takedown", false)
	_check(not bool(equip.call("is_unlocked", &"knife")), "Lohar must require 3 Wood or 30 Coins before forging")
	var qm: Node = root.get_node("QuestManager")
	qm.call("add_coins", 30)
	await _tap_action("interact_takedown", true); await _tap_action("interact_takedown", false)
	_check(bool(equip.call("is_unlocked", &"knife")) and equip.get("equipped_weapon") == &"knife" and int(qm.get("coins")) == 0, "Trading 30 Coins to Lohar [E] must unlock Knife")
	_check(weapon_lbl.text.contains("Knife"), "HUD WeaponLabel must show Knife after unlock: " + weapon_lbl.text)
	await _tap_action("parry_block", true)
	_check(bool(combat.get("blocking")), "RMB must block once Knife is unlocked")
	await _tap_action("parry_block", false)
	await _tap_action("weapon_0", true)
	_check(equip.get("equipped_weapon") == &"", "0 must unequip Knife")
	await _tap_action("weapon_5", true)
	_check(equip.get("equipped_weapon") == &"knife", "5 must re-equip unlocked Knife")
	print("PASS 3: Unarmed start, locked weapons & Lohar Knife unlock verified")

	# 4. Verify WASD walk, stamina-free Shift sprint, crouch, jump, dance, idle
	var pos_before: Vector3 = player.global_position
	var stam_before: float = float(combat.get("stamina"))
	Input.action_press("sprint")
	Input.action_press("move_forward")
	for _i: int in range(10):
		await physics_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")
	_check(player.global_position.distance_to(pos_before) > 0.2, "W+Shift must sprint Ragho")
	_check(float(combat.get("stamina")) >= stam_before - 0.1, "Shift sprint must not drain stamina")
	_check(absf(angle_difference(visual.rotation.y, cam_pivot.rotation.y)) < 0.5, "Ragho must face forward without 180 flip")
	Input.action_press("crouch")
	await physics_frame
	_check(bool(player.get("is_crouching")), "Crouch must activate")
	Input.action_release("crouch")
	await _tap_action("jump_climb", true)
	await _tap_action("jump_climb", false)
	await _tap_action("emote_idle", true)
	await _tap_action("emote_idle", false)
	await _tap_action("emote_dance", true)
	await _tap_action("emote_dance", false)
	_check(String(anim.get("_action_state")).begins_with("dance_"), "G must trigger dance")
	await _tap_action("emote_idle", true)
	_check(anim.get("_action_state") == &"", "I must return to idle")
	print("PASS 4: Move, crouch, jump, dance, and idle verified")

	# 5. Verify NPCDatabase IDs, tree cleanup, friendly fire block, 1 HP fix, & HUD display_name
	var DB: GDScript = load("res://scenes/shared/NPCDatabase.gd") as GDScript
	var expected: Dictionary = {
		"FM_INF_R0_01": ["Mavala", 100.0, "F"], "FM_INF_R4_01": ["Sardar", 250.0, "F"],
		"EM_GRD_R0_01": ["Chaukidar", 115.0, "E"], "EM_INF_R1_01": ["Daffadar", 125.0, "E"],
		"NM_VIL_R3_01": ["Patil", 120.0, "N"], "NF_VIL_R0_01": ["Rayat", 60.0, "N"], "NM_VIL_R0_02": ["Rayat", 60.0, "N"],
	}
	for id: String in expected:
		var d: Dictionary = DB.call("get_npc_data", id)
		var exp_arr: Array = expected[id]
		_check(d["title"] == exp_arr[0] and is_equal_approx(float(d["max_hp"]), float(exp_arr[1])) and d["allegiance"] == exp_arr[2], "NPCDatabase mismatch for " + id)
	for n: Node in s1.get_node("Dressing").find_children("*", "MeshInstance3D", true, false):
		_check(not n.name.to_lower().contains("plane") or not (n as MeshInstance3D).visible, "Visible Plane mesh under tree: " + n.name)
	var villagers: Array[Node] = get_nodes_in_group("team_N")
	_check(villagers.size() >= 3, "Stage 1 must have team_N villagers")
	for vn: Node in villagers:
		var vc: Node = vn.get_node("CombatComponent")
		_check(bool(vc.get("invulnerable")) and float(vn.get("wander_speed")) <= 1.5, "Villager must be invulnerable with normal speed")
	var target_vil: Node3D = villagers[0] as Node3D
	var vil_hp0: float = float(target_vil.get_node("CombatComponent").get("health"))
	_check(not bool(target_vil.get_node("CombatComponent").get("weapon_drawn")), "Villagers must keep weapon_drawn=false for relaxed idle/look animations")
	target_vil.call("react_to_harassment", player.global_position)
	await physics_frame
	_check(is_equal_approx(float(target_vil.get_node("CombatComponent").get("health")), vil_hp0) and float(target_vil.get("_flee_until")) > 0.0, "Harassed villager must flee unharmed")
	player.global_position = target_vil.global_position + Vector3(0.0, 0.0, 1.2)
	cam_pivot.rotation.y = 0.0; player.set("_target_camera_yaw", 0.0)
	await _tap_action("attack_light", true); await _tap_action("attack_light", false)
	_check(is_equal_approx(float(target_vil.get_node("CombatComponent").get("health")), vil_hp0) and not bool(target_vil.get("_dead")), "team_N villager must take 0 friendly damage")
	var allies: Array[Node] = get_nodes_in_group("team_F")
	for an: Node in allies:
		if an == player: continue
		var ally_hp0: float = float(an.get_node("CombatComponent").get("health"))
		player.global_position = (an as Node3D).global_position + Vector3(0.0, 0.0, 1.2)
		await create_timer(0.48).timeout
		await _tap_action("attack_light", true); await _tap_action("attack_light", false)
		var st_val: Variant = an.get("state")
		_check(is_equal_approx(float(an.get_node("CombatComponent").get("health")), ally_hp0) and (st_val == null or int(st_val) != 3), "team_F ally must take 0 friendly damage")
	var target_guard: Node3D = get_first_node_in_group("guards") as Node3D
	_check(target_guard.is_in_group("team_E") and float(target_guard.get("patrol_speed")) <= 1.6, "Enemy guard must be team_E")
	var status_lbl: Label = hud.get_node("Root/TargetStatus") as Label
	for _hit: int in range(8):
		if int(target_guard.get("state")) == 3: break
		player.global_position = target_guard.global_position + Vector3(0.0, 0.0, 1.2)
		cam_pivot.rotation.y = 0.0; player.set("_target_camera_yaw", 0.0)
		await _tap_action("attack_light", true); await _tap_action("attack_light", false)
		await create_timer(0.48).timeout
	_check(int(target_guard.get("state")) == 3 and float(target_guard.get_node("CombatComponent").get("health")) <= 0.0, "Enemy team_E guard must drop to 0 HP and die")
	_check(bool(equip.call("is_unlocked", &"talwar")) and equip.get("equipped_weapon") == &"talwar", "Defeating soldier must unlock Talwar [1]")
	_check(not status_lbl.text.contains("@CharacterBody3D@") and status_lbl.text.contains("DEFEATED"), "HUD TargetStatus must show character title cleanly: " + status_lbl.text)
	print("PASS 5: NPCDatabase, friendly-fire block, 0-HP kill, Talwar unlock & HUD title verified")
	s1.queue_free()
	await process_frame
	quit(0)

func _check(cond: bool, msg: String) -> void:
	if not cond: push_error("FAIL: " + msg); quit(1); assert(false, msg)
func _assert_mouse_ignored(node: Node) -> void:
	if node is Control: _check((node as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE, "HUD node blocks mouse: " + node.name)
	for child: Node in node.get_children(): _assert_mouse_ignored(child)
func _tap_action(action: StringName, pressed: bool) -> void:
	var ev := InputEventAction.new(); ev.action = action; ev.pressed = pressed; Input.parse_input_event(ev)
	await process_frame; await physics_frame
