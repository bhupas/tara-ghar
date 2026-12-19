class_name StarMachine extends Node3D
## An old machine that knows one picture of the sky. Its rings turn by one notch of eight; when the pieces of the lines meet, it wakes for good.
## The picture and which ring takes its neighbour along are in data/stars.json; tools/village_scene.gd puts the rings (Rings/) and the things you use (Aims/) in.

const TURN := 0.35
const NOTCH := TAU / 8.0
const FAINT := 0.6           ## how bright it stays

static var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/stars.json"))

@export var lamp := 0
var turns: Array[int] = []       ## notches of each ring, from the middle outwards; equal means solved, whatever way up
var done := false
var _tweens: Array[Tween] = []

func _ready() -> void:
	for i in $Aims.get_child_count(): $Aims.get_child(i).used.connect(turn.bind(i))
	_tweens.resize($Rings.get_child_count())
	Game.loaded.connect(_begin)
	_begin()
	_watch.call_deferred()

## the ring you look at is a little brighter
func _watch() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player: player.aim_changed.connect(func(thing: Interactable, _p: String) -> void:
		for i in $Aims.get_child_count(): $Rings.get_child(i).set_instance_shader_parameter("aimed", 1.0 if thing == $Aims.get_child(i) else 0.0))

func _begin() -> void:
	done = Game.has_flag("machine_%d" % lamp)
	turns.assign(all.machines[str(lamp)].start.map(func(n: float) -> int: return 0 if done else int(n)))
	for i in turns.size():
		if _tweens[i]: _tweens[i].kill()
		$Rings.get_child(i).rotation.y = -turns[i] * NOTCH
		$Aims.get_child(i).enabled = not done
	_shine(1.0 if done else 0.0, FAINT if done else 0.0)

## which positions follow from these when ring i is turned
static func after(state: Array, also: Array, i: int) -> Array:
	var next := state.duplicate(); next[i] += 1
	if also[i] >= 0: next[int(also[i])] += 1
	return next

static func solved(state: Array) -> bool: return state.all(func(n: int) -> bool: return posmod(n - state[0], 8) == 0)

func turn(i: int) -> void:
	if done: return
	var next := after(turns, all.machines[str(lamp)].also, i)
	for k in turns.size(): if next[k] != turns[k]: _move(k, next[k], TURN)
	turns.assign(next)
	Story.sound.emit("machine_turn", global_position)
	if solved(turns): _wake()

## heavy: it starts slowly and stops hard
func _move(k: int, to: int, time: float) -> void:
	if _tweens[k]: _tweens[k].kill()
	var ring: Node3D = $Rings.get_child(k); _tweens[k] = create_tween()
	_tweens[k].tween_property(ring, "rotation:y", -to * NOTCH - 0.012, time * 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_tweens[k].tween_property(ring, "rotation:y", -to * NOTCH, time * 0.15)

func _wake() -> void:
	done = true
	for aim: Interactable in $Aims.get_children(): aim.enabled = false
	var way_up := roundi(turns[0] / 8.0) * 8; var steps := absi(way_up - turns[0]); var show := create_tween()
	show.tween_interval(TURN + 0.35)
	if steps:        # the whole picture swings upright
		show.tween_callback(func() -> void:
			Story.sound.emit("machine_turn", global_position)
			for k in turns.size(): _move(k, turns[k] + way_up - turns[0], 0.3 + 0.2 * steps))
		show.tween_interval(0.5 + 0.2 * steps)
	show.tween_callback(func() -> void: Story.sound.emit("machine_done", global_position); $Motes.restart(); $Motes.visible = true)
	show.tween_method(_shine.bind(2.4), 0.0, 1.0, 1.6)
	show.tween_callback(func() -> void:
		var page := "page_%d" % (Story._so_many("machine_") + 1)          # the six notes of B. come in their own order, whichever machine you find first
		Story.run(["flag:machine_%d" % lamp, "lamp:%d" % lamp, "say:machine_%d" % lamp] + (["say:" + page] if page in Story.talks else [])))
	show.tween_interval(3.0)
	show.tween_method(func(glow: float) -> void: _shine(1.0, glow), 2.4, FAINT, 3.0)
	show.tween_callback($Motes.hide)

func _shine(filled: float, glow: float) -> void:
	for ring in $Rings.get_children(): ring.set_instance_shader_parameter("filled", filled); ring.set_instance_shader_parameter("glow", glow)
