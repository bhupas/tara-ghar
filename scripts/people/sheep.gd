class_name Sheep extends Beast
## One of Tashi's sheep. With a number it is one of the four that ran off: it stands at the marker lost_sheep_<number> and bleats,
## and once you have called it, it lifts its head and trots to the others by itself.

@export var number := 0
@export var size := 1.0
var _pen := Vector3.ZERO
var _coming := 0.0                                               ## seconds until it sets off; below zero: it is on its way
var _bleat := randf_range(2.0, 9.0)

func _ready() -> void:
	super()
	_pen = home
	$Model.scale = Vector3.ONE * size; _leg *= size

func _think(delta: float) -> void:
	if number:
		visible = Game.has_flag("sheep_lost"); $Body.disabled = not visible
		if not visible: return
		var lost := not Game.has_flag("called_sheep_%d" % number)
		if lost and home == _pen: home = Day.spot("lost_sheep_%d" % number, get_parent()).origin; global_position = home; _coming = 0.0
		elif not lost and home != _pen: home = _pen; to = null; pose = "stand"; _coming = 1.6; Sound.play("sheep", global_position)
	var you := _player(); var away := you.global_position.distance_to(global_position) if you else 1e9
	if _coming and away > FAR: global_position = _pen; to = null; _coming = 0.0
	if away > FAR: return
	_bleat -= delta
	if _bleat < 0.0 and (home != _pen or away < 60.0):            # the lost ones are heard before they are seen
		Sound.play("sheep" if home != _pen or randf() < 0.4 else "sheep_bell", global_position); _bleat = randf_range(5.0, 11.0) if home != _pen else randf_range(20.0, 60.0)
	if _coming > 0.0:
		_coming -= delta; _until = 3.0; look_at_point = you.global_position + Vector3(0, 1.4, 0)
		if _coming <= 0.0: _coming = -1.0; to = _pen
	elif _coming < 0.0:                                          # ponytail: in a straight line, through bushes; the four places have an open way home
		if to == null: _coming = 0.0
		_until = 3.0; gait = 1.0
	super(delta)
