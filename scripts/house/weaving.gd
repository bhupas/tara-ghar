class_name Weaving extends Craft
## A small dhaka cloth on Dolma's loom: fourteen rows, each in one of her four colours. Every colour has a pattern of its own, and goes on with it
## as long as you stay with it.

const COLOURS := [Color("#c23b4a"), Color("#2f7fb0"), Color("#f0c26a"), Color("#4aa06a")]
const GROUND := Color("#2b1a22")
const WARP := Color("#e8d9b8")
const ROWS := 14
const WIDE := 48                       ## threads, as the picture has them
const DEEP := 3                        ## threads in a row

var rows: Array = []
var colour := 0
var _picture: Image
var _paper: ImageTexture
var _pull := 0.0
var _flying := false
@onready var shuttles: Array[Node3D] = [$Shuttles/Shuttle0, $Shuttles/Shuttle1, $Shuttles/Shuttle2, $Shuttles/Shuttle3]
var _homes: Array[Vector3] = []

func begin() -> void:
	rows = []; colour = 0; _flying = false; _pull = 0.0
	if _homes.is_empty(): for i in 4: _homes.append(Vector3(-0.27 + 0.18 * i, 0.823, -0.262))
	_picture = picture([], ROWS); _paper = ImageTexture.create_from_image(_picture)
	for i in 4: shuttles[i].position = _homes[i]
	$Cloth.material_override.albedo_texture = _paper; $Thread.visible = false

func work(delta: float) -> void:
	_pull += hand.x
	for way in 2: if Input.is_action_just_pressed(["left", "right"][way]): _pull = 1.0 if way else -1.0
	if absf(_pull) > 0.09 and not _flying: colour = posmod(colour + signi(int(signf(_pull))), 4); _pull = 0.0; Sound.play("log_pick", null, -20.0)
	for i in 4: if not (_flying and i == colour): shuttles[i].position = shuttles[i].position.lerp(_homes[i] + (Vector3(0, 0.035, -0.02) if i == colour else Vector3.ZERO), 1.0 - exp(-14.0 * delta))

func use() -> void: if not _flying: _throw(0.36)

## The rest of it is quick work for Dolma, with the colour you had last.
func enough() -> void:
	while _flying: await get_tree().process_frame
	set_process(false)
	while rows.size() < ROWS: await _throw(0.1)

## Over it goes, and the beater brings the thread home.
func _throw(seconds: float) -> void:
	_flying = true
	var side := -1.0 if rows.size() % 2 == 0 else 1.0; var z := _fell() - 0.028; var one := shuttles[colour]; var thread: Node3D = $Thread
	var from := Vector3(side * 0.4, 0.868, z); var to := Vector3(-side * 0.4, 0.868, z)
	var fly := create_tween(); fly.tween_property(one, "position", from, seconds * 0.6).set_trans(Tween.TRANS_SINE)
	fly.tween_callback(func() -> void: thread.visible = true; thread.get_node("Yarn").material_override.albedo_color = COLOURS[colour]; Sound.play("cloth", one.global_position, -8.0))
	fly.tween_method(func(t: float) -> void: one.position = from.lerp(to, t); thread.position = Vector3(from.x + (to.x - from.x) * t * 0.5, 0.853, z); thread.scale.x = maxf(0.01, absf(to.x - from.x) * t), 0.0, 1.0, seconds)
	fly.tween_property(one, "position", _homes[colour], seconds * 0.7).set_trans(Tween.TRANS_SINE)
	await fly.finished
	var beat := create_tween(); beat.tween_property($Beater, "position:z", _fell() - 0.012, seconds * 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await beat.finished
	Sound.play("log_drop", $Beater.global_position, -14.0)
	rows.append(colour); thread.visible = false
	_picture = picture(rows, ROWS); _paper.update(_picture)
	create_tween().tween_property($Beater, "position:z", -0.715, seconds * 0.8).set_trans(Tween.TRANS_SINE)
	_flying = false
	if rows.size() == ROWS and is_processing(): over.emit()
	elif rows.size() == ROWS: over.emit.call_deferred()

func _fell() -> float: return -0.41 - 0.29 * rows.size() / ROWS          ## where the cloth ends and the bare threads begin

func finish() -> void:
	Sound.play("job_done", null, -10.0); await _wait(1.6)

func keep() -> void: Game.set_flag("cloth", rows)

## The cloth from its rows; what is not woven yet shows the bare threads. The one mistake is in the third row.
static func picture(all: Array, high := 0) -> Image:
	var paper := Image.create_empty(WIDE, maxi(high, all.size()) * DEEP, false, Image.FORMAT_RGB8)
	for y in paper.get_height():
		for x in WIDE:
			var c := WARP * (0.8 if x % 2 else 1.0)
			if y / DEEP < all.size():
				var on := _dot(int(all[y / DEEP]), x, y)
				if y / DEEP == 2 and x > 29 and x < 34: on = not on
				c = (COLOURS[int(all[y / DEEP])] if on or y % DEEP == 0 and x % 2 else GROUND) * (0.92 if (x + y) % 2 else 1.0)
			paper.set_pixel(x, y, c)
	return paper

static func _dot(colour_: int, x: int, y: int) -> bool:
	match colour_:
		0: return (absi(x % 12 - 6) + absi(y % 12 - 6)) % 6 < 2                 # diamonds in diamonds
		1: return (absi(x % 8 - 4) + y) % 4 < 2                                # zigzag
		2: return absi(x % 12 - 6) <= y % 6                                    # hills
		_: return (x + 3 * (y / 3 % 2)) % 6 < 3 and y % 3 < 2                  # little bricks
