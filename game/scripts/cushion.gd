extends Sprite2D
## A thrown Kelp Cushion (item `kind` "cushion", world.throw_item): it drifts a few blocks, then
## floats in place, bobbing, for LIFE s (world keeps at most MAX at once: the oldest pops). Any hit
## from the player's side bursts it: an attack (group "props", see world.targets()), the hook,
## the player's body or mount, an ally bumping it. The burst deals DAMAGE to creatures (and pops
## other cushions) within RADIUS px, and the cushion comes apart in a puff of kelp: bits of weave
## fly out, spin and fade while a soft ring spreads.

const LIFE := 20.0
const MAX := 5
const DAMAGE := 7.0
const RADIUS := 22.0
const SPEED := 150.0
const DRAG := 4.5               # 150 px/s with this drag glides about 4 blocks
const POP_TIME := 0.7

var world: Node2D
var vel := Vector2.ZERO
var age := 0.0
var _base_y := 0.0
var _floating := false
var _popped := -1.0             # >= 0: coming apart (time since the burst)
var _bits: Array = []           # {p, v, a, w, c}
var _cols: Array = []


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	texture = def.get("world_tex", def.get("tex"))
	position = from
	vel = (to - from).normalized() * SPEED if to != from else Vector2(SPEED, 0)
	z_index = 2
	add_to_group("props")
	_cols = _palette()


func hit_radius() -> float:
	return 6.0


func hurt(_amount: float, _from: Vector2, _knock := 0.0) -> bool:
	pop(true)
	return true


## Burst: `hit` = popped by something (damage + chain), else it just wears out.
func pop(hit: bool) -> void:
	if _popped >= 0.0:
		return
	_popped = 0.0
	remove_from_group("props")
	world.cushions.erase(self)
	for i in 14:
		var a := TAU * i / 14.0 + randf_range(-0.2, 0.2)
		_bits.append({"p": Vector2.ZERO, "v": Vector2.from_angle(a) * randf_range(30, 75), "a": randf() * TAU,
				"w": randf_range(-9, 9), "c": _cols[i % _cols.size()], "l": randf_range(2.0, 4.0)})
	texture = null
	rotation = 0.0
	world.dust.puff(position, Vector2(0, -6), Color(0.55, 0.75, 0.35), 6)
	if not hit:
		return
	world.hit_schools_circle(position, RADIUS, DAMAGE * Game.damage_mult())
	for c in world.targets():
		if c == self or not is_instance_valid(c):
			continue
		var rr := 7.0
		if c.has_method("hit_radius"):
			rr = c.hit_radius()
		if c.global_position.distance_to(position) < RADIUS + rr * 0.5:
			c.hurt(DAMAGE * Game.damage_mult(), position, 40.0)


func _process(delta: float) -> void:
	if _popped >= 0.0:
		_popped += delta
		for b in _bits:
			b.v *= exp(-3.0 * delta)
			b.p += b.v * delta
			b.a += b.w * delta
		queue_redraw()
		if _popped >= POP_TIME:
			queue_free()
		return
	age += delta
	if age >= LIFE:
		pop(false)
		return
	if not _floating:
		vel *= exp(-DRAG * delta)
		var nxt := position + vel * delta
		if world.point_solid(nxt):
			vel = Vector2.ZERO
		else:
			position = nxt
		rotation += vel.x * delta * 0.04
		if vel.length() < 8.0:
			_floating = true
			_base_y = position.y
	else:
		rotation = lerp_angle(rotation, sin(age * 1.7) * 0.15, 1.0 - exp(-3.0 * delta))
		position.y = _base_y + sin(age * 2.2) * 1.5
	if age > 0.25:                                          # bumped by the player, their mount, an ally
		var p: Vector2 = world.player.global_position
		if position.distance_to(p) < (16.0 if Game.riding else 10.0):
			pop(true)
			return
		for k in world._allies:
			var al = world._allies[k]
			if is_instance_valid(al) and position.distance_to(al.global_position) < 10.0:
				pop(true)
				return
	if age > LIFE - 2.0:                                    # about to wear out: it blinks
		modulate.a = 0.55 + 0.45 * absf(cos(age * 9.0))


func _draw() -> void:
	if _popped < 0.0:
		return
	var k := _popped / POP_TIME
	var ring := 4.0 + RADIUS * smoothstep(0.0, 1.0, minf(1.0, k * 1.6))
	draw_arc(Vector2.ZERO, ring, 0.0, TAU, 24, Color(0.7, 0.95, 0.55, 0.5 * (1.0 - k)), 1.0)
	for b in _bits:
		var c: Color = b.c
		c.a = 1.0 - k * k
		var d := Vector2.from_angle(b.a) * float(b.l) * (1.0 - 0.5 * k)
		draw_line((b.p - d / 2.0).round(), (b.p + d / 2.0).round(), c, 1.0)


## Colours for the bits: sampled from the cushion's own weave.
func _palette() -> Array:
	var out: Array = []
	if texture:
		var img := texture.get_image()
		if img:
			for y in range(1, img.get_height() - 1, 2):
				for x in range(1, img.get_width() - 1, 3):
					var c := img.get_pixel(x, y)
					if c.a > 0.5:
						out.append(c)
	if out.is_empty():
		out = [Color(0.35, 0.6, 0.25), Color(0.5, 0.75, 0.3), Color(0.25, 0.45, 0.2)]
	return out
