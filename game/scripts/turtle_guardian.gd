extends Node2D
## Verdant set (full Verdant armour): the Turtle Guardian. A small spectral turtle hovers above
## you and nips anything that comes close (BITE damage every BITE_CD s within BITE_R px). When
## you are hit while it is ready, it becomes a great green turtle-shell shield (turtle_shield.png,
## 32 angles, 52 px across - art/items/colossus_items.py) on the side the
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
			var side := d.dot(_shield_dir.orthogonal())
			if absf(side) < 28.0 and d.dot(_shield_dir) < 16.0 and d.dot(_shield_dir) > -8.0:
				cr.global_position = c + _shield_dir * 16.0 + _shield_dir.orthogonal() * side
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
