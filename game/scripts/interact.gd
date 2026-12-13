extends Node2D
## Player <-> world interaction for the selected item (any inventory slot):
##   tool    LMB: mine the first block along the line toward the cursor (so holding the
##           mouse in a direction tunnels block after block); swings also hit creatures.
##           RMB: dig the wall under the cursor.
##   weapon  LMB: thrust toward the cursor.
##   block / wall / light / furniture  LMB: place at the cursor.
##   any     click a door: open / close it.
## Nothing hits through solid blocks. Draws the cursor, crack overlay and the held item
## with swing / thrust animations.

const SWING_TIME := 0.3

var world: Node2D
var player: CharacterBody2D
var crack_tex: Texture2D
var held: Sprite2D

var cursor := Vector2i.ZERO
var cursor_ok := false
var show_cursor := false
var target := Vector2i(-9999, -9999)
var has_target := false
var mining_wall := false
var progress := 0.0
var _cool := 0.0
var _swing_t := -1.0         # >= 0 while a tool / placing swing plays
var _swing_hit := false
var _thrust := 0.0           # 1 -> 0 while a weapon thrust plays
var _thrust_len := 0.3
var _aim := Vector2.RIGHT
var _lmb_was := false
var _rmb_was := false

# autoplay hooks (the smoke test can't press real mouse buttons)
var debug_use := false
var debug_cell = null


func _ready() -> void:
	world = get_parent()
	player = world.get_node("Player")
	crack_tex = load("res://assets/fx/crack.png")
	held = Sprite2D.new()
	add_child(held)


func _process(delta: float) -> void:
	_cool -= delta
	var def = Game.selected_def()
	var mpos := get_global_mouse_position()
	if debug_cell != null:
		mpos = Vector2(debug_cell) * world.TILE + Vector2(4, 4)
	cursor = Vector2i((mpos / world.TILE).floor())
	var lmb := debug_use or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Game.ui_blocking)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Game.ui_blocking
	var lmb_click := lmb and not _lmb_was
	var rmb_click := rmb and not _rmb_was
	_lmb_was = lmb
	_rmb_was = rmb
	var reach := 6.0
	if def != null and def.has("reach"):
		reach = float(def.reach)
	var ppos: Vector2 = player.global_position
	_aim = (mpos - ppos).normalized() if mpos != ppos else Vector2(player.facing, 0)
	cursor_ok = centre_of(cursor).distance_to(ppos) <= reach * world.TILE + 4.0
	show_cursor = def != null and def.type in ["block", "wall", "light", "furniture"]
	has_target = false

	var door_click: bool = (rmb_click or (lmb_click and (def == null or def.type != "tool"))) and cursor_ok
	if door_click and world.toggle_door(cursor):
		pass
	elif def == null:
		_reset()
	else:
		match def.type:
			"tool": _use_tool(def, lmb, rmb, delta, mpos, reach)
			"weapon": _use_weapon(def, lmb)
			"block":
				if lmb and cursor_ok and _cool <= 0.0 and world.place_tile(cursor, int(def.tile)):
					Game.consume_selected()
					_cool = 0.1
					_start_swing()
			"wall":
				if lmb and cursor_ok and _cool <= 0.0 and world.place_wall(cursor, int(def.wall)):
					Game.consume_selected()
					_cool = 0.08
					_start_swing()
			"light", "furniture":
				if lmb and cursor_ok and _cool <= 0.0 and world.place_object(cursor, def.id):
					Game.consume_selected()
					_cool = 0.25
					_start_swing()
	_update_held(def, delta)
	queue_redraw()


func _reset() -> void:
	progress = 0.0
	target = Vector2i(-9999, -9999)


func _start_swing() -> void:
	if _swing_t < 0.0:
		_swing_t = 0.0
		_swing_hit = false


func _use_tool(def: Dictionary, lmb: bool, rmb: bool, delta: float, mpos: Vector2, reach: float) -> void:
	if not (lmb or rmb):
		_reset()
		return
	_start_swing()
	var ppos: Vector2 = player.global_position
	# swings hurt creatures in front of you, like a (weak) weapon
	if _swing_t > SWING_TIME * 0.45 and not _swing_hit:
		_swing_hit = true
		world.attack(ppos, _aim, 16.0, float(def.get("damage", 3)), 60.0)
	if lmb:
		# rubble, placed objects and plants are handled right under the cursor
		if cursor_ok and world.rubble.has(cursor):
			if _cool <= 0.0:
				world.break_rubble(cursor)
				_cool = 0.15
			return
		if cursor_ok and world.objects.has(cursor):
			if _cool <= 0.0:
				var id: String = world.remove_object(cursor)
				if id != "":
					world.spawn_drop(centre_of(cursor), id, 1)
				_cool = 0.25
			return
		var limit: Vector2 = ppos + (mpos - ppos).limit_length(reach * world.TILE + 4.0)
		var hit = world.ray_first_solid(ppos, limit)
		if hit == null:
			if cursor_ok and world.cut_plant(cursor):
				return
			_reset()
			return
		_mine(def, hit, false, delta)
	else:
		if not cursor_ok or world.solid.has(cursor) or not world.wall.has(cursor):
			_reset()
			return
		_mine(def, cursor, true, delta)


func _mine(def: Dictionary, cell: Vector2i, wall_mode: bool, delta: float) -> void:
	var m: int = int(world.wall[cell]) if wall_mode else int(world.solid[cell])
	has_target = true
	if not wall_mode and int(world.TIER[m]) > int(def.tier):
		progress = 0.0
		target = cell
		return          # too hard for this tool: the target box turns red
	if cell != target or wall_mode != mining_wall:
		target = cell
		mining_wall = wall_mode
		progress = 0.0
	var hard: float = float(world.HARDNESS[m]) * (0.5 if wall_mode else 1.0)
	var soft: bool = m in world.SOFT
	var t: float = hard / (float(def.power) * (float(def.soft_bonus) if soft else 1.0))
	progress += delta / maxf(t, 0.05)
	if randf() < delta * 14.0:
		world.dust.puff(centre_of(cell), Vector2(0, -6), world.mat_color(m), 1)
	if progress >= 1.0:
		if wall_mode:
			var r: int = world.break_wall(cell)
			if r >= 0:
				world.spawn_drop(centre_of(cell), world.WALL_DROP[r], 1)
		else:
			var got: int = world.break_tile(cell)
			if got >= 0:
				world.spawn_drop(centre_of(cell), world.DROP[got], 1)
				world.dust.puff(centre_of(cell), Vector2(0, -10), world.mat_color(got), 8)
		_reset()


func _use_weapon(def: Dictionary, lmb: bool) -> void:
	_reset()
	if lmb and _cool <= 0.0:
		if cursor_ok and world.rubble.has(cursor):
			world.break_rubble(cursor)
		_thrust_len = float(def.cooldown) * 0.85
		_thrust = 1.0
		_cool = float(def.cooldown)
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)
		world.attack(player.global_position, _aim, float(def.range), float(def.damage), float(def.knockback))


func centre_of(p: Vector2i) -> Vector2:
	return Vector2(p) * world.TILE + Vector2(4, 4)


## Held item. Icons are drawn as diagonals pointing up-right with the handle bottom-left,
## so the sprite is offset to put the handle in the mermaid's hand and rotated about it.
func _update_held(def, delta: float) -> void:
	if _swing_t >= 0.0:
		_swing_t += delta
		if _swing_t >= SWING_TIME:
			_swing_t = -1.0
	_thrust = maxf(0.0, _thrust - delta / maxf(_thrust_len, 0.05))
	if def == null or def.type in ["armor", "accessory", "material"]:
		held.visible = false
		return
	held.visible = true
	held.texture = def.tex
	held.scale = Vector2.ONE
	var f: float = player.facing
	var ppos: Vector2 = player.global_position
	var sz: Vector2 = def.tex.get_size()
	if def.type == "weapon":
		# thrust: pull back a little, then jab out along the aim line
		var k := 1.0 - _thrust
		var out := 0.0
		if _thrust > 0.0:
			out = -2.0 + sin(clampf(k * 1.25, 0.0, 1.0) * PI) * float(def.range) * 0.6
		var dir := _aim if _thrust > 0.0 else Vector2(f, 0.15).normalized()
		held.offset = Vector2.ZERO
		held.flip_h = false
		held.position = ppos + Vector2(0, 1) + dir * (5.0 + out)
		held.rotation = dir.angle() + PI / 4.0
		return
	var hand := ppos + Vector2(f * 3.0, 0.0)
	var a := 0.6                                       # idle: held forward
	if _swing_t >= 0.0:
		var p := _swing_t / SWING_TIME
		a = lerpf(-1.7, 1.3, ease(p, 0.6))              # overhead arc to the front
	if def.type in ["block", "wall", "furniture"]:
		held.scale = Vector2.ONE * 0.75
		a = 0.0 if _swing_t < 0.0 else a * 0.5
	held.flip_h = f < 0.0
	held.offset = Vector2((sz.x / 2.0 - 2.0) * f, -(sz.y / 2.0 - 2.0))
	held.position = hand
	held.rotation = a * f


func _draw() -> void:
	var def = Game.selected_def()
	if show_cursor:
		_box(cursor, Color(1, 1, 1, 0.75) if cursor_ok else Color(1, 0.3, 0.3, 0.5))
	elif has_target and def != null and def.type == "tool":
		var bad: bool = not mining_wall and world.solid.has(target) \
				and int(world.TIER[int(world.solid[target])]) > int(def.tier)
		_box(target, Color(1, 0.3, 0.3, 0.8) if bad else Color(1, 1, 1, 0.55))
	if progress > 0.0:
		var fr := clampi(int(progress * 4.0), 0, 3)
		draw_texture_rect_region(crack_tex, Rect2(Vector2(target) * world.TILE, Vector2(8, 8)),
				Rect2(fr * 8, 0, 8, 8), Color(1, 1, 1, 0.5 if mining_wall else 0.9))


func _box(c: Vector2i, col: Color) -> void:
	var p: Vector2 = Vector2(c) * world.TILE
	draw_rect(Rect2(p, Vector2(8, 1)), col)
	draw_rect(Rect2(p + Vector2(0, 7), Vector2(8, 1)), col)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 6)), col)
	draw_rect(Rect2(p + Vector2(7, 1), Vector2(1, 6)), col)
