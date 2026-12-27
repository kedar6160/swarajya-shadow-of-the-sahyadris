extends SceneTree

const StageMapData = preload("res://ui/StageMapData.gd")

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	_check(StageMapData.SECTIONS.size() >= 9, "StageMapData must map all 6+ regions & market/ruin landmarks")
	_check(StageMapData.TRAIL_POINTS.size() >= 12, "TRAIL_POINTS must connect Farm -> Village -> Forest -> Temple -> Fort")
	var stage: Node3D = (load("res://scenes/stages/Stage1_MonsoonTrail.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for _i: int in range(18):
		await physics_frame
		await process_frame

	var data: Object = stage.get_node("Terrain3D").get("data")
	var props: Node = stage.get_node_or_null("VillageProps")
	_check(props != null, "VillageProps node missing on Stage1_MonsoonTrail")
	var req_nodes: Array[String] = [
		"RaghosFarmhouse", "CropPlot1", "CropPlot2", "CropPlot3", "TabelaGotha",
		"PotteryShop", "SpiceStall", "ClothStall", "BanyanVillage", "AnimTree_0",
		"FortCannon_1", "FortCannon_2", "FortCannon_3", "FortCannon_4",
		"CannonLinstock_1", "RoundShot_1", "BombShot_1",
	]
	for n_name: String in req_nodes:
		var node: Node3D = props.get_node_or_null(n_name) as Node3D
		_check(node != null, "Missing Phase 1 landmark/prop: " + n_name)
		var h: float = data.call("get_height", node.global_position)
		_check(is_finite(h) and absf(node.global_position.y - h) <= 0.6, "%s not snapped to Terrain3D (y=%.2f vs h=%.2f)" % [n_name, node.global_position.y, h])
		_check(node.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Missing MeshInstance3D on " + n_name)
		if n_name in ["RaghosFarmhouse", "TabelaGotha", "PotteryShop", "FortCannon_1", "BanyanVillage", "AnimTree_0"]:
			_check(node.find_children("*", "StaticBody3D", true, false).size() >= 1, "Missing StaticBody3D collider on " + n_name)

	var fauna: Node = stage.get_node_or_null("FarmFauna")
	_check(fauna != null and fauna.get_child_count() >= 5, "Expected >= 5 FarmFauna (chickens, pig, peacock, komodo)")
	for a: Node3D in fauna.get_children():
		_check(a.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Animal missing mesh: " + a.name)
	var wildlife: Node = stage.get_node_or_null("Wildlife")
	_check(wildlife != null and wildlife.get_child_count() == 4, "Expected 4 Wildlife actors including Tabela horse")
	var horse: Node = wildlife.get_child(0)
	_check(String(horse.get("display_name")).contains("Horse") and horse.find_children("*", "MeshInstance3D", true, false).size() >= 1, "Tabela Horse missing mesh")

	print("PASS: Phase 1 Farm, Tabela, Expanded Market/Houses, Nature, Animals/Horse & Fort Cannons verified")
	stage.queue_free()
	await process_frame
	quit(0)

func _check(cond: bool, msg: String) -> void:
	if not cond:
		push_error("FAIL: " + msg)
		quit(1)
