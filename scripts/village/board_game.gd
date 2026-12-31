class_name BoardGame extends Node3D
## A game of bagh-chal with Hajurba, on his good board. The rules are in scripts/baghchal.gd, his words in data/talk.json ("bagh").
## The board lies between you: row 0 is his side, you look along -z. Mouse, keys and pad all move one pointer; the nearest point you may choose has the ring.
## With fingers you sit higher and look down, so the board fills the height of the glass and a fingertip fits on every point.

signal chosen(move: Vector2i)

const STEP := 0.095                     ## between two points, as in tools/village_places.py bagh()
const TOP := 0.0587
const GRIP := Vector3(0, 0.036, 0)       ## from the foot of a piece to where fingers hold it
const UP := Vector2i(-9, -9)            ## you got up

@export var piece_tiger: PackedScene
@export var piece_goat: PackedScene
@export var piece_walnut: PackedScene

@onready var ring: Node3D = $Ring
@onready var dots: MultiMesh = $Dots.multimesh

var game: BaghChal
var yours := ""                         ## "goats" or "tigers", "" while nobody plays
var him: Person
var ui: UI
var _on := {}                           ## point: the piece that stands there
var _waiting: Array[Node3D] = []        ## goats that have not come yet
var _turn := false                      ## it is yours
var _spots: Array[int] = []             ## what you may choose now
var _here := -1
var _from := -1                         ## the piece you have lifted
var _pointer := Vector2(2, 2)
var _lifted := false                    ## just now, by the finger that is still down
var _going := 0.0                       ## seconds in which a second press gets you up
var _up := false                        ## you are getting up, as soon as his hand is off the board

func place(i: int) -> Vector3: return Vector3((i % 5 - 2) * STEP, TOP, (i / 5 - 2) * STEP)

## One whole game. Comes back when it is over or you got up.
func play(side: String, person: Person, player: Player, screen: UI) -> void:
	him = person; ui = screen; yours = side
	var body := player.global_position; var seat: Interactable = $Above if Touch.on else $Seat; var lens := _fit() if Touch.on else 46.0
	ui.mode = "game"; Game.clock_runs = false; him.borrowed = true
	await ui.fade(1.0, 0.5)
	him.steps.clear(); him._put(Day.spot("chautari_board", him.get_parent()))
	global_transform = him.global_transform.translated_local(Vector3(0, 0, -0.74)).rotated_local(Vector3.UP, PI)
	_set_out()
	var wide := player.camera.fov
	player.sit(seat); player.pitch = -0.42
	await _wait(0.5)
	ui.fade(0.0, 0.8)
	_say("start_" + side)
	await _wait(1.6)
	_lean(player, seat.get_node("Eyes").rotation.x, lens)
	var end := await _play()
	_turn = false; ring.visible = false; dots.visible_instance_count = 0; $Words.visible = false
	_lean(player, -0.3, wide)
	if end: await _wait(3.4)
	await ui.fade(1.0, 0.6)
	player.camera.fov = wide
	ui.speak_aside(0.0); visible = false; yours = ""; him.reach(null); him.borrowed = false
	for piece: Node in $Pieces.get_children(): piece.queue_free()
	player.stand_up(true); player.put(body, atan2(body.x - him.global_position.x, body.z - him.global_position.z))
	Game.clock_runs = true; Game.pass_time(0.5 if end else 0.1)
	ui.mode = "play"; ui.fade(0.0, 0.8)
	_remember(end)

func _play() -> String:
	_up = false
	while game.winner() == "":
		var move: Vector2i
		_turn = game.goats_turn == (yours == "goats")
		_count()
		if _turn: _offer(); move = await chosen; _turn = false
		else:
			ring.visible = false; dots.visible_instance_count = 0
			await _wait(randf_range(0.7, 1.6))
			move = game.think(clampi(1 + Game.flags.get("bagh_won", 0) - Game.flags.get("bagh_lost", 0), 1, 3))        # he wakes up when you win
		if move == UP or _up: return ""
		var stuck := game.stuck_tigers()
		var goats := not game.goats_turn; var your_move := goats != (yours == "goats"); var over := game.play(move)
		await _move(move, over, your_move)
		if game.winner(): break
		if over >= 0: _say("eats" if yours == "goats" else "loses_goat")
		elif game.stuck_tigers() > stuck: _say("shut_in" if yours == "goats" else "shuts_in")
		elif not goats and randf() < 0.14: _say("thinks")
	_count()
	_say("he_wins" if game.winner() not in [yours, "nobody"] else "you_win" if game.winner() == yours else "nobody")
	return game.winner()

## towards the board while you play, back to see his face
func _lean(player: Player, pitch: float, fov: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tween.tween_property(player, "pitch", pitch, 1.2); tween.tween_property(player.camera, "fov", fov, 1.2)

## With fingers: the words stand beside the board, where no goats wait. Says how narrow the camera has to look for the board to fill the rest.
func _fit() -> float:
	var glass := get_viewport().get_visible_rect().size; var column := maxf(glass.x / 2.0 - 700.0, 330.0); var talk: Control = ui.get_node("Talk"); var count: Label = $Words/Count
	ui.speak_aside(column if yours == "goats" else -column); ring.scale = Vector3(1.4, 0.35, 1.4)
	count.anchor_left = talk.anchor_left; count.anchor_right = talk.anchor_left; count.offset_left = talk.offset_left; count.offset_right = talk.offset_right
	count.offset_top = 60.0 if yours == "goats" else 160.0          # below the pause button
	count.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; count.label_settings.font_size = clampi(roundi(count.size.x / 9.5), 30, 39)
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(17.4)) * maxf(1.0, glass.y / (glass.x - 840.0))))

## What the village knows afterwards. He is only at peace when you have beaten him once, or lost three times and meant it.
func _remember(end: String) -> void:
	if end == "": return Story.say("bagh_left")
	if end == yours: Game.set_flag("bagh_won", Game.flags.get("bagh_won", 0) + 1)
	elif end != "nobody": Game.set_flag("bagh_lost", Game.flags.get("bagh_lost", 0) + 1)
	var first := not Game.has_flag("bagh_played")
	if first: Story.say("bagh_first")
	if not Game.has_flag("bagh_honest") and (end == yours or Game.flags.get("bagh_lost", 0) >= 3): Story.say("bagh_honest_won" if end == yours else "bagh_honest_lost")
	elif not first: Story.say("bagh_again")

# ---- the pieces

func _set_out() -> void:
	game = BaghChal.new(); _on = {}; _waiting = []; _from = -1; _here = -1; _pointer = Vector2(2, 3); visible = true; $Words.visible = true
	for i in 25: if game.board[i] == BaghChal.TIGER: _on[i] = _put_piece(piece_walnut if i == 4 else piece_tiger, place(i), PI if yours == "tigers" else 0.0)
	var side := 1.0 if yours == "goats" else -1.0          # beside whoever has the goats, two rows of ten
	for i in 20: _waiting.append(_put_piece(piece_goat, Vector3(side * (0.305 + 0.04 * (i / 10)), 0.0, (i % 10 - 4.5) * 0.045), randf_range(-0.5, 0.5) - side * PI / 2.0))

func _put_piece(what: PackedScene, at: Vector3, yaw: float) -> Node3D:
	var piece: Node3D = what.instantiate(); $Pieces.add_child(piece); piece.position = at; piece.rotation.y = yaw
	return piece

func _move(move: Vector2i, over: int, yours_moves: bool) -> void:
	var piece: Node3D = _waiting.pop_back() if move.x < 0 else _on[move.x]
	if move.x >= 0: _on.erase(move.x)
	_on[move.y] = piece; _from = -1
	var from := piece.position; var to := place(move.y); var high := 0.13 if over >= 0 else 0.06
	if move.x >= 0: piece.rotation.y = atan2(to.x - from.x, to.z - from.z)
	if not yours_moves: him.reach(piece.global_position + GRIP); await _wait(0.4)          # his own hand carries it
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		piece.position = from.lerp(to, t) + Vector3.UP * high * 4.0 * t * (1.0 - t)
		if not yours_moves: him.reach(piece.global_position + GRIP), 0.0, 1.0, (0.45 if over >= 0 else 0.3) if yours_moves else 0.75).set_trans(Tween.TRANS_SINE)
	await tween.finished
	Sound.play("switch", piece.global_position)
	if over < 0:
		if not yours_moves: await _wait(0.2); him.reach(null)
		return
	var goat: Node3D = _on[over]; _on.erase(over)
	var away := Vector3((-0.305 if yours == "goats" else 0.305), 0.0, -0.15 + 0.06 * game.taken); var was := goat.position
	if not yours_moves: him.reach(goat.global_position + GRIP); await _wait(0.4)
	tween = create_tween()
	tween.tween_method(func(t: float) -> void:
		goat.position = was.lerp(away, t) + Vector3.UP * 0.1 * 4.0 * t * (1.0 - t)
		if not yours_moves: him.reach(goat.global_position + GRIP), 0.0, 1.0, 0.5 if yours_moves else 0.7).set_trans(Tween.TRANS_SINE)
	await tween.finished
	Sound.play("switch", goat.global_position)
	if not yours_moves: await _wait(0.2); him.reach(null)

# ---- choosing

func _offer() -> void:
	_spots.clear()
	for move in game.moves():
		var spot := move.x if move.x >= 0 else move.y
		if spot not in _spots: _spots.append(spot)
	var ways: Array[int] = []
	if _from >= 0: for move in game.moves(): if move.x == _from: ways.append(move.y)
	_spots.append_array(ways)
	dots.visible_instance_count = ways.size()
	for i in ways.size(): dots.set_instance_transform(i, Transform3D(Basis(), place(ways[i])))
	_look()

func _look() -> void:
	_here = _spots[0]
	for spot in _spots: if _way(spot).length() < _way(_here).length(): _here = spot
	ring.visible = true

func _way(spot: int) -> Vector2: return Vector2(spot % 5, spot / 5) - _pointer

## one step with the keys: to the next point in that direction
func _step(by: Vector2) -> void:
	_pointer = Vector2(_here % 5, _here / 5)
	var best := -1; var least := INF
	for spot in _spots:
		var way := _way(spot); var on := way.dot(by)
		if on > 0.1 and on + 2.5 * absf(way.cross(by)) < least: least = on + 2.5 * absf(way.cross(by)); best = spot
	if best >= 0: _pointer = Vector2(best % 5, best / 5); _look()

func _choose() -> void:
	if game.to_place and yours == "goats": chosen.emit(Vector2i(-1, _here))
	elif _from == _here: _from = -1; _offer()
	elif game.board[_here]: _from = _here; Sound.play("log_pick", null, -14.0); _offer()
	else: chosen.emit(Vector2i(_from, _here))

func _input(event: InputEvent) -> void:
	if yours == "" or ui.mode != "game" or event is not InputEventMouseMotion or event.device == InputEvent.DEVICE_ID_EMULATION: return
	get_viewport().set_input_as_handled()          # your head stays still
	if _turn: _pointer = (_pointer + event.relative * Settings.values.look * 0.008).clamp(Vector2(-0.4, -0.4), Vector2(4.4, 4.4)); _look()

# ---- a finger (scripts/touch.gd): it takes a piece up where it lands, slides, and chooses where it lets go

func touch(at: Vector2) -> void:
	_lifted = point(at) and game.board[_here] and _here != _from
	if _lifted: _choose()

func tap(at: Vector2) -> void: if point(at) and not (_lifted and _here == _from): _choose()

## The ring goes to the point under the finger. False beside the board.
func point(at: Vector2) -> bool:
	if not _turn or ui.mode != "game": return false
	var camera := get_viewport().get_camera_3d(); var from := to_local(camera.project_ray_origin(at)); var way := to_local(camera.project_ray_origin(at) + camera.project_ray_normal(at)) - from
	var on := from + way * ((TOP - from.y) / way.y); var best := _spots[0]
	for spot in _spots: if place(spot).distance_to(on) < place(best).distance_to(on): best = spot
	if place(best).distance_to(on) > STEP * 0.6: return false
	_pointer = Vector2(best % 5, best / 5); _look()
	return true

func _process(delta: float) -> void:
	if yours == "" or ui.mode != "game": return
	_going -= delta
	if Input.is_action_just_pressed("jump") and game.winner() == "":
		if _going <= 0.0: _going = 4.0; _say("going")
		elif _turn: chosen.emit(UP)
		else: _up = true
	if not _turn: return
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick: _pointer = (_pointer + stick * delta * 5.0).clamp(Vector2(-0.4, -0.4), Vector2(4.4, 4.4)); _look()
	for way: Array in [["left", Vector2.LEFT], ["right", Vector2.RIGHT], ["forward", Vector2.UP], ["back", Vector2.DOWN]]: if Input.is_action_just_pressed(way[0]): _step(way[1])
	ring.position = ring.position.lerp(place(_here), 1.0 - exp(-22.0 * delta))
	var held: Node3D = _waiting.back() if game.to_place and yours == "goats" else _on.get(_from)        # what you hold hangs over the point
	if held: held.position = held.position.lerp(place(_here) + Vector3.UP * 0.035, 1.0 - exp(-14.0 * delta))
	if Input.is_action_just_pressed("use"): _choose()

# ---- words

func _count() -> void:
	var words: Dictionary = Story.bagh
	var said := [words.taken % [game.taken, BaghChal.ENOUGH], words.shut % game.stuck_tigers()]
	if game.to_place: said.push_front(words.waiting % game.to_place)
	$Words/Count.text = ("\n" if Touch.on else "   ").join(said) + ("\n\n" + words["touch_" + ("new" if game.to_place and yours == "goats" else yours)] if Touch.on else "")
	$Words/Keys.visible = not Touch.on; $Words/Keys.text = "{use} %s      {jump} %s" % [words.put, words.up]

func _say(what: String) -> void:
	ui.call_out("hajurba", Story.bagh[what].pick_random())
	him.talking = true
	await _wait(2.2)
	him.talking = false

func _wait(seconds: float) -> void: await get_tree().create_timer(seconds, false).timeout
