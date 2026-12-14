extends Node2D
## Superhot vent (Beginner Reef, about a screen from spawn). A mound of unmineable black
## sulphurstone around a deep shaft (later progression) with magma on its lip.
##   * Superheated orange water around it: Scalding, more damage the closer you are.
##   * Touching the lip magma: Burned for 5 s.   * In the shaft: Vaporising, 25 dps.
##   * Magma charges grow on the mound: at most 4, one every 5 min (3 at the start).
##   * Sulphur deposits grow back in bits around it (hit them for sulphur).
## Node position = top centre of the opening. Everything is stored relative to the mouth
## cell, so the full-world chunk shift just moves the node.

const HEAT_R := 64.0            # scalding reach (px) from the mouth
const SCALD_MAX := 12.0         # dps right at the mouth
const CHARGE_MAX := 4
const CHARGE_TIME := 300.0      # 5 min per new charge
const DEPOSIT_MAX := 6
const DEPOSIT_TIME := 60.0

var world: Node2D
var depth := 38                 # shaft length in tiles
var charge_slots: Array = []    # Vector2i offsets (cell the charge sits in)
var deposit_slots: Array = []
var _charges := {}              # slot -> charge node
var _deposits := {}             # slot -> Sprite2D
var _charge_t := CHARGE_TIME
var _deposit_t := DEPOSIT_TIME
var _t := 0.0
var _light: PointLight2D
var _dep_tex: Texture2D


func mouth() -> Vector2i:
	return Vector2i((global_position / 8.0).floor())


func setup(w: Node2D, shaft_depth: int, charges: Array, deposits: Array) -> void:
	world = w
	depth = shaft_depth
	charge_slots = charges
	deposit_slots = deposits
	z_index = 1
	_dep_tex = load("res://assets/decor/sulphur_deposit.png")
	_light = PointLight2D.new()
	_light.texture = w._light_tex
	_light.texture_scale = 2.2
	_light.color = Color(1.0, 0.5, 0.18)
	_light.energy = 1.3
	_light.position = Vector2(0, 4)
	add_child(_light)
	var bub := [load("res://assets/fx/bubble_s.png"), load("res://assets/fx/bubble_m.png")]
	for i in 3:                                       # lots of bubbles boiling out of the vent
		var p := CPUParticles2D.new()
		p.texture = bub[i % 2]
		p.amount = [26, 12, 14][i]
		p.lifetime = [3.5, 4.5, 2.5][i]
		p.preprocess = 4.0
		p.randomness = 0.7
		p.position = Vector2(0, -2) if i < 2 else Vector2(0, 30)
		p.direction = Vector2.UP
		p.spread = [16.0, 22.0, 8.0][i]
		p.initial_velocity_min = 14.0
		p.initial_velocity_max = 34.0
		p.gravity = Vector2(0, -16)
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = Vector2(10, 2) if i < 2 else Vector2(10, 28)
		p.color = Color(1.0, 0.85, 0.7, 0.85)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.4
		add_child(p)
	for k in 3:
		_grow_charge()
	for k in DEPOSIT_MAX:
		_grow_deposit()


func _free_slots(slots: Array, used: Dictionary) -> Array:
	return slots.filter(func(s): return not used.has(s) or not is_instance_valid(used[s]))


func _grow_charge() -> void:
	var free := _free_slots(charge_slots, _charges)
	if free.is_empty():
		return
	var s: Vector2i = free[randi() % free.size()]
	var c := Node2D.new()
	c.set_script(preload("res://scripts/charge.gd"))
	c.position = Vector2(s * 8) + Vector2(0, 8)        # bottom-centre of the slot cell (node x is already a cell centre)
	add_child(c)
	c.setup(world, true)
	_charges[s] = c


func _grow_deposit() -> void:
	var free := _free_slots(deposit_slots, _deposits)
	if free.is_empty():
		return
	var s: Vector2i = free[randi() % free.size()]
	var d := Sprite2D.new()
	d.texture = _dep_tex
	d.position = Vector2(s * 8) + Vector2(0, 8 - _dep_tex.get_height() / 2.0 + 1.0)
	d.flip_h = randf() < 0.5
	add_child(d)
	_deposits[s] = d


func _count(used: Dictionary) -> int:
	var n := 0
	for k in used:
		if is_instance_valid(used[k]):
			n += 1
	return n


## A deposit under world cell `cell`? Breaks it (drops sulphur) and returns true.
func hit_cell(cell: Vector2i) -> bool:
	var s := cell - mouth()
	if _deposits.has(s) and is_instance_valid(_deposits[s]):
		_break_deposit(s)
		return true
	return false


## A swing from a to b (world px): breaks deposits it passes.
func hit_segment(a: Vector2, b: Vector2) -> void:
	for s in _deposits.keys():
		var d = _deposits[s]
		if is_instance_valid(d):
			var q := Geometry2D.get_closest_point_to_segment(d.global_position, a, b)
			if q.distance_to(d.global_position) < 6.0:
				_break_deposit(s)


func _break_deposit(s: Vector2i) -> void:
	var d: Sprite2D = _deposits[s]
	world.dust.puff(d.global_position, Vector2(0, -6), Color(0.85, 0.78, 0.3), 5)
	world.spawn_drop(d.global_position, "sulphur", 1)
	world.shatter_sprite(d)
	d.queue_free()
	_deposits.erase(s)


func _process(delta: float) -> void:
	_t += delta
	_light.energy = 1.15 + sin(_t * 1.7) * 0.15 + sin(_t * 4.3) * 0.08
	if _count(_charges) < CHARGE_MAX:
		_charge_t -= delta
		if _charge_t <= 0.0:
			_charge_t = CHARGE_TIME
			_grow_charge()
	if _count(_deposits) < DEPOSIT_MAX:
		_deposit_t -= delta
		if _deposit_t <= 0.0:
			_deposit_t = DEPOSIT_TIME
			_grow_deposit()
	_heat()
	queue_redraw()


func _heat() -> void:
	var p: Vector2 = world.player.global_position
	var m := mouth()
	var pc := Vector2i((p / 8.0).floor())
	var in_shaft := absi(pc.x - m.x) <= 1 and pc.y >= m.y and pc.y < m.y + depth
	Game.zone("vaporising", in_shaft)
	var d := p.distance_to(global_position)
	var k := clampf(1.0 - d / HEAT_R, 0.0, 1.0)
	Game.zone("scalding", k > 0.0 and not in_shaft, maxf(1.0, SCALD_MAX * k * k))
	# magma on the lip: touching it (feet or sides) burns
	for o in [Vector2(0, 15), Vector2(5, 8), Vector2(-5, 8), Vector2(0, 17)]:
		var c := Vector2i(((p + o) / 8.0).floor())
		if world.solid.get(c, -1) == world.Mat.MAGMA:
			Game.add_buff("burned", 5.0)
			break


func _draw() -> void:
	# superheated water: an orange shimmer around the mouth
	var f := 0.85 + 0.15 * sin(_t * 2.3)
	for i in 8:
		var r := HEAT_R * (1.0 - i * 0.11)
		draw_circle(Vector2(0, 6), r, Color(1.0, 0.42, 0.1, 0.045 * f))
	# the opening: a dark tunnel going down, lit orange-hot near the top
	for y in depth:
		var dark := clampf(0.25 + y * 0.06, 0.25, 0.92)
		draw_rect(Rect2(-12, y * 8, 24, 8), Color(0.07, 0.02, 0.02, dark))
		var hot := clampf(0.55 - y * 0.06, 0.0, 0.55) * (0.85 + 0.15 * sin(_t * 3.1 + y * 0.9))
		if hot > 0.0:
			draw_rect(Rect2(-12, y * 8, 24, 8), Color(1.0, 0.45 + 0.1 * sin(_t * 2.0 + y), 0.1, hot))
