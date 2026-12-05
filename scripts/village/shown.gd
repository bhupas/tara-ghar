extends Node3D
## Is there only while everything asked for holds: a flag ("!flag": until it is set; "season:monsoon"), one of its lamps, a number of lamps, an hour of the day.
## Grows in and shrinks away, so nothing pops. What is too big for that (unseen) changes only while nobody looks.

const STALLS := {"fruit": 7, "cloth": 9, "pots": 12}                ## from so many lamps on a stall stands; before that its bare frame
const FAMILIES := {"empty1": 20, "empty2": 40, "empty3": 60}        ## and a family lives here again
const FIRE := 12
const LANE := 16

@export var flag := ""
@export var lamps: PackedInt32Array      ## any one of them
@export var from_lamps := 0
@export var hours := Vector2.ZERO        ## from, to; may go over midnight
@export var until := false               ## the other way round: it is there until then
@export var unseen := false
var _size := Vector3.ONE
var _busy := false

func _ready() -> void:
	_size = scale
	if flag: Game.flag_set.connect(func(f: String, _v: Variant) -> void: if flag.trim_prefix("!").begins_with(f): change())
	if lamps or from_lamps: Game.lamp_lit.connect(func(_l: int) -> void: change())
	if hours: add_to_group("by_hour")        # village.gd calls change() twice a second
	Game.loaded.connect(func() -> void: _put(_on()))
	_put(_on())

func _on() -> bool:
	var there := (flag == "" or Story.holds(flag)) and Game.lamps.size() >= from_lamps and (lamps.is_empty() or Array(lamps).any(func(l: int) -> bool: return l in Game.lamps))
	if hours: there = there and (Game.hour >= hours.x and Game.hour < hours.y if hours.x < hours.y else Game.hour >= hours.x or Game.hour < hours.y)
	return there != until

func change() -> void:
	if _busy or _on() == visible: return
	if unseen and not _looked_at(): return _put(_on())
	_busy = true        # one wait or one movement at a time
	if unseen: get_tree().create_timer(0.5).timeout.connect(_ask_again); return
	var small := _size * 0.01; var turn := create_tween()
	if visible: turn.tween_property(self, "scale", small, 0.5)
	else:
		_put(true)
		turn.tween_property(self, "scale", _size, 0.5).from(small).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	turn.tween_callback(func() -> void: _busy = false; _put(_on()))

func _ask_again() -> void: _busy = false; change()

## what is not there cannot be bumped into either
func _put(on: bool) -> void:
	visible = on; scale = _size
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED

func _looked_at() -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null: return false
	var to := global_position - camera.global_position
	return to.length() < 150.0 and to.normalized().dot(-camera.global_basis.z) > 0.2
