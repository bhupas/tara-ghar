@tool
class_name Stripes extends Control
## Four stripes that come in from the left, run along under the big name and turn up out of the picture: the sign of the start and of the pause, and the ones round the corner of the tablet.

const BANDS := [Color("c93b2b"), Color("ee7a2e"), Color("fbbf4f"), Color("2a9490")]
@export var wide := 17.0
@export var bend := 130.0            ## the radius of the innermost one

func _draw() -> void:
	draw_polyline(_way(wide * 1.5), Color(0.227, 0.071, 0.157), wide * 4.0 + 10.0, true)
	for i in 4: draw_polyline(_way(wide * i), BANDS[i], wide + 0.5, true)

## Along the lower edge of this node, round its lower right corner and up.
func _way(out: float) -> PackedVector2Array:
	var way := PackedVector2Array([Vector2(-400.0, size.y + out)]); var middle := Vector2(size.x, size.y) - Vector2.ONE * bend
	for i in 25: way.append(middle + Vector2.from_angle(PI / 2.0 * (1.0 - i / 24.0)) * (bend + out))
	way.append(Vector2(size.x + out, -400.0)); return way
