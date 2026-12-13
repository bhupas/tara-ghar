extends Node3D
## Indoors, draws only what can be seen: the furniture of your own floor, and nothing of a room behind closed doors.
## It looks again when the camera has moved a little or a door has swung, not every frame.

const INSIDE := AABB(Vector3(0, 0.3, -13), Vector3(11, 9, 13))

var _at := Vector3.INF

func _ready() -> void:
	for part: MeshInstance3D in $Outside.get_children() + $Terrace/Roof.get_children():
		if part.name in ["Far", "Shade", "Glass", "DomeGlass"]: continue
		var next: MeshInstance3D = $Outside/Far if part.name == "Mid" else $Outside/Mid          # stands behind it while it melts away
		var heart := next.global_transform * next.get_aabb().get_center()
		part.visibility_parent = part.get_path_to(next); next.set_instance_shader_parameter("behind", 0.08)
		part.set_instance_shader_parameter("melt", Vector4(heart.x, heart.y, heart.z, next.visibility_range_begin + next.visibility_range_begin_margin))
	for door: Moves in find_children("*Door*", "Moves", true, false): door.swung.connect(look)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_squared_to(_at) > 0.5:
		_at = camera.global_position
		look()

func look() -> void:
	var eye := to_local(_at)
	for room in get_children():
		if room is Room: room.draw(eye, INSIDE.has_point(eye))
