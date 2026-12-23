extends Sprite2D
## A thrown Biog Ball (item `kind` "biog_ball", world.throw_item): a glowstick. It flies toward the
## cursor in a gentle underwater arc, bounces off blocks (losing most of its speed each time) and
## rolls to a stop on the floor, lighting the water for LIFE s, then fades.
## Sticky (def.sticky, pink): it stops dead on the first block it touches and stays stuck there;
## if that block is broken it drops and behaves like a plain ball.
## world.biog_balls keeps at most MAX: the oldest fades out early.

const LIFE := 60.0
const FADE := 3.0
const MAX := 40
const SPEED := 170.0
const SINK := 70.0               # px/s^2 pull down (it is underwater)
const DRAG := 0.9
const BOUNCE := 0.45
const ROLL := 3.5                # floor friction
const R := 3.0                   # collision radius

var world: Node2D
var vel := Vector2.ZERO
var age := 0.0
var sticky := false
var stuck_to := Vector2i(-1, -1)   # the block a sticky ball clings to
var _light: PointLight2D
var _energy := 1.1


func setup(w: Node2D, def: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	texture = def.get("world_tex", def.get("tex"))
	position = from
	vel = (to - from).normalized() * SPEED if to != from else Vector2(SPEED, 0)
	sticky = def.get("sticky", false)
	z_index = 2
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED    # it glows: never darkened
	material = m
	_light = PointLight2D.new()
	_light.texture = world._light_tex
	_light.texture_scale = 0.5 * float(def.get("light", 1.8))
	_light.energy = _energy
	_light.color = Color(str(def.get("glow_col", "7dffd8")))
	add_child(_light)


func fade_out() -> void:
	age = maxf(age, LIFE - FADE)


func _solid(p: Vector2) -> bool:
	return world.point_solid(p)


func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		world.biog_balls.erase(self)
		queue_free()
		return
	if age > LIFE - FADE:                                   # wearing out: dims and fades
		var k := (LIFE - age) / FADE
		modulate.a = k
		_light.energy = _energy * k
	if stuck_to.x >= 0:
		if world.solid.has(stuck_to):
			return
		stuck_to = Vector2i(-1, -1)                         # its block was broken: it drops
		sticky = false
		vel = Vector2.ZERO
	vel.y += SINK * delta
	vel *= exp(-DRAG * delta)
	var nx := position + Vector2(vel.x * delta, 0.0)
	var hit_x := _solid(nx + Vector2(signf(vel.x) * R, 0.0))
	if hit_x and _stick(nx + Vector2(signf(vel.x) * R, 0.0)):
		return
	if hit_x:
		vel.x = -vel.x * BOUNCE
	else:
		position = nx
	var ny := position + Vector2(0.0, vel.y * delta)
	var hit_y := _solid(ny + Vector2(0.0, signf(vel.y) * R))
	if hit_y and _stick(ny + Vector2(0.0, signf(vel.y) * R)):
		return
	if hit_y:
		var down := vel.y > 0.0
		vel.y = -vel.y * BOUNCE
		if down:
			if absf(vel.y) < 12.0:
				vel.y = 0.0                                 # resting on the floor: it rolls
			vel.x *= exp(-ROLL * delta)
	else:
		position = ny
	rotation += vel.x * delta / R


## Sticky balls cling to the block at `at` (the point that touched it).
func _stick(at: Vector2) -> bool:
	if not sticky:
		return false
	stuck_to = Vector2i(floori(at.x / 8.0), floori(at.y / 8.0))
	vel = Vector2.ZERO
	world.dust.puff(position, Vector2.ZERO, Color(1.0, 0.5, 0.85), 3)
	return true
