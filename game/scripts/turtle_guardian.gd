extends Node2D
## Verdant set (full Verdant armour): the Turtle Guardian. A small spectral turtle hovers above
## you and nips anything that comes close (BITE damage every BITE_CD s within BITE_R px). When
## you are hit while it is ready, it becomes a holographic turtle-shell shield on the side the
## hit came from (SHIELD_T s): the shield keeps its place beside you, hits from within its arc
## are blocked (world.hurt_player asks `blocks`), and creatures that touch it are pushed back.
## The guardian is gone while the shield is up and comes back COOLDOWN s after it was raised.
## Made / freed by world._tick_guardian while the set is worn.

var world: Node2D
var player: Node2D
var _shield_t := 0.0
var _shield_dir := Vector2.RIGHT
var _cool := 0.0
var _bite := 0.0
var _t := 0.0
const SHIELD_T := 3.0
const COOLDOWN := 5.0
const ARC := 1.1                      # radians either side of the shield's facing that it covers
const SHIELD_R := 20.0
const BITE := 12.0
const BITE_CD := 0.6
const BITE_R := 22.0


func setup(w: Node2D) -> void:
	world = w
	player = w.player
	z_index = 7


func ready_now() -> bool:
	return _cool <= 0.0 and _shield_t <= 0.0


func shielding() -> bool:
	return _shield_t > 0.0


## Is a hit from `from` stopped by the shield?
func blocks(from: Vector2) -> bool:
	if _shield_t <= 0.0:
		return false
	var d := (from - player.global_position)
	if d.length() < 1.0:
		return true
	return absf(d.angle_to(_shield_dir)) < ARC


## You were hit (the hit landed): raise the shield toward it if the guardian is ready.
func on_hit(from: Vector2) -> void:
	if not ready_now():
		return
	_shield_dir = (from - player.global_position).normalized()
	if _shield_dir == Vector2.ZERO:
		_shield_dir = Vector2(player.facing, 0)
	_shield_t = SHIELD_T
	_cool = COOLDOWN
	for i in 8:
		world.dust.puff(player.global_position + _shield_dir * SHIELD_R, Vector2.from_angle(randf() * TAU) * 30.0, Color(0.5, 1.0, 0.7), 1)


func _process(delta: float) -> void:
	_t += delta
	_shield_t = maxf(0.0, _shield_t - delta)
	_cool = maxf(0.0, _cool - delta)
	_bite = maxf(0.0, _bite - delta)
	var pp: Vector2 = player.global_position
	if _shield_t > 0.0:                            # creatures can't pass the shield
		var c := pp + _shield_dir * SHIELD_R
		for cr in Game.live_creatures():
			if not is_instance_valid(cr) or cr.is_in_group("npcs") or cr.has_method("is_boss"):
				continue
			var d: Vector2 = cr.global_position - c
			if d.length() < 14.0 and d.dot(_shield_dir) > -6.0:
				cr.global_position = c + _shield_dir * 14.0 + _shield_dir.orthogonal() * d.dot(_shield_dir.orthogonal())
	elif ready_now() and _bite <= 0.0:              # the guardian nips whatever gets close
		var g := pp + Vector2(0, -16)
		for cr in world.targets():
			if not is_instance_valid(cr) or cr.is_in_group("npcs") or cr.has_method("is_dummy"):
				continue
			if cr.global_position.distance_to(g) < BITE_R:
				_bite = BITE_CD
				cr.hurt(BITE * Game.damage_mult(), g, 30.0)
				break
	queue_redraw()


func _draw() -> void:
	var pp: Vector2 = player.global_position - global_position
	if _shield_t > 0.0:                            # the hologram: a turtle shell seen from above, flickering
		var a := clampf(_shield_t / 0.4, 0.0, 1.0) * (0.75 + 0.25 * sin(_t * 30.0))
		var c := pp + _shield_dir * SHIELD_R
		var n := _shield_dir.orthogonal()
		var pts := PackedVector2Array()
		for i in 13:
			var u := -1.0 + 2.0 * i / 12.0
			pts.append(c + n * u * 13.0 + _shield_dir * (cos(u * PI / 2.0) * 5.0))
		for i in 13:
			var u := 1.0 - 2.0 * i / 12.0
			pts.append(c + n * u * 13.0 - _shield_dir * (cos(u * PI / 2.0) * 2.0))
		draw_colored_polygon(pts, Color(0.3, 1.0, 0.6, 0.28 * a))
		draw_polyline(pts, Color(0.6, 1.0, 0.8, 0.85 * a), 1.0)
		for k in [-0.5, 0.0, 0.5]:                  # the scute lines
			draw_line(c + n * k * 13.0 - _shield_dir * 1.5, c + n * k * 13.0 + _shield_dir * 4.0, Color(0.7, 1.0, 0.85, 0.6 * a), 1.0)
		return
	if not ready_now():
		return
	var g := pp + Vector2(0, -16 + sin(_t * 2.5) * 1.5)        # the little guardian turtle
	var f := float(player.facing)
	draw_circle(g, 4.0, Color(0.35, 0.8, 0.5, 0.75))
	draw_circle(g + Vector2(-1, -1), 2.2, Color(0.6, 1.0, 0.7, 0.8))
	draw_circle(g + Vector2(4.5 * f, 0.5), 1.8, Color(0.5, 0.9, 0.6, 0.8))
	draw_line(g + Vector2(-2, 3), g + Vector2(-4, 5 + sin(_t * 6.0)), Color(0.4, 0.85, 0.55, 0.8), 1.0)
	draw_line(g + Vector2(2, 3), g + Vector2(4, 5 - sin(_t * 6.0)), Color(0.4, 0.85, 0.55, 0.8), 1.0)
