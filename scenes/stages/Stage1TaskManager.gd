class_name Stage1TaskManager
extends Node3D

const VILLAGER_SCENE: PackedScene = preload("res://scenes/villagers/Villager.tscn")
const TalkKitHelper = preload("res://scenes/shared/TalkKitHelper.gd")
const LOHAR_RIG: String = "res://assets/characters/NM_VIL_R0_01/npcNormalMaleIdle.fbx"
const REWARD_COLOR := Color(1.0, 0.85, 0.25)

var _terrain_data: Object
var _player: CharacterBody3D
var _lohar: Node3D
var _lohar_talk: NPCTalkKit
var _ruin_cache: Node3D
var _fort_cache: Node3D
var _completed: Dictionary[String, bool] = {"ironsmith": false, "scout_1": false, "scout_2": false, "ruins": false, "fort": false}
var _defeated_ids: Dictionary[int, bool] = {}
var _active_prompt: String = ""
var _near_action: String = ""
var _near_guard: Node

func _ready() -> void:
	var terrain: Node = get_parent().get_node_or_null("Terrain3D")
	if terrain != null: _terrain_data = terrain.get("data")
	Events.enemy_defeated.connect(_on_enemy_defeated)
	_spawn_lohar()
	_ruin_cache = _spawn_cache("TempleWeaponCache", "Anchors/RuinsAnchor", Vector3(0.0, 1.15, 0.0), Vector3(1.1, 0.7, 0.6), Color(0.45, 0.32, 0.16), Color(0.45, 0.34, 0.10), "Temple Cache\n[E] Claim War Axe [3]")
	_fort_cache = _spawn_cache("FortArmoryCache", "Anchors/FortGate", Vector3(0.0, 0.35, 3.0), Vector3(1.2, 0.7, 0.7), Color(0.32, 0.22, 0.14), Color(0.25, 0.45, 0.28), "Fort Armory\n[E] Claim Scout Bow [4]")
	call_deferred("_publish_state")

func _spawn_lohar() -> void:
	if _terrain_data == null or not ResourceLoader.exists(LOHAR_RIG): return
	var h: float = _terrain_data.call("get_height", to_global(Vector3(-13.6, 0.0, -4.5)))
	if not is_finite(h): return
	var npc: Villager = VILLAGER_SCENE.instantiate() as Villager
	npc.name = "Ironsmith_Lohar"; npc.npc_id = "NM_VIL_R3_01"; npc.model_path = LOHAR_RIG
	npc.display_name = "Lohar (Ironsmith)"; npc.model_tint = Color(0.84, 0.75, 0.65); npc.behavior = Villager.Behavior.IDLE
	npc.idle_states = [&"idle", &"talking", &"look"]; npc.position = Vector3(-13.6, h - global_position.y + 0.05, -4.5)
	npc.proximity_lines = PackedStringArray(["Need steel? Step to my forge!", "A sharp blade saves a warrior's life."])
	var visual: PlayerModelLoader = npc.get_node("Visual") as PlayerModelLoader
	visual.animation_states = [&"idle", &"look", &"talking", &"talking_2", &"walk", &"terrified", &"impact", &"death_1", &"death_2"]
	visual.rotation_degrees.y = 90.0; add_child(npc); npc.display_name = "Lohar (Ironsmith)"
	var combat: Node = npc.get_node_or_null("CombatComponent")
	if combat != null: combat.set("display_name", "Lohar (Ironsmith)")
	npc.add_to_group("ironsmith"); _lohar = npc; _lohar_talk = npc.get_node_or_null("TalkKit") as NPCTalkKit
	_add_label(npc, "Lohar (Ironsmith)\n[E] Forge", 2.35, Color(1.0, 0.84, 0.45))

func _spawn_cache(c_name: String, anchor: String, off: Vector3, sz: Vector3, col: Color, glow: Color, lbl: String) -> Node3D:
	var marker: Marker3D = get_parent().get_node_or_null(anchor) as Marker3D
	if marker == null or _terrain_data == null: return null
	var pos: Vector3 = marker.global_position + Vector3(off.x, 0.0, off.z)
	var h: float = _terrain_data.call("get_height", pos)
	var holder := Node3D.new(); holder.name = c_name; add_child(holder)
	holder.global_position = Vector3(pos.x, (h if is_finite(h) else pos.y) + off.y, pos.z)
	holder.add_child(_box_mesh(sz, col, 0.25, 0.6, glow))
	_add_label(holder, lbl, 1.1, REWARD_COLOR)
	return holder

func sync_from_save() -> void:
	_completed["ironsmith"] = QuestManager.is_quest_completed("lohar_knife")
	_completed["scout_1"] = QuestManager.is_quest_completed("scout_1") or QuestManager.is_quest_completed("village_defended")
	_completed["scout_2"] = QuestManager.is_quest_completed("village_defended")
	_publish_state()

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(_player): _player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	if not is_instance_valid(_player): return
	var hm: Node = _player.get_node_or_null("HorseMount")
	if hm != null and bool(hm.get("is_mounted")):
		_refresh_proximity_prompt(); return
	if not _completed["ruins"] and is_instance_valid(_ruin_cache) and _player.global_position.distance_to(_ruin_cache.global_position) <= 2.6:
		_complete_ruins()
	if not _completed["fort"] and is_instance_valid(_fort_cache) and _player.global_position.distance_to(_fort_cache.global_position) <= 3.0:
		_complete_fort()
	_refresh_proximity_prompt()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact_takedown") and interact_near_player():
		get_viewport().set_input_as_handled()

func interact_near_player() -> bool:
	_refresh_proximity_prompt()
	var hm: Node = _player.get_node_or_null("HorseMount") if is_instance_valid(_player) else null
	if _near_action == "dismount": return bool(hm.call("dismount")) if hm != null else false
	if _near_action == "mount": return bool(hm.call("mount_horse", _near_guard)) if hm != null else false
	if _near_action == "takedown" and is_instance_valid(_near_guard): _near_guard.call("perform_takedown"); return true
	if _near_action == "portal" and is_instance_valid(_near_guard):
		var im: Node = get_parent().get_node_or_null("InteriorManager")
		if im != null: return bool(im.call("trigger_portal", _near_guard, _player))
	if _near_action == "wood" and is_instance_valid(_near_guard): return bool(_near_guard.call("collect", _player))
	if _near_action == "quest" and is_instance_valid(_near_guard): return bool(_near_guard.call("try_interact", _player))
	if _near_action == "ironsmith": _complete_ironsmith(); return true
	if _near_action == "guide" and is_instance_valid(_near_guard): _near_guard.call("interact"); return true
	if _near_action == "ruins": _complete_ruins(); return true
	if _near_action == "fort": _complete_fort(); return true
	return false

func _refresh_proximity_prompt() -> void:
	_near_action = ""; _near_guard = null
	var next_prompt: String = ""
	if is_instance_valid(_player):
		var hm: Node = _player.get_node_or_null("HorseMount")
		if hm != null and bool(hm.get("is_mounted")):
			_near_action = "dismount"; next_prompt = "[E] Dismount Horse" if bool(hm.call("can_dismount")) else "Ride to flat walkable ground to dismount"
		else:
			next_prompt = _detect_unmounted_action(hm)
	if next_prompt != _active_prompt: _active_prompt = next_prompt; Events.context_prompt_changed.emit(_active_prompt)

func _detect_unmounted_action(hm: Node) -> String:
	for g: Node in get_tree().get_nodes_in_group("guards"):
		if g.has_method("can_player_takedown") and bool(g.call("can_player_takedown", _player)):
			_near_action = "takedown"; _near_guard = g; return "[E] Silent Takedown"
	var im: Node = get_parent().get_node_or_null("InteriorManager")
	if im != null:
		var portal: Node = im.call("find_nearby_portal", _player) as Node
		if is_instance_valid(portal): _near_action = "portal"; _near_guard = portal; return String(portal.get("prompt_text"))
	for w: Node in get_tree().get_nodes_in_group("wood_pickup"):
		if w is Node3D and is_instance_valid(w) and _player.global_position.distance_to((w as Node3D).global_position) <= 2.6:
			_near_action = "wood"; _near_guard = w; return "[E] Pick up Dry Wood"
	if is_instance_valid(_lohar) and _player.global_position.distance_to(_lohar.global_position) <= 4.2:
		_near_action = "ironsmith"; return "[E] Lohar Forge (3 Wood or 30 Coins -> Knife)" if not _completed["ironsmith"] else "Lohar: Hunt Adilshahi scouts along the trail!"
	for qp: Node in get_tree().get_nodes_in_group("quest_provider"):
		var qp_msg: String = String(qp.call("get_nearby_prompt", _player))
		if not qp_msg.is_empty(): _near_action = "quest"; _near_guard = qp; return qp_msg
	var guide: Node3D = get_tree().get_first_node_in_group("guide_npc") as Node3D
	if is_instance_valid(guide) and _player.global_position.distance_to(guide.global_position) <= 4.2:
		_near_action = "guide"; _near_guard = guide; return "[E] Speak to Guru Sardar"
	if hm != null:
		var horse: Node3D = hm.call("find_nearby_horse", 3.8) as Node3D
		if is_instance_valid(horse): _near_action = "mount"; _near_guard = horse; return "[E] Mount Horse"
	if not _completed["ruins"] and is_instance_valid(_ruin_cache) and _player.global_position.distance_to(_ruin_cache.global_position) <= 5.5:
		_near_action = "ruins"; return "[E] Claim Temple War Axe [3]"
	if not _completed["fort"] and is_instance_valid(_fort_cache) and _player.global_position.distance_to(_fort_cache.global_position) <= 6.5:
		_near_action = "fort"; return "[E] Claim Fort Scout Bow [4]"
	return ""
func _on_enemy_defeated(actor: Node) -> void:
	if not is_instance_valid(actor) or actor.is_in_group("wildlife") or _defeated_ids.has(actor.get_instance_id()): return
	_defeated_ids[actor.get_instance_id()] = true
	if not _completed["scout_1"]:
		_completed["scout_1"] = true; QuestManager.complete_quest("scout_1"); _grant_weapon(&"talwar", "Soldier defeated! Claimed Talwar Sword [1]")
	elif not _completed["scout_2"]:
		_completed["scout_2"] = true; QuestManager.complete_quest("village_defended"); _grant_weapon(&"dandpatta", "Village defended! Claimed Dandpatta [2]")
	_publish_state()
func _complete_ironsmith() -> void:
	if _completed["ironsmith"]:
		TalkKitHelper.say_brief(_lohar_talk, "Use [5] or [RMB] for your Hunting Knife. Take swords from soldiers!", "Lohar (Ironsmith)", 3.8)
		Events.context_prompt_changed.emit("Lohar: Use [5] or [RMB] for Knife. Take swords from soldiers!"); return
	var paid: String = QuestManager.try_lohar_exchange(_player)
	if paid.is_empty():
		var w: int = int(_player.get_node("MashalSystem").get("wood_count")) if is_instance_valid(_player) and _player.has_node("MashalSystem") else 0
		TalkKitHelper.say_brief(_lohar_talk, "Bring 3 Dry Wood (%d/3) OR 30 Shivrai Coins (%d/30) from Farm/Market/Gotha tasks!" % [w, QuestManager.coins], "Lohar (Ironsmith)", 4.4)
		Events.context_prompt_changed.emit("Lohar needs 3 Dry Wood (%d/3) or 30 Coins (%d/30)" % [w, QuestManager.coins]); return
	_completed["ironsmith"] = true; QuestManager.complete_quest("lohar_knife")
	TalkKitHelper.say_brief(_lohar_talk, "Here is a sharp Hunting Knife [5 / RMB] (%s traded). Defend the village!" % paid, "Lohar (Ironsmith)", 4.4)
	_grant_weapon(&"knife", "Lohar forged your Knife [5 / RMB]! Meet Guru Sardar to train."); _publish_state()

func _complete_ruins() -> void:
	if _completed["ruins"]: return
	_completed["ruins"] = true; if is_instance_valid(_ruin_cache): _ruin_cache.visible = false
	_grant_weapon(&"axe", "Claimed Temple War Axe [3] at Old Temple Ruin!"); _publish_state()
func _complete_fort() -> void:
	if _completed["fort"]: return
	_completed["fort"] = true; if is_instance_valid(_fort_cache): _fort_cache.visible = false
	_grant_weapon(&"bow", "Fort Gate reached! Claimed Scout Bow [4]!"); _publish_state()
func _grant_weapon(weapon_id: StringName, banner: String) -> void:
	if not is_instance_valid(_player): _player = get_tree().get_first_node_in_group("player") as CharacterBody3D
	var eq: Node = _player.get_node_or_null("EquipmentComponent") if is_instance_valid(_player) else null
	if eq != null: eq.call("unlock_weapon", weapon_id, true)
	Events.context_prompt_changed.emit(banner)
func get_tasks() -> Array[Dictionary]:
	var ep: Vector3 = _nearest_enemy_pos()
	return [
		{"id": "ironsmith", "title": "Visit Lohar (Ironsmith) in Village", "reward": "Hunting Knife [5 / RMB]", "section": "Lohar Ironsmith Forge", "done": _completed["ironsmith"], "world_pos": _lohar.global_position if is_instance_valid(_lohar) else Vector3(51, 0, 794)},
		{"id": "scout_1", "title": "Defeat 1st Adilshahi Soldier", "reward": "Talwar Sword [1]", "section": "Sahyadri Base Village", "done": _completed["scout_1"], "world_pos": ep},
		{"id": "scout_2", "title": "Defeat 2nd Adilshahi Soldier", "reward": "Dandpatta [2]", "section": "Sahyadri Base Village", "done": _completed["scout_2"], "world_pos": ep},
		{"id": "ruins", "title": "Search Old Temple Ruin Cache", "reward": "War Axe [3]", "section": "Old Temple Ruin", "done": _completed["ruins"], "world_pos": _ruin_cache.global_position if is_instance_valid(_ruin_cache) else Vector3(435, 0, 742)},
		{"id": "fort", "title": "Reach Fort Gate Armory", "reward": "Scout Bow [4]", "section": "Fort Gate", "done": _completed["fort"], "world_pos": _fort_cache.global_position if is_instance_valid(_fort_cache) else Vector3(565, 0, 578)},
	]
func _publish_state() -> void:
	var tasks: Array[Dictionary] = get_tasks(); Events.tasks_updated.emit(tasks)
	var next_obj: String = "All Stage 1 Tasks Complete! Press [Tab] for Tactical Map"
	for t: Dictionary in tasks:
		if not bool(t["done"]): next_obj = "Task: %s (Reward: %s)" % [String(t["title"]), String(t["reward"])]; break
	Events.objective_changed.emit(next_obj)
func _nearest_enemy_pos() -> Vector3:
	for node: Node in get_tree().get_nodes_in_group("team_E"):
		if node is Node3D and is_instance_valid(node) and not _defeated_ids.has(node.get_instance_id()):
			var comp: Node = node.get_node_or_null("CombatComponent")
			if comp != null and float(comp.get("health")) > 0.0: return (node as Node3D).global_position
	return Vector3(94.0, 0.0, 830.0)
func _box_mesh(sz: Vector3, col: Color, metal: float, rough: float, glow: Color = Color.BLACK) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = sz
	var m := StandardMaterial3D.new(); m.albedo_color = col; m.metallic = metal; m.roughness = rough
	if glow != Color.BLACK: m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = 0.7
	bm.material = m; mi.mesh = bm; return mi
func _add_label(parent: Node3D, text: String, y: float, col: Color) -> void:
	var lbl := Label3D.new(); lbl.text = text; lbl.position.y = y; lbl.font_size = 26; lbl.modulate = col
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true; parent.add_child(lbl)
