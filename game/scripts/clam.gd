extends Node2D
## A giant clam (world._tick_clams; art in art/items/vital.py): 3 blocks wide, 2 tall, sitting on
## a cave floor. It is a prop (group "props"), so every player attack hits it. Shut it has HP
## (500) and shows each hit's damage; at 0 it slowly opens, and a deep red pearl glows inside.
## One more hit on the open clam knocks the pearl loose as a Vital Pearl and the clam bursts in a
## cloud of blood (then world.clam_gone frees its cells and another one grows somewhere else).
## If its floor is dug away it sinks to the next floor below.

const HP := 500.0
const OPEN_TIME := 1.2
const POP_TIME := 1.6
const PEARL := Vector2(0, -3)          # the pearl's spot in the open shell (from the body centre)
const RED := Color(1.0, 0.16, 0.24)
const BLOOD := [Color(0.55, 0.03, 0.08), Color(0.72, 0.06, 0.12), Color(0.4, 0.02, 0.06)]

var world: Node2D
var cell := Vector2i.ZERO              # top-left cell of its 3x2 footprint
var hp := HP
var state := "shut"                    # shut -> opening -> open -> pop
var t := 0.0
var _tex: Array = []
var _shake := 0.0
var _bar := 0.0                        # s left to show the health bar after a hit
var _ph := 0.0
var _sink := 0.0                       # px still to sink to a new floor
var _floor_t := 0.0
var _blood: Array = []                 # {p, v, l, r}
var light: PointLight2D
var _g: Node2D                         # the pearl's glow, in world.glow_layer (additive)


func setup(w: Node2D, c: Vector2i, hp_ := -1.0, open := false) -> void:
	world = w
	cell = c
	hp = HP if hp_ < 0.0 else hp_
	position = _centre(c)
	z_index = 1
	_ph = randf() * TAU
	for i in 3:
		_tex.append(load("res://assets/decor/clam/clam_%d.png" % i))
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.color = RED
	light.energy = 0.0
	light.texture_scale = 0.7
	light.position = PEARL
	add_child(light)
	_g = Node2D.new()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_g.material = m
	_g.draw.connect(_draw_glow)
	w.glow_layer.add_child(_g)
	if open or hp <= 0.0:
		hp = 0.0
		state = "open"
		t = OPEN_TIME
	add_to_group("props")


static func _centre(c: Vector2i) -> Vector2:
	return Vector2(c.x * 8 + 12, c.y * 8 + 8)


func save() -> Array:
	return [cell.x, cell.y, hp, state != "shut"]


func hit_radius() -> float:
	return 11.0


## Long swings / whips: does the segment a -> b touch the shell?
func hit_test(a: Vector2, b: Vector2) -> bool:
	var r := Rect2(global_position + Vector2(-12, -8), Vector2(24, 16))
	for i in 9:
		if r.has_point(a.lerp(b, i / 8.0)):
			return true
	return false


func hurt(amount: float, from: Vector2, _knock := 0.0) -> bool:
	match state:
		"shut":
			hp = maxf(0.0, hp - amount)
			_shake = 0.18
			_bar = 3.0
			if amount >= 0.5:
				Game.dealt(amount)
				Game.popup.emit(global_position + Vector2(randf_range(-5, 5), -12), str(int(round(amount))), Color(1, 0.85, 0.3))
			var side := 1.0 if global_position.x >= from.x else -1.0
			for i in 3:                                  # chips of shell
				world.dust.puff(global_position + Vector2(randf_range(-9, 9), randf_range(-6, 2)),
						Vector2(side * randf_range(8, 24), randf_range(-24, -4)), Color(0.6, 0.56, 0.72), 1)
			if hp <= 0.0:
				state = "opening"
				t = 0.0
				_bar = 0.0
			return true
		"opening":
			_shake = 0.1
			return true
		"open":
			take()
			return true
	return false


## The pearl is knocked loose: a Vital Pearl drops and the clam bursts into blood.
func take() -> void:
	if state != "open":
		return
	state = "pop"
	t = 0.0
	remove_from_group("props")
	world.spawn_drop(global_position + PEARL, "vital_pearl", 1)
	world.clam_gone(self)
	for i in 26:
		var a := randf() * TAU
		_blood.append({"p": Vector2(randf_range(-8, 8), randf_range(-5, 4)),
				"v": Vector2.from_angle(a) * randf_range(10, 46) + Vector2(0, -8),
				"l": randf_range(0.8, POP_TIME), "r": randf_range(1.5, 4.5), "c": BLOOD[i % BLOOD.size()]})
	for i in 6:
		world.dust.puff(global_position + Vector2(randf_range(-10, 10), randf_range(-6, 4)),
				Vector2(randf_range(-30, 30), randf_range(-30, 0)), BLOOD[i % BLOOD.size()], 3)
	var pd: float = global_position.distance_to(world.player.global_position)
	if pd < 100.0:
		world._shake = maxf(world._shake, 0.25 * (1.0 - pd / 100.0))


## The footprint (3x2 cells) and the floor under it.
func cells() -> Array:
	var out: Array = []
	for dy in 2:
		for dx in 3:
			out.append(cell + Vector2i(dx, dy))
	return out


func _process(delta: float) -> void:
	t += delta
	_ph += delta
	_shake = maxf(0.0, _shake - delta)
	_bar = maxf(0.0, _bar - delta)
	if state == "opening" and t >= OPEN_TIME:
		state = "open"
	if state == "pop":
		for b in _blood:                               # the blood cloud spreads, slows and fades
			b.p += b.v * delta
			b.v *= exp(-2.2 * delta)
			b.v.y -= 4.0 * delta
			b.r += 3.0 * delta
			b.l -= delta
		if t >= POP_TIME:
			queue_free()
			return
	else:
		_tick_floor(delta)
	var open_k := _open_k()
	light.energy = open_k * (0.75 + 0.25 * sin(_ph * 3.0))
	if is_instance_valid(_g):
		_g.position = global_position
		_g.queue_redraw()
	queue_redraw()


func _open_k() -> float:
	match state:
		"opening":
			return clampf(t / OPEN_TIME, 0.0, 1.0)
		"open":
			return 1.0
		"pop":
			return clampf(1.0 - t / 0.3, 0.0, 1.0)
	return 0.0


## Its floor dug out from under it: it sinks to the next floor below (and its cells follow).
func _tick_floor(delta: float) -> void:
	if _sink > 0.0:
		var step := minf(_sink, 90.0 * delta)
		position.y += step
		_sink -= step
		return
	_floor_t -= delta
	if _floor_t > 0.0:
		return
	_floor_t = 0.3
	for dx in 3:
		if world.solid.has(cell + Vector2i(dx, 2)):
			return
	var c := cell
	while c.y + 2 < world.H - 1:
		c.y += 1
		var landed := false
		for dx in 3:
			if world.solid.has(c + Vector2i(dx, 1)):      # blocked on the way down: stop above it
				c.y -= 1
				landed = true
				break
			if world.solid.has(c + Vector2i(dx, 2)):
				landed = true
		if landed:
			break
	if c != cell:
		world.clam_moved(self, c)
		_sink = (c.y - cell.y) * 8.0
		cell = c


func _draw() -> void:
	if state == "pop":
		for b in _blood:
			var a := clampf(b.l / 0.8, 0.0, 1.0) * 0.85
			var col: Color = b.c
			draw_circle(Vector2(b.p).round(), b.r, Color(col.r, col.g, col.b, a))
		return
	var k := _open_k()
	var tex: Texture2D = _tex[0] if k <= 0.0 else (_tex[1] if k < 0.5 else _tex[2])
	var off := Vector2(roundf(sin(_ph * 60.0) * 1.0) if _shake > 0.0 else 0.0, 0.0)
	draw_texture(tex, Vector2(-12, -16) + off)
	if k >= 0.5:                                     # the pearl: deep red, a white glint
		var p := PEARL + off + Vector2(0, roundf((1.0 - k) * 4.0))
		draw_circle(p, 3.0, Color(0.5, 0.03, 0.1))
		draw_circle(p, 2.5, Color(0.86, 0.1, 0.2))
		draw_circle(p + Vector2(-0.5, -0.5), 1.6, Color(1.0, 0.3, 0.36))
		draw_rect(Rect2(p + Vector2(-2, -2), Vector2.ONE), Color(1, 0.9, 0.9))
	if _bar > 0.0 and state == "shut":               # health bar while it is being hit
		var w := 20.0
		draw_rect(Rect2(-w / 2.0 - 1, -20, w + 2, 3), Color(0.04, 0.05, 0.1, 0.85))
		draw_rect(Rect2(-w / 2.0, -19, roundf(w * hp / HP), 1), Color(1.0, 0.35, 0.4))


func _draw_glow() -> void:
	var k := _open_k()
	if k <= 0.0:
		return
	var pulse := 0.5 + 0.5 * sin(_ph * 3.0)
	var p := PEARL
	_g.draw_circle(p, 8.0 + 2.0 * pulse, Color(RED.r, RED.g, RED.b, (0.10 + 0.08 * pulse) * k))
	_g.draw_circle(p, 5.0 + pulse, Color(RED.r, RED.g, RED.b, (0.22 + 0.15 * pulse) * k))
	for i in 3:                                      # motes rising off it
		var f := fmod(_ph * 0.5 + i / 3.0, 1.0)
		_g.draw_rect(Rect2((p + Vector2(sin(_ph + i * 2.0) * 4.0, -3.0 - f * 10.0)).round(), Vector2.ONE),
				Color(1.0, 0.5, 0.55, (1.0 - f) * 0.8 * k))


func _exit_tree() -> void:
	if is_instance_valid(_g):
		_g.queue_free()
