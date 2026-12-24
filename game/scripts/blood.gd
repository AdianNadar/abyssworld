extends Node2D
## Blood in the water (world.blood, made per build in creature_root): a kill releases a cloud of
## soft puffs sized to the creature (world.bleed / world.bleed_from). Puffs burst out a little, slow
## down quickly (drag), then drift on a slow, curling current, spread and thin out, and only fade
## after LIFE_MIN..LIFE_MAX seconds (bigger kills linger longer), the way blood hangs in still water.
## A few faster wisps stretch out into tendrils. Puffs never move into rock (world.point_solid).
## Ghosts / the undead and glowing creatures don't bleed: they release a faint additive glow in their
## own colour instead (`glow` child, unshaded so it shows in the dark; shorter lived).
## Settings > Blood (Touch.cfg.blood, on by default) turns both the blood and the glow off.

const MAX_PUFFS := 350
const MAX_GLOW := 120
const LOW_MAX_PUFFS := 150             # Effects Low: fewer puffs, one circle each, moved every other frame
const LOW_MAX_GLOW := 60
const BLOOD := Color(0.62, 0.03, 0.05)
const BLOOD_DARK := Color(0.4, 0.01, 0.03)
const LIFE_MIN := 7.0
const LIFE_MAX := 21.0
const DRAG := 2.2
var world
var puffs: Array = []          # {p, v, r0, g, a, t, life, dark}
var glows: Array = []          # {p, v, r0, g, a, t, life, col}
var glow: Node2D
var _t := 0.0
var _low := false
var _skip := false
var _view := Rect2()


func setup(w) -> void:
	world = w
	z_index = 4
	glow = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	glow.material = m
	glow.draw.connect(_draw_glow)
	add_child(glow)


func _caps() -> Vector2i:
	return Vector2i(LOW_MAX_PUFFS, LOW_MAX_GLOW) if _low else Vector2i(MAX_PUFFS, MAX_GLOW)


static func on() -> bool:
	return bool(Touch.cfg.get("blood", true))


## A blood cloud for something of radius `size` px dying at `at` (vel = its last velocity).
func spill(at: Vector2, size: float, vel := Vector2.ZERO) -> void:
	if not on():
		return
	var low := str(Touch.cfg.get("effects", "high")) == "low"
	var n := clampi(int(size * 0.8), 4, 30)
	if low:
		n = maxi(3, n / 2)
	var k := clampf((size - 3.0) / 20.0, 0.0, 1.0)          # 0 small fish .. 1 shark-sized
	for i in n:
		var wisp := randf() < 0.45
		var a := randf() * TAU
		var sp := randf_range(4.0, 14.0) * (2.4 if wisp else 1.0) * (0.7 + 0.6 * k)
		puffs.append({"p": at + Vector2(cos(a), sin(a)) * randf() * size * 0.6,
				"v": Vector2(cos(a), sin(a)) * sp + vel * 0.25,
				"r0": randf_range(1.0, 2.0) * (0.6 if wisp else 1.0) * (1.0 + k),
				"g": randf_range(0.9, 1.6) * (0.5 if wisp else 1.0) * (1.0 + k * 0.6),
				"a": randf_range(0.26, 0.42) * (0.75 if wisp else 1.0),
				"t": 0.0, "life": lerpf(LIFE_MIN, LIFE_MAX, k) * randf_range(0.7, 1.15), "dark": randf() < 0.35})
	if puffs.size() > _caps().x:
		puffs = puffs.slice(puffs.size() - _caps().x)


## The faint glow ghosts and glowing creatures leave instead of blood.
func shine(at: Vector2, size: float, col: Color) -> void:
	if not on():
		return
	var n := clampi(int(size * 0.6), 3, 20)
	if str(Touch.cfg.get("effects", "high")) == "low":
		n = maxi(2, n / 2)
	for i in n:
		var a := randf() * TAU
		glows.append({"p": at + Vector2(cos(a), sin(a)) * randf() * size * 0.5,
				"v": Vector2(cos(a), sin(a)) * randf_range(3.0, 10.0) + Vector2(0, -3),
				"r0": randf_range(1.5, 3.0), "g": randf_range(1.5, 2.5), "a": randf_range(0.1, 0.2),
				"t": 0.0, "life": randf_range(2.5, 5.0), "col": col})
	if glows.size() > _caps().y:
		glows = glows.slice(glows.size() - _caps().y)


## Slow curling current: every puff wanders a little, nearby puffs the same way, so clouds stretch.
func _current(p: Vector2) -> Vector2:
	return Vector2(sin(p.y * 0.045 + _t * 0.21) + 0.6 * sin(p.y * 0.11 - _t * 0.37),
			0.6 * sin(p.x * 0.05 - _t * 0.17) + 0.35 * cos(p.x * 0.13 + _t * 0.29)) * 3.4


func _process(delta: float) -> void:
	_t += delta
	_low = str(Touch.cfg.get("effects", "high")) == "low"
	if puffs.is_empty() and glows.is_empty():
		return
	if _low:                                      # Low: move every other frame (double step)
		_skip = not _skip
		if _skip:
			return
		delta *= 2.0
	for list in [puffs, glows]:
		var keep: Array = []
		for b in list:
			b.t += delta
			if b.t >= b.life:
				continue
			b.v *= maxf(0.0, 1.0 - DRAG * delta)
			var step: Vector2 = (b.v + _current(b.p) + Vector2(0, 0.6)) * delta
			var np: Vector2 = b.p + step
			if not world.point_solid(np):
				b.p = np
			else:
				b.v *= -0.2
			keep.append(b)
		if list == puffs:
			puffs = keep
		else:
			glows = keep
	_view = world.view_rect().grow(24.0)          # puffs off screen are skipped when drawing
	queue_redraw()
	glow.queue_redraw()


func _draw() -> void:
	for b in puffs:
		var t: float = b.t
		var k: float = t / b.life
		var a: float = b.a * minf(1.0, t * 4.0) * pow(1.0 - k, 1.6)
		if a < 0.01:
			continue
		var p: Vector2 = (b.p as Vector2).round()
		if not _view.has_point(p):
			continue
		var r: float = b.r0 + b.g * sqrt(t) * 1.6
		var c: Color = BLOOD_DARK if b.dark else BLOOD
		draw_circle(p, r, Color(c, a * (0.55 if _low else 0.4)))
		if not _low:
			draw_circle(p, r * 0.5, Color(c, a * 0.55))


func _draw_glow() -> void:
	for b in glows:
		var t: float = b.t
		var k: float = t / b.life
		var a: float = b.a * minf(1.0, t * 3.0) * pow(1.0 - k, 1.4)
		if a < 0.01:
			continue
		var p: Vector2 = (b.p as Vector2).round()
		if not _view.has_point(p):
			continue
		var r: float = b.r0 + b.g * sqrt(t) * 2.0
		var c: Color = b.col
		glow.draw_circle(p, r, Color(c, a * (0.7 if _low else 0.5)))
		if not _low:
			glow.draw_circle(p, r * 0.5, Color(c, a))
