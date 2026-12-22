extends Node2D
## Crab Knight: King Crabnaut's guard (art/creatures/crab_boss.py, sheet knight_<colour>.png:
## 0-1 walk, 2 jump, 3 digging out, 4-5 claw hook; drawn like the reef crabs). Digs up out of the floor (only shown
## above it), then stays on the floor: scuttles toward you and hops at you. Each has a `style`
## (scuttler: fast, rarely hops; hopper: slow, hops often; charger: flanks, then runs straight in)
## and a side it comes at you from; they keep apart from each other and the king (`_spread`).
## `_failsafe` brings a lost or stuck knight back up out of the floor near the king.
## Close to you it swings a claw: cocked back (WIND s), then hooked out (contact_damage if
## you're within HOOK_REACH on that side). Also hurts on contact.

const G := 620.0
var def: Dictionary
var world: Node2D
var player: Node2D
var colour := "purple"
var bounds := Rect2()
var hp := 120.0
var vel := Vector2.ZERO
var state := "emerge"
var sprite: Sprite2D
var clip: Node2D
var _st := 0.0
var _t := 0.0
var _jump := 2.0
var _flash := 0.0
var _floor := 0.0
var _rng := RandomNumberGenerator.new()
var _glow: Sprite2D
const HALF := 18.0                 # body centre above the floor (sprite half height)
const STYLES := {                  # speed x, hop interval (s): every knight fights a little differently
	"scuttler": [1.35, Vector2(3.5, 6.0)],
	"hopper": [0.85, Vector2(0.9, 1.6)],
	"charger": [1.1, Vector2(2.0, 3.2)],
}
var king: Node2D                   # the boss (set when he calls them)
var style := ""
var _side := 1.0
var _offset := 30.0
var _think := 0.0
var _speed_k := 1.0
var _hop_every := Vector2(2.0, 3.0)
var _stuck := 0.0
var _atk_cd := 0.6
var _face := 1.0
const WIND := 0.3                  # claw hook attack: cocked back (frame 4), then hooked out (frame 5)
const HOOK := 0.25
const HOOK_REACH := 34.0
const LEAP_MAX := 270.0            # leap speed cap (~7 blocks up): a knight jumps up at you swimming above it
const LEAP_NEAR := 80.0            # sideways px you must be within for a leap
var _leap_cd := 1.0
var _air_hook := false             # this jump's claw swipe is still to come


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	add_to_group("creatures")
	z_index = 2
	clip = Node2D.new()
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.draw.connect(_draw_clip)
	add_child(clip)
	sprite = Sprite2D.new()
	sprite.texture = load("res://%s%s.png" % [d.sheet, colour])
	sprite.hframes = int(d.sheet_frames)
	clip.add_child(sprite)
	var gp := "res://%s%s_glow.png" % [d.sheet, colour]
	if ResourceLoader.exists(gp):                              # glowing eyes
		var g := Sprite2D.new()
		g.texture = load(gp)
		g.hframes = sprite.hframes
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = m
		sprite.add_child(g)
		_glow = g
	add_to_group("crab_knights")
	_floor = pos.y
	position = Vector2(pos.x, pos.y + HALF + 4.0)              # starts under the floor
	if style == "":
		style = STYLES.keys()[_rng.randi() % STYLES.size()]
	_speed_k = float(STYLES[style][0])
	_hop_every = STYLES[style][1]
	_jump = _rng.randf_range(_hop_every.x, _hop_every.y)
	_side = 1.0 if _rng.randf() < 0.5 else -1.0
	_offset = _rng.randf_range(18.0, 64.0)
	Game.encounter(def)


func _surface(x: float, from_y: float, dir: float) -> float:
	var cx := int(floor(x / world.TILE))
	var cy := int(floor(from_y / world.TILE))
	for k in 70:
		var c := Vector2i(cx, cy + int(dir) * k)
		if world.boss_solid(c):
			return float(c.y * world.TILE) if dir > 0.0 else float((c.y + 1) * world.TILE)
	return NAN


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	_st += delta
	_flash = maxf(0.0, _flash - delta)
	match state:
		"emerge":
			position.y = lerpf(_floor + HALF + 4.0, _floor - HALF, smoothstep(0.0, 1.0, _st / 0.9))
			position.x += _rng.randf_range(-0.6, 0.6)
			if _rng.randf() < 0.5:
				world.dust.puff(Vector2(position.x + _rng.randf_range(-12, 12), _floor), Vector2(_rng.randf_range(-14, 14), -12),
						Color(0.6, 0.5, 0.42), 2)
			sprite.frame = 3
			if _st >= 1.0:
				state = "walk"
				_st = 0.0
		"walk":
			_walk(delta)
		"air":
			_air(delta)
		"attack":
			_attack(delta)
	_failsafe()
	if _glow:
		_glow.frame = sprite.frame
		_glow.flip_h = sprite.flip_h
	sprite.modulate = Color(2.2, 2.2, 2.2) if _flash > 0.0 else Color(1, 1, 1)
	clip.queue_redraw()
	if state != "emerge" and player.global_position.distance_to(global_position) < 16.0:
		world.hurt_player(float(def.contact_damage), global_position, self)


## Keeps its distance from the other knights and from the king, so they never stack.
func _spread() -> float:
	var push := 0.0
	for k in get_tree().get_nodes_in_group("crab_knights"):
		if k == self:
			continue
		var d: float = position.x - (k as Node2D).position.x
		if absf(d) < 40.0 and absf(position.y - (k as Node2D).position.y) < 40.0:
			push += (signf(d) if d != 0.0 else (1.0 if get_instance_id() > k.get_instance_id() else -1.0)) * (40.0 - absf(d)) * 12.0
	if is_instance_valid(king):
		var d2: float = position.x - king.position.x
		if absf(d2) < 46.0 and absf(position.y - king.position.y) < 50.0:
			push += (signf(d2) if d2 != 0.0 else 1.0) * (46.0 - absf(d2)) * 12.0
	return push


func _walk(delta: float) -> void:
	_jump -= delta
	_think -= delta
	var pp: Vector2 = player.global_position
	if _think <= 0.0:                                          # each knight comes at you from its own side
		_think = _rng.randf_range(1.2, 2.4)
		_side = -_side if _rng.randf() < 0.35 else _side
	var goal := pp.x + _side * _offset
	if style == "charger" and absf(pp.x - position.x) < 90.0:
		goal = pp.x                                            # chargers go straight in once close
	var dx := goal - position.x
	var spd := float(def.speed) * _speed_k
	var want := signf(dx) * spd if absf(dx) > 6.0 else 0.0
	want = clampf(want + _spread(), -spd * 2.2, spd * 2.2)
	vel.x = move_toward(vel.x, want, 320.0 * delta)
	position.x = clampf(position.x + vel.x * delta, bounds.position.x, bounds.end.x) if bounds.size.x > 0.0 else position.x + vel.x * delta
	var s := _surface(position.x, position.y - HALF, 1.0)
	if not is_nan(s):
		position.y = move_toward(position.y, s - HALF, 90.0 * delta)
	sprite.frame = int(_t * (10.0 if absf(vel.x) > spd * 0.8 else 7.0)) % 2 if absf(vel.x) > 3.0 else 0
	sprite.flip_h = vel.x < -3.0
	_atk_cd -= delta
	if _atk_cd <= 0.0 and absf(pp.x - position.x) < HOOK_REACH + 6.0 and absf(pp.y - position.y) < 28.0:
		_face = signf(pp.x - position.x) if pp.x != position.x else 1.0
		state = "attack"                                       # close: swing a claw at you
		_st = 0.0
		return
	_leap_cd -= delta
	var above := position.y - pp.y
	if _leap_cd <= 0.0 and above > 24.0 and absf(pp.x - position.x) < LEAP_NEAR:
		_leap_cd = _rng.randf_range(1.2, 2.2)                  # you're over it: leap up to your height
		_jump = maxf(_jump, 0.6)
		var vy := minf(sqrt(2.0 * G * (above + 10.0)), LEAP_MAX)
		vel = Vector2(clampf((pp.x - position.x) * 2.0, -110.0, 110.0), -vy)
		_air_hook = true
		state = "air"
		_st = 0.0
		return
	if _jump <= 0.0:                                           # hop at you
		_jump = _rng.randf_range(_hop_every.x, _hop_every.y)
		var px := pp.x - position.x
		vel = Vector2(clampf(px * 1.4, -130.0, 130.0), -_rng.randf_range(150.0, 200.0))
		_air_hook = true
		state = "air"
		_st = 0.0


func _air(delta: float) -> void:
	vel.y += G * delta
	var nx := position.x + vel.x * delta
	if bounds.size.x > 0.0 and (nx < bounds.position.x or nx > bounds.end.x):
		vel.x = 0.0
		nx = clampf(nx, bounds.position.x, bounds.end.x)
	if world.boss_solid(Vector2i(int(floor(nx / world.TILE)), int(floor(position.y / world.TILE)))):
		vel.x = 0.0                                            # hopped into a wall: drop straight down
		nx = position.x
	position.x = nx
	if vel.y < 0.0 and world.boss_solid(Vector2i(int(floor(position.x / world.TILE)), int(floor((position.y - HALF + vel.y * delta) / world.TILE)))):
		vel.y = 0.0                                            # bumped its head
	position.y += vel.y * delta
	sprite.frame = 2
	var d: Vector2 = player.global_position - position
	if _air_hook and absf(d.x) < HOOK_REACH - 6.0 and absf(d.y) < 22.0:
		_air_hook = false                                      # mid-jump claw swipe, once per jump
		_face = signf(d.x) if d.x != 0.0 else _face
		sprite.flip_h = _face < 0.0
		world.hurt_player(float(def.contact_damage), global_position, self)
		world.dust.puff(position + Vector2(_face * 22.0, 2.0), Vector2(_face * 10.0, -4.0), Color(0.75, 0.72, 0.68), 2)
	if not _air_hook and _st < 0.9:
		sprite.frame = 5                                       # the claw stays hooked out a moment
	var s := _surface(position.x, position.y - HALF, 1.0)
	if not is_nan(s) and position.y >= s - HALF and vel.y > 0.0:
		position.y = s - HALF
		vel = Vector2.ZERO
		state = "walk"
		_st = 0.0
		world.dust.puff(position + Vector2(0, HALF), Vector2(0, -6.0), Color(0.7, 0.66, 0.6), 3)


func _attack(delta: float) -> void:
	vel.x = move_toward(vel.x, 0.0, 400.0 * delta)
	position.x += vel.x * delta
	sprite.flip_h = _face < 0.0
	if _st < WIND:
		sprite.frame = 4
		return
	if sprite.frame != 5:                                      # the hook lands
		sprite.frame = 5
		var d: Vector2 = player.global_position - position
		if d.x * _face > -6.0 and absf(d.x) < HOOK_REACH and absf(d.y) < 26.0:
			world.hurt_player(float(def.contact_damage), global_position, self)
		world.dust.puff(position + Vector2(_face * 22.0, 2.0), Vector2(_face * 10.0, -4.0), Color(0.75, 0.72, 0.68), 2)
	if _st >= WIND + HOOK:
		_atk_cd = _rng.randf_range(0.9, 1.5)
		state = "walk"
		_st = 0.0


## Never lost: a knight stuck in rock, in the air too long, or out of the arena digs back up
## out of the floor near the king (he stays shut in his shell until every knight is dead).
func _failsafe() -> void:
	var lost := false
	if state == "air" and _st > 2.5:
		lost = true
	if bounds.size.x > 0.0 and (position.x < bounds.position.x - 24.0 or position.x > bounds.end.x + 24.0):
		lost = true
	if state != "emerge" and world.boss_solid(Vector2i(int(floor(position.x / world.TILE)), int(floor(position.y / world.TILE)))):   # (rising out of the floor is meant to start inside it)
		_stuck += get_process_delta_time()
		lost = lost or _stuck > 0.6
	else:
		_stuck = 0.0
	if is_instance_valid(king) and position.distance_to(king.position) > 520.0:
		lost = true
	if not lost or not is_instance_valid(king):
		return
	var x: float = clampf(king.position.x + _side * _rng.randf_range(60.0, 110.0), bounds.position.x, bounds.end.x)
	var fy := _surface(x, king.position.y - 10.0, 1.0)
	if is_nan(fy):
		return
	_floor = fy
	position = Vector2(x, fy + HALF + 4.0)
	vel = Vector2.ZERO
	_stuck = 0.0
	state = "emerge"
	_st = 0.0


func _draw_clip() -> void:
	if state == "emerge":                                      # only what's above the floor shows
		clip.draw_rect(Rect2(-40, _floor - position.y - 80.0, 80, 80), Color.WHITE)
	else:
		clip.draw_rect(Rect2(-50, -50, 100, 100), Color.WHITE)


func hit_radius() -> float:
	return 15.0


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	if state == "emerge" and _st < 0.5:
		return false
	hp -= amount
	_flash = 0.08
	Game.dealt(amount)                         # DPS Meter
	Game.popup.emit(global_position + Vector2(0, -14), str(int(amount)), Color(1, 0.85, 0.3))
	if state == "walk":
		vel.x += signf(global_position.x - from.x) * knock * 0.3
	if hp <= 0.0:
		crumble()
		return true
	return false


## Bursts into pieces and is gone (killed, or the king's shell failsafe).
func crumble() -> void:
	if true:
		var t := Sprite2D.new()
		var at := AtlasTexture.new()
		at.atlas = sprite.texture
		var fw := sprite.texture.get_width() / float(sprite.hframes)
		at.region = Rect2(sprite.frame * fw, 0, fw, sprite.texture.get_height())
		t.texture = at
		t.flip_v = sprite.flip_v
		world.creature_root.add_child(t)
		t.global_position = global_position
		world.shatter_sprite(t, 18)
		t.queue_free()
		world.creature_killed(self)
		queue_free()
