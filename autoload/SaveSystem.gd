extends Node

const SAVE_PATH: String = "user://swarajya_save.json"

var restore_pending: bool = false


func has_save(path: String = SAVE_PATH) -> bool:
	return FileAccess.file_exists(path)


func build_payload(tree: SceneTree = null) -> Dictionary:
	var st: SceneTree = tree if tree != null else get_tree()
	var completed: Array[String] = []
	for qid: String in QuestManager.completed_quests.keys():
		if bool(QuestManager.completed_quests[qid]):
			completed.append(qid)
	var weapons: Array[String] = []
	var equipped: String = ""
	var wood: int = 0
	var has_mashal: bool = false
	var mashal_lit: bool = false
	var player: Node = st.get_first_node_in_group("player") if st != null else null
	if is_instance_valid(player):
		var eq: Node = player.get_node_or_null("EquipmentComponent")
		if eq != null:
			for w: Variant in eq.get("unlocked_weapons") as Array:
				weapons.append(String(w))
			equipped = String(eq.get("equipped_weapon"))
		var ms: Node = player.get_node_or_null("MashalSystem")
		if ms != null:
			wood = int(ms.get("wood_count"))
			has_mashal = bool(ms.get("has_mashal"))
			mashal_lit = bool(ms.get("mashal_lit"))
	return {
		"coins": QuestManager.coins,
		"patil_trust": QuestManager.patil_trust,
		"wood_count": wood,
		"has_mashal": has_mashal,
		"mashal_lit": mashal_lit,
		"unlocked_weapons": weapons,
		"equipped_weapon": equipped,
		"completed_quests": completed,
		"active_quest_id": QuestManager.active_quest_id,
		"stage_id": String(GameManager.current_stage if GameManager.current_stage != &"" else &"stage1"),
	}


func save_progress(tree: SceneTree = null, path: String = SAVE_PATH) -> bool:
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("SaveSystem could not write save file: %s" % path)
		return false
	file.store_string(JSON.stringify(build_payload(tree), "\t"))
	file.close()
	return true


func load_progress(path: String = SAVE_PATH) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var raw: String = FileAccess.get_file_as_string(path)
	if raw.is_empty():
		return {}
	var parsed: Variant = JSON.parse_string(raw)
	return parsed as Dictionary if parsed is Dictionary else {}


func apply_save_to_tree(data: Dictionary, tree: SceneTree = null) -> bool:
	if data.is_empty():
		return false
	var st: SceneTree = tree if tree != null else get_tree()
	QuestManager.coins = int(data.get("coins", 0))
	QuestManager.patil_trust = clampi(int(data.get("patil_trust", 0)), 0, 100)
	QuestManager.active_quest_id = String(data.get("active_quest_id", "farm_chores"))
	QuestManager.completed_quests.clear()
	for q: Variant in data.get("completed_quests", []):
		QuestManager.completed_quests[String(q)] = true
	QuestManager._emit_all()
	var player: Node = st.get_first_node_in_group("player") if st != null else null
	if is_instance_valid(player):
		var ms: Node = player.get_node_or_null("MashalSystem")
		if ms != null:
			ms.set("wood_count", int(data.get("wood_count", 0)))
			ms.set("has_mashal", bool(data.get("has_mashal", false)))
			Events.wood_count_changed.emit(int(ms.get("wood_count")))
			Events.mashal_state_changed.emit(bool(ms.get("mashal_lit")), int(ms.get("wood_count")))
		var eq: Node = player.get_node_or_null("EquipmentComponent")
		if eq != null:
			var uw: Array[StringName] = []
			for w: Variant in data.get("unlocked_weapons", []):
				var wn := StringName(String(w))
				if not uw.has(wn):
					uw.append(wn)
			eq.set("unlocked_weapons", uw)
			var eq_id := StringName(String(data.get("equipped_weapon", "")))
			if not eq_id.is_empty() and uw.has(eq_id):
				eq.call("equip", eq_id)
			elif not uw.is_empty():
				eq.call("equip", uw[0])
	return true


func apply_pending_restore(stage_node: Node) -> bool:
	if not restore_pending or not is_instance_valid(stage_node):
		return false
	restore_pending = false
	var data: Dictionary = load_progress()
	if data.is_empty():
		return false
	var ok: bool = apply_save_to_tree(data, stage_node.get_tree())
	var tm: Node = stage_node.get_node_or_null("TaskManager")
	if tm != null and tm.has_method("sync_from_save"):
		tm.call("sync_from_save")
	return ok


func clear_save(path: String = SAVE_PATH) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
