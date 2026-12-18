class_name AutoSkinBinder
extends RefCounted

const SKIN_MAP: Dictionary[String, String] = {
	"soldier_h1": "res://assets/characters/soldier_h1/soliderH1Idle.fbx",
	"soldier_h2": "res://assets/characters/soldier_h2/soliderH2Idle.fbx",
	"soldier_w1": "res://assets/characters/soldier_w1/soliderW1Idle.fbx",
	"soldier_w2": "res://assets/characters/soldier_w1/soliderW1Idle.fbx",
	"high_rank_male_w1": "res://assets/characters/high_rank_male_w1/highRankMaleW1Idle.fbx",
	"high_rank_male_h1": "res://assets/characters/high_rank_male_h1/highRankMale3Idle.fbx",
	"npc_female_1": "res://assets/characters/npc_female_1/npcNormalFemale1Standing.fbx",
	"npc_female_2": "res://assets/characters/npc_female_2/npcNormalFemale2Standing.fbx",
	"npc_old_male_1": "res://assets/characters/npc_old_male_1/npcOldNormalMaleIdle.fbx",
	"npc_sadhu": "res://assets/characters/npc_sadhu/npcSadhuIdle.fbx",
}

static func rig_from_companion(model_root: Node3D, model_path: String) -> Skeleton3D:
	var skel_path: String = _companion_path(model_path)
	if skel_path.is_empty() or not ResourceLoader.exists(skel_path):
		return null
	var packed: PackedScene = load(skel_path) as PackedScene
	if packed == null:
		return null
	var companion: Node = packed.instantiate()
	var src_skel: Skeleton3D = companion.find_child("Skeleton3D", true, false) as Skeleton3D
	if src_skel == null:
		companion.free()
		return null
	var meshes: Array[Node] = model_root.find_children("*", "MeshInstance3D", true, false)
	if meshes.is_empty():
		companion.free()
		return null
	var mi: MeshInstance3D = meshes[0] as MeshInstance3D
	var mesh_xform: Transform3D = _relative_transform(mi, model_root)
	var skel_xform: Transform3D = _relative_transform(src_skel, companion)
	src_skel.get_parent().remove_child(src_skel)
	companion.free()
	src_skel.transform = skel_xform
	model_root.add_child(src_skel)
	var rel_mesh: Transform3D = skel_xform.affine_inverse() * mesh_xform
	var arm_angle: float = _detect_arm_angle(mi.mesh, rel_mesh, src_skel)
	var a_pose: Array[Transform3D] = _compute_a_pose(src_skel, arm_angle)
	var skin: Skin = _build_skin(src_skel, a_pose, rel_mesh)
	mi.mesh = _skin_mesh(mi.mesh, rel_mesh, src_skel, a_pose)
	mi.get_parent().remove_child(mi)
	src_skel.add_child(mi)
	mi.transform = Transform3D.IDENTITY
	mi.skin = skin
	mi.skeleton = NodePath("..")
	return src_skel

static func _companion_path(model_path: String) -> String:
	for key: String in SKIN_MAP:
		if model_path.contains("/" + key + "/"):
			return SKIN_MAP[key]
	return ""

static func _relative_transform(node: Node3D, ancestor: Node) -> Transform3D:
	var xform: Transform3D = Transform3D.IDENTITY
	var cur: Node = node
	while cur != null and cur != ancestor:
		if cur is Node3D:
			xform = (cur as Node3D).transform * xform
		cur = cur.get_parent()
	return xform

static func _detect_arm_angle(mesh: Mesh, rel_mesh: Transform3D, skel: Skeleton3D) -> float:
	var l_arm: int = _find_bone_suffix(skel, "leftarm")
	var l_hand: int = _find_bone_suffix(skel, "lefthand")
	if l_arm == -1 or l_hand == -1:
		return deg_to_rad(50.0)
	var arm_p: Vector3 = skel.get_bone_global_rest(l_arm).origin
	var verts: PackedVector3Array = mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var best_v: Vector3 = arm_p
	var best_x: float = arm_p.x
	for v: Vector3 in verts:
		var p: Vector3 = rel_mesh * v
		if p.y > arm_p.y - 0.6 and p.y < arm_p.y + 0.15 and p.x > best_x:
			best_x = p.x
			best_v = p
	var dx: float = maxf(best_v.x - arm_p.x, 0.15)
	var dy: float = maxf(arm_p.y - best_v.y, 0.05)
	return clampf(atan2(dy, dx), deg_to_rad(30.0), deg_to_rad(68.0))

static func _compute_a_pose(skel: Skeleton3D, arm_angle: float) -> Array[Transform3D]:
	var l_arm: int = _find_bone_suffix(skel, "leftarm")
	var r_arm: int = _find_bone_suffix(skel, "rightarm")
	if l_arm != -1:
		skel.set_bone_pose_rotation(l_arm, Quaternion(Vector3.BACK, -arm_angle) * skel.get_bone_rest(l_arm).basis.get_rotation_quaternion())
	if r_arm != -1:
		skel.set_bone_pose_rotation(r_arm, Quaternion(Vector3.BACK, arm_angle) * skel.get_bone_rest(r_arm).basis.get_rotation_quaternion())
	var poses: Array[Transform3D] = []
	for i: int in range(skel.get_bone_count()):
		poses.append(skel.get_bone_global_pose(i))
	skel.reset_bone_poses()
	return poses

static func _build_skin(skel: Skeleton3D, a_pose: Array[Transform3D], rel_mesh: Transform3D) -> Skin:
	var skin := Skin.new()
	for i: int in range(skel.get_bone_count()):
		skin.add_bind(i, a_pose[i].affine_inverse() * rel_mesh)
	return skin

static func _skin_mesh(src: Mesh, rel_mesh: Transform3D, skel: Skeleton3D, a_pose: Array[Transform3D]) -> ArrayMesh:
	var segs: Array[Dictionary] = _collect_segments(skel, a_pose)
	var out := ArrayMesh.new()
	for s: int in range(src.get_surface_count()):
		var arr: Array = src.surface_get_arrays(s)
		var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 4)
		weights.resize(verts.size() * 4)
		for vi: int in range(verts.size()):
			var p: Vector3 = rel_mesh * verts[vi]
			_assign_weights(p, segs, vi * 4, bones, weights)
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		out.surface_set_material(s, src.surface_get_material(s))
	return out

static func _collect_segments(skel: Skeleton3D, a_pose: Array[Transform3D]) -> Array[Dictionary]:
	var segs: Array[Dictionary] = []
	var hips: int = _find_bone_suffix(skel, "hips")
	var hips_y: float = a_pose[hips].origin.y if hips != -1 else 0.9
	for i: int in range(skel.get_bone_count()):
		var bn: String = skel.get_bone_name(i).to_lower()
		if bn.contains("thumb") or bn.contains("index") or bn.contains("middle") or bn.contains("ring") or bn.contains("pinky") or bn.contains("_end") or bn.contains("toebase"):
			continue
		var a: Vector3 = a_pose[i].origin
		var b: Vector3 = a
		for c: int in skel.get_bone_children(i):
			var cn: String = skel.get_bone_name(c).to_lower()
			if not cn.contains("shoulder") and not cn.contains("upleg"):
				b = a_pose[c].origin
				break
		var side: int = 1 if bn.contains("left") else (-1 if bn.contains("right") else 0)
		var is_arm: bool = bn.contains("arm") or bn.contains("hand") or bn.contains("shoulder")
		segs.append({"idx": i, "a": a, "b": b, "side": side, "is_arm": is_arm, "is_leg": bn.contains("leg") or bn.contains("foot"), "hips_y": hips_y})
	return segs

static func _assign_weights(p: Vector3, segs: Array[Dictionary], base: int, bones: PackedInt32Array, weights: PackedFloat32Array) -> void:
	var best_idx: PackedInt32Array = [-1, -1, -1, -1]
	var best_d2: PackedFloat32Array = [1e9, 1e9, 1e9, 1e9]
	for seg: Dictionary in segs:
		var side: int = seg["side"]
		if side == 1 and p.x < -0.04: continue
		if side == -1 and p.x > 0.04: continue
		if seg["is_leg"] and p.y > float(seg["hips_y"]) + 0.06: continue
		if seg["is_arm"] and absf(p.x) < 0.14: continue
		var d2: float = _seg_dist_sq(p, seg["a"], seg["b"])
		for k: int in range(4):
			if d2 < best_d2[k]:
				for m: int in range(3, k, -1):
					best_d2[m] = best_d2[m - 1]
					best_idx[m] = best_idx[m - 1]
				best_d2[k] = d2
				best_idx[k] = seg["idx"]
				break
	var total: float = 0.0
	for k: int in range(4):
		var w: float = 1.0 / pow(best_d2[k] + 0.002, 2.0) if best_idx[k] >= 0 else 0.0
		weights[base + k] = w
		bones[base + k] = maxi(best_idx[k], 0)
		total += w
	if total > 0.0:
		for k: int in range(4):
			weights[base + k] /= total

static func _seg_dist_sq(p: Vector3, a: Vector3, b: Vector3) -> float:
	var ab: Vector3 = b - a
	var len2: float = ab.length_squared()
	if len2 < 1e-6:
		return p.distance_squared_to(a)
	var t: float = clampf((p - a).dot(ab) / len2, 0.0, 1.0)
	return p.distance_squared_to(a + ab * t)

static func _find_bone_suffix(skel: Skeleton3D, suffix: String) -> int:
	for i: int in range(skel.get_bone_count()):
		if skel.get_bone_name(i).to_lower().ends_with(suffix):
			return i
	return -1
