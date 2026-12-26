extends Node3D
## Your own hands and what they hold, seen while you work: get_tree().call_group("hands", "act", "hammer") plays one stroke, and a second later they sink away.
## Each kind is a node of scenes/hands.tscn, its stroke is the animation of that name in $Strokes. Both are written by tools/people_hands.py.

const STAY := 0.7             ## seconds they wait for the next stroke
const RISE := 0.16
const SOFT := 0.10            ## seconds from where the hand is to the beginning of the next stroke
## What the story does with a sound is done by hand: logs, stones, repairs, hay, the crate.
const BY_SOUND := {"hammer": "hammer", "stone_set": "put", "log_drop": "stack", "fire_whoosh": "stack", "basket": "put", "cup": "put", "book": "put", "plop": "plant", "plant": "plant", "log_pick": "log", "sweep": "pull", "rod_creak": "pull", "door_creak": "pull", "pick_crop": "pick", "paper": "pick", "hoe": "hoe", "water_plants": "vine", "dog_pant": "stroke"}

var kind := ""
var _t := 0.0                 ## seconds into the stroke
var _idle := 0.0              ## seconds since the last call
var _up := 0.0                ## 0 below the picture, 1 in it
var _parts: Array[Node] = []
var _from: Array[Transform3D] = []
var _first := 4               ## frames in which everything is drawn once behind the black screen, so that no first stroke makes the picture stand still
@onready var strokes: AnimationPlayer = $Strokes
@onready var player := owner as Player

func _ready() -> void:
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false): mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for one: Node in get_children(): if one is Node3D: one.visible = true
	Story.sound.connect(func(id: String, at: Variant) -> void: if at != null and id in BY_SOUND: act(BY_SOUND[id]))

func act(what: String) -> void:
	if _first > 0 or player and (player.bike or player.seat or _fishes()): return
	_idle = 0.0
	if visible and what == kind and strokes.get_animation(kind).loop_mode: return          # it goes on by itself
	if not visible or what != kind:
		for one: Node in get_children(): if one is Node3D: one.visible = one.name == what.capitalize()
		kind = what; _up = 0.0; _parts = get_node(what.capitalize()).get_children(); _from.clear()
		strokes.active = true; strokes.play(kind); strokes.speed_scale = 0.0
	else: _from.assign(_parts.map(func(part: Node3D) -> Transform3D: return part.transform))
	_t = 0.0; visible = true; set_process(true); _process(0.0)

func _process(delta: float) -> void:
	if _first > 0:
		_first -= 1
		if _first == 0: _hide()
		return
	_t += delta; _idle += delta if not player or not (player.bike or player.seat) else 9.0
	var long := strokes.get_animation(kind).length; var loops := strokes.get_animation(kind).loop_mode != Animation.LOOP_NONE
	if loops and _idle < 0.15: _t = fmod(_t, long)
	strokes.seek(minf(_t, long), true)
	if _t < SOFT: for i in _from.size(): _parts[i].transform = _from[i].interpolate_with(_parts[i].transform, smoothstep(0.0, SOFT, _t))
	_up = move_toward(_up, 1.0 if _idle < (0.3 if loops else long) + STAY else 0.0, delta / RISE)
	position.y = -0.42 * (1.0 - smoothstep(0.0, 1.0, _up))
	if _up == 0.0 and _idle > 0.0: _hide()

func _fishes() -> bool: var rod := player.get_node_or_null("../Fishing") as Fishing; return rod != null and rod.line != null
func _hide() -> void: visible = false; strokes.active = false; set_process(false)
