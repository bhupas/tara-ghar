class_name Rounded extends Control
## A picture with round corners that fills its room, whatever its own shape is.

@export var texture: Texture2D: set = _set_texture
@export var radius := 28.0

func _set_texture(value: Texture2D) -> void: texture = value; queue_redraw()

func _draw() -> void:
	if texture == null or size.x < 2.0 * radius: return
	var corners := PackedVector2Array(); var spots := PackedVector2Array(); var own := texture.get_size(); var part := size / own / maxf(size.x / own.x, size.y / own.y)          # the middle of it, as much as fits
	for i in 4: for step in 9: corners.append(Vector2(radius if i in [0, 3] else size.x - radius, radius if i < 2 else size.y - radius) + Vector2.from_angle(PI + i * PI / 2.0 + step * PI / 16.0) * radius)
	for at in corners: spots.append((at / size - Vector2(0.5, 0.5)) * part + Vector2(0.5, 0.5))
	draw_colored_polygon(corners, Color.WHITE, spots, texture)
