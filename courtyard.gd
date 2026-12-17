extends Node2D
## Scenery extends 260 pixels at the sides and 110 pixels above the base viewport.
## The two paintings share perspective and floor markings, including on tablets.

const COURT := preload("res://courtyard.webp")
const ECLIPSE := preload("res://sundial_eclipse.webp")
const OFFSET := Vector2(-260, -110)
var eclipsed := false


func set_eclipse(enabled: bool) -> void:
	if eclipsed == enabled:
		return
	eclipsed = enabled
	queue_redraw()


func _draw() -> void:
	var art: Texture2D = ECLIPSE if eclipsed else COURT
	draw_texture(art, OFFSET)
	# Mirror the margins behind camera shake. Fade them into the clear colour
	# on displays taller than 16:9, before any mirrored landmarks are visible.
	for edge in [-110, 720]:
		draw_set_transform(Vector2(0, 2 * edge), 0, Vector2(1, -1))
		draw_texture(art, OFFSET)
		draw_set_transform(Vector2(0, edge), 0, Vector2(1, -1 if edge < 0 else 1))
		var dark := Color(0.025, 0.05, 0.09)
		var clear := Color(dark, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(-260, 0), Vector2(1540, 0), Vector2(1540, 36), Vector2(-260, 36)]),
			PackedColorArray([clear, clear, dark, dark])
		)
		draw_rect(Rect2(-260, 36, 1800, 794), dark)
	for edge in [-260, 1540]:
		draw_set_transform(Vector2(2 * edge, 0), 0, Vector2(-1, 1))
		draw_texture(art, OFFSET)
