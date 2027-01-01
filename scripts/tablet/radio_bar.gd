extends PanelContainer
## The small player on the first page of the tablet: three stripes that dance, the station, the keys.

var _beat := 0.0

func _ready() -> void: $Row/Bars.draw.connect(_paint); Sound.radio.changed.connect(_say); visibility_changed.connect(_say)

func _say() -> void: var state := Sound.radio.state; $Row/Name.text = Tablet.words.radio.lost if state == "lost" else Radio.stations[Radio.station()].name; $Row/Bars.queue_redraw()

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	var beat := lerpf(_beat, Sound.radio.beat(), 1.0 - exp(-14.0 * delta)); if absf(beat - _beat) > 0.002: _beat = beat; $Row/Bars.queue_redraw()

func _paint() -> void:
	var on: Control = $Row/Bars; var low := on.size.y - 14.0
	for i in 3:
		var x := 16.0 + i * 32.0; var high := (low - 14.0) * clampf(0.12 + _beat * [0.75, 1.0, 0.6][i], 0.0, 1.0); var top := low - high
		for part: Array in [[13.0, Stripes.INK], [8.5, Stripes.BANDS[i]]]: on.draw_line(Vector2(x, low), Vector2(x, top), part[1], part[0] * 2.0); for y: float in [low, top]: on.draw_circle(Vector2(x, y), part[0], part[1], true, -1.0, true)
