class_name DustyFloor extends Interactable
## The floor of a sleeping room. While Use is held the broom goes to and fro where you look, also while you walk, and the dust goes where it has been
## (dust.gdshader). When most of it is gone, the rest blows away by itself.

const CELLS := 40
const WIDE := 0.5             ## metres from the middle of a stroke to its edge
const ENOUGH := 0.66          ## under the bed nobody looks
const NEAR := 1.7             ## as far as the broom reaches

@onready var room: String = id.trim_prefix("home_floor_")
@onready var _size: Vector3 = $Shape.shape.size
@onready var _corner: Vector3 = $Shape.position - _size / 2.0
var _clean := Image.create_empty(CELLS, CELLS, false, Image.FORMAT_L8)
var _shown := ImageTexture.create_from_image(_clean)
var _sum := 0.0
var _time := 0.0
var _left := 0.0              ## a short press is still one stroke

func _ready() -> void:
	add_to_group("quiet"); set_process(false)
	Game.flag_set.connect(func(flag: String, _on: Variant) -> void: if flag == "room_" + room.trim_suffix("2"): _at_once())
	Game.loaded.connect(_at_once)
	_at_once()

func _at_once() -> void:
	set_process(false)
	var bytes: PackedByteArray = Game.flags.get("sweep_" + room, PackedByteArray())
	if bytes.size() == CELLS * CELLS: _clean.set_data(CELLS, CELLS, false, Image.FORMAT_L8, bytes)
	else: _clean.fill(Color.BLACK)
	_sum = 0.0; for byte in bytes: _sum += byte / 255.0
	_shown.update(_clean); collision_layer = 0 if Story.rule(id).is_empty() else 4
	if get_parent() is Room: get_parent().show_swept(_shown, global_transform * Transform3D(Basis.from_scale(Vector3(_size.x, 1, _size.z)), _corner), Game.has_flag("swept_" + room))

func swept() -> float: return _sum / (CELLS * CELLS)
func keep() -> void: Game.flags["sweep_" + room] = _clean.get_data()

func use() -> void:
	super()
	if Game.has_flag("has_broom"): _left = 0.45; set_process(true)

func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d(); _left -= delta
	if camera == null or not (_left > 0.0 or Input.is_action_pressed("use")) or get_tree().get_first_node_in_group("player").frozen: set_process(false); return keep()
	var was := int(_time * 2.0); _time += delta
	get_tree().call_group("hands", "act", "sweep")
	var look := -camera.global_basis.z; var down := camera.global_position.y - to_global(_corner + _size).y
	var far := clampf(down / maxf(-look.y, 0.01) * Vector2(look.x, look.z).length(), 0.3, NEAR); var ahead := Vector3(look.x, 0, look.z).normalized()
	var at := camera.global_position + ahead * far + ahead.cross(Vector3.UP) * sin(_time * TAU) * 0.3; at.y -= down
	sweep_at(to_local(at))
	if int(_time * 2.0) != was: Sound.play("sweep", at, -6.0); Bed.puff(self, "dust", at, 0.2)

## Takes the dust away around this place.
func sweep_at(at: Vector3) -> void:
	var step := Vector2(_size.x, _size.z) / CELLS; var middle := Vector2(at.x - _corner.x, at.z - _corner.z)
	var from := ((middle - Vector2.ONE * WIDE) / step).floor().max(Vector2.ZERO); var to := ((middle + Vector2.ONE * WIDE) / step).ceil().min(Vector2.ONE * CELLS)
	for x in range(int(from.x), int(to.x)): for y in range(int(from.y), int(to.y)):
		var was := _clean.get_pixel(x, y).r; var now := maxf(was, clampf((WIDE - middle.distance_to((Vector2(x, y) + Vector2(0.5, 0.5)) * step)) / 0.2, 0.0, 1.0))
		if now > was: _clean.set_pixel(x, y, Color(now, now, now)); _sum += now - was
	_shown.update(_clean)
	if swept() > ENOUGH and not Game.has_flag("swept_" + room): _done()

func _done() -> void:
	set_process(false); collision_layer = 0; Game.flags.erase("sweep_" + room); Game.flags["knows_sweep"] = true; Game.set_flag("swept_" + room); Sound.play("star_chime", null, -8.0)
	if get_parent() is Room: get_parent().blow_away()
