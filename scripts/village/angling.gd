class_name Angling
## One line in the water, without pictures: the waiting, the nibbles, the bite and the pull. scripts/village/fishing.gd shows it.
## A fish rests and runs by turns. Pull while it rests; pull while it runs and the line strains until the fish is off. Nothing else is lost.

enum {WAIT, BITE, PULL, OUT}
const FISH := {        ## where it lives and how often, how long it gets, how hard it pulls; dusk: only when the sun is low
	"asala": {"where": {"river": 3.0, "lake": 2.0}, "cm": [16, 44], "pull": 1.0},
	"katle": {"where": {"river": 2.0}, "cm": [18, 52], "pull": 1.25},
	"sidra": {"where": {"pond": 1.0}, "cm": [6, 13], "pull": 0.3},
	"sahar": {"where": {"lake": 2.0, "river": 0.25}, "cm": [48, 118], "pull": 1.9, "dusk": true},
	"slipper": {"where": {}, "cm": [25, 26], "pull": 0.4}, "ball": {"where": {}, "cm": [21, 22], "pull": 0.6},        # the story puts them on the hook
}
const QUICK := 1.5                      ## seconds to answer a bite
const NEAR := 1.6                       ## metres: then you lift it out

var kind := ""
var cm := 0.0
var state := WAIT
var far := 8.0                          ## metres from the rod to the fish
var strain := 0.0                       ## 1: the line gives
var runs := false
var _left := 0.0                        ## seconds until the bite, the end of the bite, or the next turn
var _asks := PackedFloat32Array()       ## when it nibbles, in seconds before the bite
var _asked := 9.0                       ## seconds since the last nibble
var _luck := RandomNumberGenerator.new()

func _init(place: String, hour: float, luck := 0) -> void:
	if luck: _luck.seed = luck
	else: _luck.randomize()
	var low := hour > 4.5 and hour < 8.0 or hour > 16.5 and hour < 20.0
	var kinds := FISH.keys().filter(func(k: String) -> bool: return place in FISH[k].where and (low or not FISH[k].has("dusk")))
	kind = kinds[_luck.rand_weighted(PackedFloat32Array(kinds.map(func(k: String) -> float: return FISH[k].where[place])))]
	is_a(kind)
	_wait(_luck.randf_range(5.0, 12.0))

func is_a(what: String) -> void:
	if what: kind = what; cm = lerpf(FISH[kind].cm[0], FISH[kind].cm[1], pow(_luck.randf(), 1.7))        # most are small

func _wait(seconds: float) -> void:
	state = WAIT; _left = seconds; _asks.clear()
	for i in _luck.randi_range(1, 3): _asks.append(0.8 + (i + _luck.randf_range(0.2, 0.9)) * 1.1)

## Somebody rose where the float fell: it does not take so long.
func hurry() -> void: _left = minf(_left, _asks[-1] + 0.6)

## What happened: "", "nibble", "bite", "away" (you slept), "runs", "rests", "landed", "off".
func step(delta: float, pull: bool) -> String:
	_left -= delta; _asked += delta
	match state:
		WAIT:
			if _asks and _left <= _asks[-1]: _asks.resize(_asks.size() - 1); _asked = 0.0; return "nibble"
			if _left <= 0.0: state = BITE; _left = QUICK; return "bite"
		BITE:
			if _left <= 0.0: _wait(_luck.randf_range(4.0, 8.0)); return "away"
		PULL:
			var strong: float = FISH[kind].pull * lerpf(0.75, 1.15, inverse_lerp(FISH[kind].cm[0], FISH[kind].cm[1], cm))
			if runs: far += (0.15 if pull else 0.9) * strong * delta; strain += (0.72 * strong if pull else -0.5) * delta
			else: far -= (1.9 / (0.6 + 0.4 * strong) if pull else 0.0) * delta; strain -= 0.8 * delta
			strain = maxf(strain, 0.0); far = minf(far, 15.0)
			if strain >= 1.0: state = OUT; return "off"
			if far <= NEAR: state = OUT; return "landed"
			if _left <= 0.0:
				runs = not runs
				_left = _luck.randf_range(0.8, 1.5) * (0.7 + 0.4 * strong) if runs else _luck.randf_range(1.5, 2.8)
				return "runs" if runs else "rests"
	return ""

## You lift the rod: "hooked", "early" (it only asked, and is gone for a while) or "in" (nobody there: the line comes in).
func strike() -> String:
	if state == BITE: state = PULL; runs = true; _left = 0.9; strain = 0.0; return "hooked"
	if state == WAIT and _asked < 0.7: _wait(_luck.randf_range(5.0, 9.0)); return "early"
	return "in"
