extends Node3D

const REGION_NAMES: Dictionary[StringName, String] = {
	&"Zone_Farm": "Ragho's Farm & Farmhouse",
	&"Zone_Tabela": "Tabela / Gotha",
	&"Zone_Village": "Village",
	&"Zone_DenseForest": "Dense Forest",
	&"Zone_TempleTraining": "Temple Ruins — Training",
	&"Zone_Fort": "Fort",
}


func _ready() -> void:
	for child: Node in get_children():
		if child is Area3D:
			var area: Area3D = child as Area3D
			area.body_entered.connect(_on_body_entered.bind(area.name))
	var terrain: Node = get_parent().get_node("Terrain3D")
	var data: Object = terrain.get("data")
	for node: Node in get_parent().get_node("Anchors").get_children():
		var marker: Marker3D = node as Marker3D
		var height: float = data.call("get_height", marker.global_position)
		if is_finite(height):
			marker.global_position.y = height
		else:
			push_error("Stage 1 anchor is outside terrain: %s" % marker.name)


func _on_body_entered(body: Node3D, area_name: StringName) -> void:
	if not body.is_in_group("player"):
		return
	if area_name == &"CliffKillZone":
		var safety: Node = body.get_node_or_null("FallSafety")
		if safety != null:
			safety.call("defeat")
		else:
			push_error("Player has no fall safety handler")
	elif REGION_NAMES.has(area_name):
		Events.region_changed.emit(REGION_NAMES[area_name])
