class_name EquipmentComponent
extends Node

@export var initial_weapon: StringName = &"talwar"
@export var player_controlled: bool = false
var equipped_weapon: StringName = &""
var attachment: Node3D
var weapon_instance: Node3D

func _ready() -> void:
	call_deferred("_attach_to_model")

func _attach_to_model() -> void:
	var visual: PlayerModelLoader = get_parent().get_node_or_null("Visual") as PlayerModelLoader
	if visual == null or not is_instance_valid(visual.model_instance):
		return
	var skeleton: Skeleton3D = null
	var matches: Array[Node] = visual.model_instance.find_children("*", "Skeleton3D", true, false)
	if not matches.is_empty():
		skeleton = matches[0] as Skeleton3D
	if skeleton == null:
		attachment = Node3D.new()
		attachment.name = "WeaponAttachmentFallback"
		attachment.position = Vector3(0.35, 1.0, 0.0)
		visual.add_child(attachment)
		if not initial_weapon.is_empty():
			equip(initial_weapon)
		return
	var hand_name: String = ""
	for index: int in range(skeleton.get_bone_count()):
		var bone_name: String = skeleton.get_bone_name(index)
		if bone_name.to_lower().ends_with("righthand"):
			hand_name = bone_name
			break
	if hand_name.is_empty():
		return
	var bone_attachment := BoneAttachment3D.new()
	bone_attachment.name = "WeaponAttachment"
	bone_attachment.bone_name = hand_name
	skeleton.add_child(bone_attachment)
	attachment = bone_attachment
	if not initial_weapon.is_empty():
		equip(initial_weapon)

func equip(weapon_id: StringName) -> bool:
	if not is_instance_valid(attachment):
		return false
	var path: String = WeaponRegistry.scene_path(weapon_id)
	if path.is_empty() or not ResourceLoader.exists(path):
		return false
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		return false
	var instance: Node3D = packed.instantiate() as Node3D
	if instance == null:
		return false
	unequip()
	weapon_instance = instance
	weapon_instance.scale = Vector3.ONE * 0.35
	attachment.add_child(weapon_instance)
	equipped_weapon = weapon_id
	return true

func unequip() -> void:
	if is_instance_valid(weapon_instance):
		weapon_instance.queue_free()
	weapon_instance = null
	equipped_weapon = &""

func _unhandled_input(event: InputEvent) -> void:
	if not player_controlled:
		return
	if event.is_action_pressed("weapon_1"):
		equip(&"talwar")
	elif event.is_action_pressed("weapon_2"):
		equip(&"dandpatta")
	elif event.is_action_pressed("weapon_3"):
		equip(&"axe")
	elif event.is_action_pressed("weapon_4"):
		equip(&"bow")
	elif event.is_action_pressed("weapon_5"):
		equip(&"knife")
	elif event.is_action_pressed("parry_block"):
		equip(&"knife")
	elif event.is_action_pressed("weapon_0"):
		unequip()