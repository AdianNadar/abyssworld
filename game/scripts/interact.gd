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
var _harpoon: Node2D = null
var _book_t := 0.0           # how long the Book of Souls has been held (fire rate ramps up)
var _book_cd := 0.0
var _slash := 0.0            # 1 -> 0 while a sword slash arc shows
var _slash_dir := Vector2.RIGHT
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
	if def != null and def.type == "tool":
		reach *= 1.0 + float(Game.stats().mining_range) / 100.0     # Deadman's Mining Kit: +50%
	var ppos: Vector2 = player.global_position
	_aim = (mpos - ppos).normalized() if mpos != ppos else Vector2(player.facing, 0)
	cursor_ok = centre_of(cursor).distance_to(ppos) <= reach * world.TILE + 4.0
	show_cursor = def != null and def.type in ["block", "wall", "light", "furniture", "rope", "charge"]
	has_target = false

	var door_click: bool = (rmb_click or (lmb_click and (def == null or def.type != "tool"))) and cursor_ok
	if rmb_click and cursor_ok and world.light_at(cursor):
		pass                           # dynamite: right-click lights the fuse
	elif rmb_click and cursor_ok and world.chest_storage(cursor) != null:
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			var o: Dictionary = world.objects[cursor]
			hud.open_chest(o.storage, o.origin, Game.items[o.id].display)
	elif door_click and (world.toggle_door(cursor) or world.tap_relic(cursor)):
		pass
	elif def == null or (Game.riding and def.type in ["tool", "weapon", "throwable", "charge"]):
		_reset()                       # no attacking (or mining) while riding a mount
	else:
		match def.type:
			"tool": _use_tool(def, lmb, rmb, delta, mpos, reach)
			"weapon":
				match str(def.get("style", "")):
					"sword": _use_sword(def, lmb)
					"harpoon": _use_harpoon(def, lmb_click, mpos)
					"book": _use_book(def, lmb, delta)
					"launcher": _use_launcher(def, lmb, mpos)
					_: _use_weapon(def, lmb)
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
			"rope":
				if lmb and cursor_ok and _cool <= 0.0 and world.place_rope(cursor):
					Game.consume_selected()
					_cool = 0.1
					_start_swing()
			"charge":
				if lmb_click and cursor_ok and _cool <= 0.0 and world.place_charge(cursor, str(def.id)):
					Game.consume_selected()
					_cool = 0.25
					_start_swing()
			"throwable":
				if lmb_click and _cool <= 0.0:
					world.throw_item(def, player.global_position + Vector2(player.facing * 4.0, -2.0), mpos)
					Game.consume_selected()
					_cool = 0.5 / Game.attack_speed()
					_start_swing()
			"consumable":
				if lmb_click and _cool <= 0.0 and Game.use_item(def):
					_cool = 0.4
					player.drink()
			"utility":
				if lmb_click and _cool <= 0.0 and def.get("use", "") == "home":
					_cool = 1.0
					world.go_home()
			"mount":
				if lmb_click and _cool <= 0.0:
					_cool = 0.3
					player.toggle_ride(def)
			"hook":
				if lmb_click and _cool <= 0.0:
					_cool = 0.15
					player.fire_hook(mpos, def)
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
		if _cool <= 0.0 and cursor_ok and world.hit_at(cursor):   # magma charge fuse / sulphur deposit
			_cool = 0.25
			return
		if cursor_ok and world.ropes.has(cursor):    # kelp rope: a few hits drop the whole rope
			if _cool <= 0.0:
				world.hit_rope(cursor)
				_cool = 0.25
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
	if world.protected.has(cell) or (not wall_mode and int(world.TIER[m]) > int(def.tier)):
		progress = 0.0
		target = cell
		return          # too hard for this tool: the target box turns red
	if cell != target or wall_mode != mining_wall:
		target = cell
		mining_wall = wall_mode
		progress = 0.0
	var hard: float = float(world.HARDNESS[m]) * (0.5 if wall_mode else 1.0)
	var soft: bool = m in world.SOFT
	var t: float = hard / (float(def.power) * (float(def.soft_bonus) if soft else 1.0) * Game.mining_speed())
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
			if got >= 0 and world.DROP[got] != "":
				world.spawn_drop(centre_of(cell), world.DROP[got], 1)
				world.dust.puff(centre_of(cell), Vector2(0, -10), world.mat_color(got), 8)
		_reset()


func _use_weapon(def: Dictionary, lmb: bool) -> void:
	_reset()
	if lmb and _cool <= 0.0:
		if cursor_ok and world.rubble.has(cursor):
			world.break_rubble(cursor)
		_thrust_len = float(def.cooldown) * 0.85 / Game.attack_speed()
		_thrust = 1.0
		_cool = float(def.cooldown) / Game.attack_speed()
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)
		world.attack(player.global_position, _aim, float(def.range), float(def.damage) * Game.damage_mult(), float(def.knockback))


func _use_sword(def: Dictionary, lmb: bool) -> void:
	_reset()
	if lmb and _cool <= 0.0:
		_cool = float(def.cooldown) / Game.attack_speed()
		var f: float = signf(_aim.x) if absf(_aim.x) > 0.05 else player.facing
		player.facing = f
		# only in front of you: the slash leans toward the cursor but never behind
		_slash_dir = Vector2(f, clampf(_aim.y, -0.7, 0.7)).normalized()
		_slash = 1.0
		_swing_t = 0.0
		_swing_hit = true
		world.attack_arc(player.global_position, _slash_dir, float(def.range), 1.0,
				float(def.damage) * Game.damage_mult(), float(def.knockback))


func _use_harpoon(def: Dictionary, click: bool, mpos: Vector2) -> void:
	_reset()
	if click and _cool <= 0.0 and (_harpoon == null or not is_instance_valid(_harpoon)):
		_cool = float(def.cooldown) / Game.attack_speed()
		_harpoon = Node2D.new()
		_harpoon.set_script(preload("res://scripts/harpoon.gd"))
		world.add_child(_harpoon)
		_harpoon.setup(world, def, mpos)
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)


## Sand Launcher: each shot fires a blob of sand (sand_blob.gd) and uses 1 of its `ammo`.
func _use_launcher(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	if not lmb or _cool > 0.0:
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	var ammo := str(def.get("ammo", "sand"))
	if Game.count_item(ammo) <= 0:
		Game.popup.emit(player.global_position + Vector2(0, -14), "No " + str(Game.items[ammo].display), Color(0.9, 0.8, 0.6))
		return
	Game.remove_item(ammo, 1)
	_thrust_len = 0.25
	_thrust = 1.0
	var muzzle: Vector2 = player.global_position + Vector2(0, 1) + _aim * 20.0
	world.fire_sand(def, muzzle, mpos)
	for k in 10:                                               # the muzzle blast: a cone of sand and a puff
		var a := _aim.angle() + randf_range(-0.45, 0.45)
		world.dust.puff(muzzle, Vector2.from_angle(a) * randf_range(30, 90), Color(0.9, 0.78, 0.5), 1)
	world.dust.puff(muzzle, _aim * 8.0, Color(0.95, 0.88, 0.66), 6)
	world.dust.puff(player.global_position + Vector2(0, -6), Vector2(0, -10), Color(0.85, 0.74, 0.5), 2)   # spill from the hopper
	world._shake = maxf(world._shake, 0.18)
	player.velocity -= _aim * 25.0                             # recoil


func _use_book(def: Dictionary, lmb: bool, delta: float) -> void:
	_reset()
	_book_cd -= delta
	if not lmb:
		_book_t = 0.0
		return
	_book_t += delta
	var rate := 2.0 if _book_t < 1.0 else (3.0 if _book_t < 2.0 else 4.0)     # 2, then 3, then 4 a second
	if _book_cd <= 0.0:
		_book_cd = 1.0 / (rate * Game.attack_speed())
		var f := Sprite2D.new()
		f.set_script(preload("res://scripts/soul_fish.gd"))
		world.add_child(f)
		f.setup(world, player.global_position + Vector2.RIGHT.rotated(randf() * TAU) * randf_range(10.0, 20.0),
				float(def.damage))


func centre_of(p: Vector2i) -> Vector2:
	return Vector2(p) * world.TILE + Vector2(4, 4)


## Held item. Icons are drawn as diagonals pointing up-right with the handle bottom-left,
## so the sprite is offset to put the handle in the mermaid's hand and rotated about it.
func _update_held(def, delta: float) -> void:
	if _swing_t >= 0.0:
		_swing_t += delta * Game.attack_speed()
		if _swing_t >= SWING_TIME:
			_swing_t = -1.0
	_thrust = maxf(0.0, _thrust - delta / maxf(_thrust_len, 0.05))
	_slash = maxf(0.0, _slash - delta * 5.0)
	if def == null or def.type in ["armor", "accessory", "material", "mount", "hook"] or Game.riding:
		held.visible = false
		return
	held.visible = true
	held.texture = def.get("held_tex", def.tex)
	held.scale = Vector2.ONE
	var f: float = player.facing
	var ppos: Vector2 = player.global_position
	var sz: Vector2 = (held.texture as Texture2D).get_size()
	if def.type == "weapon" and def.get("style", "") == "harpoon" and _harpoon != null and is_instance_valid(_harpoon):
		held.visible = false
		return
	if def.type == "weapon" and def.get("style", "") == "launcher":
		var kick := -5.0 * _thrust                         # held out toward the cursor, kicks back on a shot
		held.offset = Vector2.ZERO
		held.flip_h = false
		held.flip_v = _aim.x < 0.0
		held.position = ppos + Vector2(0, 1) + _aim * (8.0 + kick)
		held.rotation = _aim.angle() - (_aim.x if _aim.x != 0.0 else 1.0) * 0.35 * _thrust   # muzzle jerks up
		return
	held.flip_v = false
	if def.type == "weapon" and def.get("style", "") in ["sword", "book"]:
		pass                                           # swung / held like a tool (below)
	elif def.type == "weapon":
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
	if def.type in ["block", "wall", "furniture", "rope", "charge"]:
		held.scale = Vector2.ONE * 0.75
		a = 0.0 if _swing_t < 0.0 else a * 0.5
	held.flip_h = f < 0.0
	held.offset = Vector2((sz.x / 2.0 - 2.0) * f, -(sz.y / 2.0 - 2.0))
	held.position = hand
	held.rotation = a * f


func _draw() -> void:
	var def = Game.selected_def()
	if _slash > 0.0:                                   # sword slash: a pale arc in front
		var c: Vector2 = player.global_position
		var a0 := _slash_dir.angle()
		for i in 3:
			draw_arc(c, 14.0 + i * 3.0, a0 - 0.9, a0 + 0.9, 12, Color(1, 1, 1, _slash * (0.55 - i * 0.15)), 1.0)
	if show_cursor:
		_box(cursor, Color(1, 1, 1, 0.75) if cursor_ok else Color(1, 0.3, 0.3, 0.5))
	elif has_target and def != null and def.type == "tool":
		var bad: bool = world.protected.has(target) or (not mining_wall and world.solid.has(target) \
				and int(world.TIER[int(world.solid[target])]) > int(def.tier))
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
