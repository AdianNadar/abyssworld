extends Sprite2D
## Jaws of Death bite: a bare megalodon jaw skeleton, head-on, rises out of the water at a point, gapes
## and snaps shut. On the snap every target touching the `size` px square (5 x 5 tiles) takes
## `dmg` once, with no knockback. Frames (assets/fx/jaws_bite.png, 48 px): 0 slit, 1-3 opening,
## 4 half shut, 5 shut. Purely a hit area: blocks don't stop it.

var world: Node2D
var dmg := 1500.0
var size := 40.0
var _t := 0.0
var _bit := false
const OPEN := 0.32            # s to gape wide
const HOLD := 0.08
const SNAP := 0.06
const FADE := 0.25
const FRAMES := 6


func setup(w: Node2D, at: Vector2, damage: float, sz: float) -> void:
	world = w
	position = at
	dmg = damage
	size = sz
	texture = load("res://assets/fx/jaws_bite.png")
	hframes = FRAMES
	frame = 0
	z_index = 6
	modulate.a = 0.0
	scale = Vector2.ONE * (sz / 40.0)


func _process(delta: float) -> void:
	_t += delta
	var snap_at := OPEN + HOLD
	if _t < OPEN:                                     # rises in, gaping
		modulate.a = minf(1.0, _t / 0.12)
		frame = mini(3, int(_t / OPEN * 4.0))
		scale = Vector2.ONE * (size / 40.0) * lerpf(0.8, 1.0, _t / OPEN)
	elif _t < snap_at:
		frame = 3
	elif _t < snap_at + SNAP:
		frame = 4
	else:
		frame = 5
		if not _bit:
			_bite()
		modulate.a = clampf(1.0 - (_t - snap_at - SNAP) / FADE, 0.0, 1.0)
		if modulate.a <= 0.0:
			queue_free()


func _bite() -> void:
	_bit = true
	world._shake = maxf(world._shake, 0.25)
	world.dust.puff(position, Vector2.ZERO, Color(0.85, 0.2, 0.25), 10)
	var h := size / 2.0
	for c in world.targets():
		if not is_instance_valid(c):
			continue
		# the square: tested as its centre with a pad of half its size, plus its two diagonals
		if world.hit_body(c, position, position, h) or world.hit_body(c, position - Vector2(h, h), position + Vector2(h, h)) \
				or world.hit_body(c, position + Vector2(-h, h), position + Vector2(h, -h)):
			c.hurt(dmg * Game.damage_mult() * randf_range(0.95, 1.05), c.global_position, 0.0)
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_circle"):
			sc.hit_circle(position, h, dmg)
		elif sc.has_method("hit_segment"):
			sc.hit_segment(position - Vector2(h, 0), position + Vector2(h, 0), dmg)
