extends Node2D
## A swarm of plankton or krill (assets/creatures/plankton.json, ai "swarm"). The cloud drifts
## slowly through its `area`, every mote swirling round the centre on its own orbit with a
## little wobble and twinkle. It parts round the player; an attack anywhere near bursts it
## apart (motes fling away from the strike) and it slowly gathers again. Motes can be killed
## (hit_segment); each rolls the species' drops. Same interface as fish_school.gd.

var area := Rect2()
var player: Node2D
var def := {}
var world: Node2D
var _fish: Array = []           # {"node", "off", "vel", "ph", "hp"}
var _c := Vector2.ZERO          # cloud centre
var _cv := Vector2.ZERO
var _target := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _speed := 10.0
var _t := 0.0
var _scatter := 0.0             # >0: just burst apart, cohesion weak
var _spin := 1.0
var _anim := 0.0


func setup(d: Dictionary, count: int, rect: Rect2, p: Node2D, seed_: int, w: Node2D) -> void:
	def = d
	world = w
	player = p
	area = rect
	_rng.seed = seed_
	var sp: Dictionary = d.get("school", {})
	_speed = float(sp.get("speed", 10.0))
	_spin = 1.0 if _rng.randf() < 0.5 else -1.0
	_c = w.unstick(rect.get_center(), Vector2(4, 4))
	_target = _random_point()
	var cols: Array = d.get("colors", ["#ffffff"])
	var mat: CanvasItemMaterial = null
	if d.get("additive", false):
		mat = CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	var span := rect.size * Vector2(0.28, 0.3)
	for i in count:
		var s := Sprite2D.new()
		s.texture = d.tex
		s.hframes = int(d.get("frames", 2))
		s.modulate = Color(str(cols[_rng.randi() % cols.size()]))
		if mat:
			s.material = mat
		var r := sqrt(_rng.randf())
		var off := Vector2.from_angle(_rng.randf() * TAU) * span * r
		s.position = _c + off
		add_child(s)
		_fish.append({"node": s, "off": off, "vel": Vector2.ZERO, "ph": _rng.randf() * TAU, "hp": float(d.hp),
			"base": s.modulate})


func _random_point() -> Vector2:
	for i in 12:
		var p := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y, area.end.y))
		if world.box_free(p, Vector2(4, 4)):
			return p
	return _c


## A swing or blast from a to b: motes on it die; the whole cloud near it bursts apart.
func hit_segment(a: Vector2, b: Vector2, dmg: float) -> void:
	var mid := (a + b) * 0.5
	if mid.distance_to(_c) > area.size.x * 0.5 + 40.0:
		return
	var hit := false
	for f in _fish.duplicate():
		var n: Sprite2D = f.node
		var q := Geometry2D.get_closest_point_to_segment(n.position, a, b)
		var d := q.distance_to(n.position)
		if d < 5.0:
			f.hp -= dmg
			if f.hp <= 0.0:
				world.dust.puff(n.position, Vector2(0, -4), f.base, 3)
				world.roll_drops(def.get("drops", []), n.position)
				n.queue_free()
				_fish.erase(f)
				continue
		if d < 70.0:                                   # flung away from the strike
			hit = true
			var away: Vector2 = n.position - q
			if away.length() < 0.5:
				away = Vector2.from_angle(_rng.randf() * TAU)
			f.vel = away.normalized() * _rng.randf_range(60.0, 150.0) * (1.0 - d / 90.0) + Vector2(0, _rng.randf_range(-20, 20))
	if hit:
		_scatter = _rng.randf_range(2.2, 3.2)
		_target = _c + (_c - mid).normalized() * 50.0


## Is any mote within r px of p? (Shots that burst on contact.)
func touches(p: Vector2, r: float) -> bool:
	if p.distance_to(_c) > area.size.x * 0.5 + r + 40.0:
		return false
	for f in _fish:
		if is_instance_valid(f.node) and (f.node as Sprite2D).position.distance_to(p) < r + 3.0:
			return true
	return false


## A round blast: motes within r px of p take dmg; the cloud scatters.
func hit_circle(p: Vector2, r: float, dmg: float) -> void:
	for f in _fish.duplicate():
		var n: Sprite2D = f.node
		if is_instance_valid(n) and n.position.distance_to(p) < r + 3.0:
			f.hp -= dmg
			if f.hp <= 0.0:
				world.dust.puff(n.position, Vector2(0, -4), f.base, 3)
				world.roll_drops(def.get("drops", []), n.position)
				n.queue_free()
				_fish.erase(f)
	hit_segment(p, p, 0.0)                         # and the rest are flung away


func _process(delta: float) -> void:
	_t += delta
	_scatter = maxf(0.0, _scatter - delta)
	var pp := player.global_position
	# the cloud drifts; a charging player pushes it along
	var near := pp.distance_to(_c) < area.size.x * 0.3
	if _c.distance_to(_target) < 10.0 or _rng.randf() < delta * 0.08:
		_target = _random_point()
	var want := (_target - _c).limit_length(1.0) * _speed
	want += Vector2(sin(_t * 0.31 + _c.x * 0.01), cos(_t * 0.23) * 0.5) * _speed * 0.4
	if near and player.velocity.length() > 60.0:
		want += (_c - pp).normalized() * 18.0
		_scatter = maxf(_scatter, 0.6)
	_cv = _cv.move_toward(want, 12.0 * delta)
	_c += _cv * delta
	_c = _c.clamp(area.position, area.end)
	if world.solid.has(Vector2i((_c / world.TILE).floor())):
		_c = world.unstick(_c, Vector2(4, 4))
		_target = _random_point()
	var cohesion := 1.6 if _scatter <= 0.0 else lerpf(1.6, 0.15, clampf(_scatter / 1.5, 0.0, 1.0))
	var swirl := _t * 0.22 * _spin
	_anim += delta * 4.0
	var contact := float(def.get("contact_damage", 0.0))     # sea angels: burst on you and sting
	var popped: Array = []
	for f in _fish:
		var n: Sprite2D = f.node
		var ph: float = f.ph
		var off: Vector2 = (f.off as Vector2).rotated(swirl + sin(_t * 0.5 + ph) * 0.3)
		var home := _c + off + Vector2(sin(_t * 1.3 + ph), cos(_t * 1.1 + ph * 1.7)) * 3.0
		var acc := (home - n.position) * cohesion
		var away := n.position - pp
		var dl := away.length()
		if contact > 0.0:
			if dl < 6.0:
				popped.append(f)
				continue
		elif dl < 30.0:                                 # parts round the player
			acc += away / maxf(dl, 1.0) * (30.0 - dl) * 9.0
		var v: Vector2 = f.vel
		v += acc * delta
		v = v.move_toward(Vector2.ZERO, (2.2 if _scatter <= 0.0 else 0.9) * v.length() * delta)
		var np := n.position + v * delta
		if world.solid.has(Vector2i((np / world.TILE).floor())):
			v = -v * 0.3
			np = n.position
		n.position = np
		f.vel = v
		var tw := 0.65 + 0.35 * sin(_t * 3.0 + ph * 3.0)
		n.modulate = Color(f.base.r, f.base.g, f.base.b, tw)
		n.frame = int(_anim + ph) % n.hframes
		if absf(v.x) > 3.0:
			n.flip_h = v.x < 0.0
	for f in popped:                                    # each one that touches you bursts and stings
		var n: Sprite2D = f.node
		world.dust.puff(n.position, Vector2(0, -4), f.base, 3)
		var dd := Game.damage(contact)                  # every one stings (no invulnerability window)
		Game.popup.emit(player.global_position + Vector2(_rng.randf_range(-4, 4), -12), str(int(dd)), Color(1, 0.35, 0.35))
		if def.has("sting") and _rng.randf() < float(def.get("sting_chance", 0.0)):
			Game.add_buff(str(def.sting), float(def.get("sting_time", 1.0)))
		n.queue_free()
		_fish.erase(f)
