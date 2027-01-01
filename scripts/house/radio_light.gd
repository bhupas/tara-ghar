extends OmniLight3D
## The old radio in the reading nook: while the one on the tablet plays, its dial glows and its three stripes dance.

func _ready() -> void: Sound.radio.changed.connect(_look); _look()
func _look() -> void: visible = Sound.radio.state != "off"; set_process(visible)
func _process(delta: float) -> void:
	light_energy = lerpf(light_energy, 0.5 + 1.1 * Sound.radio.beat(), 1.0 - exp(-14.0 * delta))
	for i in 3: var one: Node3D = $Stripes.get_child(i); one.scale.x = clampf((light_energy - 0.35) * (1.1 - i * 0.2), 0.12, 1.0); one.position.x = -0.095 + 0.095 * one.scale.x
