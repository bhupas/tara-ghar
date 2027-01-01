extends Control
## The first page of the tablet: the 108 lamps as the beads of a mala, what today is about, the radio once you have one, what is in the bag.

@onready var ui: UI = owner.ui

func _ready() -> void: $Mala.draw.connect(_beads); $Right/Today/Rows/Line/Way.pressed.connect(func() -> void: Sound.play("press"); owner.open("map"); owner.screen.get_node("Map").find("goal"))

func fill() -> void:
	var step := Story.step; var said: Dictionary = Tablet.words; $Right/Today/Rows/Chapter.text = step.chapter; $Right/Today/Rows/Goal.text = step.today; $Right/Today/Rows/Wonder.text = step.wonder
	$Right/Radio.visible = Tablet.has("radio"); $Mala/Count.text = str(Game.lamps.size()); $Mala/Under.text = said.lamps
	var called := Story.cat_names(); $Mala/Cat.visible = called.size() > 0; $Mala/Cat/Words.text = said.cat % ", ".join(called)
	var bag: Control = $Right/Bag/Scroll/Things; Tablet.empty(bag)
	for item: String in Game.items: if Game.items[item] > 0 and not item.begins_with("decor_") and item != "rupees" and UI.picture(item):
		var one := VBoxContainer.new(); one.add_theme_constant_override("separation", -6); bag.add_child(one); Tablet.show_picture(one, UI.picture(item), 88.0); Tablet.write(one, str(int(Game.items[item])), "Quiet").horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if bag.get_child_count() == 0: Tablet.write(bag, said.bag, "Quiet")
	$Mala.queue_redraw()

## A string of 108 beads, begun at the bottom like a real one. A bead for every lamp that burns.
func _beads() -> void:
	var on: Control = $Mala; var middle := Vector2(on.size.x / 2.0, 312.0); var far := 288.0; var lit := Game.lamps.size(); var ink := Color(0.227, 0.071, 0.157)
	for i in 108:
		var at := middle + Vector2.from_angle(PI / 2.0 + (i + 1.5) * TAU / 110.0) * (far + (0.0 if i % 2 else -32.0)); if i < lit: on.draw_circle(at, 19.0, Color(1.0, 0.66, 0.2, 0.3), true, -1.0, true)
		on.draw_circle(at, 11.5, ink, true, -1.0, true); on.draw_circle(at, 8.5, Color(1.0, 0.72, 0.25) if i < lit else Color(0.91, 0.845, 0.735), true, -1.0, true); on.draw_circle(at + Vector2(-2.5, -3.0), 2.5, Color(1.0, 0.98, 0.9), true, -1.0, true)
	var first := middle + Vector2(0.0, far - 14.0); on.draw_circle(first, 34.0, ink, true, -1.0, true); Guide.shape(on, first, 34.0, 1.0)
