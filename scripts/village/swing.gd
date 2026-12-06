class_name Swing extends Node3D
## The high bamboo swing of Dashain. Sit down and press use whenever it hangs still at the end of its way: every time it goes higher.
## Three times at full height, both feet off the earth, and its lamp burns. Nothing can go wrong. The words are in data/talk.json ("swing").

const LONG := 7.82                      ## metres from the beam to the plank
const EYES := 6.95                      ## and down to your eyes
const FULL := 1.12                      ## how far out it swings at most, radians

@onready var hang: Node3D = $Hang
@onready var words: Dictionary = Story._read("talk").swing

var angle := 0.0                        ## plus is out over the valley
var speed := 0.0
var player: Player                      ## who sits on it
var ui: UI
var times := 0                          ## at full height, since you sat down
var _push := 0.0                        ## what your last push still has to give
var _pushed := false                    ## once each way is enough
var _slow := false
var _lean := 0.0

func _ready() -> void:
	set_process(false)
	for seat: Interactable in get_tree().get_nodes_in_group("seats").filter(func(one: Node) -> bool: return one is Interactable and one.id == "swing_seat"): seat.used.connect(_sit.bind(seat))
	Game.loaded.connect(func() -> void: if player: _get_off())

func _sit(seat: Interactable) -> void:
	await get_tree().process_frame          # the player sits down first
	player = get_tree().get_first_node_in_group("player")
	if player.seat != seat: player = null; return
	ui = player.get_node("../UI"); ui.mode = "game"; times = 0; _slow = false; _push = 0.0; _pushed = false; _lean = 0.0; speed = maxf(speed, 0.32); set_process(true)          # with one foot

## How near it is to hanging still at the end of its way, 0 to 1.
func still() -> float:
	var top := sqrt(maxf(speed * speed + 2.0 * 9.8 / LONG * (1.0 - cos(angle)), 0.0001))          # as fast as it is at the lowest point
	return smoothstep(0.62, 0.30, absf(speed) / top)

func _process(delta: float) -> void:
	if player and ui.mode == "play" and Story.talk.is_empty(): ui.mode = "game"
	var yours := player != null and ui.mode == "game"
	if yours and not _slow and Input.is_action_just_pressed("use") and not _pushed and still() > 0.0:
		_pushed = true; _push = 0.17 * still() * smoothstep(FULL + 0.03, FULL - 0.25, far()); Sound.play("rod_creak", null, -12.0)
	if yours and Input.is_action_just_pressed("jump"): _slow = true
	var was := speed; var side := angle
	speed -= 9.8 / LONG * sin(angle) * delta
	if still() == 0.0: var give := minf(_push, 0.28 * delta); _push -= give; speed += signf(speed) * give          # felt on the way down, where it counts
	speed *= exp(-(0.9 if _slow else 0.012 if player else 0.12) * delta); angle += speed * delta
	hang.rotation.z = angle
	if side * angle < 0.0: _pushed = false; Sound.play("cast", global_position + Vector3.UP, -14.0 + 8.0 * minf(absf(speed), 1.0))
	if was > 0.0 and speed <= 0.0 and angle > FULL - 0.12 and yours and not _slow: _high()
	if player == null:
		if far() < 0.004: angle = 0.0; speed = 0.0; hang.rotation.z = 0.0; set_process(false)
		return
	_carry(delta)
	$Words/Keys.text = "" if not yours else words.slow if _slow else (words.now if still() > 0.3 and not _pushed and far() < FULL - 0.05 else words.keys).replace("{use}", ui._key("use")).replace("{jump}", ui._key("jump"))
	if _slow and far() < 0.07: _get_off()

## How far out it will go this time, radians.
func far() -> float: return acos(clampf(cos(angle) - speed * speed * LONG / 9.8 / 2.0, -1.0, 1.0))

## Your eyes go with the plank. The world stays level, and going up you look up a little: over the trees, to the snow.
func _carry(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick and ui.mode == "game": player._turn(stick * stick.length() * delta * 2.6)
	_lean = lerpf(_lean, angle * (0.20 if angle > 0.0 else 0.08), 1.0 - exp(-3.0 * delta))
	player.rig.global_transform = Transform3D(Basis.from_euler(Vector3(player.pitch + _lean, player.yaw, 0.0)), hang.to_global(Vector3(0.22, -EYES, 0.0)))

func _high() -> void:
	times += 1
	if times > words.off.size() or Game.has_flag("swung"): return
	var said: String = words.off[times - 1]; $Words/Title.text = said; Sound.play("star_chime", null, -6.0)
	await get_tree().create_timer(2.6, false).timeout
	if $Words/Title.text == said: $Words/Title.text = ""
	if times >= words.off.size() and player and not Game.has_flag("swung"): ui.mode = "play"; Story.run(["flag:swung", "lamp:103", "say:swung"])

func _get_off() -> void:
	if ui.mode == "game": ui.mode = "play"
	$Words/Keys.text = ""; $Words/Title.text = ""; player.stand_up(true); player = null
