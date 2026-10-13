@tool
class_name Land
## The valley's files for scripts that also run in the editor, where Ground (not a tool script) is empty.

static var heights: PackedFloat32Array = FileAccess.get_file_as_bytes("res://art/ground/height.bin").to_float32_array() if Engine.is_editor_hint() else Ground.heights
static var world: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")) if Engine.is_editor_hint() else Ground.world
static var picture: ImageTexture = ImageTexture.create_from_image(Image.create_from_data(2048, 2048, false, Image.FORMAT_RF, heights.to_byte_array()))

## The camera that looks at the valley now: the player's, or the editor's.
static func camera(node: Node) -> Camera3D:
	return Engine.get_singleton("EditorInterface").get_editor_viewport_3d(0).get_camera_3d() if Engine.is_editor_hint() else node.get_viewport().get_camera_3d()
