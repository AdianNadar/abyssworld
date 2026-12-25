extends Node2D
## Sea urchin: a timed melee hazard (Rocky Reef).
##
## The spines pulse on a readable cycle:  EXTENDED (long, sway, dangerous)  ->  pull in  ->
## OPENING (short, safe)  ->  a tremble warns  ->  snap back out.  Every spine has a small
## phase lag around the body so the pulse ripples, but the opening is shared and obvious.
##   * Touching extended spines hurts. Swimming into it never damages the urchin.
##   * Melee during the opening does 1.6x damage; during the extended phase it does 0.4x
##     and the spines prick back if you're in reach.
## Seabed urchins sit on rock (spines don't point into the ground); floating ones drift
## slowly in random directions, rising and sinking, steering off terrain.
## At night on the Rocky Reef surface every urchin creeps toward you (CREEP px/s): floating ones
## drift your way, seabed ones inch along the rock. The glowing urchin (glow_tex) shines teal.

const PERIOD := 2.8
const OPEN_FROM := 0.58          # cycle fraction where the spines are fully in
const OPEN_TO := 0.86

var def: Dictionary
var world: Node2D
var player: Node2D
var sprite: Sprite2D
var hp := 10.0
var radius := 4.0
var spike_len := 8.0
var floating := false
var vel := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _angles: PackedFloat32Array
var _lens: PackedFloat32Array
var _spike_col := Color.WHITE
var _tip_col := Color.WHITE
var _dark_col := Color.BLACK
var _drift_to := Vector2.ZERO
var _hurt_flash := 0.0
var _hp_show := 0.0
var _prick_cd := 0.0
var _creep_t := 0.0
const CREEP := 4.0               # px/s toward you at night (Rocky Reef)
const CREEP_RANGE := 220.0


func setup(w: Node2D, d: Dictionary, pos: Vector2, seed_: int) -> void:
	world = w
	player = w.player
	def = d
	_rng.seed = seed_
	hp = float(d.hp)
	radius = float(d.radius)
	spike_len = float(d.spike_len)
	floating = bool(d.get("floating", false))
	_spike_col = Color(d.spike_col)
	_tip_col = Color(d.tip_col)
	_dark_col = _spike_col.darkened(0.6)
	_t = _rng.randf() * PERIOD
	position = pos
	sprite = Sprite2D.new()
	sprite.texture = d.tex
	add_child(sprite)
	if not floating:                                   # settle onto the rock below
		var cy := int(floor(pos.y / world.TILE))
		var cx := int(floor(pos.x / world.TILE))
		for y in range(cy, cy + 6):
			if world.solid.has(Vector2i(cx, y)):
				position.y = y * world.TILE - radius + 1.0
				break
	var n := int(d.spikes) * 2                         # long primary spines between short secondaries
	for i in n:
		var a := TAU * i / n + _rng.randf_range(-0.08, 0.08)
		if not floating and sin(a) > 0.35:             # no spines into the rock underneath
			continue
		_angles.append(a)
		_lens.append(_rng.randf_range(0.85, 1.15) if i % 2 == 0 else _rng.randf_range(0.4, 0.6))
	_drift_to = position
	if d.has("glow_tex"):                              # the glowing urchin
		var g := Sprite2D.new()
		g.texture = d.glow_tex
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		g.material = m
		add_child(g)
		var l := PointLight2D.new()
		l.texture = w._light_tex
		l.texture_scale = 0.4
		l.energy = 0.8
		l.color = Color(str(d.get("glow_light", "#7af0e0")))
		add_child(l)
		_spike_col = _spike_col.lightened(0.15)
	add_to_group("creatures")


## 0 = fully retracted, 1 = fully extended, for cycle fraction c (with per-spine lag).
func _extension(c: float) -> float:
	c = fposmod(c, 1.0)
	if c < 0.5:
		return 1.0
	if c < OPEN_FROM:
		return 1.0 - (c - 0.5) / (OPEN_FROM - 0.5)
	if c < OPEN_TO:
		return 0.0
	return smoothstep(OPEN_TO, 1.0, c)


func is_open() -> bool:
	var c := fposmod(_t / PERIOD, 1.0)
	return c > OPEN_FROM - 0.02 and c < OPEN_TO + 0.04


func reach() -> float:
	return radius + spike_len * (0.25 + 0.75 * _extension(_t / PERIOD))


func hit_radius() -> float:
	return radius + 6.0


func _half() -> Vector2:
	return Vector2(radius, radius)


func _process(delta: float) -> void:
	_t += delta
	_hurt_flash = maxf(0.0, _hurt_flash - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	_prick_cd -= delta
	var dist := player.global_position.distance_to(global_position)
	if dist < reach() + 4.0 and _extension(_t / PERIOD) > 0.35 and _prick_cd <= 0.0:
		world.hurt_player(float(def.contact_damage), global_position)
		_prick_cd = 0.6
	var creep: bool = dist < CREEP_RANGE and Game.is_night() and world.zone_at(global_position) == "rocky"   # zone_at last: only when close at night
	if floating:
		_drift(delta, creep)
	elif creep:
		_creep(delta)
	sprite.modulate = Color(3, 3, 3) if _hurt_flash > 0.0 else Color.WHITE
	queue_redraw()


## Seabed urchin at night: inch along the rock toward the player, staying on top of it (never
## over a drop or into a wall).
func _creep(delta: float) -> void:
	var dx := signf(player.global_position.x - global_position.x)
	if absf(player.global_position.x - global_position.x) < 4.0:
		return
	var nx := position.x + dx * CREEP * delta
	var cx := int(floor(nx / world.TILE))
	var cy := int(floor(position.y / world.TILE))
	for y in range(cy - 1, cy + 3):                    # the rock top under the new spot
		if world.solid.has(Vector2i(cx, y)) and not world.solid.has(Vector2i(cx, y - 1)):
			var ny: float = y * world.TILE - radius + 1.0
			if absf(ny - position.y) <= 8.0 and world.box_free(Vector2(nx, ny - 1.0), Vector2(radius - 1.0, radius - 1.0)):
				position = Vector2(nx, ny)
			return


func _drift(delta: float, creep := false) -> void:
	if creep:                                          # night: it drifts your way
		_drift_to = player.global_position
	elif position.distance_to(_drift_to) < 4.0 or _rng.randf() < delta * 0.15:
		for i in 8:
			var t := position + Vector2(_rng.randf_range(-60, 60), _rng.randf_range(-30, 30))
			if world.box_free(t, _half() + Vector2(4, 4)):
				_drift_to = t
				break
	var want := (_drift_to - position).limit_length(1.0) * (maxf(float(def.speed), CREEP) if creep else float(def.speed))
	want.y += sin(_t * 0.5) * 2.0                       # slow rise and sink
	vel = vel.move_toward(want, 6.0 * delta)
	var r: Array = world.slide_move(position, vel, _half(), delta)
	position = r[0]
	vel = r[1]
	if r[2]:
		_drift_to = position - vel.normalized() * 30.0


func _draw() -> void:
	var cyc := _t / PERIOD
	var trem := fposmod(cyc, 1.0) > OPEN_TO - 0.06 and fposmod(cyc, 1.0) < OPEN_TO
	for i in _angles.size():
		var a: float = _angles[i] + sin(_t * 1.7 + i) * 0.06
		var lag := 0.04 * sin(a * 2.0)                   # ripple around the body
		var e := _extension(cyc + lag)
		var L: float = spike_len * _lens[i] * (0.2 + 0.8 * e)
		if trem:
			a += _rng.randf_range(-0.08, 0.08)          # warning tremble before they shoot out
		var dir := Vector2(cos(a), sin(a) * 0.95)
		var side := Vector2(-dir.y, dir.x)
		var bend := side * sin(_t * 2.1 + i * 0.7) * 0.6 * e   # long spines flex a little at the tip
		var p0 := dir * (radius - 0.5)
		var p1 := (dir * (radius + L) + bend).round()
		var pm := (p0.lerp(p1, 0.5) + bend * 0.4).round()
		# a thin needle: dark at the base, the spine colour along it, a bright point
		draw_line(p0.round(), pm, _dark_col, 1.0)
		draw_line(pm, p1, _spike_col, 1.0)
		if e > 0.5:
			draw_rect(Rect2(p1, Vector2.ONE), _tip_col)
	if _hp_show > 0.0 and hp < float(def.hp):
		var w := 12.0
		var y := -radius - spike_len - 4.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, y, w * hp / float(def.hp), 2), Color(0.9, 0.25, 0.3))


## Melee hit. Timing matters: hits in the opening land hard; hits into extended spines
## barely scratch it and prick back.
func hurt(amount: float, from: Vector2, knock: float) -> bool:
	var open := is_open()
	var dmg := amount * (1.6 if open else 0.4)
	hp -= dmg
	_hurt_flash = 0.12
	_hp_show = 4.0
	if floating:
		vel += (global_position - from).normalized() * knock * 0.5
	Game.popup.emit(global_position + Vector2(0, -10), str(int(ceil(dmg))) + ("!" if open else ""),
			Color(1, 0.85, 0.3) if open else Color(0.75, 0.75, 0.8))
	if not open and player.global_position.distance_to(global_position) < radius + spike_len + 18.0:
		world.hurt_player(float(def.contact_damage) * 0.7, global_position)   # badly timed: spined
	world.dust.puff(global_position, Vector2(0, -4), _tip_col, 3)
	if hp <= 0.0:
		world.creature_died(self)
		return true
	return false
