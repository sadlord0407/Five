extends Node2D
## The 1280 × 720 fighting area has 260 extra pixels of scenery at either side.
## The static illustration and the moving light are separate to avoid repainting.

const COURT := preload("res://courtyard.webp")
const OFFSET := Vector2(-260, 0)
const LAMPS := [
	Vector2(201, 215), Vector2(437, 72), Vector2(772, 56), Vector2(1071, 206),
	Vector2(1118, 384), Vector2(162, 384), Vector2(964, 585), Vector2(316, 585),
]

var lights: Array[Sprite2D] = []
var elapsed := 0.0


func _ready() -> void:
	# One shared radial gradient for all eight lanterns.
	var glow := GradientTexture2D.new()
	glow.gradient = Gradient.new()
	glow.gradient.colors = PackedColorArray([Color("ffe69b"), Color("ff741000")])
	glow.gradient.add_point(0.29, Color("ffa73179"))
	glow.fill = GradientTexture2D.FILL_RADIAL
	glow.fill_from = Vector2(0.5, 0.5)
	glow.fill_to = Vector2(1.0, 0.5)
	glow.width = 100
	glow.height = 100
	var additive := CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for center in LAMPS:
		var light := Sprite2D.new()
		light.texture = glow
		light.position = center
		light.material = additive
		light.modulate.a = 0.085
		add_child(light)
		lights.append(light)


func _process(delta: float) -> void:
	elapsed += delta
	for i in lights.size():
		var t := elapsed + 0.9 * i
		lights[i].modulate.a = 0.085 + 0.035 * sin(t * 4.1) + 0.021 * sin(t * 11.8)


func _draw() -> void:
	draw_texture(COURT, OFFSET)
	# Mirror the margins behind camera shake. Fade them into the clear colour
	# on displays taller than 16:9, before any mirrored landmarks are visible.
	for edge in [0, 720]:
		draw_set_transform(Vector2(0, 2 * edge), 0, Vector2(1, -1))
		draw_texture(COURT, OFFSET)
		draw_set_transform(Vector2(0, edge), 0, Vector2(1, -1 if edge == 0 else 1))
		var dark := Color(0.025, 0.05, 0.09)
		var clear := Color(dark, 0.0)
		draw_polygon(
			PackedVector2Array([Vector2(-260, 0), Vector2(1540, 0), Vector2(1540, 36), Vector2(-260, 36)]),
			PackedColorArray([clear, clear, dark, dark])
		)
		draw_rect(Rect2(-260, 36, 1800, 684), dark)
	for edge in [-260, 1540]:
		draw_set_transform(Vector2(2 * edge, 0), 0, Vector2(-1, 1))
		draw_texture(COURT, OFFSET)
