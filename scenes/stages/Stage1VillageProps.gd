extends Node3D

const Builder = preload("res://scenes/stages/VillageBuilder.gd")
const HOUSE_PATH: String = "res://assets/environment/buildings/indian_house/indian_house.fbx"
const POTTERY_PATH: String = "res://assets/environment/buildings/pottery_shop/pottery_shop.glb"
const BANYAN_PATH: String = "res://assets/environment/nature/big_banyan_tree/banyan_tree.glb"
const ANIM_TREE_PATH: String = "res://assets/environment/nature/animated_tree/tree_animate.glb"
const YARD_GRASS_PATH: String = "res://assets/environment/nature/yard_grass/yard_grass.glb"
const BRUSH_GRASS_PATH: String = "res://assets/environment/nature/grass_brush/grass_brush.glb"
const FLOWER_PATH: String = "res://assets/environment/nature/garden_flower/flower.fbx"
const CANNON_PATH: String = "res://assets/weapons/cannons/small_cannon.fbx"
const LINSTOCK_PATH: String = "res://assets/weapons/cannons/cannon_linstock.fbx"
const ROUND_SHOT_PATH: String = "res://assets/weapons/cannons/round_shot.fbx"
const BOMB_SHOT_PATH: String = "res://assets/weapons/cannons/bomb_shot.fbx"

var _data: Object


func _ready() -> void:
	_data = get_parent().get_node("Terrain3D").get("data")
	if _data == null:
		return
	var mats: Dictionary[String, Material] = {
		"stone": Builder.mat(Color(0.35, 0.34, 0.30)),
		"plaster": Builder.mat(Color(0.62, 0.54, 0.40)),
		"thatch": Builder.mat(Color(0.46, 0.36, 0.20), 0.95),
		"wood": Builder.mat(Color(0.26, 0.16, 0.09)),
		"water": Builder.mat(Color(0.14, 0.38, 0.48), 0.15, 0.2),
		"soil": Builder.mat(Color(0.24, 0.16, 0.10), 0.96),
		"cloth": Builder.mat(Color(0.72, 0.32, 0.16), 0.88),
		"brass": Builder.mat(Color(0.64, 0.46, 0.20), 0.55, 0.35),
	}
	_build_farm_and_tabela(mats)
	_build_market_and_houses(mats)
	_build_nature()
	_build_fort_cannons()


func _build_farm_and_tabela(mats: Dictionary) -> void:
	_spawn_model("RaghosFarmhouse", Vector3(-23, 0, 62), HOUSE_PATH, Vector3.ONE * 8.2, 180.0, 2.28, Vector3(6.2, 4.2, 7.6))
	var fence_root := Node3D.new(); fence_root.name = "FarmFences"; add_child(fence_root)
	for x: int in range(-28, 3, 6):
		for z: float in [50.0, 75.0]:
			if z < 55.0 and x >= -16 and x <= 0: continue
			var p: Node3D = Builder.grounded(fence_root, _data, self, "FarmPost", Vector3(x, 0, z))
			if p != null:
				Builder.box(p, Vector3(0.24, 1.3, 0.24), Vector3(0, 0.65, 0), mats["wood"])
				if x + 6 <= 2 and not (z < 55.0 and x + 6 >= -16 and x <= 0):
					Builder.box(p, Vector3(5.6, 0.14, 0.14), Vector3(2.9, 0.85, 0), mats["wood"])
	var plots: Array[Vector3] = [Vector3(-10, 0, 56), Vector3(-7, 0, 63), Vector3(-11, 0, 70)]
	for i: int in range(plots.size()):
		var plot: Node3D = Builder.grounded(self, _data, self, "CropPlot%d" % (i + 1), plots[i], 8.0 * float(i))
		if plot == null: continue
		Builder.box(plot, Vector3(3.8, 0.24, 2.4), Vector3(0, 0.12, 0), mats["soil"])
		for cx: float in [-1.15, 0.0, 1.15]:
			_spawn_raw(plot, BRUSH_GRASS_PATH, Vector3(cx, 0.55, -0.45), Vector3.ONE * 0.62, float(i * 40))
			_spawn_raw(plot, FLOWER_PATH, Vector3(cx, 0.24, 0.55), Vector3.ONE * 0.14, float(i * 60))
	Builder.build_tabela_shed(self, _data, self, Vector3(-36, 0, 34), mats, 20.0)


func _build_market_and_houses(mats: Dictionary) -> void:
	_spawn_model("VillageHouseWest", Vector3(-31, 0, -24), HOUSE_PATH, Vector3.ONE * 7.6, 0.0, 2.10, Vector3(5.8, 4.0, 7.0))
	_spawn_model("VillageHouseEast", Vector3(20.5, 0, 34), HOUSE_PATH, Vector3.ONE * 7.6, -90.0, 2.10, Vector3(5.8, 4.0, 7.0))
	_spawn_model("PotteryShop", Vector3(10.5, 0, 32.5), POTTERY_PATH, Vector3.ONE * 1.25, -65.0, 0.0, Vector3(5.6, 3.8, 4.2))
	for cfg: Array in [["SpiceStall", Vector3(6.8, 0, 17.0), -90.0], ["ClothStall", Vector3(6.8, 0, 24.5), -90.0]]:
		var stall: Node3D = Builder.grounded(self, _data, self, String(cfg[0]), cfg[1] as Vector3, float(cfg[2]))
		if stall == null: continue
		Builder.box(stall, Vector3(2.8, 0.9, 1.3), Vector3(0, 0.45, 0), mats["wood"])
		Builder.box(stall, Vector3(3.2, 0.16, 2.1), Vector3(0, 2.45, 0), mats["cloth"])
		for sx: float in [-1.35, 1.35]:
			for sz: float in [-0.85, 0.85]:
				Builder.cyl(stall, 0.07, 0.08, 2.45, Vector3(sx, 1.22, sz), mats["wood"])
		Builder.cyl(stall, 0.24, 0.18, 0.36, Vector3(-0.6, 1.08, 0), mats["brass"])


func _build_nature() -> void:
	for cfg: Array in [["BanyanVillage", Vector3(-1, 0, -34), 15.0], ["BanyanTrail", Vector3(28, 0, 24), -40.0]]:
		_spawn_model(String(cfg[0]), cfg[1] as Vector3, BANYAN_PATH, Vector3.ONE * 4.6, float(cfg[2]), 3.0, Vector3(1.8, 6.0, 1.8), true)
	var anim_spots: Array[Vector3] = [
		Vector3(-34, 0, 54), Vector3(-2, 0, 74), Vector3(-44, 0, 14), Vector3(32, 0, -28),
		Vector3(44, 0, -6), Vector3(72, 0, -8), Vector3(315, 0, -48), Vector3(356, 0, -64),
	]
	for i: int in range(anim_spots.size()):
		_spawn_model("AnimTree_%d" % i, anim_spots[i], ANIM_TREE_PATH, Vector3.ONE * 0.068, float(i * 47), 0.04, Vector3(1.4, 5.2, 1.4), true, "MorphBake")
	var rng := RandomNumberGenerator.new(); rng.seed = 1674
	for i: int in range(12):
		var gx: float = rng.randf_range(-38.0, 22.0); var gz: float = rng.randf_range(-40.0, 74.0)
		if gz > -12.0 and gz < 18.0 and gx > 8.0: gx = rng.randf_range(-38.0, -18.0)
		if absf(gx) < 7.0 and gz > -24.0 and gz < 34.0: gz = rng.randf_range(38.0, 72.0)
		_spawn_model("YardGrass_%d" % i, Vector3(gx, 0, gz), YARD_GRASS_PATH, Vector3.ONE * 0.12, rng.randf_range(0.0, 360.0), 0.08, Vector3.ZERO)
		_spawn_model("Brush_%d" % i, Vector3(gx + 1.8, 0, gz - 1.4), BRUSH_GRASS_PATH, Vector3.ONE * 0.50, rng.randf_range(0.0, 360.0), 0.22, Vector3.ZERO)
		if i < 8:
			_spawn_model("FlowerBed_%d" % i, Vector3(gx - 1.4, 0, gz + 1.6), FLOWER_PATH, Vector3.ONE * 0.20, rng.randf_range(0.0, 360.0), 0.0, Vector3.ZERO)


func _build_fort_cannons() -> void:
	var fort_m: Marker3D = get_parent().get_node_or_null("Anchors/FortGate") as Marker3D
	if fort_m == null: return
	var base: Vector3 = to_local(fort_m.global_position)
	var slots: Array[Array] = [
		[Vector3(-5.8, 0, 5.2), 185.0], [Vector3(5.8, 0, 5.2), 175.0],
		[Vector3(-14.5, 0, 3.2), 195.0], [Vector3(14.5, 0, 3.2), 165.0],
	]
	for i: int in range(slots.size()):
		var p: Vector3 = base + (slots[i][0] as Vector3)
		var yaw: float = float(slots[i][1])
		var cn: Node3D = _spawn_model("FortCannon_%d" % (i + 1), p, CANNON_PATH, Vector3.ONE * 1.35, yaw, 0.02, Vector3(1.5, 1.3, 2.5))
		_tint_ordnance(cn, Color(0.24, 0.23, 0.21), 0.55, 0.52)
		var ln: Node3D = _spawn_model("CannonLinstock_%d" % (i + 1), p + Vector3(1.3, 0, -0.4), LINSTOCK_PATH, Vector3.ONE * 1.2, yaw, 0.0, Vector3.ZERO)
		_tint_ordnance(ln, Color(0.32, 0.21, 0.12), 0.05, 0.88)
		var rs: Node3D = _spawn_model("RoundShot_%d" % (i + 1), p + Vector3(-1.1, 0, -0.5), ROUND_SHOT_PATH, Vector3.ONE * 1.4, 0.0, 0.18, Vector3(0.4, 0.4, 0.4))
		_tint_ordnance(rs, Color(0.16, 0.17, 0.19), 0.78, 0.44)
		var bs: Node3D = _spawn_model("BombShot_%d" % (i + 1), p + Vector3(-1.4, 0, -0.2), BOMB_SHOT_PATH, Vector3.ONE * 1.4, 0.0, 0.17, Vector3.ZERO)
		_tint_ordnance(bs, Color(0.18, 0.17, 0.16), 0.72, 0.48)


func _spawn_model(n: String, lpos: Vector3, path: String, scl: Vector3, yaw: float, y_off: float, col: Vector3, cyl_col: bool = false, clip: String = "") -> Node3D:
	if not ResourceLoader.exists(path): return null
	var wp: Vector3 = to_global(lpos)
	var h: float = _data.call("get_height", wp)
	if not is_finite(h): return null
	var holder := Node3D.new(); holder.name = n; add_child(holder)
	holder.global_position = Vector3(wp.x, h, wp.z); holder.rotation_degrees.y = yaw
	var inst: Node3D = _spawn_raw(holder, path, Vector3(0, y_off, 0), scl, 0.0)
	if inst != null and not clip.is_empty():
		var ap: AnimationPlayer = inst.find_child("*", true, false) as AnimationPlayer
		if ap == null:
			var aps: Array[Node] = inst.find_children("*", "AnimationPlayer", true, false)
			ap = aps[0] as AnimationPlayer if not aps.is_empty() else null
		if ap != null and ap.has_animation(StringName(clip)):
			ap.speed_scale = 0.45; ap.play(StringName(clip))
	if col != Vector3.ZERO:
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new()
		if cyl_col:
			var sh := CylinderShape3D.new(); sh.radius = col.x * 0.5; sh.height = col.y; cs.shape = sh
		else:
			var bx := BoxShape3D.new(); bx.size = col; cs.shape = bx
		cs.position.y = col.y * 0.5; sb.add_child(cs); holder.add_child(sb)
	return holder


func _spawn_raw(parent_n: Node3D, path: String, pos: Vector3, scl: Vector3, yaw: float) -> Node3D:
	var ps: PackedScene = load(path) as PackedScene
	if ps == null: return null
	var inst: Node3D = ps.instantiate() as Node3D
	if inst == null: return null
	inst.position = pos; inst.scale = scl; inst.rotation_degrees.y = yaw
	if not path.contains("banyan_tree"): _clean_materials(inst)
	parent_n.add_child(inst)
	return inst


func _tint_ordnance(root_n: Node3D, col: Color, metal: float, rough: float) -> void:
	if root_n == null: return
	for node: Node in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi == null or mi.mesh == null: continue
		var m := StandardMaterial3D.new()
		m.albedo_color = col; m.metallic = metal; m.roughness = rough
		for s: int in range(mi.mesh.get_surface_count()):
			var name_lo: String = mi.name.to_lower()
			var mc: StandardMaterial3D = m
			if root_n.name.begins_with("FortCannon") and (s > 0 or name_lo.contains("wheel") or name_lo.contains("wood") or name_lo.contains("carriage")):
				mc = StandardMaterial3D.new()
				mc.albedo_color = Color(0.32, 0.20, 0.11); mc.roughness = 0.86; mc.metallic = 0.05
			mi.set_surface_override_material(s, mc)


func _clean_materials(root_n: Node) -> void:
	for node: Node in root_n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = node as MeshInstance3D
		if mi.name.to_lower().begins_with("plane") and mi.mesh != null and mi.mesh.get_aabb().size.y < 0.08:
			mi.visible = false; continue
		if mi.mesh == null: continue
		for s: int in range(mi.mesh.get_surface_count()):
			var m: Material = mi.get_active_material(s)
			if m is StandardMaterial3D:
				var std: StandardMaterial3D = (m as StandardMaterial3D).duplicate() as StandardMaterial3D
				std.roughness = maxf(std.roughness, 0.72); std.metallic_specular = minf(std.metallic_specular, 0.16)
				mi.set_surface_override_material(s, std)
