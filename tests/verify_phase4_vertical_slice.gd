extends SceneTree

const TEST_SAVE: String = "user://test_phase4_save.json"


func _init() -> void:
	call_deferred("_run")


func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		quit(1)


func _run() -> void:
	var qm: Node = root.get_node("QuestManager")
	var ss: Node = root.get_node("SaveSystem")
	var gm: Node = root.get_node("GameManager")
	qm.call("reset_stage1")
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(stage)
	for _i: int in range(8):
		await physics_frame
		await process_frame

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var tm: Node = stage.get_node("TaskManager")
	var hm: Node3D = player.get_node("HorseMount") as Node3D
	var eq: Node = player.get_node("EquipmentComponent")
	var ms: Node = player.get_node("MashalSystem")
	var pc: Node = player.get_node("CombatComponent")
	var overlay: CanvasLayer = stage.get_node("HUD/StageEndOverlay") as CanvasLayer
	var horse: Node3D = get_first_node_in_group("mountable_horse") as Node3D
	_check(is_instance_valid(horse) and is_instance_valid(hm) and is_instance_valid(overlay), "Phase 4 nodes exist")

	# 1. Horse mount, ride & dismount
	player.global_position = horse.global_position + Vector3(1.5, 0.0, 0.0)
	await physics_frame
	_check(bool(tm.call("interact_near_player")), "Mount horse via [E]")
	_check(bool(hm.get("is_mounted")) and not horse.visible and player.get_node("Visual").position.y > 1.0, "Ragho seated on horse")
	_check(float(hm.get("trot_speed")) >= 9.0 and float(hm.get("gallop_speed")) >= 11.0, "Horse speeds tuned for fast traversal")
	for _f: int in range(4):
		hm.call("process_riding", 0.016)
	_check(is_instance_valid(player.get_node_or_null("HorseHoofAudio")), "Hoofbeat AudioStreamPlayer3D ready")
	await physics_frame
	_check(bool(hm.call("dismount")), "Dismount horse onto walkable ground")
	_check(not bool(hm.get("is_mounted")) and horse.visible and player.get_node("Visual").position == Vector3.ZERO, "Ragho & world horse restored")

	# 2. Combat feedback (heavy attack, parry, hitstop, particles, floating indicator)
	eq.call("unlock_weapon", &"knife", true)
	ms.call("add_wood", 2)
	qm.call("add_coins", 50); qm.call("add_trust", 60)
	var enemy: Node3D = null
	for g: Node in get_nodes_in_group("guards"):
		if String(g.get("allegiance")) == "E":
			enemy = g as Node3D
			break
	_check(is_instance_valid(enemy), "Enemy guard present")
	var ec: Node = enemy.get_node("CombatComponent")
	player.global_position = enemy.global_position + (-enemy.global_transform.basis.z) * 1.4
	player.get_node("Visual").look_at(enemy.global_position, Vector3.UP)
	var before_hp: float = float(ec.get("health"))
	pc.call("attack", true)
	await process_frame
	_check(float(ec.get("health")) < before_hp, "Heavy strike damages enemy")
	pc.set("blocking", true)
	pc.set("_parry_until", float(Time.get_ticks_msec()) / 1000.0 + 0.5)
	player.get_node("Visual").rotation.y = atan2(-(enemy.global_position.x - player.global_position.x), -(enemy.global_position.z - player.global_position.z))
	player.rotation.y = player.get_node("Visual").rotation.y
	pc.call("receive_attack", ec, 12.0, 20.0)
	await create_timer(0.12, true, false, true).timeout
	_check(absf(Engine.time_scale - 1.0) < 0.01, "Engine.time_scale cleanly restored after hitstop")
	pc.set("blocking", false)

	# 3. SaveSystem round-trip & auto-save on quest completion
	qm.call("complete_quest", "lohar_knife")
	_check(bool(ss.call("has_save")), "Auto-save wrote user://swarajya_save.json on quest completion")
	_check(bool(ss.call("save_progress", self, TEST_SAVE)), "Explicit SaveSystem write succeeded")
	var saved_dict: Dictionary = ss.call("load_progress", TEST_SAVE) as Dictionary
	_check(int(saved_dict.get("coins", 0)) == 50 and int(saved_dict.get("patil_trust", 0)) == 60, "Saved coins & trust match")
	_check(int(saved_dict.get("wood_count", 0)) == 2 and (saved_dict.get("unlocked_weapons", []) as Array).has("knife"), "Saved wood & weapons match")
	qm.call("reset_stage1")
	eq.set("unlocked_weapons", [] as Array[StringName])
	ms.set("wood_count", 0)
	_check(bool(ss.call("apply_save_to_tree", saved_dict, self)), "SaveSystem restore applied cleanly")
	_check(int(qm.get("coins")) == 50 and int(qm.get("patil_trust")) == 60 and int(ms.get("wood_count")) == 2 and bool(eq.call("is_unlocked", &"knife")), "Restored state matches save")
	ss.call("clear_save", TEST_SAVE)

	# 4. Victory overlay trigger (Lohar forge + village raiders + Sardar at Temple Ruins)
	qm.call("complete_quest", "village_defended")
	var guide: Node = get_first_node_in_group("guide_npc")
	_check(is_instance_valid(guide), "GuideNPC present")
	guide.call("set_step", 3)
	guide.call("interact")
	await process_frame
	_check(bool(qm.call("is_quest_completed", "sardar_temple_meeting")), "Sardar Temple meeting quest completed")
	_check(overlay.visible and String(overlay.get("_mode")) == "victory", "StageEndOverlay opened in Victory mode")
	var sum_lbl: Label = overlay.get_node("Root/Panel/Margin/VBox/Summary") as Label
	_check(sum_lbl.text.contains("50") and sum_lbl.text.contains("60") and sum_lbl.text.contains("Hunting Knife"), "Victory summary renders Coins, Trust, Weapons")
	overlay.call("keep_exploring")
	_check(not overlay.visible and not paused, "Keep Exploring closes Victory overlay and unpauses")

	# 5. Defeat overlay trigger (cliff fall / health drop)
	var fall: Node = player.get_node("FallSafety")
	fall.call("defeat")
	await create_timer(0.95, true, false, true).timeout
	_check(overlay.visible and String(overlay.get("_mode")) == "defeat", "StageEndOverlay opened in Defeat mode after player defeat")
	var pbtn: Button = overlay.get_node("Root/Panel/Margin/VBox/Buttons/PrimaryBtn") as Button
	_check(pbtn.text.contains("Retry") and ResourceLoader.exists((gm.get("STAGES") as Dictionary)[&"stage2"]), "Defeat buttons & Stage 2 path valid")
	ss.call("clear_save")
	paused = false
	Engine.time_scale = 1.0
	stage.queue_free()
	await process_frame
	print("PASS: Phase 4 HorseMount, CombatFeedback, SaveSystem & StageEndOverlay verified")
	quit(0)
