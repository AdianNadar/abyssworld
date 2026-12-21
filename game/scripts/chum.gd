extends Node2D
## Fish Food burst (world.chum_cloud): a red cloud of chum that hangs in the water for LIFE s.
## world._tick_chum draws creatures to it: hostile ones (within PULL px) are pointed at it as
## their `player` target and bite at it (world.hurt_player hands those bites here: each one eats
## BITE s of its life); passive fish and schools drift over to it. Before it goes, world.chum_done
## points everything back at the player, so no creature is ever left aiming at a freed node.
## It stands in for the player in creature code, hence velocity / held_by / struggle.

const LIFE := 12.0
const RADIUS := 26.0
const PULL := 200.0
const BITE := 1.0

var world: Node2D
var t := 0.0
var life := LIFE
var velocity := Vector2.ZERO
var held_by = null
var struggle := 0.0
var _blots: Array = []              # [offset, r, drift, shade]
var _motes: Array = []              # [pos, vel, life]


func setup(w: Node2D, pos: Vector2) -> void:
	world = w
	position = pos
	z_index = 3
	for i in 12:
		var a := randf() * TAU
		var d := sqrt(randf()) * RADIUS * 0.7
		_blots.append([Vector2(cos(a), sin(a)) * d, randf_range(RADIUS * 0.25, RADIUS * 0.5),
				Vector2(randf_range(-3, 3), randf_range(-3, 2)), randf()])


func bite() -> void:
	life -= BITE
	world.dust.puff(position + Vector2(randf_range(-8, 8), randf_range(-6, 6)), Vector2.ZERO, Color(0.7, 0.1, 0.12), 3)


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		world.chum_done(self)
		return
	if randf() < delta * 10.0:                     # bits of food sinking out of it
		_motes.append([Vector2(randf_range(-RADIUS, RADIUS) * 0.6, randf_range(-RADIUS, RADIUS) * 0.4),
				Vector2(randf_range(-4, 4), randf_range(4, 10)), 1.6])
	for m in _motes:
		m[0] += m[1] * delta
		m[2] -= delta
	_motes = _motes.filter(func(m): return m[2] > 0.0)
	queue_redraw()


func _draw() -> void:
	var grow := 0.5 + 0.5 * minf(1.0, t * 3.0)
	var left := life - t
	var a := 0.75 if left > 2.0 else 0.75 * left / 2.0
	for b in _blots:
		var c: Vector2 = (b[0] as Vector2) * grow + (b[2] as Vector2) * t
		var r: float = b[1] * grow * (1.0 + 0.15 * sin(t * 1.3 + b[3] * 6.0))
		draw_circle(c, r, Color(0.45 + 0.2 * b[3], 0.04, 0.07, a * 0.55))
		draw_circle(c + Vector2(-1, -1), r * 0.55, Color(0.75, 0.12, 0.14, a * 0.45))
	for m in _motes:
		draw_rect(Rect2((m[0] as Vector2).round(), Vector2.ONE), Color(0.55, 0.3, 0.2, a * minf(1.0, m[2])))
