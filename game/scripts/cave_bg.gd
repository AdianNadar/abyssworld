extends Node2D
## Cave backdrops (world.cave_bg, drawn right after the Walls layer): big open caverns read as deep
## spaces. One tiled layer per biome (+ the Dark Caverns) of art/backgrounds/cave_bg.py, scrolling at
## FX of the world, drawn over natural walls through a mask (shaders/cave_bg.gdshader): every few
## frames each cell in view gets 0 next to rock / not open / player walls, rising to 1 four blocks
## into open water (a chamfer distance pass). Weights follow world._weights (and _dark_k for "dark").

const FX := 0.6                     # backdrop moves at 60% of the world's speed (it is far behind)
const TW := 240
const TH := 160
const EVERY := 3                    # mask refresh every n frames
const LOOK := {                     # [void colour, rock colour]
	"reef": [Color8(20, 16, 44, 180), Color8(56, 46, 104, 215)],
	"kelp": [Color8(10, 26, 18, 180), Color8(34, 66, 42, 215)],
	"rocky": [Color8(30, 18, 14, 180), Color8(74, 50, 38, 215)],
	"arctic": [Color8(14, 26, 50, 180), Color8(54, 88, 130, 215)],
	"wrecks": [Color8(12, 16, 20, 180), Color8(42, 50, 56, 215)],
	"dark": [Color8(10, 6, 20, 190), Color8(46, 32, 84, 220)],
}
var world
var layers := {}                    # kind -> Node2D (material on the node, sprites use it)
var _img: Image
var _tex: ImageTexture
var _f := 0


func setup(w, kinds: Array) -> void:
	world = w
	var shader := preload("res://shaders/cave_bg.gdshader")
	_img = Image.create(8, 8, false, Image.FORMAT_L8)
	_tex = ImageTexture.create_from_image(_img)
	for k in kinds + ["dark"]:
		if layers.has(k) or not LOOK.has(k):
			continue
		var n := Node2D.new()
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("void_col", LOOK[k][0])
		mat.set_shader_parameter("rock_col", LOOK[k][1])
		mat.set_shader_parameter("mask", _tex)
		n.material = mat
		var tex: Texture2D = load("res://assets/bg/cave_%s.png" % k)
		for i in range(-3, 3):
			for j in range(-3, 3):
				var s := Sprite2D.new()
				s.texture = tex
				s.centered = false
				s.use_parent_material = true
				s.position = Vector2(i * TW, j * TH)
				n.add_child(s)
		add_child(n)
		layers[k] = n


func _process(_d: float) -> void:
	if world == null or not world._built:
		return
	visible = str(Touch.cfg.get("effects", "high")) != "low"
	if not visible:
		return
	var view: Rect2 = world.view_rect()
	var c := view.get_center()
	var any := false
	for k in layers:
		var n: Node2D = layers[k]
		var a: float = world._dark_k if k == "dark" else \
				(float(world._weights.get(k, 0.0)) if world.full else (1.0 if k == world.biome else 0.0)) * (1.0 - world._dark_k)
		n.visible = a > 0.01
		n.modulate.a = a
		if n.visible:
			any = true
			n.position = (c - Vector2(fposmod(c.x * FX, TW), fposmod(c.y * FX, TH))).round()
	if not any:
		return
	_f += 1
	if _f % EVERY == 0:
		_mask(view.grow(16.0))


func _mask(r: Rect2) -> void:
	var x0 := int(floor(r.position.x / 8.0))
	var y0 := int(floor(r.position.y / 8.0))
	var gw := int(ceil(r.size.x / 8.0)) + 1
	var gh := int(ceil(r.size.y / 8.0)) + 1
	var d := PackedFloat32Array()
	d.resize(gw * gh)
	var solid: Dictionary = world.solid
	var wall: Dictionary = world.wall
	var surf: PackedInt32Array = world.surface
	var nat: int = world.NAT
	for j in gh:
		for i in gw:
			var cell := Vector2i(x0 + i, y0 + j)
			var open: bool = not solid.has(cell) and wall.has(cell) and int(wall[cell]) < nat \
					and not world._nest_cells.has(cell)          # grouper nests: their own bone walls
			if open and cell.x >= 0 and cell.x < surf.size() and cell.y <= surf[cell.x] + 1:
				open = false                               # never above the seabed
			d[j * gw + i] = 99.0 if open else 0.0
	for j in gh:                                           # chamfer distance: forward then backward
		for i in gw:
			var k := j * gw + i
			if d[k] == 0.0:
				continue
			var v := d[k]
			if i > 0: v = minf(v, d[k - 1] + 1.0)
			if j > 0:
				v = minf(v, d[k - gw] + 1.0)
				if i > 0: v = minf(v, d[k - gw - 1] + 1.4)
				if i < gw - 1: v = minf(v, d[k - gw + 1] + 1.4)
			d[k] = v
	for j in range(gh - 1, -1, -1):
		for i in range(gw - 1, -1, -1):
			var k := j * gw + i
			if d[k] == 0.0:
				continue
			var v := d[k]
			if i < gw - 1: v = minf(v, d[k + 1] + 1.0)
			if j < gh - 1:
				v = minf(v, d[k + gw] + 1.0)
				if i < gw - 1: v = minf(v, d[k + gw + 1] + 1.4)
				if i > 0: v = minf(v, d[k + gw - 1] + 1.4)
			d[k] = v
	var bytes := PackedByteArray()
	bytes.resize(gw * gh)
	for k in gw * gh:
		bytes[k] = int(clampf((d[k] - 1.0) / 4.0, 0.0, 1.0) * 255.0)
	if _img.get_width() != gw or _img.get_height() != gh:
		_img = Image.create_from_data(gw, gh, false, Image.FORMAT_L8, bytes)
		_tex = ImageTexture.create_from_image(_img)
		for k in layers:
			(layers[k].material as ShaderMaterial).set_shader_parameter("mask", _tex)
	else:
		_img.set_data(gw, gh, false, Image.FORMAT_L8, bytes)
		_tex.update(_img)
	for k in layers:
		var m := layers[k].material as ShaderMaterial
		m.set_shader_parameter("mask_origin", Vector2(x0 * 8.0, y0 * 8.0))
		m.set_shader_parameter("mask_px", Vector2(gw * 8.0, gh * 8.0))
