extends Node2D
## Giant Hermit Crab (fauna.py giant_hermit, ai "giant_hermit"; Rocky Reef sand, after the Dark
## Goliath). A heavy floor walker in a barnacled conch. Frames: 0-3 walk, 4 claw raised, 5 claw
## snapped, 6 in its shell.
##   wander   ambles about its patch of sand
##   stalk    notices you within def.notice px (Game.lure_k) and walks at you
##   claw     in reach: raises its crusher claw (WIND s, the tell), then snaps (claw_damage,
##            heavy knockback) and rests
##   shell    after taking SHELL_AT of its health in a short spell (or at random after a snap) it
##            pulls into the shell for SHELL_TIME s: only def.shell_k of any damage gets through
##   roll     then bursts out of hiding rolling along the floor at you (roll_damage on contact),
##            and pops back out of the shell at the end
## It never leaves the floor (_floor_below, like the Crabulet knight); gravity pulls it down ledges.

const WIND := 0.55
const SNAP := 0.3
const REST := 0.9
const SHELL_TIME := 2.4
const SHELL_AT := 0.12               # share of max health taken within HURT_WINDOW s that sends it into the shell
const HURT_WINDOW := 2.0
const ROLL_TIME := 1.6
const ROLL_SPEED := 150.0
const G := 620.0
const SINK := 2.0

var world: Node2D
var player: Node2D
var def: Dictionary
var sprite: Sprite2D
var hp := 900.0
var dead := false
var vel := Vector2.ZERO
var mode := "wander"
var _mt := 0.0
var _face := 1.0
var _goal_x := 0.0
var _hurt_recent: Array = []          # [time, amount]
var _hit_done := false
var _flash := 0.0
var _hp_show := 0.0
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var HALF := 16.0
var _air := true


func setup(w: Node2D, d: Dictionary, at: Vector2, seed_v: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_v
	hp = float(d.get("hp", 900))
	add_to_group("creatures")
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	sprite.hframes = int(d.get("frames", 7))
	add_child(sprite)
	HALF = sprite.texture.get_height() / 2.0 - SINK
	position = at
	_goal_x = at.x


func hit_radius() -> float:
	return 18.0


func aggressive() -> bool:
	return true


func _floor_below(x: float, y: float, max_tiles: int) -> float:
	var T: float = world.TILE
	var cx := int(floor(x / T))
	var cy := int(floor(y / T))
	for k in max_tiles:
		var c := Vector2i(cx, cy + k)
		if world.solid.has(c):
			var top := float(c.y) * T
			if int(world.shape.get(c, 0)) == 0:
				return top
			for py in int(T):
				if world.point_solid(Vector2(x, top + py + 0.5)):
					return top + py
			return top + T
	return NAN


func _go(m: String) -> void:
	mode = m
	_mt = 0.0
	_hit_done = false


func _process(delta: float) -> void:
	if dead:
		return
	delta = minf(delta, 0.05)
	_t += delta
	_mt += delta
	_flash = maxf(0.0, _flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	var pp: Vector2 = player.global_position
	var dx := pp.x - global_position.x
	var dist := global_position.distance_to(pp)
	var notice := float(def.get("notice", 130)) * Game.lure_k()
	var want := 0.0
	match mode:
		"wander":
			if absf(_goal_x - global_position.x) < 6.0 or _mt > 5.0:
				_goal_x = global_position.x + _rng.randf_range(-60, 60)
				_mt = 0.0
			want = signf(_goal_x - global_position.x) * float(def.get("speed", 24)) * 0.5
			if dist < notice and Game.lure_k() > 0.0:
				_go("stalk")
		"stalk":
			_face = signf(dx) if absf(dx) > 2.0 else _face
			want = _face * float(def.get("speed", 24))
			if dist < float(def.get("reach", 26)) + 10.0 and absf(pp.y - global_position.y) < 28.0:
				_go("wind")
			elif dist > notice * 1.8:
				_go("wander")
		"wind":                                              # the tell: crusher raised
			if _mt >= WIND:
				_go("snap")
		"snap":
			if not _hit_done:
				_hit_done = true
				var tip := global_position + Vector2(_face * 24.0, 4.0)
				if tip.distance_to(pp) < float(def.get("reach", 26)):
					world.hurt_player(float(def.get("claw_damage", 40)), global_position, self)
					player.velocity += Vector2(_face * 180.0, -60.0)
				world.dust.puff(tip, Vector2(_face * 20.0, 0), Color(0.9, 0.8, 0.7), 4)
			if _mt >= SNAP:
				_go("rest")
		"rest":
			if _mt >= REST:
				if _rng.randf() < 0.2:
					_go("shell")
				else:
					_go("stalk")
		"shell":
			if _mt >= SHELL_TIME:
				_face = signf(dx) if absf(dx) > 2.0 else _face
				_go("roll")
		"roll":                                              # rolls along the floor at you, shelled
			want = _face * ROLL_SPEED
			if not _hit_done and dist < 22.0:
				_hit_done = true
				world.hurt_player(float(def.get("roll_damage", 30)), global_position, self)
				player.velocity += Vector2(_face * 200.0, -80.0)
			if _mt >= ROLL_TIME:
				_go("rest")
	vel.x = move_toward(vel.x, want, (900.0 if mode == "roll" else 220.0) * delta)
	if mode in ["wind", "snap", "shell"]:
		vel.x = move_toward(vel.x, 0.0, 600.0 * delta)
	_move(delta)
	_animate()
	if def.has("contact_damage") and mode != "roll" and dist < 16.0:
		world.hurt_player(float(def.contact_damage), global_position, self)
	queue_redraw()


func _move(delta: float) -> void:
	var T: float = world.TILE
	var nx := global_position.x + vel.x * delta
	var side := nx + signf(vel.x) * 18.0           # checked near the top of the shell: it climbs steps up to ~2 blocks
	if vel.x != 0.0 and world.solid.has(Vector2i(int(floor(side / T)), int(floor((global_position.y - HALF + 6.0) / T)))):
		nx = global_position.x                               # a wall: stop (rolling: bounce back)
		if mode == "roll":
			_face = -_face
			world._shake = maxf(world._shake, 0.15)
		vel.x = 0.0
	global_position.x = nx
	var fy := _floor_below(global_position.x, global_position.y - HALF, 4)
	if is_nan(fy) or global_position.y < fy - HALF - 1.0:
		vel.y = minf(vel.y + G * delta, 300.0)
		global_position.y += vel.y * delta
		var fy2 := _floor_below(global_position.x, global_position.y - HALF, 3)
		if not is_nan(fy2) and global_position.y >= fy2 - HALF:
			global_position.y = fy2 - HALF
			vel.y = 0.0
	else:
		vel.y = 0.0
		global_position.y = move_toward(global_position.y, fy - HALF, 120.0 * delta)


func _animate() -> void:
	match mode:
		"wind": sprite.frame = 4
		"snap": sprite.frame = 5
		"shell", "roll": sprite.frame = 6
		_: sprite.frame = int(_t * float(def.get("fps", 6))) % 4 if absf(vel.x) > 2.0 else 0
	if mode == "roll":                                        # the shell rocks as it tumbles
		sprite.offset = Vector2(0, -absf(sin(_mt * 14.0)) * 2.0).round()
	elif mode == "shell":
		sprite.offset = Vector2(roundf(sin(_t * 30.0) * 0.6), 0)
	else:
		sprite.offset = Vector2.ZERO
	if mode in ["stalk", "wind", "snap", "rest", "roll"] or absf(vel.x) > 2.0:
		var f := _face if mode != "wander" else signf(vel.x)
		if f != 0.0:
			sprite.flip_h = f < 0.0
	sprite.modulate = Color(2.0, 2.0, 2.0) if _flash > 0.0 else Color.WHITE


func _draw() -> void:
	if _hp_show > 0.0 and hp < float(def.hp):
		var w := 24.0
		var y := -HALF - 8.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, y, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


func hurt(amount: float, from: Vector2, _knock: float) -> bool:
	if dead:
		return false
	var shelled := mode in ["shell", "roll"]
	if shelled:
		amount = maxf(1.0, roundf(amount * float(def.get("shell_k", 0.1))))
	hp -= amount
	_flash = 0.08
	_hp_show = 4.0
	Game.dealt(amount)
	Game.popup.emit(global_position + Vector2(0, -HALF - 6), str(int(amount)),
			Color(0.7, 0.7, 0.65) if shelled else Color(1, 0.85, 0.3))
	world.dust.puff(global_position, Vector2.ZERO, Color(0.9, 0.95, 1.0), 4)
	if hp <= 0.0:
		dead = true
		world.creature_died(self)
		return true
	if mode == "wander":
		_go("stalk")
	var now := _t
	_hurt_recent.append([now, amount])
	_hurt_recent = _hurt_recent.filter(func(e): return now - float(e[0]) < HURT_WINDOW)
	var sum := 0.0
	for e in _hurt_recent:
		sum += float(e[1])
	if not shelled and mode != "snap" and sum >= float(def.hp) * SHELL_AT:
		_hurt_recent.clear()
		_go("shell")                                         # too much at once: into the shell
	return false
