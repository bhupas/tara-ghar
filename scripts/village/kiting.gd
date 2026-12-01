class_name Kiting
## A kite on its string, without pictures: how high it stands, how it sinks when the wind sleeps. scripts/village/kite.gd shows it.
## Wind carries it up and takes string out of your hand; in a lull it sinks, unless you pull. If it falls you simply try again.

const ENOUGH := 60.0                    ## metres of string, and it stands high above the valley
const NEAR := 3.0                       ## metres: then you have it in your hand again

var out := 6.0                          ## metres of string
var up := 0.55                          ## how high, radians above your hand
var side := 0.0                         ## how far beside the wind, radians
var stood := false                      ## it has been all the way up
var _climb := 0.0                       ## radians a second
var _rest := 0.0                        ## seconds until the next pull does something
var _t := 0.0

## The wind on the hill, 0 to 1: long gusts, and every ten seconds or so it sleeps for a moment.
static func gust(t: float) -> float: return smoothstep(0.02, 0.45, 0.5 + 0.5 * sin(t * 0.58 + 1.1 * sin(t * 0.21)))

## What happened: "", "stands" (once), "fell" or "home".
func step(delta: float, wind: float, let_out: bool, wind_in: bool) -> String:
	_t += delta; _rest -= delta
	var light := clampf(13.0 / out, 0.22, 1.0)          # near you it is nervous, high up it is calm
	if let_out and wind > 0.25: out = minf(out + 2.8 * wind * delta, ENOUGH + 4.0)
	if wind_in: out -= 7.0 * delta
	var aim := lerpf(-0.25, 0.98, wind) - (0.22 if let_out and out < ENOUGH else 0.0) + (0.5 if wind_in else 0.0)
	_climb += ((aim - up) * 1.5 - _climb * 1.9) * delta
	up = minf(up + _climb * light * delta, 1.25)
	side = (sin(_t * 0.83) * 0.13 + sin(_t * 2.3 + sin(_t * 0.6)) * 0.045) * (0.4 + 0.6 * wind) * lerpf(1.0, 0.6, 1.0 - light)
	if out <= NEAR: return "home"
	if up < 0.03: return "fell"
	if not stood and out >= ENOUGH and up > 0.6: stood = true; return "stands"
	return ""

## A pull is wind of your own.
func pull() -> void:
	if _rest > 0.0: return
	_rest = 0.4; _climb += 0.62; out = maxf(out - 0.4, NEAR + 0.5)

## From your hand to the kite; ahead is where the wind goes.
func at(ahead: Vector3) -> Vector3: return (ahead.rotated(Vector3.UP, side) * cos(up) + Vector3.UP * sin(up)) * out
