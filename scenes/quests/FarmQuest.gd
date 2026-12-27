extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const TalkKitHelper = preload("res://scenes/shared/TalkKitHelper.gd")
const AudioBank = preload("res://scenes/shared/AudioBank.gd")

var _stage: Node3D
var _father: Node3D
var _father_talk: NPCTalkKit
var _plots: Array[Node3D] = []
var _tended: Dictionary[int, bool] = {}
var _quest_stage: int = 0 # 0=init, 1=tending, 2=turn_of_events


func _ready() -> void:
	add_to_group("quest_provider")
	QuestManager.reset_stage1()
	call_deferred("_setup")


func _setup() -> void:
	_stage = get_parent().get_parent() as Node3D
	var terrain: Node = _stage.get_node_or_null("Terrain3D")
	var data: Object = terrain.get("data") if terrain != null else null
	_spawn_father(data)
	var props: Node = _stage.get_node_or_null("VillageProps")
	if props != null:
		for i: int in range(1, 4):
			var plot: Node3D = props.get_node_or_null("CropPlot%d" % i) as Node3D
			if plot == null: continue
			_plots.append(plot); _tended[i] = false
			var lbl := Label3D.new(); lbl.name = "CropPrompt"; lbl.text = "[E] Tend Crop"
			lbl.position.y = 1.15; lbl.font_size = 22; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			lbl.no_depth_test = true; lbl.modulate = Color(0.55, 0.96, 0.48); plot.add_child(lbl)
	_publish()


func _spawn_father(data: Object) -> void:
	var rig: String = "res://assets/characters/NM_VIL_R0_01/npcNormalMaleIdle.fbx"
	if not ResourceLoader.exists(rig): return
	var npc: Node3D = VILLAGER_SCENE.instantiate() as Node3D
	npc.name = "RaghosFather"; npc.set("npc_id", "NM_VIL_R0_01")
	npc.set("model_path", rig); npc.set("display_name", "Father (Anna)")
	npc.set("model_tint", Color(0.86, 0.80, 0.72))
	var wp: Vector3 = _stage.to_global(Vector3(-16.0, 0.0, 58.0))
	var h: float = data.call("get_height", wp) if data != null else wp.y
	add_child(npc)
	npc.global_position = Vector3(wp.x, (h if is_finite(h) else wp.y) + 0.05, wp.z)
	npc.get_node("Visual").rotation_degrees.y = 165.0
	npc.set("display_name", "Father (Anna)")
	npc.get_node("CombatComponent").set("display_name", "Father (Anna)")
	npc.add_to_group("raghos_father"); _father = npc
	_father_talk = npc.get_node_or_null("TalkKit") as NPCTalkKit
	var lbl := Label3D.new(); lbl.text = "Father (Anna)\n[E] Speak"; lbl.position.y = 2.35
	lbl.font_size = 24; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
	lbl.modulate = Color(0.68, 0.94, 1.0); npc.add_child(lbl)


func get_nearby_prompt(player: Node3D) -> String:
	if not is_instance_valid(player): return ""
	if is_instance_valid(_father) and player.global_position.distance_to(_father.global_position) <= 3.4:
		return "[E] Speak to Father (Farm Chores)" if _quest_stage < 2 else "[E] Speak to Father"
	for i: int in range(_plots.size()):
		if not _tended.get(i + 1, false) and player.global_position.distance_to(_plots[i].global_position) <= 3.2:
			return "[E] Tend & Harvest Crop (%d/3)" % (_done_count() + 1)
	return ""


func try_interact(player: Node3D) -> bool:
	if not is_instance_valid(player): return false
	if is_instance_valid(_father) and player.global_position.distance_to(_father.global_position) <= 3.4:
		_talk_father(); return true
	for i: int in range(_plots.size()):
		if not _tended.get(i + 1, false) and player.global_position.distance_to(_plots[i].global_position) <= 3.2:
			_tend_plot(i + 1, _plots[i], player); return true
	return false


func _talk_father() -> void:
	if _quest_stage == 0:
		_quest_stage = 1
		TalkKitHelper.say_brief(_father_talk, "Ragho son, help me tend our 3 monsoon crop plots [E] before dusk!", "Father (Anna)", 4.2)
		Events.objective_changed.emit("Farm Chores: Tend 3 crop plots [E] at Ragho's Farm (0/3)")
	elif _quest_stage == 1:
		TalkKitHelper.say_brief(_father_talk, "Finish tending the crop beds (%d/3 done), Ragho." % _done_count(), "Father (Anna)", 3.5)
	else:
		TalkKitHelper.say_brief(_father_talk, "Adilshahi patrols threaten our fields! Go speak to Gav Patil at Patil's Wada!", "Father (Anna)", 4.4)
	_publish()


func _tend_plot(idx: int, plot: Node3D, player: Node3D) -> void:
	if _quest_stage == 0: _quest_stage = 1
	_tended[idx] = true
	var lbl: Label3D = plot.get_node_or_null("CropPrompt") as Label3D
	if lbl != null: lbl.text = "Crop Tended"; lbl.modulate = Color(0.75, 0.85, 0.65)
	plot.scale = Vector3(1.06, 1.25, 1.06)
	AudioBank.play_one_shot(player, "FarmWorkAudio", PackedStringArray(["village/pickup_wood"]), 10.0, 0.1)
	var done: int = _done_count()
	if done >= 3:
		_quest_stage = 2
		QuestManager.add_coins(15)
		QuestManager.complete_quest("farm_chores")
		QuestManager.set_active_quest("patil_hunt")
		TalkKitHelper.say_brief(_father_talk, "Adilshahi soldiers are extorting Gunjavane! Seek Gav Patil at Patil's Wada!", "Father (Anna)", 4.6)
		Events.objective_changed.emit("TURN OF EVENTS: Seek Gav Patil (Mukhiya) [E] at Patil's Wada!")
		Events.context_prompt_changed.emit("Farm chores complete (+15 Coins)! Urgent: Speak to Gav Patil at Patil's Wada.")
	else:
		Events.objective_changed.emit("Farm Chores: Tend crop plots at Ragho's Farm (%d/3)" % done)
		Events.context_prompt_changed.emit("Tended Crop Plot %d/3!" % done)
	_publish()


func _done_count() -> int:
	var n: int = 0
	for k: int in _tended:
		if _tended[k]: n += 1
	return n


func _publish() -> void:
	QuestManager.set_story_tasks([
		{"id": "farm_chores", "title": "Farm with Father: Tend 3 Crop Plots (%d/3)" % _done_count(), "reward": "+15 Coins & Story Lead", "done": _quest_stage >= 2},
		{"id": "patil_hunt", "title": "Gav Patil Trial: Hunt Wild Boar & Fox", "reward": "+45 Coins & +60 Trust", "done": QuestManager.is_quest_completed("patil_hunt")},
		{"id": "odd_jobs", "title": "Odd Jobs: Sell Sabji & Tend Gotha Cattle", "reward": "+25 Coins / +15 Trust", "done": false},
		{"id": "lohar_exchange", "title": "Lohar Trade: 3 Dry Wood OR 30 Coins", "reward": "Hunting Knife [5 / RMB]", "done": QuestManager.is_quest_completed("lohar_knife")},
	])
