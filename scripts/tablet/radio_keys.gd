extends Control
## The three keys of the radio: the station before, on and off, the one after. On its own page and on the first one.

func _ready() -> void:
	var radio := Sound.radio; var to := func(way: int) -> void: Sound.play("switch"); radio.tune(Radio.station() + way)
	$Before.pressed.connect(to.bind(-1)); $After.pressed.connect(to.bind(1))
	$Power.pressed.connect(func() -> void: Sound.play("switch"); if radio.state == "off": radio.tune(Radio.station()) else: radio.off())
	var look := func() -> void: $Power.icon = Tablet.icon("play" if radio.state == "off" else "pause")
	radio.changed.connect(look); look.call()
