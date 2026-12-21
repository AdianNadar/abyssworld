extends Node2D
## A cast net (interact._use_net -> world.tanks; art aquarium_art.py `net_cast[_steel]`, 8 frames of
## 40 x 32: 0 bundled, 1-4 flaring open, 5-7 drawn shut). One net in the water at a time
## (tanks.net_out). Stages:
##   fly    leaves the hand bundled and flares open on its line toward where you aimed (no further
##          than the net's `range`); aim assist bends the cast onto a catchable creature near the
##          cursor. It catches anything its open mouth (CATCH_MIN..CATCH_MAX px, growing as it opens)
##          sweeps over, if tanks.can_catch allows (else a popup says why).
##   sink   at the end of its cast (or on rock) it settles for SINK s, still catching.
##   close  caught: the hem draws shut round the creature (held still) - then tanks.take hauls it
##          back along the line to your hand.
##   reel   missed: pulled back to your hand, folding up.
## The hand line is drawn pixel by pixel (tanks.pixel_rope).

const SPEED := 270.0
const SINK := 0.45
const SINK_SPEED := 22.0
const CLOSE := 0.16
const REEL_SPEED := 420.0
const CATCH_MIN := 4.0
const CATCH_MAX := 15.0
const ASSIST := 26.0                      # px round the cursor the cast bends onto a catchable creature
const FW := 40.0
const FH := 32.0
const CENTRE := Vector2(20, 15)           # the open net's middle in a frame
const APEX := Vector2(20, 4)              # where the hand line ties on

var world: Node2D
var def: Dictionary
var vel := Vector2.ZERO
var start := Vector2.ZERO
var reach := 80.0
var stage := "fly"
var _t := 0.0
var _st := 0.0
var _spr: Sprite2D
var _caught: Node2D = null
var _rope_col := Color(0.52, 0.4, 0.25)
var _tried := {}                          # creatures already refused (one popup each)


func setup(w: Node2D, d: Dictionary, from: Vector2, to: Vector2) -> void:
	world = w
	def = d
	position = from
	start = from
	reach = float(d.get("range", 80))
	var best = null
	var bd := ASSIST
	for c in Game.live_creatures():                     # aim assist
		var dd: float = c.global_position.distance_to(to)
		if dd < bd and world.tanks.hittable(c) and world.tanks.can_catch(c, def) == "":
			bd = dd
			best = c
	if best != null:
		to = best.global_position
		var v = best.get("vel")
		if v is Vector2:
			to += v * clampf(from.distance_to(to) / SPEED, 0.0, 0.5)
	reach = minf(reach, from.distance_to(to) + 6.0)
	vel = (to - from).normalized() * SPEED if to != from else Vector2(world.player.facing, 0) * SPEED
	_spr = Sprite2D.new()
	_spr.texture = load("res://assets/items/%s.png" % str(d.get("fly", "net_cast")))
	_spr.hframes = 8
	_spr.centered = false
	_spr.offset = -CENTRE
	add_child(_spr)
	z_index = 4
	if str(d.get("bag", "kelp")) != "kelp":
		_rope_col = Color(0.38, 0.41, 0.47)
	world.tanks.net_out = self


func _open_k() -> float:
	match stage:
		"fly":
			return clampf(_t / 0.28, 0.0, 1.0)
		"sink":
			return 1.0
		"reel":
			return clampf(1.0 - _st / 0.2, 0.0, 1.0)
	return 0.0


func _physics_process(delta: float) -> void:
	_t += delta
	_st += delta
	match stage:
		"fly":
			_spr.frame = int(round(_open_k() * 4.0))
			var nxt := position + vel * delta
			if _sweep(position, nxt):
				return
			if world.point_solid(nxt) or nxt.distance_to(start) >= reach:
				_go("sink")
				return
			position = nxt
		"sink":
			_spr.frame = 4
			var nxt := position + Vector2(0, SINK_SPEED) * delta
			if _sweep(position, nxt):
				return
			if not world.point_solid(nxt + Vector2(0, 6)):
				position = nxt
			if _st >= SINK:
				_go("reel")
		"close":
			_spr.frame = 5 + mini(2, int(_st / CLOSE * 3.0))
			if not is_instance_valid(_caught) or _caught.get("dead") == true:
				_go("reel")
				return
			position = _caught.global_position
			if _st >= CLOSE:
				_caught.process_mode = Node.PROCESS_MODE_INHERIT     # tanks.take pauses it properly
				world.tanks.take(_caught, def, position)
				world.dust.puff(position, Vector2.ZERO, Color(0.85, 0.82, 0.6), 6)
				_finish()
		"reel":
			_spr.frame = int(round(_open_k() * 4.0))
			var hand := _hand()
			var to := hand - position
			if to.length() <= REEL_SPEED * delta + 2.0:
				_finish()
				return
			position += to.normalized() * REEL_SPEED * delta
	queue_redraw()


## Sweeps the open mouth from a to b. True if something was netted (stage moves to close).
func _sweep(a: Vector2, b: Vector2) -> bool:
	var rad := lerpf(CATCH_MIN, CATCH_MAX, _open_k())
	for c in Game.live_creatures():
		if c.global_position.distance_to(b) > 70.0 or not world.tanks.hittable(c) or _tried.has(c):
			continue
		if not world._hit_body(c, a, b, rad):
			continue
		var why: String = world.tanks.can_catch(c, def)
		if why == "":
			_caught = c
			c.process_mode = Node.PROCESS_MODE_DISABLED          # held while the net closes
			position = c.global_position
			_go("close")
			return true
		_tried[c] = true
		if why != "x":
			Game.popup.emit(c.global_position + Vector2(0, -14), why, Color(1.0, 0.7, 0.55))
	return false


func _go(s: String) -> void:
	stage = s
	_st = 0.0


func _hand() -> Vector2:
	var p: Node2D = world.player
	return p.global_position + Vector2(p.facing * 4.0, -1.0)


func _finish() -> void:
	if world.tanks.net_out == self:
		world.tanks.net_out = null
	queue_free()


func _exit_tree() -> void:
	if is_instance_valid(_caught) and _caught.process_mode == Node.PROCESS_MODE_DISABLED and not _caught.has_meta("netted"):
		_caught.process_mode = Node.PROCESS_MODE_INHERIT          # never leave a creature frozen
	if world and world.tanks and world.tanks.net_out == self:
		world.tanks.net_out = null


func _draw() -> void:
	var apex := APEX - CENTRE
	var sag := clampf(position.distance_to(_hand()) * 0.12, 2.0, 14.0)
	world.tanks.pixel_rope(self, to_local(_hand()), apex, _rope_col, sag)
