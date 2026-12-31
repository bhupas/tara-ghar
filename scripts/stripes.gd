@tool
class_name Stripes extends Control
## The line of the game: four stripes. As a node they come in from the left, run along under the big name and turn up out of the picture, the sign of the start and of the pause.
## Everything else that wears them calls lay(): the way on the map, the name of a page. and the loading page fills its bar with them. Nothing else wears them: more would be noise.

const BANDS := [Color("c93b2b"), Color("ee7a2e"), Color("fbbf4f"), Color("2a9490")]
const INK := Color(0.227, 0.071, 0.157)
@export var wide := 17.0
@export var bend := 130.0            ## the radius of the innermost one

func _draw() -> void:
	draw_polyline(_way(wide * 1.5), INK, wide * 4.0 + 10.0, true)
	for i in 4: draw_polyline(_way(wide * i), BANDS[i], wide + 0.5, true)

## Along the lower edge of this node, round its lower right corner and up.
func _way(out: float) -> PackedVector2Array:
	var way := PackedVector2Array([Vector2(-400.0, size.y + out)]); var middle := Vector2(size.x, size.y) - Vector2.ONE * bend
	for i in 25: way.append(middle + Vector2.from_angle(PI / 2.0 * (1.0 - i / 24.0)) * (bend + out))
	way.append(Vector2(size.x + out, -400.0)); return way

## The four colours along any way, red at its left side, with ink round them.
static func lay(on: CanvasItem, way: PackedVector2Array, band: float, rim: float) -> void:
	on.draw_polyline(way, INK, band * 4.0 + rim * 2.0, true)
	for i in 4:
		var one := PackedVector2Array()
		for n in way.size(): one.append(way[n] + (way[mini(n + 1, way.size() - 1)] - way[maxi(n - 1, 0)]).normalized().orthogonal() * (1.5 - i) * band)
		on.draw_polyline(one, BANDS[i], band * 1.08, true)

## The name of a page with the line at both sides of it, as the windows of the first home computers had it.
static func head(on: Control, words: String) -> void:
	var font := on.get_theme_font("font", "Head"); var half := font.get_string_size(words, 0, -1, 40).x / 2.0 + 24.0; var middle := on.size / 2.0
	for side: Array in [[4.0, middle.x - half], [middle.x + half, on.size.x - 4.0]]: lay(on, [Vector2(side[0], middle.y), Vector2(side[1], middle.y)], 5.5, 3.0)
	on.draw_string(font, Vector2(0.0, middle.y + 14.0), words, HORIZONTAL_ALIGNMENT_CENTER, on.size.x, 40, INK)
