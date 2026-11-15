extends Node3D
## A small stage to look at people. Used only for pictures:
##   bash tools/shot.sh scene=res://scenes/people/look.tscn who=kitler poses=sit,loaf,walk:0.25 gap=0.7 turn=30 cam=... look=...
## dye=0,1.2,...: how far the clothes are dyed.
## poses: name, name:t (t = how far through the step, or the clock). view=here lets it all run instead of holding still.

func _ready() -> void:
	var o := {"who": "kitler", "poses": "sit", "gap": "0.7", "turn": "0", "live": "0", "at": "0,0,0", "dye": "0"}
	for pair in OS.get_cmdline_user_args(): o[pair.get_slice("=", 0)] = pair.get_slice("=", 1)
	$Sun.rotation_degrees.x = -lerpf(8.0, 60.0, clampf(sin((Game.hour - 6.0) / 12.0 * PI), 0.0, 1.0))
	var names: PackedStringArray = o.poses.split(",")
	for i in names.size():
		var one: Node3D = load("res://scenes/people/%s.tscn" % o.who.split(",")[i % o.who.split(",").size()]).instantiate()
		if one is Person: one.dye = float(o.dye.split(",")[i % o.dye.split(",").size()])
		add_child(one)
		one.visible = true
		one.position = Vector3((i - (names.size() - 1) * 0.5) * float(o.gap), 0, 0)
		one.rotation_degrees.y = float(o.turn)
		if o.live == "0" and one is Puppet:
			one.set_process(false)
			_hold(one, names[i].get_slice(":", 0), float(names[i].get_slice(":", 1)) if ":" in names[i] else 0.0)

func _hold(one: Puppet, title: String, t: float) -> void:
	seed(5)
	one._next_blink = 9.0
	if one is Beast and title in ["walk", "trot", "run"]:
		one.stride = t; one.walking = 1.0; one.gait = ["walk", "trot", "run"].find(title); one.speed = 1.0
		title = "stand"
	elif title in ["walk", "trot", "run"]:
		one.stride = t; one.walking = 1.0
		one.speed = {"walk": 0.5, "trot": 1.7, "run": 3.0}[title]
		title = "stand"
	one.snap(title, t if one.walking == 0.0 else 1.0)
	one.snap(title, one.clock)
