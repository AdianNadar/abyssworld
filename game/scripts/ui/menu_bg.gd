extends Node2D
## Title-screen ocean (320x180, shown at 2x like the game): the reef's gradient and sun rays,
## its three parallax layers drifting by, marine snow and bubbles, and life passing through:
## schools of reef fish, a big swimmer now and then (dolphins, a sunfish, a reef shark, a
## narwhal...), and drifting jellies. Creature sheets come from the game's manifests.

var VW := 320.0                    # the view size (wider / taller on other screen shapes)
var VH := 180.0
const SCHOOLS := ["fish_yellow", "fish_blue", "fish_orange", "fish_pink", "tang", "chromis", "wrasse", "damselfish",
	"clownfish", "fairy_basslet", "cardinalfish", "kelp_perch", "red_snapper", "arctic_char", "cod"]
const BIG := ["bottlenose_dolphin", "spinner_dolphin", "sunfish", "whitetip", "seabass", "narwhal", "barracuda", "lionfish", "spikefin", "puffer_porcupine",
	"lanternjaw", "bull_shark", "dogfish", "kelp_bass"]
const DRIFT := ["lions_mane", "sea_angel"]

var _layers: Array = []            # [node, speed, width]
var _swimmers: Array = []          # {node, v, bob, ph, fps, t, n}
var _school_t := 0.5
var _big_t := 4.0
var _drift_t := 2.0
var _back: Node2D                  # behind the near layer (dim, far away)
var _front: Node2D
var _t := 0.0


var _ocean: TextureRect
var _rays: ColorRect
var _snow: CPUParticles2D
var _bub: CPUParticles2D


func _resize() -> void:
	var vs := get_viewport_rect().size
	VW = vs.x
	VH = vs.y
	_ocean.size = vs
	_rays.size = vs
	for L in _layers:
		var node: Node2D = L[0]
		node.position.y = VH - 240.0 + float(L[3])
		var need := int(ceil(VW / L[2])) + 1                      # enough copies to cover the width
		var sprites: Array = []
		var cr: ColorRect = null
		for c in node.get_children():
			if c is Sprite2D:
				sprites.append(c)
			elif c is ColorRect:
				cr = c
		while sprites.size() < need:
			var s := Sprite2D.new()
			s.texture = (sprites[0] as Sprite2D).texture
			s.centered = false
			s.position = Vector2(sprites.size() * L[2], 0)
			node.add_child(s)
			sprites.append(s)
		cr.size.x = L[2] * (need + 1)
	_snow.position = Vector2(VW / 2, -4)
	_snow.emission_rect_extents = Vector2(VW / 2 + 20, 2)
	_bub.position = Vector2(VW / 2, VH + 4)
	_bub.emission_rect_extents = Vector2(VW / 2, 2)


func _ready() -> void:
	var ocean := TextureRect.new()
	_ocean = ocean
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(0.11, 0.36, 0.55), Color(0.04, 0.16, 0.32), Color(0.01, 0.05, 0.12)])
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 180
	ocean.texture = gt
	ocean.size = Vector2(VW, VH)
	ocean.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ocean.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(ocean)
	var rays := ColorRect.new()
	rays.size = Vector2(VW, VH)
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/rays.gdshader")
	rm.set_shader_parameter("tint", Vector3(0.55, 0.85, 1.0))
	rays.material = rm
	add_child(rays)
	_rays = rays
	var specs := [["bg_far", 3.0, 8.0, Color8(14, 44, 76)], ["bg_mid", 7.0, 22.0, Color8(9, 30, 56)],
		["bg_near", 13.0, 34.0, Color8(7, 21, 40)]]
	for i in specs.size():
		var sp: Array = specs[i]
		if i == 2:
			_back = Node2D.new()
			add_child(_back)
		var layer := Node2D.new()
		var tex: Texture2D = load("res://assets/bg/%s.png" % sp[0])
		for k in 1:
			var s := Sprite2D.new()
			s.texture = tex
			s.centered = false
			s.position = Vector2(k * tex.get_width(), 0)
			layer.add_child(s)
		var below := ColorRect.new()
		below.color = sp[3]
		below.position = Vector2(0, tex.get_height())
		below.size = Vector2(tex.get_width() * 2, 200)
		layer.add_child(below)
		layer.position.y = VH - tex.get_height() + float(sp[2])
		add_child(layer)
		_layers.append([layer, float(sp[1]), float(tex.get_width()), float(sp[2])])
	_front = Node2D.new()
	add_child(_front)
	_particles()
	_resize()
	get_viewport().size_changed.connect(_resize)
	for n in 3:                                       # the sea is already busy when the menu opens
		_spawn_school(randf_range(20, VW - 20))
	_spawn_big(randf_range(60, VW - 60))
	_spawn_drift(randf_range(40, VH - 30))


func _particles() -> void:
	var snow := CPUParticles2D.new()
	snow.amount = 70
	snow.lifetime = 12.0
	snow.preprocess = 12.0
	snow.position = Vector2(VW / 2, -4)
	snow.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	snow.emission_rect_extents = Vector2(VW / 2 + 20, 2)
	snow.direction = Vector2(-0.3, 1)
	snow.spread = 25.0
	snow.initial_velocity_min = 4.0
	snow.initial_velocity_max = 12.0
	snow.gravity = Vector2.ZERO
	snow.color = Color(0.85, 0.95, 1.0, 0.45)
	add_child(snow)
	_snow = snow
	var bub := CPUParticles2D.new()
	bub.amount = 26
	bub.lifetime = 7.0
	bub.preprocess = 7.0
	bub.position = Vector2(VW / 2, VH + 4)
	bub.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bub.emission_rect_extents = Vector2(VW / 2, 2)
	bub.direction = Vector2.UP
	bub.spread = 8.0
	bub.initial_velocity_min = 18.0
	bub.initial_velocity_max = 34.0
	bub.gravity = Vector2.ZERO
	bub.scale_amount_min = 1.0
	bub.scale_amount_max = 2.0
	bub.color = Color(0.7, 0.95, 1.0, 0.55)
	add_child(bub)
	_bub = bub


func _sprite(name_: String, parent: Node2D):
	var d: Dictionary = Game.creatures.get(name_, {})
	if not d.has("tex"):
		return null
	var s := Sprite2D.new()
	s.texture = d.tex
	s.hframes = maxi(1, int(d.get("frames", 1)))
	s.frame = randi() % s.hframes
	parent.add_child(s)
	if d.has("glow_tex"):
		var gl := Sprite2D.new()
		gl.texture = d.glow_tex
		gl.hframes = s.hframes
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		gl.material = add
		s.add_child(gl)
	return s


func _add(s: Sprite2D, v: Vector2, fps: float, bob: float) -> void:
	s.flip_h = v.x < 0.0
	_swimmers.append({"node": s, "v": v, "bob": bob, "ph": randf() * TAU, "fps": fps, "t": randf(), "y": s.position.y})


func _spawn_school(x0 := -1.0) -> void:
	var name_: String = SCHOOLS[randi() % SCHOOLS.size()]
	var dir := 1.0 if randf() < 0.5 else -1.0
	var far := randf() < 0.4
	var y := randf_range(30, VH - 40)
	var sp := randf_range(16, 30) * (0.7 if far else 1.0)
	var n := randi_range(5, 11)
	for i in n:
		var s = _sprite(name_, _back if far else _front)
		if s == null:
			return
		var off := Vector2(-dir * (i * randf_range(7, 11) + randf_range(0, 6)), randf_range(-12, 12))
		s.position = Vector2((x0 if x0 >= 0.0 else (-20.0 if dir > 0 else VW + 20.0)), y) + off
		if far:
			s.modulate = Color(0.45, 0.6, 0.78)
		_add(s, Vector2(dir * sp * randf_range(0.92, 1.08), 0), 6.0, 2.0)


func _spawn_big(x0 := -1.0) -> void:
	var name_: String = BIG[randi() % BIG.size()]
	var dir := 1.0 if randf() < 0.5 else -1.0
	var pod := 3 if name_.ends_with("_dolphin") else (2 if name_ == "narwhal" else 1)
	var y := randf_range(40, VH - 50)
	for i in pod:
		var s = _sprite(name_, _front)
		if s == null:
			return
		var w: float = float(s.texture.get_width()) / s.hframes
		s.position = Vector2(x0 if x0 >= 0.0 else (-w if dir > 0 else VW + w), y) + Vector2(-dir * i * w * 0.8, i * 10 - 8)
		_add(s, Vector2(dir * randf_range(14, 24), 0), 7.0, 3.0)


func _spawn_drift(y0 := -1.0) -> void:
	var name_: String = DRIFT[randi() % DRIFT.size()]
	var s = _sprite(name_, _back if randf() < 0.5 else _front)
	if s == null:
		return
	s.position = Vector2(randf_range(30, VW - 30), y0 if y0 >= 0.0 else VH + 30)
	_add(s, Vector2(randf_range(-2, 2), -randf_range(4, 8)), 4.0, 0.0)
	s.flip_h = false


func _process(delta: float) -> void:
	_t += delta
	for L in _layers:
		var node: Node2D = L[0]
		node.position.x = -fmod(_t * L[1], L[2])
	_school_t -= delta
	if _school_t <= 0.0:
		_school_t = randf_range(2.0, 4.5)
		_spawn_school()
	_big_t -= delta
	if _big_t <= 0.0:
		_big_t = randf_range(7.0, 13.0)
		_spawn_big()
	_drift_t -= delta
	if _drift_t <= 0.0:
		_drift_t = randf_range(9.0, 16.0)
		_spawn_drift()
	for sw in _swimmers:
		var s: Sprite2D = sw.node
		sw.t += delta * sw.fps
		s.frame = int(sw.t) % s.hframes
		for c in s.get_children():
			(c as Sprite2D).frame = s.frame
		sw.y += sw.v.y * delta
		s.position.x += sw.v.x * delta
		s.position.y = sw.y + sin(_t * 1.3 + sw.ph) * sw.bob
	var keep: Array = []
	for sw in _swimmers:
		var p: Vector2 = sw.node.position
		if p.x < -120 or p.x > VW + 120 or p.y < -60:
			sw.node.queue_free()
		else:
			keep.append(sw)
	_swimmers = keep
