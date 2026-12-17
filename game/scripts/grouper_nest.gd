extends Node2D
## A Dark Goliath grouper nest (world._dark_nests): the egg clutch in the bowl at the middle of
## the nest chamber, and the babies circling it. The clutch is a prop (group "props"), so any
## attack (sword, spear, thrown, blast, ink...) breaks it; breaking it (and only that) wakes the
## Dark Goliath (world.wake_goliath), which seals the nest's `gates`. A broken clutch fills out
## again after REGROW s (one game day = 24 min), saved by world.save_state as `nests`.
## Babies drop nothing and are only out while the clutch is whole: at most BABIES per clutch, and
## a killed one only comes back with the next clutch (no farming).

const REGROW := 1440.0
const BABIES := 3
const NEAR := 70.0 * 8.0          # px: the babies are out while you are this close
const FAR := 95.0 * 8.0

var world: Node2D
var centre := Vector2.ZERO        # the middle of the nest chamber: where the Goliath rises
var regrow_t := 0.0               # > 0: broken, seconds until a new clutch
var babies: Array = []
var gates: Array = []             # the tunnel cells world._seal_nest closes for the fight
var _eggs: Texture2D
var _shells: Texture2D
var _light: PointLight2D
var _baby_t := 0.0
var _budget := BABIES            # babies this clutch can still hatch (refilled when it regrows)
var _rng := RandomNumberGenerator.new()


func setup(w: Node2D, floor_top: Vector2, mid: Vector2) -> void:
	world = w
	_eggs = load("res://assets/decor/dark/nest_eggs.png")
	_shells = load("res://assets/decor/dark/nest_shells.png")
	position = floor_top + Vector2(0, -9)            # the middle of the clutch
	centre = mid
	_rng.seed = int(floor_top.x * 31 + floor_top.y)
	z_index = 0
	add_to_group("props")
	_light = PointLight2D.new()
	_light.texture = w._light_tex
	_light.color = Color(1.0, 0.62, 0.4)
	_light.texture_scale = 1.3
	add_child(_light)
	_refresh()


func eggs() -> bool:
	return regrow_t <= 0.0


func _refresh() -> void:
	_light.energy = 0.75 if eggs() else 0.15
	queue_redraw()


# ------------------------------------------------------------------ hits (props interface)
func hit_radius() -> float:
	return 16.0 if eggs() else -1000.0


func hit_test(a: Vector2, b: Vector2) -> bool:
	return eggs() and Geometry2D.get_closest_point_to_segment(global_position, a, b).distance_to(global_position) < 18.0


func hurt(_amount: float, _from: Vector2, _knock: float) -> bool:
	if not eggs():
		return false
	_break()
	world.wake_goliath(self)
	return false


func _break() -> void:
	regrow_t = REGROW
	for i in 16:
		world.dust.puff(global_position + Vector2(_rng.randf_range(-18, 18), _rng.randf_range(-8, 6)),
				Vector2(_rng.randf_range(-30, 30), _rng.randf_range(-40, -5)), Color(0.95, 0.62, 0.45), 2)
	_refresh()


# ------------------------------------------------------------------ the clutch regrows, the babies circle
func _process(delta: float) -> void:
	if regrow_t > 0.0:
		regrow_t -= delta
		if regrow_t <= 0.0:
			regrow_t = 0.0
			_budget = BABIES
			_refresh()
	babies = babies.filter(func(b): return is_instance_valid(b))
	var d: float = world.player.global_position.distance_to(global_position)
	if d > FAR:
		_budget = mini(BABIES, _budget + babies.size())   # swum off: they weren't killed
		for b in babies:
			b.queue_free()
		babies.clear()
		return
	_baby_t -= delta
	if d < NEAR and eggs() and _budget > 0 and babies.size() < BABIES and _baby_t <= 0.0 and not world.goliath_up():
		_baby_t = 1.5
		_add_baby()


func _add_baby() -> void:
	var d: Dictionary = Game.creatures.get("dark_grouper_baby", {})
	if d.is_empty():
		return
	for i in 12:
		var p := global_position + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-50, -14))
		if not world.point_solid(p) and not world.point_solid(p + Vector2(10, 0)) and not world.point_solid(p - Vector2(10, 0)):
			var b: Node2D = world.spawn_creature(d, p)
			b.home = global_position + Vector2(0, -22)
			babies.append(b)
			_budget -= 1
			return


func _draw() -> void:
	var t := _eggs if eggs() else _shells
	if t:
		draw_texture(t, Vector2(-t.get_width() / 2.0, 9.0 - t.get_height()))


func save() -> float:
	return regrow_t


func load_state(t: float) -> void:
	regrow_t = maxf(0.0, t)
	_budget = BABIES if eggs() else 0
	_refresh()
