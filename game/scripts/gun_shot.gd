extends Sprite2D
## A gun's projectile (weapon style `gun`: interact._use_gun; art/items/turtle_guns.py). The sheet
## (`shots` names, SHOT_N angle frames) is picked by heading - never rotated at runtime.
## def keys: damage, speed (+ max_speed: accelerates), range (px), pierce (extra creatures),
## homing (rad/s turn toward the nearest hostile in front within `seek` px), blast + blast_damage
## (explodes on hit / rock / end of range, playing the matching `blasts` sheet), hit_r, trail.

const SHOT_N := 16
const BLAST_N := 7
const BLAST_FPS := 22.0

var world: Node2D
var def: Dictionary
var vel := Vector2.ZERO
var dmg := 10.0
var life := 1.0
var pierce := 0
var bounce := 0              # def.bounce: times it glances off rock before it pops
var hit := {}
var variant := 0
var delay := 0.0
var _target: Node2D = null
var _trail := Color(1, 1, 1)
var _retarget := 0.0
var _from := Vector2.ZERO


func setup(w: Node2D, d: Dictionary, from: Vector2, dir: Vector2, v: int, wait := 0.0) -> void:
	world = w
	def = d
	variant = v
	delay = wait
	_from = from
	position = from
	var shots: Array = d.get("shots", [])
	texture = load("res://assets/items/%s.png" % str(shots[v % shots.size()]))
	hframes = SHOT_N
	z_index = 4
	dmg = float(d.damage) * Game.damage_mult()
	vel = dir.normalized() * float(d.get("speed", 300))
	life = float(d.get("range", 300)) / maxf(1.0, float(d.get("max_speed", d.get("speed", 300))) * 0.8)
	pierce = int(d.get("pierce", 0))
	bounce = int(d.get("bounce", 0))
	var tr: Array = d.get("trail", [])
	if not tr.is_empty():
		_trail = Color(str(tr[v % tr.size()]))
	visible = delay <= 0.0
	_face()


func _face() -> void:
	frame = int(round(fposmod(vel.angle(), TAU) / TAU * SHOT_N)) % SHOT_N


func _physics_process(delta: float) -> void:
	if delay > 0.0:                                       # a staggered volley: waits in the muzzle
		delay -= delta
		if delay <= 0.0:
			visible = true
			position = _from
		return
	life -= delta
	var homing := float(def.get("homing", 0.0))
	if homing > 0.0:
		_retarget -= delta
		if _retarget <= 0.0 or not _valid(_target):
			_target = _pick()
			_retarget = 0.25
		if _valid(_target):
			var want := (_target.global_position - position).angle()
			var cur := vel.angle()
			var turn := wrapf(want - cur, -PI, PI)
			cur += clampf(turn, -homing * delta, homing * delta)
			vel = Vector2.from_angle(cur) * vel.length()
		var top := float(def.get("max_speed", vel.length()))
		vel = vel.normalized() * minf(top, vel.length() + 260.0 * delta)
	var a := position
	var b := position + vel * delta
	_face()
	if def.has("trail") and randf() < 0.85:
		world.dust.puff(a, -vel * 0.05 + Vector2(randf_range(-6, 6), randf_range(-6, 6)), _trail, 1)
	for c in world.targets():
		if hit.has(c) or not is_instance_valid(c) or c.get("dead") == true:
			continue
		if c.global_position.distance_to(b) > 90.0:
			continue
		if world.hit_body(c, a, b, float(def.get("hit_r", 3))) and world.hits_open(a, c):
			hit[c] = true
			c.hurt(dmg * randf_range(0.92, 1.08), a, float(def.get("knockback", 30)))
			if def.has("blast"):
				position = b
				_explode()
				return
			if pierce <= 0:
				_poof(b)
				return
			pierce -= 1
	for sc in world.fish_root.get_children():                # school fish
		if sc.has_method("touches") and sc.touches(b, float(def.get("hit_r", 3))):
			if sc.has_method("hit_segment"):
				sc.hit_segment(a, b, dmg)
			if def.has("blast"):
				position = b
				_explode()
				return
	if world.point_solid(b) and bounce > 0 and life > 0.0:
		bounce -= 1                                       # glance off: flip whichever way the rock is
		var hx: bool = world.point_solid(Vector2(b.x, a.y))
		var hy: bool = world.point_solid(Vector2(a.x, b.y))
		if hx or not hy:
			vel.x = -vel.x
		if hy or not hx:
			vel.y = -vel.y
		world.dust.puff(a, Vector2.ZERO, _trail, 3)
		return
	if world.point_solid(b) or life <= 0.0:
		position = b
		if def.has("blast"):
			_explode()
		else:
			_poof(b)
		return
	position = b


func _valid(c) -> bool:
	return c != null and is_instance_valid(c) and not c.is_queued_for_deletion() and c.get("dead") != true \
			and c.is_in_group("creatures") and not c.is_in_group("npcs") and not c.has_meta("tank")


## The nearest hostile ahead (within 100 degrees of the heading), else anything near.
func _pick() -> Node2D:
	var best: Node2D = null
	var bd := float(def.get("seek", 160))
	var fwd := vel.normalized()
	for c in Game.live_creatures():
		if not _valid(c):
			continue
		var to: Vector2 = c.global_position - position
		var d := to.length()
		if d > bd:
			continue
		if fwd.dot(to / maxf(d, 0.01)) < -0.2:
			continue
		var hostile: bool = c.has_method("aggressive") and c.aggressive() or str(c.def.get("disposition", "")) == "hostile"
		var score := d * (1.0 if hostile else 1.8)
		if score < bd:
			bd = score
			best = c
	return best


func _poof(at: Vector2) -> void:
	world.dust.puff(at, Vector2.ZERO, _trail, 3)
	queue_free()


func _explode() -> void:
	var r := float(def.get("blast", 20))
	var bd := float(def.get("blast_damage", 20)) * Game.damage_mult()
	for c in world.targets():
		if hit.has(c) or c.has_meta("tank"):
			continue
		if world.hit_body(c, position, position, r) and world.hits_open(position, c):
			c.hurt(bd * randf_range(0.9, 1.1), position, 80.0)
	for sc in world.fish_root.get_children():
		if sc.has_method("hit_circle"):
			sc.hit_circle(position, r, bd)
	var bl: Array = def.get("blasts", [])
	if not bl.is_empty():
		var fx := Sprite2D.new()
		fx.texture = load("res://assets/items/%s.png" % str(bl[variant % bl.size()]))
		fx.hframes = BLAST_N
		fx.position = position
		fx.z_index = 5
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		fx.material = mat
		world.add_child(fx)
		var tw := fx.create_tween()
		tw.tween_method(func(k: float): fx.frame = mini(BLAST_N - 1, int(k)), 0.0, float(BLAST_N), BLAST_N / BLAST_FPS)
		tw.tween_callback(fx.queue_free)
	for k in 10:
		world.dust.puff(position, Vector2.from_angle(randf() * TAU) * randf_range(20, 70), _trail, 1)
	world._shake = maxf(world._shake, 0.12)
	queue_free()
