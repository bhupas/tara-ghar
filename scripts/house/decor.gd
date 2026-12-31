class_name Decor extends Node3D
## What you have put up in the house and the yard yourself. A thing from the chest hovers where you look until you put it down, and what stands
## somewhere can be moved again. Names, prices and where a thing may stand are in data/home.json ("things", "limes").
## State: Game.flags.decor, a list of {what, at, yaw}. Everything else you own is an item "decor_<what>", also while you carry it: so nothing can get lost.

const MODELS := "res://art/models/decor/%s.glb"
const FAR := 3.4
const BURN := 6                ## so many lamps of your own throw light, the others only have a flame
const TURN := PI / 8.0

static var held := ""          ## what you carry, or ""
static var fits := false       ## could it stay where it hovers?
static var me: Decor
var yaw := 0.0
var _at := Vector3.ZERO
var _side: Room              ## whose wall that is
var _ghost: Node3D
var _size: AABB
var _taken: Array[AABB] = []      ## where something hangs already
@onready var player: Player = $"../Player"
@onready var house: Node3D = $"../House"

## One thing that stands or hangs somewhere.
class Piece extends Interactable:
	var entry: Dictionary
	func rests() -> bool: return not is_in_group("seats")

func _ready() -> void:
	me = self; held = ""; set_process(false); physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	Game.loaded.connect(_all); _all()

func _all() -> void:
	drop()
	if player.aim is Piece: player.aim = null
	for child in get_children(): child.free()
	for entry: Dictionary in Game.flags.get("decor", []): _stand(entry)

static func _model(what: String) -> Node3D:
	var path := MODELS % ("frame" if what.begins_with("picture_") else what)
	if not ResourceLoader.exists(path): return Node3D.new()          # an old save may know something this version does not
	var model: Node3D = load(path).instantiate()
	if what.begins_with("picture_"):
		var paint := StandardMaterial3D.new(); paint.roughness = 1.0; paint.albedo_texture = Canvas.framed(int(what.get_slice("_", 1)))
		(model.find_child("Picture", true, false) as MeshInstance3D).material_override = paint
	return model

static func _box(model: Node3D) -> AABB:
	var box := AABB()
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var place := mesh.transform; var up := mesh.get_parent()
		while up != model and up is Node3D: place = up.transform * place; up = up.get_parent()
		box = place * mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(place * mesh.get_aabb())
	return box

func _room(at: Vector3) -> Room:
	for room in house.get_children(): if room is Room and room.inner.has_point(house.to_local(at)): return room
	return null

func _stand(entry: Dictionary) -> Piece:
	var thing := Home.thing(entry.what); var piece := Piece.new(); var model := _model(entry.what); var box := _box(model); var room := _room(entry.at + Vector3.UP * 0.1)
	piece.entry = entry; piece.prompt = Home.title(entry.what) if not thing.has("sit") else "Sit"; piece.add_to_group("quiet"); piece.add_child(model); add_child(piece)
	piece.global_transform = Transform3D(Basis(Vector3.UP, entry.yaw), entry.at)
	var shape := CollisionShape3D.new(); shape.shape = BoxShape3D.new(); shape.shape.size = box.size.max(Vector3.ONE * 0.05); shape.position = box.get_center(); piece.add_child(shape)
	if thing.get("solid", false): var body := StaticBody3D.new(); body.add_child(shape.duplicate()); piece.add_child(body)
	if thing.has("sit"): var eyes := Marker3D.new(); eyes.name = "Eyes"; eyes.position = Vector3(0, thing.sit, 0); eyes.rotation.y = PI; piece.add_child(eyes); piece.add_to_group("seats")
	for mesh: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = 14.0 if room else 60.0; mesh.visibility_range_end_margin = 2.5
		if room: mesh.layers = room.layer
	var flame: Node3D = model.find_child("Flame", true, false)
	if flame: _burn(flame, room)
	return piece

func _burn(flame: Node3D, room: Room) -> void:
	var fire := MeshInstance3D.new(); fire.mesh = QuadMesh.new(); fire.mesh.size = Vector2(0.05, 0.07); fire.mesh.center_offset = Vector3(0, 0.03, 0); fire.material_override = preload("res://art/models/house/flame.tres"); fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; flame.add_child(fire)
	if get_tree().get_nodes_in_group("own_lights").size() >= BURN: return
	var light := OmniLight3D.new(); light.add_to_group("own_lights"); light.light_color = Color(1.0, 0.62, 0.28); light.light_energy = 0.8; light.omni_range = 3.5; light.position.y = 0.1; light.distance_fade_enabled = true; light.distance_fade_begin = 14.0; light.distance_fade_length = 4.0
	if room: light.light_cull_mask = room.layer | 1
	flame.add_child(light)

# ---- in your hands

func hold(what: String, turned := NAN) -> void:
	drop(); held = what; fits = false; yaw = turned if not is_nan(turned) else snappedf(player.yaw + PI, PI / 2.0)
	if Home.thing(what).on != "paint": _ghost = _model(what); _size = _box(_ghost); add_child(_ghost)
	_taken.assign((house.find_children("*Picture*", "Node3D", true, false) + house.find_children("Painting*", "Node3D", true, false) + get_children().filter(func(one: Node) -> bool: return one is Piece and Home.thing(one.entry.what).on == "wall")).map(func(one: Node3D) -> AABB: return one.global_transform * _box(one)))
	set_process(true); player.aim_changed.emit(null, "")

func drop() -> void:
	held = ""; set_process(false)
	if _ghost: _ghost.queue_free(); _ghost = null
	if player: player.aim_changed.emit(null, "")

## What stands on it, and what stands on that. Only solid things carry others.
func _on_top(of: Piece) -> Array[Piece]:
	var all: Array[Piece] = []; var box := _box(of.get_child(0)).grow(0.03)
	if not Home.thing(of.entry.what).get("solid", false): return all
	for one in get_children():
		if one is Piece and one != of and Home.thing(one.entry.what).on != "wall":
			var at := of.to_local(one.entry.at)
			if box.has_point(at) and at.y > box.end.y - 0.06: all.append(one); all.append_array(_on_top(one))
	return all

## Up into your hands again. What stood on it stands on the floor then.
func move(piece: Piece) -> void:
	var high := _box(piece.get_child(0)).end.y
	for one in _on_top(piece): one.entry.at.y -= high; one.global_position.y -= high
	var entry := piece.entry; Game.flags.decor.erase(entry); player.aim = null; piece.free(); Sound.play("basket", entry.at, -6.0); hold(entry.what, entry.yaw); Game.give("decor_" + held)

func turn() -> void: yaw = wrapf(yaw + TURN, -PI, PI); Sound.play("tap", null, -14.0)

func put() -> void:
	if not fits: return
	if held.begins_with("lime_"): return _paint()
	var what := held; get_tree().call_group("hands", "act", "put")
	Game.take("decor_" + what); var entry := {"what": what, "at": _at, "yaw": yaw}
	if not Game.flags.has("decor"): Game.flags.decor = []
	Game.flags.decor.append(entry); drop(); var piece := _stand(entry); Sound.play("stone_set" if Home.thing(what).get("solid", false) else "cloth", _at, -6.0)
	var model: Node3D = piece.get_child(0); model.scale = Vector3.ONE * 1.06; create_tween().tween_property(model, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Game.set_flag("furnished")

## One pot is one part of one room: the wall, or the band below it.
func _paint() -> void:
	var all: Dictionary = Game.flags.get("walls", {}).duplicate(true); var part := "wall" if _at.y > house.to_global(_side.inner.position).y + 0.1 + Home.data.band else "band"
	var walls: Dictionary = all.get_or_add(String(_side.name), {})
	if walls.get(part) == held.trim_prefix("lime_"): return          # a second tap wastes no pot
	walls[part] = held.trim_prefix("lime_"); Game.set_flag("walls", all)
	get_tree().call_group("hands", "act", "paint"); Sound.play("glass_wipe", _at); Game.take("decor_" + held)
	if Game.count("decor_" + held) < 1: drop()

func _process(_delta: float) -> void:
	if player.bike or player.seat: return drop()
	var was := fits; fits = false; var on: String = Home.thing(held).on; var camera := player.camera; var from := camera.global_position; var look := -camera.global_basis.z
	var hit := _ray(from, from + look * FAR); var wall: bool = not hit.is_empty() and absf(hit.normal.y) < 0.3
	if on in ["wall", "paint"]:
		if wall: _at = hit.position; yaw = atan2(hit.normal.x, hit.normal.z); _side = _room(_at + hit.normal * 0.2); fits = _side != null if on == "paint" else _hangs(hit.normal)
	else:
		var over: Vector3 = hit.position + hit.normal * 0.3 if wall else hit.position + Vector3.UP * 0.02 if hit else from + look * 2.0
		var under := _ray(over, over + Vector3.DOWN * 3.0) if wall or not hit else hit
		if under and under.normal.y > 0.8 and not under.collider.collision_layer & 2: _at = under.position + Vector3.UP * (0.015 if held.begins_with("rug_") else 0.0); fits = true          # over the rug that was there, but not on a goat, a neighbour or the bicycle: they walk away from under it
		if fits and Home.thing(held).get("solid", false): fits = Vector2(_at.x - from.x, _at.z - from.z).length() > 0.75          # not on your own feet
	if _ghost:
		if not fits: _at = from + look * 1.4 + Vector3.DOWN * 0.3
		if not fits and on == "wall": yaw = player.yaw          # its face towards you, there is nothing on its back
		_ghost.global_transform = _ghost.global_transform.interpolate_with(Transform3D(Basis(Vector3.UP, yaw), _at), 0.35) if _ghost.position else Transform3D(Basis(Vector3.UP, yaw), _at)
	if was != fits: player.aim_changed.emit(null, "")

## A picture needs wall behind all four corners: no window, no door, no other picture. Lime and stones are uneven, so it hangs as far out as they come.
func _hangs(out: Vector3) -> bool:
	var place := Transform3D(Basis(Vector3.UP, yaw), _at); var here := place * _size; var far := 0.0; var room := _room(player.camera.global_position)
	var shell: Array[Node] = (room.get_node("Walls") if room else house.get_node("Outside")).find_children("*", "MeshInstance3D", true, false); var holes: Array[AABB] = []
	for one in house.get_children(): if one is Room: holes.append_array(one.windows)
	if _taken.any(func(other: AABB) -> bool: return other.intersects(here)): return false
	for i in 4:
		var corner := place * (_size.position + _size.size * Vector3(i % 2, i / 2, 0)); corner -= out * (corner - _at).dot(out)
		var hit := _ray(corner + out * 0.2, corner - out * 0.05)
		if not hit or hit.collider.get_parent() is Interactable: return false
		if holes.any(func(hole: AABB) -> bool: return hole.grow(0.06).has_point(house.to_local(corner))): return false
		for wall: MeshInstance3D in shell:
			var lime := wall.mesh.generate_triangle_mesh().intersect_segment(wall.to_local(corner + out * 0.4), wall.to_local(corner))          # ponytail: built once per mesh, 73 ms for the outside of the house; bake it if that is ever felt
			if lime: far = maxf(far, (wall.to_global(lime.position) - corner).dot(out))
	_at += out * far
	return far < 0.2

func _ray(from: Vector3, to: Vector3) -> Dictionary: return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1 | 2, [player.get_rid()]))
