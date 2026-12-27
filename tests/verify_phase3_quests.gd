extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for _i: int in range(18):
		await physics_frame; await process_frame

	var player: CharacterBody3D = get_first_node_in_group("player") as CharacterBody3D
	var hud: CanvasLayer = stage.get_node("HUD") as CanvasLayer
	var econ_lbl: Label = hud.get_node("Root/BottomLeft/VBox/EconomyLabel") as Label
	var qm: Node = root.get_node("QuestManager")
	var fq: Node = stage.get_node("Quests/FarmQuest")
	var hq: Node = stage.get_node("Quests/HuntingQuest")
	var vj: Node = stage.get_node("Quests/VillageJobs")
	_check(int(qm.get("coins")) == 0 and int(qm.get("patil_trust")) == 0 and String(qm.get("active_quest_id")) == "farm_chores", "QuestManager must initialize fresh at Stage 1")
	_check(econ_lbl.text.contains("COINS: 0") and econ_lbl.text.contains("TRUST: 0/100"), "HUD EconomyLabel initial text invalid: " + econ_lbl.text)

	# 1. Opening Farm Quest: Father + 3 Crop Plots -> Turn of Events
	var father: Node3D = get_first_node_in_group("raghos_father") as Node3D
	_check(father != null, "Ragho's Father NPC missing")
	player.global_position = father.global_position + Vector3(0, 0, 1.2)
	await physics_frame; await _tap("interact_takedown")
	_check(int(fq.get("_quest_stage")) == 1, "Speaking to Father must start farm chores")
	for plot: Node3D in fq.get("_plots") as Array:
		player.global_position = plot.global_position + Vector3(0, 0, 1.2)
		await physics_frame; await _tap("interact_takedown")
	_check(int(fq.get("_quest_stage")) == 2 and bool(qm.call("is_quest_completed", "farm_chores")) and int(qm.get("coins")) == 15, "3 Crop plots must finish FarmQuest (+15 Coins)")
	_check((hud.get_node("Root/ObjectiveBar/Objective") as Label).text.contains("Patil"), "Turn of Events must direct Ragho to Gav Patil")
	print("PASS 1: FarmQuest (Father, 3 crops, Turn of Events & +15 Coins) verified")

	# 2. Odd Jobs: Sell Sabji (+25 Coins) & Tabela Cattle Care (+20 Coins, +15 Trust)
	var bhajiwali: Node3D = vj.get("_bhajiwali") as Node3D
	_check(bhajiwali != null, "Bhajiwali vendor missing")
	player.global_position = bhajiwali.global_position + Vector3(0, 0, 1.2)
	await physics_frame; await _tap("interact_takedown")
	for cust: Node3D in vj.get("_delivery_points") as Array:
		player.global_position = cust.global_position + Vector3(0, 0, 1.0)
		await physics_frame; await _tap("interact_takedown")
	_check(int(qm.get("coins")) == 40, "Delivering Sabji must award +25 Coins (now 40), got %d" % int(qm.get("coins")))
	var trough: Node3D = vj.get("_trough_spot") as Node3D
	player.global_position = trough.global_position + Vector3(0, 0, 1.2)
	await physics_frame; await _tap("interact_takedown")
	_check(int(qm.get("coins")) == 60 and int(qm.get("patil_trust")) == 15, "Gotha cattle care must award +20 Coins & +15 Trust")
	print("PASS 2: VillageJobs (Sabji & Gotha Cattle care rewards) verified")

	# 3. Gav Patil Hunt Trial: Kill Wild Boar & Fox -> Return for +45 Coins & +60 Trust
	var patil: Node3D = get_first_node_in_group("gav_patil") as Node3D
	_check(patil != null, "Gav Patil (Mukhiya) missing")
	player.global_position = patil.global_position + Vector3(0, 0, 1.4)
	await physics_frame; await _tap("interact_takedown")
	_check(int(hq.get("_state")) == 1, "Gav Patil must assign Boar/Fox hunt")
	var equip: Node = player.get_node("EquipmentComponent")
	for beast: Node3D in [hq.get("_boar") as Node3D, hq.get("_fox") as Node3D]:
		_check(beast != null and beast.is_in_group("wildlife") and beast.is_in_group("team_E"), "Wild animal must register in wildlife + team_E")
		var bc: Node = beast.get_node("CombatComponent")
		for _h: int in range(8):
			if float(bc.get("health")) <= 0.0: break
			player.global_position = beast.global_position + Vector3(0, 0, 1.3)
			player.get_node("CameraPivot").rotation.y = 0.0; player.set("_target_camera_yaw", 0.0)
			await _tap("attack_light"); await create_timer(0.46).timeout
		_check(float(bc.get("health")) <= 0.0 and bool(beast.get("_dead")), "Wild animal must drop to 0 HP cleanly")
	_check(not bool(equip.call("is_unlocked", &"talwar")), "Hunting wildlife must NOT prematurely grant soldier Talwar")
	player.global_position = patil.global_position + Vector3(0, 0, 1.4)
	await physics_frame; await _tap("interact_takedown")
	_check(bool(qm.call("is_quest_completed", "patil_hunt")) and int(qm.get("patil_trust")) == 75 and int(qm.get("coins")) >= 105, "Returning hunt must grant +45 Coins & +60 Trust")
	_check(econ_lbl.text.contains("TRUST: 75/100"), "HUD EconomyLabel must update live: " + econ_lbl.text)
	print("PASS 3: HuntingQuest (Boar/Fox combat, turn-in rewards, no Talwar leak) verified")

	# 4. Lohar Wood/Coin Exchange unlocks Knife & Sardar progression + Tab quest list
	var lohar: Node3D = get_first_node_in_group("ironsmith") as Node3D
	player.global_position = lohar.global_position + Vector3(0, 0, 1.5)
	await physics_frame; await _tap("interact_takedown")
	_check(bool(equip.call("is_unlocked", &"knife")) and bool(qm.call("is_quest_completed", "lohar_knife")), "Lohar exchange must unlock Knife and complete lohar_knife")
	var guide: Node3D = get_first_node_in_group("guide_npc") as Node3D
	_check(int(guide.get("current_step")) >= 1, "Knife unlock must advance Guru Sardar guide step")
	await _tap("toggle_map_tasks")
	var tlist: VBoxContainer = hud.get_node("Root/TacticalOverlay/HBox/TaskPanel/Margin/VBox/TaskList") as VBoxContainer
	_check(tlist.get_child_count() >= 6, "TacticalMap TaskList must display story & weapon quests")
	print("PASS 4: Lohar exchange, Sardar progression & TacticalMap story list verified")

	stage.queue_free(); await process_frame; quit(0)

func _tap(a: StringName) -> void:
	var ev := InputEventAction.new(); ev.action = a; ev.pressed = true; Input.parse_input_event(ev)
	await process_frame; await physics_frame
	ev.pressed = false; Input.parse_input_event(ev)
	await process_frame; await physics_frame

func _check(cond: bool, msg: String) -> void:
	if not cond: push_error("FAIL: " + msg); quit(1)
