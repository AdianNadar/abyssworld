extends Node2D
## Cheap sediment puffs: tiny squares with water drag that settle and fade.
## world.dust.puff(pos, vel, colour, count)
## Block breaks: world.dust.shatter(cell centre, colour, wall) bursts the block into chips (2-3 px,
## dark / mid / light shades of its colour) that pop out, sink through the water, settle on the
## floor below (point_solid) and fade. Walls: fewer, dimmer chips.

const MAX := 400
const CHIP_MAX := 160
const CHIP_SINK := 46.0         # px/s^2: heavier than dust, still slow underwater
var parts: Array = []   # [pos, vel, age, life, colour, size]
var chips: Array = []   # [pos, vel, age, life, colour, size, rest]
var world                      # world.gd (untyped: point_solid)


func _ready() -> void:
	world = get_parent()


func shatter(at: Vector2, col: Color, wall := false) -> void:
	var shades := [col.darkened(0.35), col, col.lightened(0.3)]
	var n := 5 if wall else 10
	for i in n:
		if chips.size() >= CHIP_MAX:
			chips.pop_front()
		var off := Vector2(randf_range(-3.0, 3.0), randf_range(-3.0, 3.0))
		var v := off.normalized() * randf_range(18.0, 42.0) + Vector2(0, -randf_range(8.0, 22.0))
		var c: Color = shades[randi() % 3]
		if wall:
			c = c.darkened(0.3)
		var sz := Vector2(2, 2) if randf() < 0.6 else (Vector2(3, 2) if randf() < 0.5 else Vector2(2, 3))
		if wall or randf() < 0.3:
			sz = Vector2(1, 1) if wall and randf() < 0.5 else Vector2(2, 1)
		chips.append([at + off, v, 0.0, randf_range(0.9, 1.6), c, sz, false])
	puff(at, Vector2(0, -10), col, 6 if wall else 10)
	if world.amb:
		world.amb.burst(at, 2 if wall else 4, 3.0, 16.0)   # trapped air escaping the broken block


func puff(pos: Vector2, vel: Vector2, col: Color, n: int) -> void:
	for i in n:
		if parts.size() >= MAX:
			return
		var v := vel + Vector2(randf_range(-9, 9), randf_range(-9, 3))
		var p := pos + Vector2(randf_range(-2, 2), randf_range(-1, 1))
		parts.append([p, v, 0.0, randf_range(0.8, 1.9), col, 1 if randf() < 0.75 else 2])


func _process(delta: float) -> void:
	var drag := pow(0.1, delta)
	for i in range(parts.size() - 1, -1, -1):
		var p: Array = parts[i]
		p[2] += delta
		if p[2] >= p[3]:
			parts.remove_at(i)
			continue
		p[1] = p[1] * drag + Vector2(0, 4.0 * delta)
		p[0] += p[1] * delta
	var cdrag := pow(0.15, delta)
	for i in range(chips.size() - 1, -1, -1):
		var q: Array = chips[i]
		q[2] += delta
		if q[2] >= q[3]:
			chips.remove_at(i)
			continue
		if q[6]:
			continue                                     # settled on the floor
		q[1] = q[1] * cdrag + Vector2(0, CHIP_SINK * delta)
		var np: Vector2 = q[0] + q[1] * delta
		if world != null and world.has_method("point_solid") and world.point_solid(np + Vector2(0, (q[5] as Vector2).y)):
			if q[1].y > 0.0:
				q[6] = true                              # landed: rest here until it fades
				q[3] = maxf(q[3], q[2] + 0.6)
				continue
			q[1] = Vector2(q[1].x * 0.5, 0.0)            # hit a ceiling / wall: lose the push
			continue
		q[0] = np
	queue_redraw()


func _draw() -> void:
	for p in parts:
		var c: Color = p[4]
		c.a = (1.0 - p[2] / p[3]) * 0.8
		draw_rect(Rect2((p[0] as Vector2).floor(), Vector2(p[5], p[5])), c)
	for q in chips:
		var c: Color = q[4]
		var k: float = q[2] / q[3]
		c.a = 1.0 if k < 0.6 else (1.0 - k) / 0.4        # solid, then fade over the last 40%
		draw_rect(Rect2((q[0] as Vector2).floor(), q[5]), c)
