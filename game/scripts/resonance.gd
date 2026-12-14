extends Node2D
## Resonant crystal ring: three soft rings of white-pink light spread out from the crystal,
## and a light swells and fades with them, lighting up the cave for a moment.

const LIFE := 1.8
const REACH := 90.0
var t := 0.0
var light: PointLight2D


func _ready() -> void:
	z_index = 5
	light = PointLight2D.new()
	light.texture = light_tex()
	light.color = Color(1.0, 0.9, 0.96)
	light.energy = 1.6
	light.texture_scale = 0.4
	add_child(light)


static func light_tex() -> Texture2D:
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 128
	g.height = 128
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	g.gradient = gr
	return g


func _process(delta: float) -> void:
	t += delta
	if t >= LIFE:
		queue_free()
		return
	var k := t / LIFE
	light.texture_scale = lerpf(0.4, REACH / 40.0, k)
	light.energy = 1.6 * (1.0 - k)
	queue_redraw()


func _draw() -> void:
	for i in 3:
		var k := (t - i * 0.25) / (LIFE - 0.5)
		if k <= 0.0 or k >= 1.0:
			continue
		var r := REACH * sqrt(k)
		var a := (1.0 - k) * 0.8
		draw_arc(Vector2.ZERO, r, 0, TAU, 48, Color(1.0, 0.92, 0.97, a), 2.0)
		draw_arc(Vector2.ZERO, r - 2.0, 0, TAU, 48, Color(1.0, 0.75, 0.9, a * 0.5), 1.0)
