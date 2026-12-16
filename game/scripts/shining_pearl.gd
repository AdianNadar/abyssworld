extends Node2D
## A Shining Pearl (world._tick_pearls): at night it streaks down through the water from the top
## of the world, fast, with a glowing trail, and lands on the first floor below with a cool burst
## (flash, two expanding rings, sparks; it hurts nothing). On the ground it is not an item: it
## hovers just above the floor as a round, pulsing glow with sparkles circling it, lighting the
## water round it. Any player hit (it is in group "props", see world.targets()) knocks it loose as
## the shining_pearl item. When night ends it fades away (world.end_pearls).

const SPEED0 := 140.0
const ACCEL := 900.0
const MAX_SPEED := 520.0
const HOVER := 6.0              # px above the floor
const LAND_TIME := 0.9          # the burst
const CORE := Color(1.0, 0.98, 1.0)
const GLOW := Color(0.62, 0.86, 1.0)
const PINK := Color(1.0, 0.78, 0.95)

var world: Node2D
var state := "fall"             # fall -> land -> ground; fade / taken at the end
var vel := 0.0
var ground := Vector2.ZERO      # where it hovers
var t := 0.0
var _ph := 0.0                  # pulse phase
var _trail: Array = []          # recent positions while falling
var _sparks: Array = []         # {p, v, l}
var light: PointLight2D
var _g: Node2D                  # the drawing, in world.glow_layer (additive, untouched by night's dark)


## Falling from `from` toward `to` (the hover point above its floor). `landed` skips the fall
## (restored from a save).
func setup(w: Node2D, from: Vector2, to: Vector2, landed := false) -> void:
	world = w
	ground = to
	position = to if landed else from
	vel = SPEED0
	z_index = 3
	_ph = randf() * TAU
	_g = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_g.material = m
	_g.draw.connect(_draw_glow)
	w.glow_layer.add_child(_g)
	_g.position = position
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.color = GLOW
	light.energy = 0.9
	light.texture_scale = 0.9
	add_child(light)
	if landed:
		state = "ground"
		add_to_group("props")


func hit_radius() -> float:
	return 6.0


func hurt(_amount: float, _from: Vector2, _knock := 0.0) -> bool:
	if not (state in ["land", "ground"]):
		return false
	take()
	return true


## Knocked loose: drops the item and bursts into sparkles.
func take() -> void:
	if not (state in ["land", "ground"]):
		return
	state = "taken"
	t = 0.0
	remove_from_group("props")
	world.spawn_drop(global_position, "shining_pearl", 1)
	world.pearl_gone(self)
	_burst(10, 50.0)


## Night is over: fade out where it lies (or wherever it is still falling).
func fade() -> void:
	if state in ["fade", "taken"]:
		return
	state = "fade"
	t = 0.0
	remove_from_group("props")


func _burst(n: int, speed: float) -> void:
	for i in n:
		var a := TAU * i / n + randf_range(-0.25, 0.25)
		_sparks.append({"p": Vector2.ZERO, "v": Vector2.from_angle(a) * randf_range(speed * 0.4, speed), "l": randf_range(0.4, 0.8)})


func _process(delta: float) -> void:
	t += delta
	_ph += delta
	for sp in _sparks:
		sp.p += sp.v * delta
		sp.v *= exp(-3.0 * delta)
		sp.l -= delta
	_sparks = _sparks.filter(func(sp): return sp.l > 0.0)
	match state:
		"fall":
			vel = minf(MAX_SPEED, vel + ACCEL * delta)
			var step := vel * delta
			_trail.push_front(position)
			if _trail.size() > 16:
				_trail.pop_back()
			var nxt := position + Vector2(0, step)
			if nxt.y >= ground.y:
				position = ground
				_land()
			elif nxt.y > 0.0 and world.point_solid(nxt + Vector2(0, HOVER)):   # built in its way since
				# (above the top of the world counts as solid: only test once inside the water)
				ground = nxt.round()
				position = ground
				_land()
			else:
				position = nxt
		"land":
			if t >= LAND_TIME:
				state = "ground"
		"fade":
			if t >= 1.2:
				queue_free()
				return
		"taken":
			if _sparks.is_empty() and t > 0.3:
				queue_free()
				return
	if state in ["land", "ground", "fade"]:
		position = ground + Vector2(0, sin(_ph * 2.2) * 1.5).round()
	var k := 1.0
	if state == "fade":
		k = clampf(1.0 - t / 1.2, 0.0, 1.0)
	elif state == "taken":
		k = 0.0
	if is_instance_valid(_g):
		_g.position = global_position
		_g.queue_redraw()
	light.energy = (0.7 + 0.25 * sin(_ph * 3.0)) * k + (maxf(0.0, 1.0 - t / 0.5) * 1.2 if state == "land" else 0.0)


func _exit_tree() -> void:
	if is_instance_valid(_g):
		_g.queue_free()


func _land() -> void:
	state = "land"
	t = 0.0
	_trail.clear()
	add_to_group("props")
	_burst(16, 90.0)
	world.dust.puff(position + Vector2(0, HOVER), Vector2(0, -10), Color(0.75, 0.9, 1.0), 8)
	var pd: float = position.distance_to(world.player.global_position)
	if pd < 120.0:
		world._shake = maxf(world._shake, 0.35 * (1.0 - pd / 120.0))


func _draw_glow() -> void:
	var a := 1.0
	if state == "fade":
		a = clampf(1.0 - t / 1.2, 0.0, 1.0)
	if state == "fall":                             # the streak: a fading trail above it
		var prev := Vector2.ZERO
		for i in _trail.size():                     # a tapering streak: wide soft glow + bright centre
			var p: Vector2 = _trail[i] - position
			var f := 1.0 - float(i) / _trail.size()
			_g.draw_line(prev, p, Color(GLOW.r, GLOW.g, GLOW.b, 0.35 * f), 5.0 * f + 1.0)
			_g.draw_line(prev, p, Color(1, 1, 1, 0.8 * f), 1.5 * f + 0.5)
			prev = p
		_g.draw_circle(Vector2.ZERO, 6.0, Color(GLOW.r, GLOW.g, GLOW.b, 0.35))
		_g.draw_circle(Vector2.ZERO, 3.5, Color(GLOW.r, GLOW.g, GLOW.b, 0.6))
		_g.draw_circle(Vector2.ZERO, 2.2, CORE)
	if state == "land":                             # the burst: flash + two rings (no damage)
		var f := t / LAND_TIME
		var e := 1.0 - pow(1.0 - f, 3.0)
		_g.draw_circle(Vector2.ZERO, 10.0 * (1.0 - f) + 3.0, Color(1, 1, 1, 0.5 * (1.0 - f)))
		_g.draw_arc(Vector2.ZERO, 4.0 + 30.0 * e, 0.0, TAU, 32, Color(GLOW.r, GLOW.g, GLOW.b, 0.8 * (1.0 - f)), 1.5)
		_g.draw_arc(Vector2.ZERO, 2.0 + 18.0 * e, 0.0, TAU, 24, Color(PINK.r, PINK.g, PINK.b, 0.7 * (1.0 - f)), 1.0)
		_g.draw_line(Vector2(-6.0 - 26.0 * e, HOVER), Vector2(6.0 + 26.0 * e, HOVER), Color(1, 1, 1, 0.4 * (1.0 - f)), 1.0)
	if state in ["land", "ground", "fade"]:         # the pearl: pulsing halo, round core, circling sparkles
		var pulse := 0.5 + 0.5 * sin(_ph * 3.0)
		_g.draw_circle(Vector2.ZERO, 7.0 + 2.0 * pulse, Color(GLOW.r, GLOW.g, GLOW.b, (0.12 + 0.12 * pulse) * a))
		_g.draw_circle(Vector2.ZERO, 4.5 + pulse, Color(GLOW.r, GLOW.g, GLOW.b, (0.3 + 0.2 * pulse) * a))
		_g.draw_circle(Vector2.ZERO, 3.0, Color(PINK.r * 0.9, PINK.g * 0.9, PINK.b, a))
		_g.draw_circle(Vector2(-0.5, -0.5), 2.2, Color(CORE.r, CORE.g, CORE.b, a))
		_g.draw_rect(Rect2(-2, -2, 1, 1), Color(1, 1, 1, a))
		for i in 3:
			var ang := _ph * 1.6 + TAU * i / 3.0
			var sp := Vector2(cos(ang) * 8.0, sin(ang) * 3.0).round()
			var tw := 0.5 + 0.5 * sin(_ph * 6.0 + i * 2.0)
			_g.draw_rect(Rect2(sp, Vector2.ONE), Color(1, 1, 0.9, (0.4 + 0.6 * tw) * a))
	for sp in _sparks:
		var l := clampf(sp.l / 0.8, 0.0, 1.0)
		_g.draw_rect(Rect2(Vector2(sp.p).round(), Vector2.ONE), Color(0.85, 0.95, 1.0, l))
