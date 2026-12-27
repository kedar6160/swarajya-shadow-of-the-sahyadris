class_name WoodPickup
extends Node3D

const AudioBank = preload("res://scenes/shared/AudioBank.gd")
const WOOD_SPOTS: Array[Vector3] = [
	Vector3(-15.0, 0.0, 52.0),
	Vector3(-4.0, 0.0, 72.0),
	Vector3(-34.0, 0.0, 22.0),
	Vector3(34.0, 0.0, -10.0),
	Vector3(62.0, 0.0, -12.0),
	Vector3(110.0, 0.0, -24.0),
]

@export var wood_amount: int = 1
@export var pickup_radius: float = 2.6

var _collected: bool = false


func _ready() -> void:
	add_to_group("wood_pickup")
	_build_visual()


func _build_visual() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.32, 0.21, 0.12); bark.roughness = 0.92
	var cy := CylinderMesh.new(); cy.top_radius = 0.07; cy.bottom_radius = 0.09; cy.height = 0.85; cy.material = bark
	for i: int in range(3):
		var stick := MeshInstance3D.new(); stick.mesh = cy
		stick.position = Vector3((float(i) - 1.0) * 0.10, 0.11, 0.0)
		stick.rotation_degrees = Vector3(86.0, float(i) * 32.0 - 25.0, float(i) * 14.0)
		add_child(stick)
	var lbl := Label3D.new(); lbl.text = "[E] Dry Wood"; lbl.position.y = 0.72
	lbl.font_size = 20; lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; lbl.no_depth_test = true
	lbl.modulate = Color(1.0, 0.84, 0.42); add_child(lbl)


func collect(player: Node3D) -> bool:
	if _collected or not is_instance_valid(player): return false
	var mashal: Node = player.get_node_or_null("MashalSystem")
	if mashal == null: return false
	_collected = true
	mashal.call("add_wood", wood_amount)
	AudioBank.play_one_shot(player, "PickupWoodAudio", PackedStringArray(["village/pickup_wood"]), 10.0, 0.12)
	queue_free()
	return true


static func spawn_stage1_woods(stage: Node3D, data: Object) -> Node3D:
	var holder := Node3D.new(); holder.name = "WoodPickups"; stage.call_deferred("add_child", holder)
	var self_scr: GDScript = load("res://scenes/shared/WoodPickup.gd") as GDScript
	for i: int in range(WOOD_SPOTS.size()):
		var wp: Vector3 = stage.to_global(WOOD_SPOTS[i])
		var h: float = data.call("get_height", wp) if data != null else wp.y
		var item := Node3D.new(); item.set_script(self_scr); item.name = "DryWood_%d" % (i + 1)
		item.position = stage.to_local(Vector3(wp.x, (h if is_finite(h) else wp.y) + 0.02, wp.z))
		holder.add_child(item)
	return holder
