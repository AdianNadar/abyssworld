extends Node2D
## A strawberry squid's ink cloud (world.ink_cloud): a blot of dark red-black ink that swells,
## hangs for `ink_life` s and thins out. While you are inside it you take `ink_dps` damage per
## second (in 0.5 s ticks) and are Inked (`inked_time` s, refreshed): all your glow is snuffed
## out (world._process). The Red Octopus's ink is only a visual (octopus.gd) and never inks.

var world: Node2D
var radius := 14.0
var life := 2.0
var dps := 8.0
var inked := 3.0
var t := 0.0
var _tick := 0.0
var _puffs: Array = []           # [offset, r, drift]


func setup(w: Node2D, pos: Vector2, def: Dictionary) -> void:
	world = w
	position = pos
	radius = float(def.get("ink_radius", 14.0))
	life = float(def.get("ink_life", 2.0))
	dps = float(def.get("ink_dps", 8.0))
	inked = float(def.get("inked_time", 3.0))
	z_index = 3
	for i in 9:
		var a := randf() * TAU
		var d := sqrt(randf()) * radius * 0.6
		_puffs.append([Vector2(cos(a), sin(a)) * d, randf_range(radius * 0.35, radius * 0.6),
				Vector2(randf_range(-3, 3), randf_range(-4, 1))])


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	var p: Vector2 = world.player.global_position
	if p.distance_to(position) < radius * (0.6 + 0.4 * minf(1.0, t * 4.0)) + 3.0:
		Game.add_buff("inked", inked)
		_tick -= delta
		if _tick <= 0.0:
			_tick = 0.5
			world.hurt_player(dps * 0.5, position, null, false)
	else:
		_tick = 0.0
	queue_redraw()


func _draw() -> void:
	var k := t / life
	var grow := 0.6 + 0.4 * minf(1.0, t * 4.0)
	var a := 0.9 if k < 0.6 else 0.9 * (1.0 - (k - 0.6) / 0.4)
	for pf in _puffs:
		var c: Vector2 = pf[0] * grow + pf[2] * t
		draw_circle(c, pf[1] * grow, Color(0.12, 0.02, 0.06, a))
		draw_circle(c + Vector2(-1, -1), pf[1] * grow * 0.55, Color(0.32, 0.05, 0.12, a * 0.6))
