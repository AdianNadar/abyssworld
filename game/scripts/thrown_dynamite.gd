extends Sprite2D
## Throwing Dynamite (item `kind` "dynamite", world.throw_item): lit as it leaves your hand. It is
## lobbed only a short way (SPEED with heavy DRAG), sinks, and lands on whatever block it meets:
## it stops dead against walls and ceilings and comes to rest on floors (falling again if that
## floor is dug away). When the fuse (charge.gd FUSE, same as placed dynamite) runs out it
## explodes wherever it is, with the item's blast_tiles / damage.

const FUSE := 3.0
const SPEED := 125.0
const DRAG := 2.6               # about 3 blocks of glide
const SINK := 110.0
const R := 2.5

var world: Node2D
var def: Dictionary
var vel := Vector2.ZERO
var fuse := FUSE
var _t := 0.0
var _rest := false
var _light: PointLight2D


func setup(w: Node2D, d: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	def = d
	texture = d.get("world_tex", d.get("tex"))
	position = from
	vel = (to - from).normalized() * SPEED if to != from else Vector2(SPEED, 0)
	z_index = 2
	_light = PointLight2D.new()
	_light.texture = world._light_tex
	_light.texture_scale = 0.25
	_light.color = Color(1.0, 0.55, 0.2)
	_light.energy = 0.9
	add_child(_light)


func _process(delta: float) -> void:
	_t += delta
	fuse -= delta
	if fuse <= 0.0:
		var bt := float(def.get("blast_tiles", 4.5))
		world.explode(position, bt * 8.0 + 4.0, float(def.get("damage", 100)), false, bt)
		queue_free()
		return
	var k := 1.0 - fuse / FUSE                               # flickers faster as it is about to go
	var pulse := 0.5 + 0.5 * sin(_t * lerpf(6.0, 26.0, k))
	modulate = Color(1, 1, 1).lerp(Color(2.0, 1.6, 1.2), pulse)
	_light.energy = 0.8 + 1.0 * pulse
	if randf() < delta * 10.0:                               # fuse sparks
		world.dust.puff(position + Vector2(0, -4).rotated(rotation), Vector2(0, -4), Color(1.0, 0.75, 0.3), 1)
	if _rest:
		if world.point_solid(position + Vector2(0, R + 1.0)):
			return
		_rest = false                                       # its floor was dug away: it falls again
	vel.y += SINK * delta
	vel.x *= exp(-DRAG * delta)
	var nx := position + Vector2(vel.x * delta, 0.0)
	if world.point_solid(nx + Vector2(signf(vel.x) * R, 0.0)):
		vel.x = 0.0                                         # hit a wall: drops straight down
	else:
		position = nx
	var ny := position + Vector2(0.0, vel.y * delta)
	if world.point_solid(ny + Vector2(0.0, signf(vel.y) * R)):
		if vel.y > 0.0:                                     # landed: lies on the block
			_rest = true
			vel = Vector2.ZERO
			rotation = snappedf(rotation, PI / 2.0)
			return
		vel.y = 0.0
	else:
		position = ny
	rotation += vel.x * delta * 0.12
