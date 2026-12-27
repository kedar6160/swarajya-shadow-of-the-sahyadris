extends SceneTree

const TEXTURE_DIR := "res://assets/terrain/stage1/textures/"
const NAMES := ["muddy_ground", "mossy_rock", "dark_rock", "rock_face_03", "rocky_trail"]


func _init() -> void:
	var assets := load("res://assets/terrain/stage1/assets.tres")
	if assets == null:
		_fail("Terrain3D assets could not be loaded")
		return
	var textures: Array = assets.get("texture_list")
	if textures.size() != NAMES.size():
		_fail("Expected five terrain texture slots")
		return
	var expected_format := -1
	for index in NAMES.size():
		var asset: Resource = textures[index]
		if asset == null or asset.get("name") != NAMES[index] or asset.get("id") != index:
			_fail("Incorrect terrain texture slot %d" % index)
			return
		for entry in [["albedo_texture", "_alb_ht.png"], ["normal_texture", "_nrm_rgh.png"]]:
			var texture: Texture2D = asset.get(entry[0])
			var expected_path: String = TEXTURE_DIR + NAMES[index] + entry[1]
			if texture == null or texture.resource_path != expected_path:
				_fail("Missing or incorrect texture: " + expected_path)
				return
			var image := texture.get_image()
			if image == null or image.get_size() != Vector2i(1024, 1024) or not image.has_mipmaps():
				_fail("Texture dimensions or mipmaps invalid: " + expected_path)
				return
			if expected_format < 0:
				expected_format = image.get_format()
			elif image.get_format() != expected_format:
				_fail("Texture format differs: " + expected_path)
				return
	print("PASS: five Terrain3D slots have compatible packed texture maps")
	quit(0)


func _fail(message: String) -> void:
	push_error(message)
	quit(1)
