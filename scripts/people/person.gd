class_name Person extends Puppet
## Somebody who lives here. The day comes from data/people.json; core can borrow them with go_to(), talk() and act().

signal arrived(place: String)       ## after go_to
signal beat(what: String)           ## the hammer strikes, the hoe bites, the stone is moved: for sounds and sparks

## Hands are places in front of a grown-up who stands (metres); "hands" and "turns" are the right one, the left mirrors it.
const HANG := Vector3(0, 0, -25)
const POSES := {
	"stand": {"hands": Vector3(0.232, 0.835, -0.04), "turns": HANG, "eyes": Vector3(51, 0, -3)},
	"sit": {"hip_at": Vector3(0, -0.375, 0.03), "hips": Vector3(-3, 0, 0), "hands": Vector3(0.115, 1.0, -0.28), "turns": Vector3(2, 95, 46), "feet": Vector3(0, 0, -0.36), "toes": Vector3(0, 0, 0.1)},
	"floor": {"hip_at": Vector3(0, -0.785, 0), "hips": Vector3(-2, 0, 0), "chest": Vector3(-3, 0, 0), "hands": Vector3(0.17, 0.99, -0.25), "turns": Vector3(2, 95, 46), "foot_l": Vector3(0.17, 0.0, -0.27), "foot_r": Vector3(-0.17, 0.0, -0.36), "toes": Vector3(-35, 0, 2.4)},
	"play": {"hip_at": Vector3(0, -0.785, 0), "hips": Vector3(-8, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-34, 0, 0), "hands": Vector3(0.17, 0.99, -0.25), "turns": Vector3(2, 95, 46), "foot_l": Vector3(0.17, 0.0, -0.27), "foot_r": Vector3(-0.17, 0.0, -0.36), "toes": Vector3(-35, 0, 2.4), "eyes": Vector3(46, 0, 7)},
	"draw": {"hip_at": Vector3(0, -0.6, 0.12), "hips": Vector3(-24, 0, 0), "chest": Vector3(-16, 0, 0), "head": Vector3(-38, 0, 0), "hand_l": Vector3(-0.13, 1.04, -0.3), "turn_l": Vector3(2, -95, -46), "hand_r": Vector3(0.06, 0.86, -0.38), "turn_r": Vector3(34, 50, -6), "feet": Vector3(0.03, 0, -0.08), "toes": Vector3(0, 0, 0.5)},
	"mend": {"hip_at": Vector3(0, -0.58, 0.14), "hips": Vector3(-34, 0, 0), "chest": Vector3(-16, 0, 0), "head": Vector3(-34, 0, 0), "hands": Vector3(0.14, 0.94, -0.36), "turns": Vector3(34, 50, -6), "feet": Vector3(0.09, 0, -0.1), "toes": Vector3(0, 0, 0.6), "eyes": Vector3(48, 0, 4)},
	"wave": {"hand_r": Vector3(0.33, 1.56, -0.12), "turn_r": Vector3(174, -90, -31), "head": Vector3(3, 0, 4), "eyes": Vector3(60, 0, -4)},
	"namaste": {"hips": Vector3(-5, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-13, 0, 0), "hands": Vector3(0.022, 1.2, -0.2), "turns": Vector3(162, 0, -28), "elbows": Vector3(0.7, 0, -0.6), "eyes": Vector3(44, 0, -4)},
	"give": {"hips": Vector3(-4, 0, 0), "chest": Vector3(-6, 0, 0), "head": Vector3(-6, 0, 0), "hands": Vector3(0.085, 1.09, -0.34), "turns": Vector3(0, -79, -110), "eyes": Vector3(56, 0, -5)},
	"pour": {"chest": Vector3(-7, 0, 0), "head": Vector3(-24, -4, 0), "hand_l": Vector3(-0.07, 1.0, -0.33), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.12, 1.2, -0.31), "turn_r": Vector3(84, 0, -47), "eyes": Vector3(50, 0, 0)},
	"hammer": {"hip_at": Vector3(0, -0.03, 0.05), "hips": Vector3(-9, 0, 0), "chest": Vector3(-13, 0, 0), "head": Vector3(-34, 0, 0), "hand_l": Vector3(-0.1, 1.06, -0.4), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.07, 1.17, -0.46), "turn_r": Vector3(84, 0, -47), "foot_l": Vector3(-0.05, 0, -0.14), "foot_r": Vector3(0.06, 0, 0.1), "eyes": Vector3(50, 0, 6)},
	"hoe": {"hip_at": Vector3(0, -0.07, 0.06), "hips": Vector3(-30, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-42, 0, 0), "hand_l": Vector3(-0.06, 0.92, -0.42), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.13, 0.98, -0.22), "turn_r": Vector3(84, 0, -47), "foot_l": Vector3(-0.03, 0, -0.16), "foot_r": Vector3(0.04, 0, 0.16), "eyes": Vector3(50, 0, 0)},
	"sweep": {"hip_at": Vector3(0, -0.06, 0.08), "hips": Vector3(-34, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-36, 0, 0), "hand_l": Vector3(-0.17, 1.0, 0.02), "turn_l": Vector3(2, -95, -46), "hand_r": Vector3(0.1, 0.86, -0.22), "turn_r": Vector3(34, 20, -20), "foot_l": Vector3(-0.02, 0, -0.14), "foot_r": Vector3(0.02, 0, 0.1), "eyes": Vector3(50, 0, 0)},
	"stall": {"hip_at": Vector3(0, -0.785, 0), "hips": Vector3(-2, 0, 0), "chest": Vector3(-6, 0, 0), "hand_l": Vector3(-0.17, 0.99, -0.25), "turn_l": Vector3(2, -95, -46), "hand_r": Vector3(0.14, 1.05, -0.34), "turn_r": Vector3(0, -79, -110), "foot_l": Vector3(0.17, 0.0, -0.27), "foot_r": Vector3(-0.17, 0.0, -0.36), "toes": Vector3(-35, 0, 2.4)},
	"serve": {"hip_at": Vector3(0, -0.02, 0.05), "hips": Vector3(-13, 0, 0), "chest": Vector3(-10, 0, 0), "head": Vector3(-27, 0, 0), "hand_l": Vector3(-0.17, 1.0, -0.3), "turn_l": Vector3(2, -95, -46), "hand_r": Vector3(0.13, 1.03, -0.37), "turn_r": Vector3(2, 95, 46), "eyes": Vector3(46, 0, -3)},
	"throw": {"hip_at": Vector3(0, -0.62, 0.14), "hips": Vector3(-32, 0, 0), "chest": Vector3(-15, 0, 0), "head": Vector3(-30, 0, 0), "hands": Vector3(0.125, 1.395, -0.4), "turns": Vector3(112, 0, -8), "feet": Vector3(0.12, 0, -0.14), "toes": Vector3(0, 0, 1.1), "eyes": Vector3(44, 0, 0)},
	"weave": {"hip_at": Vector3(0, -0.375, 0.03), "hips": Vector3(-5, 0, 0), "chest": Vector3(-7, 0, 0), "head": Vector3(-28, 0, 0), "hands": Vector3(0.2, 1.24, -0.4), "turns": Vector3(2, 95, 46), "feet": Vector3(0.02, 0.07, -0.42), "eyes": Vector3(46, 0, -3)},
	"teach": {"chest": Vector3(-2, -6, 0), "head": Vector3(-6, -8, 0), "hand_l": Vector3(-0.1, 1.13, -0.27), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.22, 1.14, -0.27), "turn_r": Vector3(30, -60, -70), "eyes": Vector3(58, 0, -5)},
	"bargain": {"chest": Vector3(-3, 0, 0), "hand_l": Vector3(-0.2, 1.06, -0.24), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.18, 1.12, -0.28), "turn_r": Vector3(0, -79, -110), "eyes": Vector3(62, 0, -5)},
	"chat": {"hip_at": Vector3(0.02, -0.01, 0), "hips": Vector3(0, 6, -2), "chest": Vector3(0, -3, 3), "hand_l": Vector3(-0.2, 0.99, -0.12), "turn_l": Vector3(-30, 17, 24), "hand_r": Vector3(0.16, 1.08, -0.24), "turn_r": Vector3(0, -79, -110)},
	"beads": {"hip_at": Vector3(0, -0.375, 0.03), "feet": Vector3(0, 0, -0.36), "chest": Vector3(-6, 0, 0), "head": Vector3(-14, 0, 0), "hand_l": Vector3(-0.115, 1.0, -0.28), "turn_l": Vector3(2, -95, -46), "hand_r": Vector3(0.08, 1.14, -0.26), "turn_r": Vector3(84, 0, -47), "eyes": Vector3(38, 0, -3)},
	"doko": {"hips": Vector3(-13, 0, 0), "chest": Vector3(-5, 0, 0), "head": Vector3(2, 0, 0), "hands": Vector3(0.17, 1.47, -0.09), "turns": Vector3(169, 60, -20), "elbows": Vector3(0.2, -0.5, -1.2)},
	"pot": {"spine": Vector3(0, 0, -6), "hips": Vector3(0, 0, 3), "chest": Vector3(0, 0, -2), "hand_l": Vector3(-0.21, 1.05, -0.24), "turn_l": Vector3(-71, -180, 31), "elbows": Vector3(0.6, 0, 0), "hand_r": Vector3(0.26, 0.85, -0.05), "turn_r": HANG},
	"eat": {"like": "floor", "chest": Vector3(-7, 0, 0), "head": Vector3(-20, 0, 0), "hand_l": Vector3(-0.07, 1.04, -0.27), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.055, 1.19, -0.27), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(46, 0, -3)},
	"eat_sit": {"like": "sit", "chest": Vector3(-7, 0, 0), "head": Vector3(-20, 0, 0), "hand_l": Vector3(-0.07, 1.04, -0.27), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.055, 1.19, -0.27), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(46, 0, -3)},
	"eat_stand": {"chest": Vector3(-5, 0, 0), "head": Vector3(-18, 0, 0), "hand_l": Vector3(-0.07, 1.08, -0.27), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.055, 1.23, -0.27), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(46, 0, -3)},
	"sip": {"like": "sit", "hand_r": Vector3(0.1, 1.1, -0.27), "turn_r": Vector3(84, 0, -47), "eyes": Vector3(50, 0, -4)},
	"sip_stand": {"hand_r": Vector3(0.1, 1.1, -0.27), "turn_r": Vector3(84, 0, -47), "hand_l": Vector3(-0.232, 0.835, -0.04), "turn_l": Vector3(0, 0, 25), "eyes": Vector3(50, 0, -4)},
	"sip_squat": {"hip_at": Vector3(0, -0.63, 0.13), "hips": Vector3(-16, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(4, 0, 0), "hand_r": Vector3(0.13, 1.27, -0.4), "turn_r": Vector3(84, 0, -47), "hand_l": Vector3(-0.17, 1.04, -0.4), "turn_l": Vector3(20, 0, 20), "feet": Vector3(0.05, 0, -0.1), "toes": Vector3(0, 0, 0.35), "eyes": Vector3(50, 0, -4)},
	"fish": {"like": "sit", "feet": Vector3(0, -0.05, -0.37), "hips": Vector3(-4, 0, 0), "chest": Vector3(-4, 0, 0), "head": Vector3(-11, 0, 0), "hand_l": Vector3(0.003, 1.104, -0.378), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.096, 1.019, -0.186), "turn_r": Vector3(84, 0, -47), "eyes": Vector3(46, 0, -2)},
	"rope": {"like": "floor", "chest": Vector3(-9, 0, 0), "head": Vector3(-24, 0, 0), "hand_l": Vector3(-0.075, 1.15, -0.33), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.09, 1.12, -0.3), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(44, 0, -2)},
	"write": {"chest": Vector3(-4, 0, 0), "head": Vector3(-24, 0, 0), "hand_l": Vector3(-0.09, 1.11, -0.27), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.05, 1.3, -0.3), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(50, 0, -4)},
	"read": {"like": "floor", "chest": Vector3(-7, 0, 0), "head": Vector3(-27, 0, 0), "hand_l": Vector3(-0.07, 1.06, -0.29), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.09, 1.07, -0.3), "turn_r": Vector3(0, -79, -110), "eyes": Vector3(48, 0, 0)},
	"read_sit": {"like": "sit", "chest": Vector3(-7, 0, 0), "head": Vector3(-27, 0, 0), "hand_l": Vector3(-0.07, 1.06, -0.29), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.09, 1.07, -0.3), "turn_r": Vector3(0, -79, -110), "eyes": Vector3(48, 0, 0)},
	"gaze": {"hips": Vector3(3, 0, 0), "chest": Vector3(5, 0, 0), "head": Vector3(38, 0, 0), "hand_l": Vector3(-0.12, 1.12, -0.26), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.232, 0.835, -0.04), "turn_r": HANG, "eyes": Vector3(62, 0, -5)},
	"look_up": {"hips": Vector3(3, 0, 0), "chest": Vector3(5, 0, 0), "head": Vector3(26, 0, 0), "hand_l": Vector3(-0.232, 0.835, -0.04), "turn_l": Vector3(0, 0, 25), "hand_r": Vector3(0.09, 1.66, -0.2), "turn_r": Vector3(150, -60, -40), "eyes": Vector3(46, 0, 5)},
	"akimbo": {"hip_at": Vector3(0.02, -0.01, 0), "hips": Vector3(0, 0, -2), "chest": Vector3(2, 0, 2), "hands": Vector3(0.185, 0.985, -0.03), "turns": Vector3(20, -40, -72), "elbows": Vector3(1.6, 0.3, -0.7), "feet": Vector3(0.05, 0, 0), "eyes": Vector3(52, 0, 2)},
	"herd": {"hip_at": Vector3(0.03, -0.01, 0), "hips": Vector3(0, 0, -3), "chest": Vector3(-2, 0, 3), "hand_r": Vector3(0.24, 1.2, -0.27), "turn_r": Vector3(84, 0, -47), "hand_l": Vector3(-0.232, 0.835, -0.04), "turn_l": Vector3(0, 0, 25), "eyes": Vector3(48, 0, -3)},
	"plant": {"hip_at": Vector3(0, -0.33, 0.24), "hips": Vector3(-66, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-50, 0, 0), "hand_l": Vector3(-0.14, 1.3, -0.36), "turn_l": Vector3(84, 0, 47), "hand_r": Vector3(0.05, 1.42, -0.5), "turn_r": Vector3(62, 0, -20), "foot_l": Vector3(-0.07, 0, -0.06), "foot_r": Vector3(0.07, 0, 0.08), "eyes": Vector3(48, 0, 0)},
	"beside": {"hip_at": Vector3(0.02, -0.01, 0), "hips": Vector3(0, 0, -2), "chest": Vector3(1, -4, 3), "hand_r": Vector3(0.185, 0.985, -0.03), "turn_r": Vector3(20, -40, -72), "elbows": Vector3(1.6, 0.3, -0.7), "feet": Vector3(0.03, 0, 0), "eyes": Vector3(50, 0, 2)},
	"astride": {"hip_at": Vector3(-0.05, -0.03, -0.02), "hips": Vector3(-6, 0, 2), "chest": Vector3(-8, 0, 0), "head": Vector3(-4, 0, 0), "foot_l": Vector3(-0.16, 0, 0.02), "foot_r": Vector3(0.03, 0.25, -0.12), "toes": Vector3(0, 0, 0.1), "eyes": Vector3(50, 0, 3)},
	"ride": {"hip_at": Vector3(0, 0.13, 0.2), "hips": Vector3(-26, 0, 0), "chest": Vector3(-12, 0, 0), "head": Vector3(-5, 0, 0), "eyes": Vector3(48, 0, 4)},
	"nap": {"like": "sit", "hips": Vector3(-5, 0, 0), "chest": Vector3(-9, 0, 0), "head": Vector3(-38, 5, 4), "hands": Vector3(0.05, 0.99, -0.25), "eyes": Vector3(0, 0, -3)},
	"warm": {"like": "sit", "hip_at": Vector3(0, -0.46, 0.03), "hands": Vector3(0.15, 1.0, -0.43), "turns": Vector3(70, 0, 0), "feet": Vector3(0, 0, -0.42)},
	"lie": {"hip_at": Vector3(0, -0.79, 0), "hips": Vector3(90, 90, 0), "head": Vector3(84, 90, 0), "hands": Vector3(0.09, 1.06, -0.16), "turns": Vector3(90, 90, 0), "foot_l": Vector3(-0.7, 0.02, 0.1), "foot_r": Vector3(-0.5, 0.0, -0.1), "toes": Vector3(0, 1, 0), "eyes": Vector3(0, 0, -3)},
	"fling": {"chest": Vector3(-2, 0, 0), "head": Vector3(4, 0, 0), "hand_l": Vector3(-0.09, 1.06, -0.26), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.2, 1.0, -0.14), "turn_r": Vector3(40, 0, -40), "foot_l": Vector3(-0.02, 0, -0.1), "foot_r": Vector3(0.03, 0, 0.1), "eyes": Vector3(46, 0, -6)},
	"laugh": {"hips": Vector3(3, 0, 0), "chest": Vector3(5, 0, 0), "head": Vector3(13, 0, 0), "hands": Vector3(0.1, 1.06, -0.18), "turns": Vector3(2, 95, 46), "elbows": Vector3(0.8, 0, -0.4), "eyes": Vector3(26, 0, -7)},
	"dance": {"head": Vector3(5, 0, 0), "hand_l": Vector3(-0.36, 1.24, -0.22), "turn_l": Vector3(110, 60, 30), "hand_r": Vector3(0.24, 1.6, -0.18), "turn_r": Vector3(160, -60, -30), "elbows": Vector3(0.9, 0, -0.6), "feet": Vector3(0.02, 0, 0), "eyes": Vector3(40, 0, -6)},
	"bag": {"spine": Vector3(0, 0, 3), "hand_r": Vector3(0.29, 0.83, -0.03), "turn_r": Vector3(0, 0, -12), "eyes": Vector3(54, 0, -4)},
	"hurry": {},
	"fold": {"like": "sit", "chest": Vector3(-10, 0, 0), "head": Vector3(-27, 0, 0), "hand_l": Vector3(-0.045, 1.07, -0.34), "turn_l": Vector3(0, 79, 110), "hand_r": Vector3(0.055, 1.17, -0.35), "turn_r": Vector3(34, 50, -6), "eyes": Vector3(46, 0, -3)},
	"sack": {"hips": Vector3(-7, 0, 0), "head": Vector3(-6, 0, 0), "hands": Vector3(0.12, 1.62, -0.07), "turns": Vector3(172, -10, -58), "eyes": Vector3(52, 0, 5)},
}
const IN_HAND := {"fold": ["momo"], "pour": ["p_kettle", "p_glass"], "hammer": ["p_hammer", "p_tongs"], "hoe": ["p_hoe"], "sweep": ["p_broom"], "beads": ["p_beads", "p_mudha"], "doko": ["p_doko"], "pot": ["p_pot"], "sack": ["p_sack"], "play": ["p_board"], "draw": ["p_stick"], "dust": ["p_broom"], "throw": ["p_clay"], "fish": ["p_rod"], "rope": ["p_rope"], "plant": ["seedlings"], "write": ["p_book", "p_pen"], "gaze": ["p_book"], "read": ["p_book"], "read_sit": ["p_book"], "herd": ["p_staff"], "teach": ["p_book"], "eat": ["plate"], "eat_sit": ["plate"], "eat_stand": ["plate"], "sip": ["glass"], "sip_stand": ["glass"], "sip_squat": ["glass"], "fling": ["colours"], "bag": ["bag"]}
## Things everybody may hold: in which hand, how that hand is turned then, and where on it they lie.
const LAID := {"momo": ["paw_l", Vector3(0, 79, 110), Vector3(0.0, 0.03, -0.05)], "plate": ["paw_l", Vector3(0, 79, 110), Vector3(0.0, 0.03, -0.05)], "colours": ["paw_l", Vector3(0, 79, 110), Vector3(0.0, 0.03, -0.05)], "glass": ["paw_r", Vector3(84, 0, -47), Vector3(0, 0.03, 0)], "bag": ["paw_r", Vector3(0, 0, -12), Vector3(0, -0.02, 0)], "seedlings": ["paw_l", Vector3(12, 0, 47), Vector3(0, 0, 0)]}
const EVERY := {"fold": 6.0, "hammer": 1.15, "hoe": 1.9, "play": 6.5, "sweep": 1.5, "pour": 5.0, "draw": 2.6, "beads": 1.6, "mend": 3.4, "wave": 0.55, "bargain": 1.7, "stall": 3.7, "chat": 3.1, "serve": 2.8, "throw": 5.2, "weave": 2.4, "fish": 9.0, "rope": 2.2, "plant": 2.6, "write": 6.0, "teach": 5.6, "eat": 3.4, "eat_sit": 3.4, "eat_stand": 3.4, "sip": 7.0, "sip_stand": 7.0, "sip_squat": 7.0, "fling": 3.6, "laugh": 4.2, "dance": 2.2}      ## seconds from one stroke to the next
const WALK := 1.15
const RUN := 2.7
const HURRY := 2.0             ## in the dark, from one light to the next

@export var who := "hajurba"        ## the row in data/people.json
@export var stoop := 0.0            ## degrees: how bent the back is
@export var tall := 1.0             ## a smaller child with the same body
@export var broad := Vector3.ONE     ## how much more room than usual marigolds need round this neck and chest
@export var dye := 0.0              ## radians round the colour wheel: the same body in other clothes

var steps: PackedVector3Array = []  ## places still to walk to
var place := ""                     ## where they are, or are going
var carrying := ""                  ## "doko" or "pot" while walking
var borrowed := false               ## core has them: the timetable waits until free()
var talking := false
var comes := false                  ## while they speak they still walk up to you
var watching := false
var _then := "stand"
var _face: Variant = null           ## a heading to turn to on arrival
var _gesture := 0.0
var _before := ""
var _next_look := 0.0
var _shown := {}
var _held: Array = []                ## the names of everything this body can hold
var _beat := 0.0
var _size := 1.0
var _has_day := false
var friend: Person = null          ## whom they talk with
var _greeted := 0                  ## the day they last greeted you
var _rung := 0.0                   ## seconds they still look at whoever rang
var _called := 0.0                 ## seconds they still look at a new lamp
var _lamp := Vector3.ZERO
var _waits := -1.0                 ## seconds until they get up and go: not everybody at the stroke of the hour
var _seek := randf() * 2.0
var _seat := 0.0                   ## the turn of their seat
var on_road := false              ## people.gd gave them a place beside the road
var _work_pose := "stand"
var _planned := randf() * 0.5
var _growing: Tween
var _aside := randf_range(0.25, 0.6)

func _still() -> bool: return super() and _reaching == 0.0 and not talking and _gesture <= 0.0 and pose in ["stand", "sit", "floor", "nap", "lie", "warm"]
func _poses() -> Dictionary: return POSES
func _unit() -> float: return rest.hips.y / 0.9      # the tables are written for a grown-up

func _ready() -> void:
	super()
	_held = part.keys().filter(func(title: String) -> bool: return title.begins_with("p_")) + LAID.keys()
	_props(9.0)
	_shape.set_instance_shader_parameter("dye", dye)
	_has_day = who in Day.people and get_parent().has_node("Places")
	if not _has_day: return
	Game.loaded.connect(_be_there)

## Turns the easy way of writing a pose into hands and feet for this body.
func _packed(table: Dictionary, base: Variant) -> PackedVector3Array:
	if table.has("like"): base = _packed(POSES[table.like], base)
	_size = rest.hips.y / 0.9
	var unit := _unit()
	var t := {}
	for key: String in table:
		if key == "like": continue
		var v: Vector3 = table[key]
		var other := v * Vector3(-1, 1, 1)
		match key:
			"hands": t.hand_r = v * unit - rest.paw_r; t.hand_l = other * unit - rest.paw_l
			"eyes": t.eyes = v * Vector3(1.25, 1, 1)      # wide awake
			"hand_l": t.hand_l = v * unit - rest.paw_l
			"hand_r": t.hand_r = v * unit - rest.paw_r
			"turns": t.turn_r = v; t.turn_l = v * Vector3(1, -1, -1)
			"feet": t.foot_r = v * unit; t.foot_l = other * unit
			"hip_at", "foot_l", "foot_r": t[key] = v * unit
			_: t[key] = v
	return super(t, base)

# ---- what core may ask

## Walk there by the paths. place is a marker in people.tscn, a home, a place of world.json, or a Vector3.
func go_to(where: Variant, then := "stand") -> void:
	borrowed = true
	_walk_to(where, then)

## While you talk: they stop, turn to you and their mouth moves.
func talk(on: bool) -> void:
	talking = on
	look_at_player(on)

func look_at_player(on: bool) -> void:
	watching = on

## A gesture that ends by itself: "namaste", "wave", "give". "nod" and "shake" only move the head.
func act(gesture: String, seconds := 2.2) -> void:
	if _gesture <= 0.0: _before = pose
	if poses.has(gesture):
		var both := gesture + " " + _before                         # whoever sits stays seated
		if not poses.has(both):
			var table: Dictionary = POSES[gesture].duplicate(); table.erase("hips"); table.erase("hip_at")
			poses[both] = _packed(table, poses[_before])
		pose = both
	_nod = 0.0 if gesture in ["nod", "shake"] else -1.0
	_shake = gesture == "shake"
	_gesture = seconds
var _nod := -1.0
var _shake := false

## The fingertips of the right hand go to this point of the world; null: they let go. Call it each frame to carry something.
func reach(at: Variant) -> void:
	_reaches = at != null
	if not _reaches: return
	if _reaching > 0.0 and _reach_at.distance_to(at) > 0.09: _slip = _slip * smoothstep(0.0, 1.0, _slipping) + _reach_at - at; _slipping = 1.0      # another thing: over to it, not at once
	_reach_at = at; look_at_point = at
const REACH := 0.35                 ## seconds to get there, and back
const FIST := Vector3(0.017, -0.073, -0.017)      ## the middle of the closed right hand, from its wrist
const TIP := Vector3(0.051, -0.165, -0.013)      ## the fingertips, from the wrist of the unposed right hand
var _reaches := false
var _reaching := 0.0
var _reach_at := Vector3.ZERO
var _slip := Vector3.ZERO           ## from there to where the hand still is
var _slipping := 0.0

## Hold this pose until told otherwise.
func hold(title: String) -> void:
	borrowed = true
	pose = title

## Back to the ordinary day.
func free_again() -> void:
	borrowed = false
	place = ""

## A handful of colour hits them: clothes, face and hair, until the next morning.
func splash(colour: Color) -> void:
	_coloured = Game.day; _handful = 3 - _handful; var what := "powder_%d" % _handful
	create_tween().tween_method(func(much: float) -> void: _shape.set_instance_shader_parameter(what, Color(colour, much)), 0.0, 1.0, 0.25)
var _coloured := 0                  ## the day they were hit
var _handful := 2
const COLOURS := [Color(0.95, 0.2, 0.42), Color(1.0, 0.72, 0.1), Color(0.25, 0.68, 0.3), Color(0.5, 0.28, 0.75), Color(0.98, 0.42, 0.12)]

## The nine you may throw at are clean until you do; everybody else at the feast had their share before you came.
func clean() -> bool: return Story.talks.has("holi_" + who) and not Game.has_flag("painted_" + who)

## What a feast leaves on them: colour until the morning after, marigolds as long as Tihar lasts.
func _wear() -> void:
	if not _has_day: return
	if _coloured and _coloured != Game.day:
		_coloured = 0
		for what: String in ["powder_1", "powder_2"]: _shape.set_instance_shader_parameter(what, Color(0, 0, 0, 0))
	if not _coloured and place.begins_with("holi_") and steps.is_empty() and not clean(): splash(COLOURS[absi(hash(who)) % 5]); splash(COLOURS[absi(hash(who)) % 4 + 1 - 5])
	var marigolds := bones.get_node_or_null("garland"); var on := Game.has_flag("tihar")
	if marigolds: marigolds.visible = on
	elif on: _tie("garland", "chest").transform = Transform3D(Basis.from_scale(broad * _size), rest.neck - rest.chest)

# ---- the day

func _plan() -> Array:
	var plan := Day.plan(who)
	return ["road", plan[1]] if plan[0] == "lane" and get_parent().lane_is_far() else plan

## Where the plan says, at once. For the start, after sleeping and after loading.
func _be_there() -> void:
	if borrowed: return
	var plan := _plan()
	place = plan[0]; steps = []; speed = 0.0; walking = 0.0; on_road = false; carrying = ""; friend = null; _called = 0.0; _waits = -1.0
	if _gesture > 0.0: _gesture = 0.0; _nod = -1.0
	visible = plan[1] != "home" and place != "road"
	if _growing: _growing.kill()
	$Model.scale = Vector3.ONE * tall
	if place == "road": _work_pose = plan[1]; return           # people.gd finds the spot
	if place == "lane":
		var way := _lane()
		_put(Transform3D(Basis(), way[absi(hash(who)) % way.size()]))
		return _walk_the_lane(plan[1])
	_put(Day.spot(place, get_parent()))
	snap(plan[1] if poses.has(plan[1]) else "stand", clock)
	_wear()

func _put(spot: Transform3D) -> void:
	global_position = spot.origin
	_seat = spot.basis.get_euler().y
	rotation = Vector3(0, _seat, 0)

## people.gd: work beside the road here. Whoever carries something walks to and fro.
func work_at(spot: Transform3D) -> void:
	on_road = true; steps = []; speed = 0.0
	_put(spot)
	_grow(true)
	snap(_work_pose if poses.has(_work_pose) else "stand", clock)

## A lamp was lit near here: go and look at it for a quarter of an hour. side: 0, 1, -1, 2: they do not stand in a heap.
func come_and_look(lamp: Vector3, side: int) -> void:
	_called = 25.0; _lamp = lamp
	var way := (global_position - lamp) * Vector3(1, 0, 1)
	var spot := lamp + (way.normalized() if way.length() > 0.1 else Vector3.BACK).rotated(Vector3.UP, side * 0.7) * 2.6
	spot.y = Ways.height(spot.x, spot.z)
	visible = true
	_walk_to(spot, "stand")
	_face = atan2(spot.x - lamp.x, spot.z - lamp.z)

## Comes into the picture, or goes out of it.
func _grow(up: bool) -> void:
	if _growing: _growing.kill()
	if not visible: $Model.scale = Vector3.ONE * 0.01; show()
	_growing = create_tween()
	_growing.tween_property($Model, "scale", Vector3.ONE * (tall if up else 0.01), 0.7).set_trans(Tween.TRANS_SINE)
	if not up: _growing.tween_callback(hide)

func _stroll() -> void:
	var all: Array = get_parent().spots
	var from: Vector3 = get_parent().ahead
	var near := all.filter(func(s: Transform3D) -> bool: return s.origin.distance_to(from) < 60.0 and s.origin.distance_to(global_position) > 25.0 and get_parent().room_at(s.origin, self) > get_parent().need[s.origin])
	if near.is_empty(): return
	steps = Ways.route(global_position, near.pick_random().origin)
	_then = "stand"; _face = null; carrying = _work_pose if _work_pose in ["doko", "pot"] else ""

## The way along the lane past the tea shop, to whichever end is farther.
func _lane() -> PackedVector3Array:
	var ends := [Day.spot("lane_1", get_parent()).origin, Day.spot("lane_2", get_parent()).origin]
	if global_position.distance_to(ends[0]) < global_position.distance_to(ends[1]): ends.reverse()
	return Ways.route(ends[1], ends[0])

func _walk_the_lane(what: String) -> void:
	_walk_to(_lane()[-1], "stand")
	place = "lane"; carrying = what if what in ["doko", "pot"] else ""

func _walk_to(where: Variant, then: String) -> void:
	var here := get_parent()
	var spot := Transform3D(Basis(), where) if where is Vector3 else Day.spot(where, here)
	var out := Day.doors(place, here) if place != "" and steps.is_empty() else PackedVector3Array()
	out.reverse()
	place = where if where is String else ""
	_face = null if where is Vector3 else spot.basis.get_euler().y
	_then = then if poses.has(then) else "stand"
	on_road = false; friend = null
	var into := Day.doors(place, here) if place != "" else PackedVector3Array()
	var from := out[-1] if out.size() else global_position
	steps = out + Ways.route(from, into[0] if into.size() else spot.origin)
	if into.size(): steps.append_array(into.slice(1)); steps.append(spot.origin)

func _follow_the_day(since: float) -> void:
	var plan := _plan()
	if plan[0] == place: _waits = -1.0
	else:
		if not visible and plan[1] == "home": return _be_there()      # from one house into another, or into the bus that brings him: nobody sees it
		if _waits < 0.0: _waits = 0.0 if place == "" or Game.weather == "rain" else randf() * (9.0 if visible else 4.0)
		_waits -= since
		if _waits > 0.0: return
		_waits = -1.0
		if plan[0] == "road":
			place = "road"; _work_pose = plan[1]; on_road = false
			_stroll()                                          # until people.gd has a better idea
			return
		var there := Day.spot(plan[0], get_parent()).origin; var you := _player()
		var close := you != null and minf(you.global_position.distance_to(global_position), you.global_position.distance_to(there)) < 20.0      # you might turn round
		if not close and not seen(global_position) and not seen(there) and (Day.people[who].get("story", []) as Array).any(func(b: Dictionary) -> bool: return b.be == plan):
			return _be_there()                                 # the story does not wait for tired legs
		if not visible or _growing and _growing.is_running(): _grow(true)
		if plan[0] == "lane":
			if visible and not seen(global_position) and not seen(Mind.at.lane): return _be_there()
			return _walk_the_lane(plan[1])
		_walk_to(plan[0], plan[1])
		carrying = plan[2] if plan.size() > 2 else "bag" if pose == "bag" else ""
		return
	if steps.is_empty():
		if place == "road":
			_work_pose = plan[1]
			if _work_pose in ["doko", "pot", "walk"]: _stroll()
			elif on_road: pose = _work_pose
		elif place == "lane":
			if randf() < 0.4: _walk_the_lane(plan[1])          # a moment's rest at the end, and back again
		elif plan[1] == "home":
			if visible and not (_growing and _growing.is_running()): _grow(false)      # in at the door
		else: pose = plan[1]

func _think(delta: float) -> void:
	_planned -= delta
	if _planned < 0.0:
		_planned = 0.5
		if _called > 0.0: _called -= 0.5 if steps.is_empty() else 0.0
		elif _has_day and not borrowed and _gesture <= 0.0 and not talking: _follow_the_day(maxf(0.5, delta))
		_wear()
	if not visible: return
	var player := _player()
	var away := player.global_position.distance_to(global_position) if player else 0.0
	if not steps.is_empty(): _walk(delta, player, away)
	else: speed = move_toward(speed, 0.0, delta * 4.0)
	walking = move_toward(walking, 1.0 if speed > 0.15 else 0.0, delta * 5.0)
	if speed > 0.0:
		var before := int(stride * 2.0)
		stride += speed * delta / _cycle()
		if int(stride * 2.0) != before: beat.emit("step")
	if _gesture > 0.0:
		_gesture -= delta
		if _gesture <= 0.0: pose = _before; _nod = -1.0
	if pose == "fling" and speed == 0.0:
		var t := fposmod(clock, EVERY.fling) / EVERY.fling
		if t > 0.55 and _flung < 0.55 and away < 25.0: get_parent().puff(self)
		_flung = t
	_notice(delta, player, away)
var _flung := 1.0

func _walk(delta: float, player: Node3D, away: float) -> void:
	if talking and not comes: speed = move_toward(speed, 0.0, delta * 5.0); return
	if player and away > FAR:                                  # nobody sees it: be there, or as near as 120 m from you
		while not steps.is_empty() and player.global_position.distance_to(global_position) > FAR - 25.0:
			global_position = steps[0]; steps.remove_at(0)
		if steps.is_empty(): return _arrive()
	var wet := Game.weather == "rain" and part.has("p_sack") and carrying == ""
	pose = carrying if carrying != "" else ("sack" if wet else "stand")
	var goal := steps[0]
	var raised := goal.y > Ways.height(goal.x, goal.z) + 0.05
	if steps.size() > 1 and not raised:                        # keep left, as on every road here; through doors and up stairs in the middle
		goal += (steps[1] - steps[0]).cross(Vector3.UP).normalized() * -_aside
	var way := goal - global_position
	var flat := Vector2(way.x, way.z).length()
	if flat < 0.35 if steps.size() > 1 else flat < 0.06:
		steps.remove_at(0)
		if steps.is_empty(): _arrive()
		return
	var pace := _pace()
	if player and away < 1.3 and not comes and way.dot(player.global_position - global_position) > 0.0: pace = 0.0      # after you
	speed = move_toward(speed, minf(pace, flat * 2.5 + 0.3), delta * 3.0)
	var heading := atan2(-way.x, -way.z)
	rotation.y = rotate_toward(rotation.y, heading, delta * 4.0)
	if absf(angle_difference(rotation.y, heading)) < 1.0:
		global_position += Vector3(way.x, 0, way.z) / flat * minf(speed * delta, flat)
	var ground := Ways.height(global_position.x, global_position.z)                # floors are higher than the ground: step up onto them, stay on them
	var up := (flat < 1.2 or global_position.y > ground + 0.2) and raised
	var climb := absf(steps[0].y - global_position.y)
	global_position.y = move_toward(global_position.y, steps[0].y if up else ground, delta * (climb / maxf(flat, 0.1) * speed if up and climb > flat * 0.5 else maxf(1.2, speed * 0.9)))      # a stair as steep as it is

func _arrive() -> void:
	speed = 0.0; carrying = ""
	pose = _then
	if _face != null: _seat = _face
	if _face != null: create_tween().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, _face), 0.6)
	arrived.emit(place)

## Somebody's line is shown.
func speaks(_whose: String) -> void: pass

## A bicycle bell: they look up, and wave unless they are on their way or busy with somebody.
func hear(from: Vector3) -> void:
	if not visible or pose in ["nap", "lie"] or global_position.distance_to(from) > 16.0: return
	_rung = 2.6; Sound.speak(who, global_position + Vector3.UP * 1.4)
	if steps.is_empty() and not talking and not borrowed and _gesture <= 0.0: act("wave", 2.6)

## People look up when you come near, greet you if they know you, and then go on with what they do: a talk with a friend, a new lamp.
func _notice(delta: float, player: Node3D, away: float) -> void:
	if _reaches: look_at_point = _reach_at; return
	if player == null or pose in ["nap", "lie"]: look_at_point = null; friend = null; return
	if _has_day and away < 5.0 and _greeted != Game.day and steps.is_empty() and not talking and not borrowed and _gesture <= 0.0 and Game.has_flag("met_" + who):
		_greeted = Game.day
		act("wave" if Day.people[who].get("child", false) else "namaste", 2.6); Sound.speak(who, global_position + Vector3.UP * 1.4)
	_seek -= delta; _rung -= delta
	if _seek < 0.0: _seek = 2.0; _find_friend()
	if watching or _rung > 0.0 or _gesture > 0.0 or (away < 6.0 and fposmod(clock, 11.0) < (4.0 if friend == null else 1.5)):
		look_at_point = player.global_position + Vector3(0, 1.55, 0)
		if (talking or _gesture > 0.0) and steps.is_empty() and pose.get_slice(" ", 0) in ["stand", "chat", "bargain", "namaste", "give", "wave"] and not _before in ["sit", "floor", "eat", "eat_sit", "sip", "sip_squat", "stall", "beads", "warm"]:
			var way := player.global_position - global_position
			rotation.y = lerp_angle(rotation.y, atan2(-way.x, -way.z), 1.0 - exp(-delta * 3.7))
	elif _called > 19.0 and steps.is_empty(): look_at_point = _lamp
	elif friend and far < LIVE and _posed == pose: look_at_point = friend.global_position + Vector3(0, friend.eye_height(), 0)
	else: look_at_point = null

## Whoever has time talks with whoever is beside them. They turn to each other: standing all the way, sitting a little.
func _find_friend() -> void:
	friend = null
	if not steps.is_empty() or borrowed or talking or place == "road" or not (_called > 0.0 or _has_day and Mind.doing(who) in ["company", "rest", "play", "eat"]): return
	var near := 3.0
	for other: Person in get_parent().villagers:
		var metres := other.global_position.distance_to(global_position)
		if other != self and metres < near and other.visible and other.steps.is_empty() and not other.pose in ["nap", "lie"]: near = metres; friend = other
	if friend == null: return
	var way := friend.global_position - global_position
	var turn := angle_difference(_seat, atan2(-way.x, -way.z))
	if not pose in ["chat", "stand", "sip_stand", "eat_stand"]: turn = clampf(turn, -0.4, 0.4)
	if absf(angle_difference(rotation.y, _seat + turn)) > 0.1: create_tween().tween_property(self, "rotation:y", rotation.y + angle_difference(rotation.y, _seat + turn), 0.8)

func eye_height() -> float: return 1.5 * _size * tall + poses[_posed][HIP_AT].y
## Theirs is every other turn.
func _says() -> bool:
	if friend == null or _gesture > 0.0 or pose.begins_with("eat"): return false
	return (int(get_parent()._now / 3.4) + int(who > friend.who)) % 2 == 0

# ---- small movements

func _loop_name() -> String:
	if _reaches or _reaching > 0.0 or far < LIVE or pose != _posed or _easing > 0.0 or talking or _gesture > 0.0 or looking > 0.0: return ""
	if walking == 0.0: return pose
	return STEP.get(pose, "") if walking == 1.0 and absf(speed - _pace()) < 0.3 else ""
const STEP := {"stand": "stand step", "hurry": "hurry step", "bag": "bag step", "sack": "sack step", "doko": "doko step", "pot": "pot step"}

func _record_loops() -> void:
	if not _has_day: return
	var titles := Day.poses(who)
	for title in titles:
		if not poses.has(title): continue
		var every: float = EVERY.get(title, 3.7)                                  # 3.7 s: one breath
		snap(title)
		_write_down(title, every * ceilf((8.0 if title in ["bargain", "stall", "chat"] else 3.4) / every))
	walking = 1.0
	for title: String in STEP:
		if title in ["doko", "pot", "bag", "hurry"] and not title in titles or title == "sack" and not part.has("p_sack"): continue
		pose = title
		speed = _pace()
		snap(title)
		_write_down(STEP[title], 0.0)

func _pace() -> float: return (RUN if pose == "sack" else HURRY if pose == "hurry" else WALK) * lerpf(0.75, 1.0, _size) * (1.0 - stoop * 0.012)

func _cycle() -> float:                                         # metres in two steps
	return lerpf(1.3, 2.0, _running()) * _size * (1.0 - stoop * 0.015)
func _running() -> float: return clampf((speed / lerpf(0.75, 1.0, _size) - WALK) / (RUN - WALK), 0.0, 1.0)

func snap(title: String, at_clock := 0.0) -> void:
	if title != pose: _gesture = 0.0; _nod = -1.0          # else the end of a wave would bring the old pose back
	super(title, at_clock)
	_props(9.0)

func _motion(delta: float) -> void:
	add[CHEST].x -= stoop
	add[HEAD].x -= stoop * 0.25
	var sway := sin(clock * 0.55) * (1.0 - walking)
	add[HIP_AT].x += sway * 0.008 * _size
	add[HIPS].z += sway * 1.0
	add[SPINE].z -= sway * 1.4
	_work(delta)
	if _nod >= 0.0:
		_nod += delta
		var wag := sin(_nod * 8.0) * 9.0 * smoothstep(1.6, 0.6, _nod)
		if _shake: add[HEAD].y += wag * 1.4
		else: add[HEAD].x += wag
	var says := talking or _says()
	if friend and not says and pose != "eat": add[HEAD].x += 3.0 * maxf(0.0, sin(clock * 3.0) * sin(clock * 0.9))      # nods, listening
	if says:
		var say := sin(clock * 2.1) * sin(clock * 0.83 + 1.0)
		add[HEAD] += Vector3(sin(clock * 3.1) * 2.0, say * 4.0, sin(clock * 1.7) * 2.0)
		if pose in ["stand", "chat", "sit", "floor", "warm"]:
			var lift := smoothstep(0.1, 0.7, say)
			add[HAND_R] += Vector3(-0.06, 0.22, -0.2) * lift * _size
			add[TURN_R] += Vector3(0, -60, -60) * lift
	if walking > 0.0: _step()
	if _reaches or _reaching > 0.0: _reach_out(delta)
	_mouth()
	_props(delta)

## On top of any pose: the back leans until the arm is long enough. The other hand stays where it is.
func _reach_out(delta: float) -> void:
	_reaching = move_toward(_reaching, 1.0 if _reaches else 0.0, delta / REACH); _slipping = move_toward(_slipping, 0.0, delta / REACH)
	var k := smoothstep(0.0, 1.0, _reaching); var arm := arms[1]
	var to := bones.global_transform.affine_inverse() * (_reach_at + _slip * smoothstep(0.0, 1.0, _slipping))
	var ahead := (to - _hips_at - now[HIP_AT]) * Vector3(1, 0, 1); var steep := remap(clampf(ahead.length() / _unit(), 0.85, 1.0), 0.85, 1.0, 1.2, 0.2); ahead = ahead.normalized()      # far away the hand lies flat, and is longer
	var fingers := (ahead + Vector3.DOWN * steep).normalized(); var palm := fingers.cross(ahead.cross(Vector3.UP)).normalized()
	var turn := _frame(fingers, palm) * _frame(TIP.normalized(), Vector3(TIP.y, -TIP.x, 0).normalized()).transposed()
	to -= turn * TIP * _unit()
	var aside := rad_to_deg(atan2(-ahead.x, -ahead.z)) / 40.0 + 0.2      # turned to where it leans, the right shoulder first
	var left := _hand(0); var hips := add[HIPS]; var spine := add[SPINE]; var chest := add[CHEST]
	var lean := func(degrees: float) -> void: add[HIPS] = hips + Vector3(-0.75, aside, 0) * degrees; add[SPINE] = spine - Vector3(0.2, -0.15, 0) * degrees; add[CHEST] = chest - Vector3(0.05, -0.25, 0) * degrees
	var least := 0.0; var most := 60.0
	for i in 8:
		var half := (least + most) / 2.0; lean.call(half)
		var body := _upper(); if (body * arm.from).distance_to(to) > (arm.a + arm.b) * 0.97: least = half
		else: most = half
	lean.call(most * k)
	_place_hand(0, left)
	var right := _hand(1)
	_place_hand(1, Transform3D(Basis(right.basis.get_rotation_quaternion().slerp(turn.get_rotation_quaternion(), k)), right.origin.lerp(to, k)))

## The chest as _animate will place it.
func _upper() -> Transform3D:
	return Transform3D(_spin(now[HIPS] + add[HIPS]), _hips_at + now[HIP_AT] + add[HIP_AT]) * Transform3D(_spin(now[SPINE] + add[SPINE]), _to_spine) * Transform3D(_spin(now[CHEST] + add[CHEST]), _to_chest)
func _hand(right: int) -> Transform3D:
	return _upper() * Transform3D(_spin(now[TURN_L + right] + add[TURN_L + right]), arms[right].rest + now[HAND_L + right] + add[HAND_L + right] - _chest_at)
func _place_hand(right: int, where: Transform3D) -> void:
	var held := _upper().affine_inverse() * where
	add[HAND_L + right] = held.origin + _chest_at - arms[right].rest - now[HAND_L + right]; add[TURN_L + right] = held.basis.get_euler() * (180.0 / PI) - now[TURN_L + right]

func _step() -> void:
	var run := _running()
	var cycle := _cycle()
	var planted := lerpf(0.62, 0.42, run)
	var both_busy := pose in ["doko", "sack"]
	for right in 2:
		var t := stride + right * 0.5
		var foot := Puppet.step(t, cycle * planted, lerpf(0.09, 0.2, run) * _size, planted) * walking
		add[FOOT_L + right] += foot
		var u := fposmod(t, 1.0)
		var roll := lerpf(16.0, 0.0, smoothstep(0.0, 0.12, u)) - 38.0 * smoothstep(planted - 0.2, planted, u) + 54.0 * smoothstep(planted + 0.05, 1.0, u)
		add[TOES][right] += roll * walking
		add[FOOT_L + right].y += maxf(0.0, -roll) * 0.0016 * _size * walking
		if not both_busy and not (pose == "pot" and right == 0) and not (pose == "bag" and right == 1):
			var swing := -foot.z * lerpf(0.42, 0.6, run)
			add[HAND_L + right] += Vector3(0, absf(swing) * 0.25 + run * 0.22 * _size, swing - run * 0.08)
			add[TURN_L + right].x += -swing * 60.0 + run * 60.0
	var turn := sin(stride * TAU)
	add[HIP_AT].y += (-0.022 - 0.018 * run + absf(cos(stride * TAU)) * lerpf(0.022, 0.05, run)) * _size * walking
	add[HIP_AT].x += turn * 0.018 * _size * walking
	add[HIPS] += Vector3(-2.0 - 9.0 * run, turn * -5.0, 0) * walking
	add[SPINE].y += turn * 6.0 * walking
	add[CHEST].y += turn * 5.0 * walking

## The rhythm of each job. The hand goes where the work is; beat() tells the others when it lands.
func _work(_delta: float) -> void:
	if walking > 0.3 or (_gesture > 0.0 and not pose.begins_with("wave")): return
	var what := pose.get_slice(" ", 0)
	var every: float = EVERY.get(what, 0.0)
	if every == 0.0: return
	var t := fposmod(clock, every) / every
	if t < _beat and pose in ["hammer", "hoe", "sweep", "play"]: beat.emit(pose)
	if t < _beat and up and pose in ["hoe", "sweep"] and randf() < 0.6: Sound.play(pose, global_position, -15.0 if pose == "hoe" else -8.0)          # not every stroke
	_beat = t
	var s := _size
	match what:
		"hammer":
			var up := smoothstep(0.08, 0.6, t) - smoothstep(0.82, 1.0, t)
			add[HAND_R] += Vector3(0.09, 0.36, 0.2) * up * s; add[HAND_L] -= Vector3(0, 0.1, 0.02) * up * s      # the iron stays on the anvil
			add[TURN_R].x += 62.0 * up
			add[CHEST].x += 7.0 * up
		"hoe":
			var up := smoothstep(0.25, 0.65, t) - smoothstep(0.8, 1.0, t)
			var pull := smoothstep(0.0, 0.25, t) - smoothstep(0.25, 0.5, t)
			for hand in [HAND_L, HAND_R]: add[hand] += (Vector3(0, 0.34, 0.02) * up + Vector3(0, 0.03, 0.12) * pull) * s
			add[TURN_L].x += 42.0 * up; add[TURN_R].x += 42.0 * up
			add[HIPS].x += 12.0 * up
		"sweep":
			add[HAND_R] += Vector3(sin(t * TAU) * 0.2, absf(cos(t * TAU)) * -0.03, 0) * s
			add[TURN_R].y += sin(t * TAU) * 25.0
			add[CHEST].y -= sin(t * TAU) * 6.0
		"play":                                                  # thinks, moves a stone, then looks at the other side with suspicion
			var move := smoothstep(0.45, 0.55, t) - smoothstep(0.68, 0.8, t)
			add[HAND_R] += Vector3(-0.12, -0.1, -0.24) * move * s
			add[CHEST].x -= 12.0 * move
			var doubt := smoothstep(0.82, 0.88, t) - smoothstep(0.97, 1.0, t)
			add[HEAD] += Vector3(30.0, 0, 7.0) * doubt
			add[EYES] += Vector3(-14.0, 0, 9.0) * doubt
		"fish":                                                  # lifts the tip a little, waits, lets it sink
			var lift := smoothstep(0.55, 0.63, t) - smoothstep(0.7, 0.9, t)
			add[TURN_R].x += 9.0 * lift; add[TURN_L].x += 9.0 * lift
			add[HAND_L].y += 0.033 * lift * s
		"pour":
			var tip := smoothstep(0.2, 0.35, t) - smoothstep(0.7, 0.85, t)
			add[TURN_R].x -= 40.0 * tip
			add[HAND_R].y += 0.1 * tip * s
		"mend":                                                  # lifts his end of the stone, sets it down, looks at it
			var lift := smoothstep(0.1, 0.45, t) - smoothstep(0.6, 0.85, t)
			for hand in [HAND_L, HAND_R]: add[hand].y += 0.12 * lift * s
			add[HIPS].x += 9.0 * lift
		"serve":                                                 # one hand holds, the other turns things over and lays them straight
			add[HAND_R] += Vector3(sin(t * TAU) * 0.11, maxf(0.0, cos(t * TAU)) * 0.05, cos(t * TAU) * -0.05) * s
			add[HAND_L] += Vector3(sin(t * TAU) * 0.03, 0, 0) * s
			add[CHEST].y -= sin(t * TAU) * 4.0
		"throw":                                                 # the clay turns and grows; his hands are not as steady as they were
			var pull := smoothstep(0.1, 0.5, t) - smoothstep(0.6, 0.9, t)
			bones.set_bone_pose_rotation(part.p_clay, Quaternion(Vector3.UP, t * TAU * 6.0) * Quaternion(Vector3.RIGHT, 0.03))
			for hand in 2: add[HAND_L + hand] += (Vector3(sin(clock * (41.0 + hand * 6.0)) * 0.003, 0.06 * pull - 0.05, 0)) * s
			add[HIPS].x += 3.0 * pull
		"weave":                                                 # the shuttle goes over, the hand on the other side has it, then both pull the beater home
			var over := smoothstep(0.0, 0.22, t) - smoothstep(0.5, 0.72, t)
			var home := smoothstep(0.26, 0.38, t) - smoothstep(0.4, 0.5, t) + smoothstep(0.76, 0.88, t) - smoothstep(0.9, 1.0, t)
			add[HAND_R] += Vector3(-0.13 * over, 0, -0.04 * over + 0.1 * home) * s; add[HAND_L] += Vector3(-0.13 * over, 0, 0.04 * over - 0.04 + 0.1 * home) * s
			add[CHEST].x += 4.0 * home; add[HEAD].y += 12.0 * (over - 0.5)
			add[FOOT_L].y += 0.03 * over * s; add[FOOT_R].y += 0.03 * (1.0 - over) * s
		"teach":                                                 # looks at the page, then at the class, and the free hand explains it
			var tell := smoothstep(0.3, 0.45, t) - smoothstep(0.8, 0.95, t)
			add[HAND_R] += Vector3(0.04, 0.08 + sin(clock * 3.4) * 0.03, -0.05) * tell * s
			add[HEAD] += Vector3(-20.0 * (1.0 - tell), 14.0 * sin(clock * 0.8) * tell, 0)
			add[EYES] += Vector3(-10.0 * (1.0 - tell), 0, 0)
		"eat", "eat_sit", "eat_stand":                            # mixes rice and dal with the fingers, then to the mouth: always the right hand
			var up := smoothstep(0.42, 0.56, t) - smoothstep(0.68, 0.86, t)
			var mix := 1.0 - smoothstep(0.3, 0.42, t) + smoothstep(0.86, 0.95, t)
			add[HAND_R] += (Vector3(-0.03, 0.15, 0.03) * up + Vector3(sin(t * TAU * 5.0), 0, cos(t * TAU * 5.0)) * 0.018 * mix) * s
			add[TURN_R] += Vector3(110.0, 0, 0) * up
			add[HEAD].x += 10.0 * up
		"sip", "sip_stand", "sip_squat":
			var up := smoothstep(0.3, 0.45, t) - smoothstep(0.6, 0.78, t)
			add[HAND_R] += Vector3(-0.07, 0.27, 0.07) * up * s
			add[TURN_R].x += 22.0 * up; add[HEAD].x += 8.0 * up
		"plant":                                                 # down into the mud, and back for the next three
			var down := smoothstep(0.1, 0.4, t) - smoothstep(0.5, 0.8, t)
			add[HAND_R] += Vector3(-0.08 * (1.0 - down), 0.08 * (1.0 - down), 0.12 * (1.0 - down) - 0.03 * down) * s; add[HIPS].x -= 5.0 * down; add[HEAD].x += 14.0 * smoothstep(0.8, 0.9, t) * (1.0 - smoothstep(0.95, 1.0, t))
		"fling":                                                 # a handful from the plate, a swing, and up into the air with it
			var take := smoothstep(0.0, 0.14, t) - smoothstep(0.2, 0.34, t); var back := smoothstep(0.26, 0.44, t) - smoothstep(0.48, 0.56, t); var up := smoothstep(0.49, 0.58, t) - smoothstep(0.72, 0.95, t)
			add[HAND_R] += (Vector3(-0.2, 0.17, -0.13) * take + Vector3(0.14, -0.12, 0.3) * back + Vector3(0.0, 0.66, -0.3) * up) * s; add[TURN_R] += Vector3(-30, 0, 0) * take + Vector3(-60, 0, 0) * back + Vector3(110, 0, 20) * up
			add[CHEST] += Vector3(4.0 * up - 3.0 * take, -16.0 * back + 14.0 * up, 0); add[HEAD].x += 16.0 * up - 14.0 * take; add[HIP_AT].z += (0.05 * back - 0.05 * up) * s
		"laugh":                                                 # until it hurts, then a breath
			var on := smoothstep(0.0, 0.12, t) - smoothstep(0.6, 0.95, t); var shake := sin(clock * TAU * 4.0) * on
			add[CHEST].x += 2.6 * shake - 15.0 * on * smoothstep(0.3, 0.55, t); add[HIPS].x += -7.0 * on * smoothstep(0.3, 0.55, t); add[HEAD].x += 9.0 * on - 1.6 * shake; add[HIP_AT].y += 0.004 * shake * s
		"dance":                                                 # from one foot to the other, and the hands turn as if they screwed in lamps
			var side := sin(t * TAU)
			add[HIP_AT] += Vector3(side * 0.055, absf(side) * 0.022 - 0.03, 0) * s; add[HIPS] += Vector3(0, side * 9.0, side * -5.0); add[SPINE].z += side * 4.0; add[CHEST] += Vector3(0, side * -14.0, side * 3.0); add[HEAD].z += side * -6.0
			add[FOOT_L].y += maxf(0.0, side) * 0.09 * s; add[FOOT_R].y += maxf(0.0, -side) * 0.09 * s; add[TOES] += Vector3(maxf(0.0, side), maxf(0.0, -side), 0) * -24.0
			for hand in 2: add[HAND_L + hand] += Vector3(side * 0.05, sin(t * TAU * 2.0 + hand * PI) * 0.05, 0) * s; add[TURN_L + hand].z += sin(t * TAU * 2.0) * 26.0
		"fold":                                                  # one fold after the other along the edge, a turn of the wrist, and a look whether it is a hat
			var pinch := absf(sin(t * TAU * 5.0)); var look := smoothstep(0.78, 0.86, t) - smoothstep(0.94, 1.0, t)
			add[HAND_R] += Vector3(-0.035 + 0.05 * fposmod(t, 0.78), 0.02 * pinch + 0.05 * look, 0.015 * pinch) * s; add[TURN_R].x += 16.0 * pinch
			add[HAND_L].y += 0.07 * look * s; add[TURN_L].y += 9.0 * sin(t * TAU); add[HEAD] += Vector3(5.0 * look, 0, 9.0 * look)
		"rope": add[HAND_R] += Vector3(sin(t * TAU) * 0.06, cos(t * TAU) * 0.035, sin(t * TAU) * -0.03) * s; add[TURN_R].z += sin(t * TAU) * 22.0
		"write":                                                 # a few words, and then a look at the sky or whoever stands there
			var up := smoothstep(0.55, 0.65, t) - smoothstep(0.88, 0.98, t)
			add[HAND_R] += Vector3(-0.03 + 0.06 * fposmod(t * 6.0, 1.0), sin(t * TAU * 18.0) * 0.004 + 0.03 * up, 0) * s
			add[HEAD].x += 26.0 * up; add[EYES].x += 8.0 * up
		"draw": add[HAND_R] += Vector3(sin(t * TAU), 0, cos(t * TAU)) * 0.055 * s
		"beads": add[HAND_R] += Vector3(sin(t * TAU) * 0.012, cos(t * TAU) * 0.016, 0) * s; add[TURN_R].x += sin(t * TAU) * 9.0
		"wave": add[HAND_R].x += sin(t * TAU) * 0.075 * s; add[TURN_R].z += sin(t * TAU) * 16.0
		"bargain":
			var slow := sin(clock * 0.9)
			add[HAND_R] += Vector3(0, sin(t * TAU) * 0.07 * maxf(0.0, slow), 0) * s
			add[HAND_L] += Vector3(-0.03, sin(t * TAU + 1.5) * 0.06 * maxf(0.0, -slow), 0) * s
			add[HEAD].z += slow * 7.0
		"stall", "chat":
			var show := smoothstep(0.2, 0.4, t) - smoothstep(0.6, 0.9, t)
			add[HAND_R] += Vector3(0.05, 0.05, -0.05) * show * s
			add[HEAD] += Vector3(3.0, 8.0 * sin(clock * 0.7), 4.0 * show)

func _mouth() -> void:
	if not part.has("mouth"): return
	var chatty := talking or (_says() if friend else pose in ["chat", "bargain"] and sin(clock * 0.7) > 0.0)
	var open := absf(sin(clock * 11.0) * sin(clock * 6.3 + 0.7)) * (0.4 + 0.6 * absf(sin(clock * 1.9))) if chatty else 0.0
	if pose == "laugh": open = maxf(open, (0.55 + 0.3 * absf(sin(clock * TAU * 2.0))) * (1.0 - smoothstep(2.6, 3.9, fposmod(clock, 4.2))))
	bones.set_bone_pose_scale(part.mouth, Vector3(1.0 - open * 0.25, 0.08 + open, 1.0))

## Things grow into the hand and shrink away, so nothing pops.
func _props(delta: float) -> void:
	var wanted: Array = IN_HAND.get(pose, [])
	for title: String in _held:
		var before: float = _shown.get(title, -1.0)
		var size := move_toward(maxf(before, 0.0), 1.0 if title in wanted else 0.0, delta * 3.0 if before >= 0.0 else 1.0)
		if size != before:
			_shown[title] = size
			if part.has(title): bones.set_bone_pose_scale(part[title], Vector3.ONE * maxf(smoothstep(0.0, 1.0, size), 0.001))
			else: _lay(title, smoothstep(0.0, 1.0, size))

## Puts a plate or a glass into the hand. Made when somebody first needs one.
func _lay(title: String, size: float) -> void:
	var hand: Node3D = bones.get_node_or_null(title)
	if hand == null:
		if size == 0.0: return
		var how: Array = LAID[title]
		var thing := _tie(title, how[0]); hand = thing.get_parent()
		var flat := _spin(how[1]).transposed()                                 # level, however the hand is turned
		thing.transform = Transform3D(flat, Vector3(0.012 if how[0] == "paw_r" else -0.012, -0.05, -0.012) + flat * how[2])
	hand.visible = size > 0.0
	hand.get_child(0).basis = _spin(LAID[title][1]).transposed().scaled(Vector3.ONE * maxf(size, 0.01))

## Things in the hand wear the colours of whoever holds them.
func _tie(title: String, bone: String) -> MeshInstance3D:
	var thing := super(title, bone); thing.set_instance_shader_parameter("dye", dye)
	return thing
