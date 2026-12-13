extends Node2D
## Cheap sediment puffs: tiny squares with water drag that settle and fade.
## world.dust.puff(pos, vel, colour, count)

const MAX := 400
var parts: Array = []   # [pos, vel, age, life, colour, size]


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
	queue_redraw()


func _draw() -> void:
	for p in parts:
		var c: Color = p[4]
		c.a = (1.0 - p[2] / p[3]) * 0.8
		draw_rect(Rect2((p[0] as Vector2).floor(), Vector2(p[5], p[5])), c)
