extends Node3D
## Indoors, draws only what can be seen: the furniture of your own floor, and nothing of a room behind closed doors.
## It looks again when the camera has moved a little or a door has swung, not every frame.

const INSIDE := AABB(Vector3(0, 0.3, -13), Vector3(11, 9, 13))

const NEAR_ENOUGH := 24.0              ## from any corner to any other

var _at := Vector3.INF
var _rooms: Array[Room] = []
var _lens: Camera3D
var _far := 0.0

func _ready() -> void:
	for part: MeshInstance3D in $Outside.get_children() + $Terrace/Roof.get_children():
		if part.name in ["Far", "Shade", "Glass", "DomeGlass"]: continue
		var next: MeshInstance3D = $Outside/Far if part.name == "Mid" else $Outside/Mid          # stands behind it while it melts away
		var heart := next.global_transform * next.get_aabb().get_center()
		part.visibility_parent = part.get_path_to(next); next.set_instance_shader_parameter("behind", 0.08)
		part.set_instance_shader_parameter("melt", Vector4(heart.x, heart.y, heart.z, next.visibility_range_begin + next.visibility_range_begin_margin))
	_rooms.assign(get_children().filter(func(one: Node) -> bool: return one is Room))
	for door: Moves in find_children("*Door*", "Moves", true, false): door.swung.connect(look)

func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera and camera.global_position.distance_squared_to(_at) > 0.5:
		_at = camera.global_position
		look()
	if camera != _lens:
		if is_instance_valid(_lens): _lens.far = _far
		_lens = camera; _far = camera.far if camera else 0.0
	if camera and INSIDE.has_point(to_local(camera.global_position)): camera.far = _far if _looks_out(camera) else NEAR_ENOUGH
	elif camera: camera.far = _far

## Is a window in the picture? If not, nothing of the valley behind the walls needs to be drawn: that saves half of the draw calls in a room.
func _looks_out(camera: Camera3D) -> bool:
	var eye := to_local(camera.global_position); var turned := camera.global_basis.inverse() * global_basis
	var here := _rooms.filter(func(room: Room) -> bool: return room.inner.has_point(eye))
	if here.is_empty(): return true
	var stairs: bool = here.any(func(room: Room) -> bool: return room.name.begins_with("Hall"))
	var size := get_viewport().get_visible_rect().size
	var high := tan(deg_to_rad(camera.fov) * 0.5) * 1.15; var wide := high * size.x / size.y          # a little more than the picture: it is asked before the camera's last step
	for room in _rooms:
		if not (room.seen or stairs and room.name.begins_with("Hall")) or room == $HallGround and $HallGround/BackDoor.shut: continue
		for hole in room.windows: if _through(hole, eye, turned, wide, high): return true
	return false

## The part of a hole through which you see the open: its inner edge cut with its outer edge as it looks from here.
func _through(hole: AABB, eye: Vector3, turned: Basis, wide: float, high: float) -> bool:
	var n := 0 if hole.size.x < hole.size.z else 2; var t := 2 - n
	var near := hole.position[n] if absf(hole.position[n] - eye[n]) < absf(hole.end[n] - eye[n]) else hole.end[n]
	var away := absf(near - eye[n]); var k := away / (away + hole.size[n])
	var lo := hole.position.max(eye + (hole.position - eye) * k); var hi := hole.end.min(eye + (hole.end - eye) * k)
	if away < 0.3: return true
	if lo[t] >= hi[t] or lo.y >= hi.y: return false
	lo[n] = near; hi[n] = near
	var out := [0, 0, 0, 0]
	for i in 4:
		var p := lo; p[t] = [lo[t], hi[t]][i & 1]; p.y = [lo.y, hi.y][i >> 1]; p = turned * (p - eye)
		out[0] += int(p.x > -p.z * wide); out[1] += int(p.x < p.z * wide); out[2] += int(p.y > -p.z * high); out[3] += int(p.y < p.z * high)
	return 4 not in out

func look() -> void:
	var eye := to_local(_at)
	for room in get_children():
		if room is Room: room.draw(eye, INSIDE.has_point(eye))
