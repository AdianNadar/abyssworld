extends Node2D
## Caustics (world.caustics, z 1, additive): dancing light on the top face of the first solid block
## in every column (ambience.top_row = what the sun can reach), brightest on shallow tops, fading
## with depth below S0 and at night. Two pixel rows: a bright crest on the top edge, a faint one under it.
## Colour / strength come from world (sun_col, caustic_k). Effects low: off.

var world
var amb


func setup(w, a) -> void:
	world = w
	amb = a
	z_index = 1
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = m


func _process(_d: float) -> void:
	visible = world != null and world._built and not amb.low and world.caustic_k > 0.01
	if visible:
		queue_redraw()


static func wave(x: float, t: float) -> float:
	return sin(x * 0.21 + t * 1.6) + sin(x * 0.083 - t * 1.05 + 1.3) + 0.6 * sin(x * 0.37 + t * 2.4 + sin(x * 0.05))


func _draw() -> void:
	var view: Rect2 = world.view_rect()
	var t := Time.get_ticks_msec() / 1000.0
	var col: Color = world.sun_col
	var k: float = world.caustic_k
	var s0: float = world.S0
	var px0 := int(view.position.x)
	var px1 := int(view.end.x)
	var cx := -999
	var row := 0
	var dk := 0.0
	var y := 0.0
	for x in range(px0, px1 + 1):
		var c := x >> 3
		if c != cx:
			cx = c
			row = amb.top_row(c)
			dk = clampf(1.0 - (row - s0 + 10.0) / 50.0, 0.0, 1.0)
			y = row * 8.0
			if world.shape.has(Vector2i(c, row)):
				dk = 0.0                                 # slopes / half blocks: skip
			if y < view.position.y - 2.0 or y > view.end.y:
				dk = 0.0
		if dk <= 0.0:
			continue
		var v := wave(float(x), t)
		if v > 0.9:                                  # the crest along the top edge
			var a := clampf((v - 0.9) * 2.0, 0.0, 1.0) * dk * k
			draw_rect(Rect2(x, y, 1, 1), Color(col, a))
			if v > 1.4:
				draw_rect(Rect2(x, y + 1, 1, 1), Color(col, a * 0.6))
		for d in range(2, 6):                        # a dappled net fading down the block face
			var u := wave(float(x) * 1.3 + d * 7.0, t * 1.2 + d * 0.9)
			if u > 1.5:
				draw_rect(Rect2(x, y + d, 1, 1), Color(col, (u - 1.5) * 0.9 * dk * k * (1.0 - d / 7.0)))
