class_name VillageBuilder
extends RefCounted

static func mat(albedo: Color, rough: float = 0.92, metal: float = 0.0, glow: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo; m.roughness = rough; m.metallic = metal
	if glow != Color.BLACK: m.emission_enabled = true; m.emission = glow; m.emission_energy_multiplier = 1.1
	return m

static func grounded(parent: Node3D, data: Object, ref: Node3D, node_name: String, local_pos: Vector3, yaw_deg: float = 0.0) -> Node3D:
	var world_pos: Vector3 = ref.to_global(local_pos)
	var height: float = data.call("get_height", world_pos)
	if not is_finite(height):
		push_error("Stage 1 landmark is outside terrain: %s" % node_name)
		return null
	var node := Node3D.new(); node.name = node_name; parent.add_child(node)
	node.global_position = Vector3(world_pos.x, height, world_pos.z)
	node.rotation_degrees.y = yaw_deg
	return node

static func box(parent: Node3D, sz: Vector3, pos: Vector3, material: Material, rot_z: float = 0.0, rot_y: float = 0.0) -> void:
	var body := StaticBody3D.new(); body.position = pos; body.rotation = Vector3(0.0, rot_y, rot_z)
	var mesh := BoxMesh.new(); mesh.size = sz; mesh.material = material
	var vi := MeshInstance3D.new(); vi.mesh = mesh; body.add_child(vi)
	var col := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = sz; col.shape = sh; body.add_child(col)
	parent.add_child(body)

static func cyl(parent: Node3D, r_top: float, r_bot: float, h: float, pos: Vector3, material: Material, rot_x: float = 0.0, rot_z: float = 0.0) -> void:
	var body := StaticBody3D.new(); body.position = pos; body.rotation = Vector3(rot_x, 0.0, rot_z)
	var mesh := CylinderMesh.new(); mesh.top_radius = r_top; mesh.bottom_radius = r_bot; mesh.height = h; mesh.material = material
	var vi := MeshInstance3D.new(); vi.mesh = mesh; body.add_child(vi)
	var col := CollisionShape3D.new(); var sh := CylinderShape3D.new(); sh.radius = maxf(r_top, r_bot); sh.height = h; col.shape = sh; body.add_child(col)
	parent.add_child(body)

static func build_hut(parent: Node3D, data: Object, ref: Node3D, node_name: String, pos: Vector3, sz: Vector2, mats: Dictionary, yaw_deg: float = 0.0) -> void:
	var hut: Node3D = grounded(parent, data, ref, node_name, pos, yaw_deg)
	if hut == null: return
	var w: float = sz.x; var d: float = sz.y; var h: float = 3.2
	box(hut, Vector3(w + 0.5, 3.2, d + 0.5), Vector3(0, -1.25, 0), mats["stone"])
	box(hut, Vector3(0.36, h, d), Vector3(-w * 0.5, 1.95, 0), mats["plaster"])
	box(hut, Vector3(0.36, h, d), Vector3(w * 0.5, 1.95, 0), mats["plaster"])
	box(hut, Vector3(w, h, 0.36), Vector3(0, 1.95, -d * 0.5), mats["plaster"])
	var pan: float = (w - 1.7) * 0.5
	for s: int in [-1, 1]:
		box(hut, Vector3(pan, h, 0.36), Vector3(s * (0.85 + pan * 0.5), 1.95, d * 0.5), mats["plaster"])
		box(hut, Vector3(w * 0.64, 0.28, d + 1.4), Vector3(s * w * 0.27, 4.05, 0), mats["thatch"], -s * deg_to_rad(22.0))
		cyl(hut, 0.13, 0.14, h, Vector3(s * (w * 0.48), 1.95, d * 0.56), mats["wood"])
	box(hut, Vector3(1.7, 0.75, 0.38), Vector3(0, 3.15, d * 0.5), mats["wood"])

static func build_wada(parent: Node3D, data: Object, ref: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var wada: Node3D = grounded(parent, data, ref, "PatilsWada", pos, 0.0)
	if wada == null: return
	box(wada, Vector3(14.8, 2.5, 11.8), Vector3(0, -0.7, 0.6), mats["stone"])
	box(wada, Vector3(4.0, 0.32, 1.6), Vector3(0, 0.16, 7.0), mats["stone"])
	box(wada, Vector3(0.44, 3.9, 9.6), Vector3(-6.8, 2.5, -0.5), mats["plaster"])
	box(wada, Vector3(0.44, 3.9, 9.6), Vector3(6.8, 2.5, -0.5), mats["plaster"])
	box(wada, Vector3(13.8, 3.9, 0.44), Vector3(0, 2.5, -5.2), mats["plaster"])
	var pan: float = 5.7
	for s: int in [-1, 1]:
		box(wada, Vector3(pan, 3.9, 0.44), Vector3(s * (1.1 + pan * 0.5), 2.5, 4.2), mats["plaster"])
		box(wada, Vector3(7.9, 0.32, 11.2), Vector3(s * 3.55, 4.9, -0.5), mats["roof"], -s * deg_to_rad(18.0))
		box(wada, Vector3(0.4, 1.3, 3.5), Vector3(s * 6.9, 1.25, 4.9), mats["stone"])
		for px: float in [2.3, 6.2]:
			cyl(wada, 0.17, 0.19, 3.8, Vector3(s * px, 2.45, 5.9), mats["wood"])
	box(wada, Vector3(2.2, 0.85, 0.48), Vector3(0, 4.0, 4.2), mats["wood"])

static func build_tabela_shed(parent: Node3D, data: Object, ref: Node3D, pos: Vector3, mats: Dictionary, yaw_deg: float = 20.0) -> void:
	var shed: Node3D = grounded(parent, data, ref, "TabelaGotha", pos, yaw_deg)
	if shed == null: return
	box(shed, Vector3(9.4, 0.12, 6.6), Vector3(0, 0.04, 0), mats["stone"])
	for sx: float in [-4.2, 0.0, 4.2]:
		for sz: float in [-2.8, 2.8]:
			cyl(shed, 0.15, 0.17, 3.4, Vector3(sx, 1.7, sz), mats["wood"])
	for s: int in [-1, 1]:
		var slope := StaticBody3D.new(); slope.position = Vector3(0, 3.95, s * 1.7)
		slope.rotation = Vector3(s * deg_to_rad(14.0), 0.0, 0.0)
		var m := BoxMesh.new(); m.size = Vector3(10.4, 0.22, 3.9); m.material = mats["thatch"]
		var vi := MeshInstance3D.new(); vi.mesh = m; slope.add_child(vi)
		var col := CollisionShape3D.new(); var sh := BoxShape3D.new(); sh.size = m.size; col.shape = sh; slope.add_child(col)
		shed.add_child(slope)
	box(shed, Vector3(3.2, 0.55, 0.9), Vector3(-2.1, 0.35, -2.0), mats["thatch"])
	box(shed, Vector3(2.6, 0.55, 0.85), Vector3(2.2, 0.35, -2.0), mats["wood"])
	box(shed, Vector3(2.3, 0.12, 0.65), Vector3(2.2, 0.64, -2.0), mats["water"])

static func build_well(parent: Node3D, data: Object, ref: Node3D, pos: Vector3, mats: Dictionary) -> void:
	var well: Node3D = grounded(parent, data, ref, "VillageWell", pos, 0.0)
	if well == null: return
	cyl(well, 1.25, 1.35, 0.95, Vector3(0, 0.475, 0), mats["stone"])
	cyl(well, 0.95, 0.95, 0.12, Vector3(0, 0.85, 0), mats["water"])
	for s: int in [-1, 1]:
		cyl(well, 0.08, 0.09, 2.0, Vector3(s * 1.1, 1.35, 0), mats["wood"])
	box(well, Vector3(2.5, 0.14, 0.14), Vector3(0, 2.35, 0), mats["wood"])
	cyl(well, 0.18, 0.15, 0.34, Vector3(0, 1.55, 0), mats["wood"])

static func build_bullock_cart(parent: Node3D, data: Object, ref: Node3D, pos: Vector3, mats: Dictionary, yaw_deg: float) -> void:
	var cart: Node3D = grounded(parent, data, ref, "BullockCart", pos, yaw_deg)
	if cart == null: return
	var new_cart: String = "res://assets/environment/buildings/indian_bull_cart/indian_bull_cart.fbx"
	var fallback_cart: String = "res://assets/environment/props/bullock_cart/base_basic_pbr.fbx"
	var model_path: String = new_cart if ResourceLoader.exists(new_cart) else fallback_cart
	if ResourceLoader.exists(model_path):
		var packed: PackedScene = load(model_path) as PackedScene
		var inst: Node3D = packed.instantiate() as Node3D if packed != null else null
		if inst != null:
			var is_indian: bool = model_path == new_cart
			inst.scale = Vector3.ONE * (0.42 if is_indian else 1.55)
			if is_indian: inst.position.y = 0.12
			var cart_tex_path: String = "res://assets/environment/buildings/indian_bull_cart/textures/indian_bull_cart_diffuse.png"
			var cart_tex: Texture2D = load(cart_tex_path) as Texture2D if is_indian and ResourceLoader.exists(cart_tex_path) else null
			for node: Node in inst.find_children("*", "MeshInstance3D", true, false):
				var mi: MeshInstance3D = node as MeshInstance3D
				if mi == null or mi.mesh == null: continue
				for s: int in range(mi.mesh.get_surface_count()):
					var m: Material = mi.get_active_material(s)
					var std: StandardMaterial3D = (m as StandardMaterial3D).duplicate() as StandardMaterial3D if m is StandardMaterial3D else StandardMaterial3D.new()
					if is_indian and std.albedo_texture == null and cart_tex != null:
						std.albedo_texture = cart_tex; std.albedo_color = Color.WHITE
					std.roughness = maxf(std.roughness, 0.85); std.metallic_specular = 0.12
					mi.set_surface_override_material(s, std)
			cart.add_child(inst)
			var col_body := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
			bx.size = Vector3(1.5, 1.3, 4.4) if is_indian else Vector3(1.15, 1.0, 2.75)
			cs.shape = bx; cs.position = Vector3(0.0, bx.size.y * 0.5, 0.0)
			col_body.add_child(cs); cart.add_child(col_body); return
	box(cart, Vector3(1.55, 0.18, 2.5), Vector3(0, 0.72, 0), mats["wood"])
	for s: int in [-1, 1]:
		box(cart, Vector3(0.10, 0.55, 2.45), Vector3(s * 0.75, 1.05, 0), mats["wood"])
		cyl(cart, 0.68, 0.68, 0.14, Vector3(s * 0.92, 0.68, 0.1), mats["wood"], 0.0, PI * 0.5)
	box(cart, Vector3(0.12, 0.12, 2.1), Vector3(0, 0.70, 2.1), mats["wood"])
	box(cart, Vector3(1.75, 0.12, 0.12), Vector3(0, 0.78, 3.05), mats["wood"])
	box(cart, Vector3(0.85, 0.45, 0.95), Vector3(0, 1.02, -0.3), mats["sack"])
