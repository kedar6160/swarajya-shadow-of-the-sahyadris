extends Node3D

const WILD_SCRIPT: GDScript = preload("res://scenes/quests/WildAnimal.gd")
const TalkKitHelper = preload("res://scenes/shared/TalkKitHelper.gd")

var _stage: Node3D
var _patil: Node3D
var _patil_talk: NPCTalkKit
var _boar: Node3D
var _fox: Node3D
var _state: int = 0 # 0=init, 1=active, 2=slain_wait_turnin, 3=done
var _kills: int = 0


func _ready() -> void:
	add_to_group("quest_provider")
	call_deferred("_setup")


func _setup() -> void:
	_stage = get_parent().get_parent() as Node3D
	var terrain: Node = _stage.get_node_or_null("Terrain3D")
	var data: Object = terrain.get("data") if terrain != null else null
	var dressing: Node = _stage.get_node_or_null("Dressing")
	if dressing != null:
		for n: Node in dressing.get_children():
			if String(n.get("npc_id")) == "NM_VIL_R3_01":
				_patil = n as Node3D
				_patil.add_to_group("gav_patil")
				_patil.set("display_name", "Gav Patil (Mukhiya)")
				_patil.get_node("CombatComponent").set("display_name", "Gav Patil (Mukhiya)")
				_patil_talk = _patil.get_node_or_null("TalkKit") as NPCTalkKit
				var lbl := Label3D.new(); lbl.text = "Gav Patil (Mukhiya)\n[E] Speak"; lbl.position.y = 2.45
				lbl.font_size = 24; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
				lbl.modulate = Color(1.0, 0.84, 0.36); _patil.add_child(lbl)
				break
	_boar = _spawn_wild("RaidingWildBoar", "Wild Boar", "res://assets/characters/animals/boar/npcBoar.fbx", 0.72, 65.0, false, Vector3(114, 0, -10), data)
	_fox = _spawn_wild("RaidingFox", "Sahyadri Fox", "res://assets/characters/animals/fox/npcFox.glb", 0.55, 48.0, true, Vector3(124, 0, -26), data)


func _spawn_wild(n_name: String, sp: String, path: String, scl: float, hp: float, skit: bool, lpos: Vector3, data: Object) -> Node3D:
	var a := CharacterBody3D.new()
	a.set_script(WILD_SCRIPT); a.name = n_name
	a.set("species_name", sp); a.set("model_path", path); a.set("model_scale", scl)
	a.set("max_hp", hp); a.set("skittish", skit); a.set("terrain_data", data)
	var wp: Vector3 = _stage.to_global(lpos)
	var h: float = data.call("get_height", wp) if data != null else wp.y
	add_child(a); a.global_position = Vector3(wp.x, (h if is_finite(h) else wp.y) + 0.04, wp.z)
	a.connect("hunted", _on_wild_hunted)
	return a


func _on_wild_hunted(_animal: Node) -> void:
	_kills = mini(_kills + 1, 2)
	if _kills >= 2 and _state < 3:
		_state = 2
		Events.objective_changed.emit("Boar & Fox hunted! Return to Gav Patil [E] at Patil's Wada")
		Events.context_prompt_changed.emit("Both raiding beasts slain! Return to Gav Patil [E].")
	elif _state == 1:
		Events.objective_changed.emit("Patil's Trial: Hunt raiding Boar & Fox near Dense Forest (%d/2)" % _kills)


func get_nearby_prompt(player: Node3D) -> String:
	if not is_instance_valid(player) or not is_instance_valid(_patil): return ""
	if player.global_position.distance_to(_patil.global_position) > 3.5: return ""
	if _state == 2: return "[E] Report Hunt to Gav Patil (+45 Coins, +60 Trust)"
	if _state == 3: return "[E] Speak to Gav Patil (Allied)"
	return "[E] Speak to Gav Patil (Mukhiya)"


func try_interact(player: Node3D) -> bool:
	if not is_instance_valid(player) or not is_instance_valid(_patil): return false
	if player.global_position.distance_to(_patil.global_position) > 3.5: return false
	if _state == 0:
		_state = 1 if _kills < 2 else 2
		if _state == 1:
			QuestManager.set_active_quest("patil_hunt")
			TalkKitHelper.say_brief(_patil_talk, "Prove your courage, Ragho: clear the Wild Boar & Fox east near Dense Forest!", "Gav Patil", 4.4)
			Events.objective_changed.emit("Patil's Trial: Hunt Wild Boar & Fox east near Dense Forest (0/2)")
			Events.context_prompt_changed.emit("Gav Patil: Hunt the Boar & Fox raiding east near Dense Forest (0/2)!")
			return true
	if _state == 1:
		TalkKitHelper.say_brief(_patil_talk, "Hunt both pests (%d/2 done) near the Forest trail, Ragho." % _kills, "Gav Patil", 3.6)
	elif _state == 2:
		_state = 3
		QuestManager.add_coins(45); QuestManager.add_trust(60)
		QuestManager.complete_quest("patil_hunt"); QuestManager.set_active_quest("lohar_knife")
		TalkKitHelper.say_brief(_patil_talk, "Splendid! You have my trust & 45 Shivrai coins. Visit Lohar [E] to forge a blade!", "Gav Patil", 4.6)
		Events.objective_changed.emit("Speak to Lohar [E] at Forge with 3 Wood or 30 Coins for Hunting Knife")
		Events.context_prompt_changed.emit("Gav Patil trusts you (+60 Trust, +45 Coins)! Visit Lohar at the Forge.")
		var fq: Node = get_parent().get_node_or_null("FarmQuest")
		if fq != null: fq.call("_publish")
	else:
		TalkKitHelper.say_brief(_patil_talk, "Gunjavane stands behind you, Ragho. Drive out the raiders!", "Gav Patil", 3.8)
	return true
