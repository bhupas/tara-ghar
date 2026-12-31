extends Control
## The big name with its stripes, and below it how far the valley is. The start page wears it, and the first page of the valley at the same place, so nothing moves while the game loads.

var far := 1.0: set = _set_far       ## 0 to 1

func _ready() -> void:
	$Card/Rows/Bar.draw.connect(_draw_bar)
	if not FileAccess.file_exists(Settings.path): $Card/Rows/Words.text += "\nThe first time takes longer"          # a phone needs 12 seconds then, and nobody shall think that the game has stopped
func _set_far(value: float) -> void: if value != far: far = value; $Card/Rows/Bar.queue_redraw()

func _draw_bar() -> void:
	var bar: Control = $Card/Rows/Bar; var high := bar.size.y; var track := StyleBoxFlat.new(); track.bg_color = Color(0.91, 0.845, 0.735); track.set_corner_radius_all(roundi(high / 2.0)); track.anti_aliasing_size = 1.2
	bar.draw_style_box(track, Rect2(Vector2.ZERO, bar.size)); var room := bar.size.x - high; var end := high / 2.0 + room * far; var band := (high - 12.0) / 4.0
	for i in 4: var y := 6.0 + band * (i + 0.5); var round_ := sqrt(maxf(pow(high / 2.0 - 6.0, 2.0) - pow(y - high / 2.0, 2.0), 0.0)); bar.draw_rect(Rect2(high / 2.0 - round_, y - band / 2.0, end - high / 2.0 + 2.0 * round_, band + 0.5), Stripes.BANDS[i])          # its ends are round
	track.draw_center = false; track.set_border_width_all(5); track.border_color = Color(0.227, 0.071, 0.157); bar.draw_style_box(track, Rect2(Vector2.ZERO, bar.size))
