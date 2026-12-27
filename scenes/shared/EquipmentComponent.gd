class_name EquipmentComponent
extends Node

@export var initial_weapon: StringName = &""
@export var player_controlled: bool = false
@export var unlocked_weapons: Array[StringName] = []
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
		if not initial_weapon.is_empty() and is_unlocked(initial_weapon):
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
	if not initial_weapon.is_empty() and is_unlocked(initial_weapon):
		equip(initial_weapon)
	elif player_controlled:
		Events.weapon_equipped_changed.emit(&"")

func is_unlocked(weapon_id: StringName) -> bool:
	return not player_controlled or unlocked_weapons.has(weapon_id)

func unlock_weapon(weapon_id: StringName, auto_equip: bool = true) -> void:
	if weapon_id.is_empty():
		return
	if not unlocked_weapons.has(weapon_id):
		unlocked_weapons.append(weapon_id)
		Events.weapon_unlocked.emit(weapon_id)
	if auto_equip:
		equip(weapon_id)

func equip(weapon_id: StringName) -> bool:
	if player_controlled and not is_unlocked(weapon_id):
		Events.context_prompt_changed.emit("LOCKED: Earn %s by completing tasks" % String(weapon_id).capitalize())
		return false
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
	_strip_lights_and_cameras(instance)
	instance.scale = Vector3.ONE * 0.35
	_polish_weapon_materials(instance)
	weapon_instance = instance
	attachment.add_child(weapon_instance)
	equipped_weapon = weapon_id
	_sync_combat_weapon(true, weapon_id == &"dandpatta")
	if player_controlled:
		Events.weapon_equipped_changed.emit(weapon_id)
	return true

func _strip_lights_and_cameras(root_node: Node) -> void:
	for node: Node in root_node.find_children("*", "Light3D", true, false) + root_node.find_children("*", "Camera3D", true, false):
		if node.get_parent() != null:
			node.get_parent().remove_child(node)
		node.free()

func _polish_weapon_materials(root_node: Node3D) -> void:
	var targets: Array[Node] = root_node.find_children("*", "MeshInstance3D", true, false)
	if root_node is MeshInstance3D:
		targets.append(root_node)
	for node: Node in targets:
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s: int in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_active_material(s)
			if mat is StandardMaterial3D:
				var std: StandardMaterial3D = (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.emission_enabled = false
				std.emission = Color.BLACK
				std.emission_energy_multiplier = 0.0
				std.vertex_color_use_as_albedo = false
				std.albedo_color = Color(0.54, 0.42, 0.30) if std.albedo_texture == null else Color(0.75, 0.72, 0.68)
				std.metallic = 0.42
				std.roughness = 0.50
				std.metallic_specular = 0.25
				mi.set_surface_override_material(s, std)

func unequip() -> void:
	if is_instance_valid(weapon_instance):
		if weapon_instance.get_parent() != null:
			weapon_instance.get_parent().remove_child(weapon_instance)
		weapon_instance.queue_free()
	weapon_instance = null
	equipped_weapon = &""
	_sync_combat_weapon(false, false)
	if player_controlled:
		Events.weapon_equipped_changed.emit(&"")

func _sync_combat_weapon(drawn: bool, dandpatta: bool) -> void:
	var combat: Node = get_parent().get_node_or_null("CombatComponent")
	if combat != null:
		combat.set("weapon_drawn", drawn)
		combat.set("weapon_dandpatta", dandpatta)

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
		if is_unlocked(&"knife") or unlocked_weapons.is_empty():
			equip(&"knife")
	elif event.is_action_pressed("weapon_0"):
		unequip()