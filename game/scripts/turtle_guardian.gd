extends Node2D
## Verdant set (full Verdant armour): the Turtle Guardian. A small spectral turtle hovers above
## you and nips anything that comes close (BITE damage every BITE_CD s within BITE_R px). When it
## is ready and something hostile comes within WARN px, or a hit is about to land, it becomes a
## great green turtle-shell shield (turtle_shield.png, 32 angles, 52 px across -
## art/items/colossus_items.py) on that side (SHIELD_T s) and that hit is caught by it
## (world.hurt_player asks `catch`). The shield is a real barrier: every hit from within its arc
## is stopped, and creatures can't pass it - they are held outside it and lose the speed that
## carried them in (bosses aren't moved, but their hits from that side are still stopped).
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
const ARC := 1.0                      # radians either side of the shield's facing that it covers
const WARN := 26.0                    # a hostile this close raises the shield toward it
const SHIELD_R := 24.0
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


## A hit is about to land from `from`: true if the shield stops it - it is already up on that
## side, or the guardian is ready and raises it there now, catching this very hit.
func catch(from: Vector2) -> bool:
	if blocks(from):
		return true
	if not ready_now():
		return false
	raise(from)
	return true


func raise(from: Vector2) -> void:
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
	if ready_now():                                # a hostile closing in: up goes the shield
		for cr in Game.live_creatures():
			if _hostile(cr) and cr.global_position.distance_to(pp) < WARN + _rad(cr):
				raise(cr.global_position)
				break
	if _shield_t > 0.0:                            # a barrier: creatures are held outside its arc
		for cr in Game.live_creatures():
			if not is_instance_valid(cr) or cr.is_in_group("npcs") or cr.has_method("is_boss") \
					or cr.is_in_group("allies") or not "def" in cr:
				continue
			var d: Vector2 = cr.global_position - pp
			var keep := SHIELD_R + 6.0 + _rad(cr) * 0.5
			if d.length() >= keep or absf(d.angle_to(_shield_dir)) > ARC + 0.25:
				continue
			var n := d.normalized() if d.length() > 0.5 else _shield_dir
			cr.global_position = pp + n * keep
			for v in ["velocity", "vel"]:                # lose the speed that carried it in
				if v in cr and cr.get(v) is Vector2:
					var cv: Vector2 = cr.get(v)
					var into := cv.dot(-n)
					if into > 0.0:
						cr.set(v, cv + n * into * 1.6)
			if randf() < delta * 6.0:
				world.dust.puff(pp + n * (SHIELD_R + 2.0), n * 20.0, Color(0.5, 1.0, 0.7), 1)
	if _shield_t <= 0.0 and ready_now() and _bite <= 0.0:              # the guardian nips whatever gets close
		var g := pp + Vector2(0, -16)
		for cr in world.targets():
			if not is_instance_valid(cr) or cr.is_in_group("npcs") or cr.has_method("is_dummy"):
				continue
			if cr.global_position.distance_to(g) < BITE_R:
				_bite = BITE_CD
				cr.hurt(BITE * Game.damage_mult(), g, 30.0)
				break
	queue_redraw()


func _hostile(c) -> bool:
	if not is_instance_valid(c) or c.is_in_group("npcs") or not "def" in c:
		return false
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


func _rad(c) -> float:
	return float(c.hit_radius()) if c.has_method("hit_radius") else 8.0


static var _tex_shield: Texture2D = null
static var _tex_turtle: Texture2D = null


func _draw() -> void:
	if _tex_shield == null:
		_tex_shield = load("res://assets/items/turtle_shield.png")
		_tex_turtle = load("res://assets/items/turtle_guardian.png")
	var pp: Vector2 = player.global_position - global_position
	if _shield_t > 0.0:                            # the shield: a great domed shell, rigid, faded in/out
		var a := clampf(_shield_t / 0.3, 0.0, 1.0) * clampf((SHIELD_T - _shield_t) / 0.12, 0.0, 1.0)
		var c := pp + _shield_dir * SHIELD_R
		var S := 64.0
		var f := posmod(roundi(_shield_dir.angle() / (TAU / 32.0)), 32)
		var r := Rect2((c - Vector2(S, S) / 2.0).round(), Vector2(S, S))
		draw_texture_rect_region(_tex_shield, r, Rect2(f * S, 0, S, S), Color(1, 1, 1, a))
		draw_texture_rect_region(_tex_shield, r, Rect2(f * S, 0, S, S), Color(0.4, 1.0, 0.5, 0.25 * a * (0.5 + 0.5 * sin(_t * 8.0))))
		return
	if not ready_now():
		return
	var g := (pp + Vector2(0, -16 + sin(_t * 2.5) * 1.5)).round()   # the little guardian turtle
	var fr := int(_t * 4.0) % 2
	var flip: bool = player.facing < 0
	var dst := Rect2(g - Vector2(8, 7), Vector2(16, 14))
	if flip:
		dst = Rect2(g + Vector2(8, -7), Vector2(-16, 14))
	draw_texture_rect_region(_tex_turtle, dst, Rect2(fr * 16, 0, 16, 14))
