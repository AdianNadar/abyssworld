extends Sprite2D
## A swimming ally (minion) from an accessory's `ally`. Idle, it roams round you; it goes for
## whatever you last hit (world.player_focus), else the nearest hostile within GUARD px of you,
## else a Training Dummy. Hits test the target's real body (world._hit_body), so big creatures
## are hit at their edge, not only at their centre. Each kind fights its own way (KINDS):
##   ghost_fish    Ghost Charmer: a translucent ghost fish. Fast strafing passes: it darts
##                 straight THROUGH the target from a new angle each time (hitting it on the way)
##                 and loops back round for the next pass - many quick, light hits. Passes
##                 through rock.
##   dark_grouper  Grouper Egg: a heavy dark grouper. It holds between you and the threat, then
##                 gapes (sucking small creatures toward its mouth), lunges and gulps - a big
##                 bite (GULP_K x damage) with heavy knockback - and rests before the next one.
##   baby_narwhal  Baby Narwhal: lines up at a run-up spot off to the side, aims ahead of a moving
##                 target and charges tusk-first right through it (and anything else in the
##                 line, once each per charge), overshoots, swings round and lines up again.
## The Crabulet's Crab Knight walks instead (crab_ally.gd).

var world: Node2D
var kind := "ghost_fish"
var dmg := 10.0
var vel := Vector2.ZERO
var t := 0.0
var frames := 1
var target: Node2D = null
var _cd := 0.0                         # until the next attack may start
var _mode := ""                        # current attack phase ("" = closing in / idle)
var _mt := 0.0                         # time in that phase
var _dir := Vector2.RIGHT              # a pass / lunge / charge line
var _struck: Array = []                # hit during this pass / charge
var _roam := Vector2(-12, -10)
var _roam_t := 0.0
var _seed := randf() * TAU
var speed := 150.0
var fps := 8.0
var puff := Color(0.85, 1.0, 1.0)
const GUARD := 130.0                   # goes for hostiles this close to you
const KINDS := {
	"ghost_fish": {"creature": "ghostfish", "ghost": true, "speed": 165.0, "fps": 8.0},
	"dark_grouper": {"file": "res://assets/creatures/dark_grouper_ally.png", "frames": 4, "ghost": false,
			"speed": 120.0, "fps": 5.0, "puff": Color(0.35, 0.3, 0.45)},
	"baby_narwhal": {"file": "res://assets/creatures/baby_narwhal_ally.png", "frames": 8, "ghost": false,
			"speed": 140.0, "fps": 9.0, "puff": Color(0.85, 0.95, 1.0)},
}
# ghost fish
const PASS_K := 2.0                    # pass speed (x speed)
const PASS_OVER := 34.0                # px it carries on past the target's far edge
const PASS_REST := 0.3
# grouper
const GAPE := 0.4
const LUNGE := 0.22
const LUNGE_SPEED := 340.0
const GULP_K := 1.6
const GULP_REST := 1.3
const SUCK_R := 46.0
# narwhal
const RUNUP := 62.0                    # px back from the target's edge it lines up at
const CHARGE_K := 2.9
const CHARGE_OVER := 70.0              # px past the target's far edge
const CHARGE_REST := 0.55
const TUSK := 24.0


func setup(w: Node2D, damage: float, k_name := "ghost_fish") -> void:
	world = w
	dmg = damage
	kind = k_name if KINDS.has(k_name) else "ghost_fish"
	var k: Dictionary = KINDS[kind]
	speed = float(k.speed)
	fps = float(k.fps)
	puff = k.get("puff", puff)
	if k.has("file"):
		texture = load(str(k.file))
		frames = int(k.frames)
		hframes = frames
	else:
		var d: Dictionary = Game.creatures.get(str(k.creature), {})
		if d.has("tex"):
			texture = d.tex
			frames = int(d.get("frames", 1))
			hframes = frames
	position = w.player.global_position + Vector2(-12, -10)
	if k.ghost:
		modulate = Color(0.8, 1.0, 1.0, 0.7)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	z_index = 2


func _hostile(c) -> bool:
	if not is_instance_valid(c):
		return false
	if not c.is_in_group("creatures") or not "def" in c or c.is_in_group("npcs"):
		return false
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


func _valid(c) -> bool:
	return c != null and is_instance_valid(c) and not c.is_queued_for_deletion() and c.get("dead") != true


func _rad(c) -> float:
	return float(c.hit_radius()) if c.has_method("hit_radius") else 8.0


func _vel_of(c) -> Vector2:
	for v in ["velocity", "vel", "_vel"]:
		if v in c and c.get(v) is Vector2:
			return c.get(v)
	return Vector2.ZERO


func _hit(c, k := 1.0, knock := 60.0) -> void:
	c.hurt(maxf(1.0, roundf(dmg * k * Game.damage_mult())), position, knock)


func _pick_target(p: Vector2) -> void:
	var focus: Node2D = world.player_focus(GUARD * 2.0)
	if focus and focus != target and _mode == "":
		target = focus                                       # whatever you're hitting, it goes for too
	if not _valid(target) or not (target.is_in_group("creatures") or target.has_method("is_dummy")) \
			or target.global_position.distance_to(p) > GUARD * 1.7:
		target = null
		var bd := GUARD
		for c in Game.live_creatures():
			if _hostile(c) and c.global_position.distance_to(p) < bd:
				bd = c.global_position.distance_to(p)
				target = c
		if target == null:                                   # nothing hostile: practise on a Training Dummy
			for c in get_tree().get_nodes_in_group("props"):
				if c.has_method("is_dummy") and c.global_position.distance_to(p) < bd:
					bd = c.global_position.distance_to(p)
					target = c


func _physics_process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	_cd -= delta
	_mt += delta
	var p: Vector2 = world.player.global_position
	_pick_target(p)
	if position.distance_to(p) > 420.0:                      # left far behind: back by your side
		position = p + Vector2(-world.player.facing * 14.0, -10)
		vel = Vector2.ZERO
		_mode = ""
	var anim := 1.0
	if target == null:
		_mode = ""
		_idle(p, delta)
	else:
		match kind:
			"ghost_fish": anim = _ghost(delta)
			"dark_grouper": anim = _grouper(p, delta)
			"baby_narwhal": anim = _narwhal(delta)
	frame = int(t * fps * anim) % maxi(1, frames)
	if absf(vel.x) > 4.0:
		flip_h = vel.x < 0.0


func _idle(p: Vector2, delta: float) -> void:
	_roam_t -= delta
	if _roam_t <= 0.0:                                       # pick a new spot round you now and then
		_roam_t = randf_range(1.2, 3.0)
		_roam = Vector2.from_angle(randf_range(-PI, 0.2) if randf() < 0.75 else randf() * TAU) * randf_range(14.0, 34.0)
	var goal := p + _roam + Vector2(cos(t * 1.7 + _seed) * 5.0, sin(t * 2.3 + _seed) * 4.0)
	var want: Vector2 = (goal - position).limit_length(speed) + world.ally_push(self, 16.0) * 6.0
	_steer(want * 2.0, 4.0, delta)


func _steer(want: Vector2, k: float, delta: float) -> void:
	vel = vel.lerp(want, 1.0 - exp(-k * delta)).limit_length(maxf(speed, want.length()))
	position += vel * delta


## Hits every hostile whose body the segment a-b touches, once each (tracked in _struck).
func _sweep(a: Vector2, b: Vector2, pad: float, k: float, knock: float) -> int:
	var n := 0
	for c in world.targets():
		if c in _struck or not _valid(c) or not (_hostile(c) or c.has_method("is_dummy")):
			continue
		if c.global_position.distance_to(b) > 90.0:
			continue
		if world._hit_body(c, a, b, pad):
			_struck.append(c)
			_hit(c, k, knock)
			world.dust.puff(b, (b - a).normalized() * 20.0, puff, 4)
			n += 1
	return n


# ------------------------------------------------------------------ ghost fish: strafing passes
func _ghost(delta: float) -> float:
	var tc: Vector2 = target.global_position
	if _mode == "pass":
		var a := position
		position += _dir * speed * PASS_K * delta
		vel = _dir * speed * PASS_K
		_sweep(a, position, 3.0, 1.0, 40.0)
		if _mt > 0.12 and (position - tc).dot(_dir) > _rad(target) + PASS_OVER or _mt > 1.2:
			_mode = ""
			_cd = PASS_REST
		return 2.2
	# looping back round: steer at a point beside the target, turning in a wide arc
	var side := Vector2.from_angle(t * 2.0 + _seed) * (_rad(target) + 18.0)
	var want := (tc + side - position).normalized() * speed * 1.3
	_steer(want, 3.0, delta)
	var dist := position.distance_to(tc)
	if _cd <= 0.0 and dist < _rad(target) + 70.0 and dist > _rad(target) + 10.0:
		_mode = "pass"                                       # dart straight through it
		_mt = 0.0
		_dir = (tc - position).normalized().rotated(randf_range(-0.2, 0.2))
		_struck.clear()
		world.dust.puff(position, -_dir * 20.0, puff, 2)
	return 1.4


# ------------------------------------------------------------------ dark grouper: gape, lunge, gulp
func _grouper(p: Vector2, delta: float) -> float:
	var tc: Vector2 = target.global_position
	var r := _rad(target)
	match _mode:
		"gape":                                              # mouth open, drawing water in
			vel = vel.lerp(Vector2.ZERO, 1.0 - exp(-6.0 * delta))
			position += vel * delta + Vector2(randf_range(-0.4, 0.4), randf_range(-0.4, 0.4))
			_dir = (tc - position).normalized()
			flip_h = _dir.x < 0.0
			for c in Game.live_creatures():                 # small fish are pulled toward the mouth
				if _hostile(c) and _rad(c) < 10.0 and c.global_position.distance_to(position) < SUCK_R + r:
					c.global_position += (position - c.global_position).normalized() * 60.0 * delta
			if randf() < delta * 14.0:
				world.dust.puff(position + _dir * 30.0, -_dir * 40.0, puff, 1)
			if _mt >= GAPE:
				_mode = "lunge"
				_mt = 0.0
				_struck.clear()
			return 0.4
		"lunge":
			var a := position + _dir * 8.0
			position += _dir * LUNGE_SPEED * delta
			vel = _dir * LUNGE_SPEED
			var mouth := position + _dir * 12.0
			if _sweep(a, mouth, 5.0, GULP_K, 160.0) > 0:
				world._shake = maxf(world._shake, 0.15)
				_end_gulp()
			elif _mt >= LUNGE:
				_end_gulp()
			return 2.0
	# closing in: hold on the side of the target toward you (it guards you), then set up the gape
	var from_you := (tc - p)
	var guard := tc - from_you.normalized() * (r + 30.0) if from_you.length() > 1.0 else tc + Vector2(-30, 0)
	_steer((guard - position).limit_length(speed) * 2.2, 3.5, delta)
	if _cd <= 0.0 and position.distance_to(tc) < r + 52.0:
		_mode = "gape"
		_mt = 0.0
	return 1.0


func _end_gulp() -> void:
	_mode = ""
	_mt = 0.0
	_cd = GULP_REST
	vel *= 0.3


# ------------------------------------------------------------------ baby narwhal: run-up and charge
func _narwhal(delta: float) -> float:
	var tc: Vector2 = target.global_position
	var r := _rad(target)
	if _mode == "charge":
		var a := position
		position += _dir * speed * CHARGE_K * delta
		vel = _dir * speed * CHARGE_K
		flip_h = _dir.x < 0.0
		_sweep(a, position + _dir * TUSK, 3.0, 1.0, 130.0)
		if (position - tc).dot(_dir) > r + CHARGE_OVER or _mt > 1.1:
			_mode = ""
			_mt = 0.0
			_cd = CHARGE_REST
			vel *= 0.5
		if randf() < delta * 30.0:
			world.dust.puff(position - _dir * 10.0, -_dir * 15.0, puff, 1)
		return 2.5
	# run-up: a spot back along its approach (kept off to the side it is already on)
	var away := (position - tc)
	if away.length() < 1.0:
		away = Vector2(-1, 0)
	var spot := tc + away.normalized() * (r + RUNUP)
	_steer((spot - position).limit_length(speed * 1.2) * 2.5, 4.0, delta)
	var ready := position.distance_to(spot) < 16.0 or (_mt > 1.2 and position.distance_to(tc) < r + RUNUP + 40.0)
	if _cd <= 0.0 and ready:
		var lead := tc + _vel_of(target) * (position.distance_to(tc) / (speed * CHARGE_K))
		_mode = "charge"
		_mt = 0.0
		_dir = (lead - position).normalized()
		_struck.clear()
		world.dust.puff(position - _dir * 6.0, -_dir * 30.0, puff, 3)
	elif _cd > 0.0:
		_mt = 0.0
	return 1.2
