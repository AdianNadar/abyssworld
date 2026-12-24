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
var group: Array = []                    # smart mining: the passage being dug (mined nearest first)
var _group_mode := ""                    # "side" / "down" / "up" for `group`; _mode = this frame's
var _mode := ""
var _cool := 0.0
var _swing_t := -1.0         # >= 0 while a tool / placing swing plays
var _swing_hit := false
var _thrust := 0.0           # 1 -> 0 while a weapon thrust plays
var _thrust_len := 0.3
const RESONANT_TIER := 5       # only the Julium Pickaxe (tier 5) mines resonant crystals
const JAB := 8.0              # how far a held spear (item `grip`) is pushed out on a thrust
var _aim := Vector2.RIGHT
var _lmb_was := false
var _harpoon: Node2D = null
var _book_t := 0.0           # how long the Book of Souls has been held (fire rate ramps up)
var _book_cd := 0.0
var _slash := 0.0            # 1 -> 0 while a sword slash arc shows
var _slash_spr: Sprite2D     # the slash (art/items/sword_fx.py slash_s/m/l), tinted by SWING_COL
var _slash_row := 2
var _fx_add: CanvasItemMaterial
## Swing / thrust effect colours per weapon (additive tint of the white slash / thrust sheets).
const SWING_COL := {
	"cutlass": Color(0.85, 0.92, 1.0), "fish_skinner": Color(0.5, 1.0, 0.8), "crystal_cutter": Color(1.0, 0.55, 0.9),
	"crystal_saber": Color(1.0, 0.65, 0.95), "ray_sweeper": Color(0.3, 0.85, 1.0),
	"gold_trident": Color(1.0, 0.82, 0.3), "iron_spike": Color(0.8, 0.88, 1.0), "mini_trident": Color(1.0, 0.65, 0.5),
	"coral_spear": Color(1.0, 0.5, 0.42), "crab_lance": Color(1.0, 0.48, 0.28), "julium_spear": Color(1.0, 0.58, 0.9),
	"titanium_spear": Color(0.55, 0.85, 1.0), "jaws_of_death": Color(1.0, 1.0, 1.0),
	"kelp_lash": Color(0.6, 1.0, 0.55), "crabarang": Color(1.0, 0.6, 0.42), "piston_fist": Color(0.75, 0.9, 1.0), "royal_lance": Color(0.7, 0.92, 1.0),
}
const SLASH_FRAMES := 6
const THRUST_FRAMES := 4
var _slash_dir := Vector2.RIGHT
var _whip := 0.0             # 1 -> 0 while a whip crack shows
var _whip_dir := Vector2.RIGHT
var _whip_len := 32.0
var _ice: Node2D = null       # the Icecaster's crystal (forming / waiting above the player)
var _no_tide_ms := -99999     # last "Not enough tide" popup
var _rmb_was := false

# autoplay hooks (the smoke test can't press real mouse buttons)
var debug_use := false
var debug_cell = null


var _tap_obj := false         # touch: this finger landed on a chest / door / fuse (opens it instead of using the item)
var _talk_hold := false      # the click that opened an NPC's dialogue is still held
var _tap_seen := -1          # touch: the last world tap (Touch.tap_id) already handled


## Touch aim: the finger on the world, else the use stick (its length sets how far blocks
## are placed; tools and weapons reach their full range), else smart aim at the nearest
## creature (weapons), else straight ahead.
func _touch_target(def, ppos: Vector2, reach: float) -> Vector2:
	if Touch.tap:
		return Touch.tap_world
	var r_px: float = reach * world.TILE
	if def != null and def.type == "weapon":
		r_px = maxf(float(def.get("range", 30)), 24.0)
	elif def != null and def.type == "throwable":
		r_px = 120.0
	r_px *= float(Touch.cfg.aim_reach)
	var v: Vector2 = Touch.use_vec
	if v == Vector2.ZERO:
		if Touch.cfg.smart_aim and def != null and def.type in ["weapon", "throwable"]:
			var best = null
			var bd := maxf(r_px * 1.6, 90.0)
			for c in world.targets():
				if c.is_in_group("npcs") or c.is_in_group("props") and not c.has_method("is_dummy"):
					continue                       # smart aim never picks the merfolk boy
				var d: float = c.global_position.distance_to(ppos)
				if d < bd and world.ray_first_solid(ppos, c.global_position) == null:
					bd = d
					best = c
			if best != null:
				return best.global_position
		var dir := Vector2(player.facing, 0)
		if Touch.move.length() > 0.3:
			dir = Touch.move.normalized()
		return ppos + dir * r_px
	if def != null and (def.type in ["block", "wall", "light", "furniture", "rope", "charge"] or def.has("tile")):
		return ppos + v * r_px                 # placing: push the stick further to place further
	return ppos + v.normalized() * r_px


func _object_at(c: Vector2i) -> bool:
	return world.chest_storage(c) != null or (world.objects.has(c) and (Game.items[world.objects[c].id].get("door", false) \
			or Game.items[world.objects[c].id].has("relic") \
			or Game.items[world.objects[c].id].get("seat", false) or Game.items[world.objects[c].id].get("burst", false) \
			or Game.items[world.objects[c].id].get("lamp", false) \
			or Game.items[world.objects[c].id].get("vat", false))) or world.charges.any(func(ch): return is_instance_valid(ch) \
			and Vector2i((ch.global_position / world.TILE).floor()) == c)


func _ready() -> void:
	world = get_parent()
	player = world.get_node("Player")
	crack_tex = load("res://assets/fx/crack.png")
	held = Sprite2D.new()
	add_child(held)


func _process(delta: float) -> void:
	_cool -= delta
	_jaw_cool -= delta
	var def = Game.selected_def()
	if _ice != null and is_instance_valid(_ice) and _ice.state != "fly" \
			and (def == null or str(def.get("style", "")) != "icecaster"):
		_ice.queue_free()                         # put the Icecaster away: its waiting crystal melts
		_ice = null
	var mpos := get_global_mouse_position()
	if debug_cell != null:
		mpos = Vector2(debug_cell) * world.TILE + Vector2(4, 4)
	cursor = Vector2i((mpos / world.TILE).floor())
	var lmb := debug_use or (Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not Game.ui_blocking and not Game.input_locked)
	var rmb := Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not Game.ui_blocking and not Game.input_locked
	var reach := 6.0
	if def != null and def.has("reach"):
		reach = float(def.reach)
	if def != null and def.type == "tool":
		reach *= 1.0 + float(Game.stats().mining_range) / 100.0     # Deadman's Mining Kit: +50%
	var ppos: Vector2 = player.global_position
	var touch := Touch.active() and not debug_use and debug_cell == null
	if touch:                                  # touch: the mouse is ignored (fingers also move it)
		mpos = _touch_target(def, ppos, reach)
		cursor = Vector2i((mpos / world.TILE).floor())
		var u := Touch.using()
		var fresh: bool = Touch.tap and Touch.tap_id != _tap_seen      # a new finger on the world this frame
		_tap_seen = Touch.tap_id
		# a tap on a chest / door / fuse / vat opens it (right-click), unless a tool is in hand:
		# then it breaks it like a left-click (Interact mode still opens it)
		if fresh and _object_at(cursor) and (def == null or def.type != "tool"):
			_tap_obj = true
		if not Touch.tap:
			_tap_obj = false
		lmb = u and not Touch.alt and not _tap_obj
		rmb = (u and Touch.alt and not _tap_obj) or (_tap_obj and fresh)
	if Game.buffs.has("burst") or Game.buffs.has("jetting"):   # Burst! / Pressure Jet: no attacking or items
		lmb = false
		rmb = false
	var lmb_click := lmb and not _lmb_was
	var rmb_click := rmb and not _rmb_was
	_lmb_was = lmb
	_rmb_was = rmb
	if (lmb_click or rmb_click) and not debug_use:
		var n: Node2D = world.npc_at(mpos)            # a click right on an NPC talks, whatever you hold
		if n != null:
			world.talk_npc(n)
			_talk_hold = true
		elif lmb_click or (rmb_click and touch):
			var sp: Node2D = world.pearl_at(mpos, maxf(reach, 4.0) * world.TILE + 8.0)   # a Shining Pearl: any
			if sp != null:                                                          # hit knocks it loose
				sp.take()
				_talk_hold = true
	if _talk_hold:
		if lmb or rmb:
			lmb = false                               # held on from the click that opened the talk: no swing
			rmb = false
			lmb_click = false
			rmb_click = false
		else:
			_talk_hold = false
	_aim = (mpos - ppos).normalized() if mpos != ppos else Vector2(player.facing, 0)
	cursor_ok = centre_of(cursor).distance_to(ppos) <= reach * world.TILE + 4.0
	show_cursor = def != null and (def.type in ["block", "wall", "light", "furniture", "rope", "charge"] or def.has("tile") or def.has("seed") or def.has("grow")) \
			and (not touch or Touch.using())
	has_target = false

	# right-click opens / lights / toggles; so does left-click unless a tool is in hand (then it breaks)
	var door_any: bool = rmb_click or (lmb_click and (def == null or def.type != "tool"))
	var door_click: bool = door_any and cursor_ok
	if door_click and world.light_at(cursor):
		pass                           # dynamite: click lights the fuse
	elif door_click and world.farm.vat_click(cursor):
		pass                           # Algae Vat: fill with kelp / check / empty
	elif world.chest_storage(cursor) != null and (door_click or (door_any and world.chest_in_reach(cursor, player.global_position))):
		# chests have their own reach (CHEST_REACH), past the held tool's
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if not world.chest_in_reach(cursor, player.global_position):
			_say("Too far away")                  # chests open within CHEST_REACH blocks, nothing in between
		elif hud:
			var o: Dictionary = world.objects[cursor]
			hud.open_chest(o.storage, o.origin, Game.items[o.id].display)
	elif (lmb_click or rmb_click) and cursor_ok and world.tap_statue(mpos):
		pass                           # the crab statue: a click with anything (or nothing) in hand wakes it
	elif door_click and (world.toggle_door(cursor) or world.toggle_lamp(cursor) or world.tap_relic(cursor)
			or world.tap_seat(cursor) or world.tap_burst(cursor) or world.tap_lab_beacon(cursor) or world.tap_bell(cursor) or world.tanks.tap(cursor)):
		pass
	elif world.tanks.holding() and (def == null or def.type != "net"):
		if lmb_click or rmb_click:
			_say("Your hands are full: use a net to let it go")
		_reset()                       # a creature in your net: no attacking, mining or using things
	elif def == null or (Game.riding and def.type in ["tool", "weapon", "throwable", "charge"]):
		_reset()                       # no attacking (or mining) while riding a mount
	elif Game.bound() and (def.has("seed") or def.has("tile") or def.type in ["block", "wall", "rope", "charge", "light", "furniture"]):
		if lmb_click:
			_bind_say()                    # Evil Bind (boss fight): nothing can be placed
	elif def.has("summon"):
		_use_summon(def, lmb, delta)
	elif def.has("grow"):                              # bonemeal: a seedling shoots up to full height
		if lmb and cursor_ok and _cool <= 0.0:
			_cool = 0.3
			var why: String = world.farm.bonemeal(cursor)
			if why == "":
				Game.consume_selected()
				_start_swing()
			elif lmb_click:
				_say(why)
	elif def.has("seed"):                              # kelp / glowing kelp seed: plant on sand or plant mush
		if lmb and cursor_ok and _cool <= 0.0 and world.farm.plant(cursor, str(def.seed)):
			Game.consume_selected()
			_cool = 0.2
			_start_swing()
	else:
		match def.type:
			"net": _use_net(def, lmb_click, mpos)
			"tool": _use_tool(def, lmb, rmb, delta, mpos, reach)
			"weapon":
				match str(def.get("style", "")):
					"sword": _use_sword(def, lmb)
					"harpoon": _use_harpoon(def, lmb_click, mpos)
					"book": _use_book(def, lmb, delta)
					"launcher": _use_launcher(def, lmb, mpos)
					"gun": _use_gun(def, lmb, mpos)
					"boomerang": _use_boomerang(def, lmb, mpos)
					"jaws": _use_jaws(def, lmb, mpos)
					"tentacles": _use_tentacles(def, lmb)
					"bloop": _use_bloop(def, lmb)
					"whip": _use_whip(def, lmb)
					"icecaster": _use_icecaster(def, lmb_click)
					"pulser": _use_pulser(def, lmb, mpos)
					"boltrain": _use_boltrain(def, lmb, mpos)
					"icebreaker": _use_icebreaker(def, lmb)
					"lance": _use_lance(def, lmb)
					"piston": _use_piston(def, lmb)
					"laser": _use_laser(def, lmb)
					_: _use_weapon(def, lmb)
			"block", "material" when def.has("tile"):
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
				if lmb and cursor_ok and _cool <= 0.0 and world.place_rope(cursor, str(def.id)):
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
			"accessory":
				if lmb_click and _cool <= 0.0 and def.get("clock", false):     # Pocket Watch: check the time
					_cool = 0.6
					Game.popup.emit(player.global_position + Vector2(0, -16), Game.clock_text(), Color(1.0, 0.88, 0.5))
			"mount":
				if lmb_click and _cool <= 0.0:
					_cool = 0.3
					player.toggle_ride(def)
			"hook":
				if lmb_click and _cool <= 0.0:
					_cool = 0.15
					player.fire_hook(mpos, def)
			"furniture" when def.has("tank"):             # tanks: centred on the cursor, ghost + reason (tanks.gd)
				if lmb_click and _cool <= 0.0:
					_cool = 0.25
					if not cursor_ok:
						Game.popup.emit(centre_of(cursor), "Too far away", Color(1.0, 0.6, 0.5))
					elif world.tanks.try_place(cursor, def):
						Game.consume_selected()
						_start_swing()
			"furniture" when big_piece(def):              # big furniture: centred on the cursor, ghost + reason
				if lmb_click and _cool <= 0.0:
					_cool = 0.25
					var bp := big_anchor(cursor, def)
					var why: String = world.place_check(bp, def) if cursor_ok else "Too far away"
					if why != "":
						Game.popup.emit(centre_of(cursor), why, Color(1.0, 0.6, 0.5))
					elif world.place_object(bp, def.id):
						world.objects[bp]["placed"] = true
						Game.consume_selected()
						_start_swing()
			"light", "furniture":
				if lmb and cursor_ok and _cool <= 0.0 and world.place_object(cursor, def.id):
					world.objects[cursor]["placed"] = true   # yours (Autostack only uses chests you placed)
					Game.consume_selected()
					_cool = 0.25
					_start_swing()
	_update_held(def, delta)
	_tick_shine(def, lmb, delta)
	queue_redraw()


var _bind_t := 0


func _bind_say() -> void:
	var now := Time.get_ticks_msec()
	if now - _bind_t > 1500:                          # once in a while, not every frame the button is held
		_bind_t = now
		Game.popup.emit(player.global_position + Vector2(0, -16), "Evil Bind: no building or mining in a boss fight",
				Color(0.85, 0.5, 1.0))


func _say(t: String) -> void:
	Game.popup.emit(player.global_position + Vector2(0, -16), t, Color(1.0, 0.75, 0.55))


func _reset() -> void:
	group = []
	progress = 0.0
	target = Vector2i(-9999, -9999)


func _start_swing() -> void:
	if _swing_t < 0.0:
		_swing_t = 0.0
		_swing_hit = false


var _chest_say_ms := -100000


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
	if Game.bound():                                  # Evil Bind (boss fight): no mining, digging or breaking
		has_target = false
		progress = 0.0
		group = []
		_bind_say()
		return
	if lmb and def.get("hammer", false):              # hammer: reshape the block under the cursor
		has_target = cursor_ok and world.solid.has(cursor)
		target = cursor
		if has_target and _cool <= 0.0:
			if world.hammer(cursor):
				world.dust.puff(centre_of(cursor), Vector2(0, -6), world.mat_color(int(world.solid[cursor])), 4)
			_cool = float(def.get("cooldown", 0.35))
		return
	if lmb:
		# rubble, placed objects and plants are handled right under the cursor
		if cursor_ok and (world.rubble.has(cursor) or world.coral and world.coral.has(cursor)):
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
		var jf: Vector2i = world.julium_at(cursor) if cursor_ok else world.NO_CELL
		if jf != world.NO_CELL:                      # julium ore: a tier 4+ tool chips it off
			if _cool <= 0.0:
				var why: String = world.hit_julium(jf, def)
				if why != "" and Time.get_ticks_msec() - _no_tide_ms > 1500:
					_no_tide_ms = Time.get_ticks_msec()     # (shares the "not enough tide" throttle)
					_say(why)
				_cool = use_time(def)
				_start_swing()
			return
		var chest_far: bool = cursor_ok and world.chest_storage(cursor) != null \
				and (not world.chest_in_reach(cursor, player.global_position) or not world.chest_empty(cursor))
		if chest_far and Time.get_ticks_msec() - _chest_say_ms > 1500:   # a chest it can't break: say why
			_chest_say_ms = Time.get_ticks_msec()        # (now and then), but keep mining toward it
			_say("Too far away" if not world.chest_in_reach(cursor, player.global_position) else "Empty the chest first")
		if cursor_ok and world.objects.has(cursor) and not chest_far:
			var reso: bool = Game.items[world.objects[cursor].id].get("resonant", false)
			if _cool <= 0.0 and reso and int(def.get("tier", 0)) < RESONANT_TIER:
				world.resonate(cursor)                  # too soft a tool: the crystal just rings
				_cool = 0.3
				return
			if _cool <= 0.0 and reso:
				world.resonate(cursor, true)            # mined: it rings out its light one last time
			if _cool <= 0.0 and world.chest_storage(cursor) != null:
				if not world.chest_in_reach(cursor, player.global_position):
					_say("Too far away")
					_cool = 0.6
					return
				if not world.chest_empty(cursor):
					_say("Empty the chest first")      # only an empty chest breaks
					_cool = 0.6
					return
			if _cool <= 0.0:
				var id: String = world.remove_object(cursor)
				if id != "":
					world.spawn_drop(centre_of(cursor), id, 1)
				_cool = 0.25
			return
		var limit: Vector2 = ppos + (mpos - ppos).limit_length(reach * world.TILE + 4.0)
		var hit = _near_first(def, ppos, mpos, world.ray_first_solid(ppos, limit))
		if hit == null:
			if cursor_ok and world.cut_plant(cursor):
				return
			if Touch.active() and Touch.tap and cursor_ok and world.wall.has(cursor):
				_mine(def, cursor, true, delta)        # touch (no right button): a tap with nothing solid in the way digs the wall
				return
			_reset()
			return
		var cells := _smart_cells(def, hit)          # smart mining: the nearest block of the passage first
		var keep: Array = group.filter(func(c): return world.solid.has(c))
		var reach_px: float = reach * world.TILE + 4.0
		if _group_mode in ["down", "up"] and not keep.is_empty() \
				and keep.all(func(c): return centre_of(c).distance_to(ppos) <= reach_px):
			cells = keep                               # up / down: the row's last block is finished even after
			_mode = _group_mode                        # the diver shifts or sinks a little
		elif _mode == _group_mode and not keep.is_empty() and keep.any(func(c): return absi(c.x - hit.x) <= 2 and absi(c.y - hit.y) <= 2):
			cells = keep                               # finish the passage already started before moving on
		group = cells
		_group_mode = _mode
		var best: Vector2i = hit
		var bd := INF
		for c in cells:
			var d := ppos.distance_squared_to(centre_of(c))
			if _mode in ["down", "up"]:                # one by one, the block you're NOT over first: you stay
				d = -absf(centre_of(c).x - ppos.x)      # standing on the other, then drop into a 2-wide hole
			if d < bd:
				bd = d
				best = c
		_mine(def, best, false, delta)
	else:
		if not cursor_ok or world.solid.has(cursor) or not world.wall.has(cursor):
			_reset()
			return
		_mine(def, cursor, true, delta)


## Seconds between a tool's swings: its `use_time` (hammers: `cooldown`) cut by mining speed bonuses.
static func use_time(def: Dictionary) -> float:
	return maxf(0.04, float(def.get("use_time", def.get("cooldown", 0.25))) / Game.mining_speed())


func _mine(def: Dictionary, cell: Vector2i, wall_mode: bool, delta: float) -> void:
	var m: int = int(world.wall[cell]) % world.NAT if wall_mode else int(world.solid[cell])   # crafted walls are material + NAT
	has_target = true
	if world.protected.has(cell) or (not wall_mode and int(world.TIER[m]) > int(def.tier)):
		progress = 0.0
		target = cell
		return          # too hard for this tool: the target box turns red
	if wall_mode:
		group = []
	if cell != target or wall_mode != mining_wall:
		target = cell
		mining_wall = wall_mode
		progress = 0.0
	# one swing every use_time (mining speed bonuses shorten it): power damage, x soft_bonus on soft
	# ground, against the block's HP (walls half). The crack overlay shows progress = damage / HP.
	if _cool > 0.0:
		return
	_cool = use_time(def)
	var hp: float = world.block_hp(m) * (0.5 if wall_mode else 1.0)
	var soft: bool = m in world.SOFT
	progress += float(def.power) * (float(def.get("soft_bonus", 1.0)) if soft else 1.0) / maxf(hp, 1.0)
	world.dust.puff(centre_of(cell), Vector2(0, -6), world.mat_color(m), 2)
	if progress >= 1.0:
		if wall_mode:
			var r: int = world.break_wall(cell)
			if r >= 0:
				world.dust.shatter(centre_of(cell), world.mat_color(r % world.NAT), true)   # a smaller, dimmer burst
				if r >= world.NAT and world.WALL_DROP[r - world.NAT] != "":   # natural walls drop nothing
					world.spawn_drop(centre_of(cell), world.WALL_DROP[r - world.NAT], 1)
		else:
			var got: int = world.break_tile(cell)
			if got >= 0:
				world.dust.shatter(centre_of(cell), world.mat_color(got))      # the block bursts into chips
				if world.DROP[got] != "":
					world.spawn_drop(centre_of(cell), world.DROP[got], 1)
		_reset()


## Smart mining (Controls setting, on by default): swimming toward the block you mine digs
## a passage the diver fits through - sideways the three cells of their height in that column,
## up / down two cells wide. Only blocks this tool can break (and not protected ones) join.
## The blocks are mined one at a time, nearest first.
## Mining prefers the blocks touching you: of the solid blocks round the diver's body, the one
## best in line with the aim (within NEAR_CONE) beats a block further along the aim ray.
const NEAR_CONE := 0.77               # cos 40 degrees


func _near_first(def: Dictionary, ppos: Vector2, mpos: Vector2, hit):
	var dir := mpos - ppos
	if dir.length() < 1.0:
		return hit
	dir = dir.normalized()
	var T: float = world.TILE
	var top := floori((ppos.y - 9.9) / T)
	var bottom := floori((ppos.y + 9.9) / T)
	var pcx := floori(ppos.x / T)
	var best = null
	var bs := -INF
	for y in range(top - 1, bottom + 2):
		for x in range(pcx - 1, pcx + 2):
			var c := Vector2i(x, y)
			if not world.solid.has(c) or world.protected.has(c) or int(world.TIER[int(world.solid[c])]) > int(def.get("tier", 0)):
				continue
			var to := centre_of(c) - ppos
			var dot := dir.dot(to.normalized())
			if dot < NEAR_CONE:
				continue
			var sc := dot - to.length() / (T * 3.0)
			if sc > bs:
				bs = sc
				best = c
	if best == null:
		return hit
	if hit == null or centre_of(best).distance_to(ppos) < centre_of(hit).distance_to(ppos):
		return best
	return hit


const DIAG_MIN := 30.0       # swim direction: 30-45 deg off an axis = diagonal (keys give 45)
const DIAG_AIM_MIN := 25.0   # aim at the cell must also be this far off an axis

func _smart_cells(def: Dictionary, cell: Vector2i) -> Array:
	var out: Array = [cell]
	_mode = ""
	if not Touch.cfg.get("smart_mining", true):
		return out
	var mv: Vector2 = Input.get_vector("move_left", "move_right", "swim_up", "swim_down") + Touch.move
	if mv.length() < 0.35:
		return out
	var pp: Vector2 = player.global_position
	var T: float = world.TILE
	var pc := Vector2i(floori(pp.x / T), floori(pp.y / T))
	var feet := floori((pp.y + 9.0) / T)
	var ok := func(c: Vector2i) -> bool:
		return world.solid.has(c) and world.in_world(c) and not world.protected.has(c) \
				and int(world.TIER[int(world.solid[c])]) <= int(def.tier)
	# diagonal only near 45 deg: both the swim direction and the aim (player -> cell) must sit
	# more than DIAG_MIN degrees off the nearest axis, so straight-ish down / up / sideways wins
	var aim := Vector2(cell) + Vector2(0.5, 0.5) - pp / T
	var off_axis := func(v: Vector2) -> float:
		return rad_to_deg(atan2(minf(absf(v.x), absf(v.y)), maxf(absf(v.x), absf(v.y))))
	var diag: bool = off_axis.call(mv) > DIAG_MIN and off_axis.call(aim) > DIAG_AIM_MIN
	if diag:                                      # diagonal: the column ahead, shifted a row up / down
		var sx := signi(int(signf(mv.x)))
		var sy := signi(int(signf(mv.y)))
		var dx := cell.x - pc.x
		if dx != 0 and signi(dx) == sx and absi(dx) <= 2 and (cell.y - pc.y) * sy >= 0 and absi(cell.y - pc.y) <= 3:
			var x := pc.x + sx
			var cells: Array = []
			for r in range(feet - 2 + sy, feet + 1 + sy):
				if ok.call(Vector2i(x, r)):
					cells.append(Vector2i(x, r))
			var tip := Vector2i(pc.x, (feet + 1) if sy > 0 else (feet - 3))   # the block over the head / under the tail
			if ok.call(tip):
				cells.append(tip)
			if not cells.is_empty():
				_mode = "diag%d%d" % [sx, sy]
				return cells
	if absf(mv.x) >= absf(mv.y):                  # sideways: the nearest column in front, 3 tall
		var side := signi(cell.x - pc.x)
		if side == 0 or side != signi(int(signf(mv.x))) or absi(cell.x - pc.x) > 2:
			return out
		_mode = "side%d" % side
		var x := pc.x + side
		while true:
			var col: Array = []
			for r in range(feet - 2, feet + 1):
				if ok.call(Vector2i(x, r)):
					col.append(Vector2i(x, r))
			if not col.is_empty():
				return col
			if x == cell.x:
				break
			x += side
	else:                                         # up / down: the nearest row ahead, 2 wide
		var vs := signi(int(signf(mv.y)))
		var bottom := floori((pp.y + 9.9) / T)        # the rows the diver's body (20 px tall) is in
		var top := floori((pp.y - 9.9) / T)
		var end := bottom if vs > 0 else top          # the body's own last row (a slope / half block may share it)
		var y := end + vs                              # the first row past the head / tail
		if absi(cell.x - pc.x) > 1:
			return out
		# the two columns: the one aimed at, and its neighbour on the side of the diver's centre
		var other := cell.x + (1 if pp.x > (cell.x + 0.5) * T else -1)
		if cell.x == pc.x:
			other = pc.x - 1 if fposmod(pp.x / T, 1.0) < 0.5 else pc.x + 1
		# resting on a slope or half block: its row is the body's own row, so start there (only shaped
		# blocks count in that row; a full block beside your feet is a wall, not the floor)
		for xx in [cell.x, other]:
			var c := Vector2i(xx, end)
			if world.shape.has(c) and ok.call(c):
				y = end
				break
		if (cell.y - y) * vs < 0 or absi(cell.y - y) > 2:
			return out
		_mode = "down" if vs > 0 else "up"
		for i in 3:
			var row: Array = []
			for xx in [cell.x, other]:
				var c := Vector2i(xx, y)
				if ok.call(c) and (y != end or world.shape.has(c)):
					row.append(c)
			if not row.is_empty():
				return row
			if y == cell.y:
				break
			y += vs
	return out


func _use_weapon(def: Dictionary, lmb: bool) -> void:
	_reset()
	if lmb and _cool <= 0.0:
		if cursor_ok and (world.rubble.has(cursor) or world.coral and world.coral.has(cursor)):
			world.break_rubble(cursor)
		_thrust_len = float(def.cooldown) * 0.85 / Game.attack_speed()
		_thrust = 1.0
		_cool = float(def.cooldown) / Game.attack_speed()
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)
		world.attack(player.global_position, _aim, float(def.range), float(def.damage) * Game.damage_mult(), float(def.knockback))
		if def.has("grip"):
			_show_thrust(def)


## Big furniture (BIG_W wide or BIG_H tall, not hung / fences) gets a placement ghost, centred on
## the cursor and dropped onto the floor below (big_anchor), green when it fits, red when not.
const BIG_W := 3
const BIG_H := 4


func big_piece(def) -> bool:
	return def != null and def.get("type", "") == "furniture" and not def.has("tank") and not def.has("fence") \
			and not def.get("hang", false) and (int(def.get("w", 1)) >= BIG_W or int(def.get("h", 1)) >= BIG_H)


func big_anchor(cur: Vector2i, def: Dictionary) -> Vector2i:
	var w := int(def.get("w", 1))
	var p := Vector2i(cur.x - w / 2, cur.y)
	for k in 4:                                  # drop onto the floor just below the cursor
		var floor_ok := true
		for dx in w:
			if not world.solid.has(p + Vector2i(dx, 1)):
				floor_ok = false
				break
		if floor_ok:
			break
		p.y += 1
	return p


func _draw_big_ghost(def: Dictionary) -> void:
	var p := big_anchor(cursor, def)
	var ok: bool = cursor_ok and world.place_check(p, def) == ""
	var T: float = world.TILE
	var w := int(def.get("w", 1))
	var h := int(def.get("h", 1))
	var col := Color(0.7, 1.0, 0.75, 0.7) if ok else Color(1.0, 0.5, 0.45, 0.65)
	var box := Rect2(Vector2(p.x, p.y - h + 1) * T, Vector2(w, h) * T)
	draw_rect(box, Color(col.r, col.g, col.b, 0.05))
	var tex: Texture2D = def.world_tex if not def.has("sprite") else load("res://" + str(def.sprite))
	if tex:
		draw_texture(tex, Vector2(p.x * T - 1, (p.y + 1) * T - tex.get_height() + 2), col)
	draw_rect(box, Color(col.r, col.g, col.b, 0.9), false, 1.0)


func _additive() -> CanvasItemMaterial:
	if _fx_add == null:
		_fx_add = CanvasItemMaterial.new()
		_fx_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_fx_add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _fx_add


## A sword's slash: the crescent sheet for its reach, the row for the swing's lean, its colour.
func _show_slash(def: Dictionary, f: float) -> void:
	if _slash_spr == null:
		_slash_spr = Sprite2D.new()
		_slash_spr.material = _additive()
		_slash_spr.z_index = 1
		add_child(_slash_spr)
	var r := float(def.get("range", 20))
	_slash_spr.texture = load("res://assets/items/slash_%s.png" % ("s" if r <= 16.0 else ("m" if r <= 32.0 else "l")))
	_slash_spr.hframes = SLASH_FRAMES
	_slash_spr.vframes = 5
	var lean := clampf(atan2(_slash_dir.y, absf(_slash_dir.x)), -0.6, 0.6)
	_slash_row = clampi(int(round((lean + 0.6) / 0.3)), 0, 4)
	_slash_spr.flip_h = f < 0.0
	_slash_spr.modulate = SWING_COL.get(str(def.id), Color(0.9, 0.95, 1.0))
	_slash_spr.frame = _slash_row * SLASH_FRAMES
	_slash_spr.visible = true


## A spear's jab: a speed streak and a glint on the tip (thrust_fx: 16 angles x 4 frames).
func _show_thrust(def: Dictionary) -> void:
	thrust_fx(def, player.global_position + _aim * float(def.range) * 0.92, _aim)


## The jab / crack burst at `at` pointing along `d` (also used by the Kelp Lash, Piston Fist, Royal Lance).
func thrust_fx(def: Dictionary, at: Vector2, d: Vector2) -> void:
	var fx := Sprite2D.new()
	fx.texture = load("res://assets/items/thrust_fx.png")
	fx.hframes = 16 * THRUST_FRAMES
	var ai := int(round(fposmod(d.angle(), TAU) / TAU * 16.0)) % 16
	fx.frame = ai * THRUST_FRAMES
	fx.material = _additive()
	fx.modulate = SWING_COL.get(str(def.id), Color(0.9, 0.95, 1.0))
	fx.global_position = at.round()
	fx.z_index = 6
	world.add_child(fx)
	var tw := fx.create_tween()
	tw.tween_method(func(k: float): fx.frame = ai * THRUST_FRAMES + mini(THRUST_FRAMES - 1, int(k)), 0.0, float(THRUST_FRAMES), 0.2)
	tw.tween_callback(fx.queue_free)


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
		_show_slash(def, f)
		var struck: Array = world.attack_arc(player.global_position, _slash_dir, float(def.range), 1.0,
				float(def.damage) * Game.damage_mult(), float(def.knockback))
		if def.has("ray_damage"):                        # Ray Sweeper: a ray sweeps through each creature struck
			for c in struck.slice(0, 3):
				if is_instance_valid(c) and not c.is_in_group("props"):   # also when the swing killed it
					world.ray_sweep(def, player.global_position, c.global_position)


## Kelp Lash: a fast whip crack toward the cursor (4 tiles), hitting everything along it.
func _use_whip(def: Dictionary, lmb: bool) -> void:
	_reset()
	if lmb and _cool <= 0.0:
		_cool = float(def.cooldown) / Game.attack_speed()
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)
		_whip = 1.0
		_whip_dir = _aim
		_whip_len = float(def.range)
		_swing_t = 0.0
		_swing_hit = true
		var w := Node2D.new()                         # the lash itself (whip.gd): swings, curls, cracks
		w.set_script(preload("res://scripts/whip.gd"))
		world.add_child(w)
		w.setup(world, def, _aim)


## Icecaster: a click forms a crystal above you; it fires itself at the closest enemy. With
## none around, more clicks grow the waiting crystal (ice_crystal.gd).
func _use_icecaster(def: Dictionary, click: bool) -> void:
	_reset()
	if not click or _cool > 0.0:
		return
	var cost := float(def.get("tide_cost", 0))        # a tidal weapon: every click spends Tidal Charge
	var waiting: bool = _ice != null and is_instance_valid(_ice) and _ice.state != "fly"
	if waiting and not _ice.can_grow():
		return                                        # already full size: nothing to spend on
	if not Game.spend_tide(cost):
		_cool = 0.25
		if Time.get_ticks_msec() - _no_tide_ms > 1500:
			_no_tide_ms = Time.get_ticks_msec()
			Game.popup.emit(player.global_position + Vector2(0, -14), "Not enough tide", Color(0.55, 0.75, 1.0))
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	if waiting:
		_ice.grow()
		return
	_ice = Node2D.new()
	_ice.set_script(preload("res://scripts/ice_crystal.gd"))
	world.add_child(_ice)
	_ice.setup(world, player, float(def.damage))


## Crystal Pulser (tidal): each wave costs `tide_cost` and travels toward the cursor
## (pulse_wave.gd). Holding the button keeps firing at its cooldown.
func _use_pulser(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	if not lmb or _cool > 0.0:
		return
	if not Game.spend_tide(float(def.get("tide_cost", 0))):
		_cool = 0.25
		if Time.get_ticks_msec() - _no_tide_ms > 1500:
			_no_tide_ms = Time.get_ticks_msec()
			Game.popup.emit(player.global_position + Vector2(0, -14), "Not enough tide", Color(0.55, 0.75, 1.0))
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	_thrust_len = 0.2
	_thrust = 1.0
	var w := Node2D.new()
	w.set_script(preload("res://scripts/pulse_wave.gd"))
	world.add_child(w)
	w.setup(world, def, player.global_position + _aim * 8.0, mpos)


## Ocean's Boltshot: hold to call a bolt onto the aimed spot every `cooldown` s (boltrain.gd),
## within `range` px of you.
func _use_boltrain(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if not lmb or _cool > 0.0:
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	var pp: Vector2 = player.global_position
	var to := mpos - pp
	var target := pp + to.limit_length(float(def.get("range", 320)))
	if absf(to.x) > 0.05:
		player.facing = signf(to.x)
	var b := Node2D.new()
	b.set_script(preload("res://scripts/boltrain.gd"))
	world.add_child(b)
	b.setup(world, def, target)


## Nets (tanks.gd): a click throws the net toward the cursor; holding a catch, a click lets it go
## in front of you (into a tank if you are inside one).
func _use_net(def: Dictionary, click: bool, mpos: Vector2) -> void:
	_reset()
	if not click or _cool > 0.0:
		return
	_cool = 0.5
	var pp: Vector2 = player.global_position
	if absf(mpos.x - pp.x) > 0.05:
		player.facing = signf(mpos.x - pp.x)
	if world.tanks.holding():
		world.tanks.release(pp + Vector2(player.facing * 12.0, 0))
		_start_swing()
		return
	if is_instance_valid(world.tanks.net_out):
		return                                    # one net in the water at a time
	var n := Node2D.new()
	n.set_script(preload("res://scripts/net_throw.gd"))
	world.add_child(n)
	n.setup(world, def, pp + Vector2(player.facing * 4.0, -2.0), mpos)
	_start_swing()


const HARPOON_REST := 0.3               # at least this long between the harpoon coming back and the next throw


func _use_harpoon(def: Dictionary, click: bool, mpos: Vector2) -> void:
	_reset()
	if _harpoon != null and not is_instance_valid(_harpoon):
		_harpoon = null                                  # just came back: a short rest before the next throw
		_cool = maxf(_cool, HARPOON_REST)
		if def.has("throw_speed"):                       # maces: the use time counts from the catch (no spamming)
			_cool = maxf(_cool, float(def.cooldown) / Game.attack_speed())
	if click and _cool <= 0.0 and (_harpoon == null or not is_instance_valid(_harpoon)):
		_cool = float(def.cooldown) / Game.attack_speed()
		_harpoon = Node2D.new()
		_harpoon.set_script(preload("res://scripts/harpoon.gd"))
		world.add_child(_harpoon)
		_harpoon.setup(world, def, mpos)
		if absf(_aim.x) > 0.05:
			player.facing = signf(_aim.x)


## Sand Launcher: each shot fires a blob of sand (sand_blob.gd) and uses 1 of its `ammo`.
var _rang: Node2D = null                 # the Crabarang in the air
var _jaw_cool := 0.0                     # Jaws of Death: the bite's own cooldown
var _tentacles: Node2D = null            # Tentacle Hell's writhing mass (tentacle_hell.gd)
var _icebreaker: Node2D = null           # the Icebreaker's spinning lance while held (icebreaker.gd)
var _lance: Node2D = null                # the Royal Lance while out (royal_lance.gd)
var _piston: Node2D = null               # the Piston Fist while punching (piston_fist.gd)
var _laser: Node2D = null                # the S.E.A.P. Laser beam while held (laser_beam.gd)
var _bloop: Node2D = null                # the Bloop Cannon shot while it charges (bloop_cannon.gd)


## Bloop Cannon: a click starts the charge (only with the tide for it); the shot follows the aim
## and the muzzle until it fires. cooldown counts from the shot.
## Icebreaker: held out like a drill while the button is down (icebreaker.gd drills, and fires
## an icicle each second when there is tide for it).
func _use_icebreaker(def: Dictionary, lmb: bool) -> void:
	_reset()
	if absf(_aim.x) > 0.05 and lmb:
		player.facing = signf(_aim.x)
	if lmb and (_icebreaker == null or not is_instance_valid(_icebreaker)):
		_icebreaker = Node2D.new()
		_icebreaker.set_script(preload("res://scripts/icebreaker.gd"))
		world.add_child(_icebreaker)
		_icebreaker.setup(world, def)
	if _icebreaker != null and is_instance_valid(_icebreaker):
		_icebreaker.active = lmb
		if lmb:
			_icebreaker.aim = _aim


## Royal Lance: a thrust that stays out pointing one way for `hold` s (royal_lance.gd), then
## draws back; usable again once it is back in the hand.
func _use_lance(def: Dictionary, lmb: bool) -> void:
	_reset()
	if not lmb or _cool > 0.0 or (_lance != null and is_instance_valid(_lance)):
		return
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	_cool = float(def.get("cooldown", 0.1)) / Game.attack_speed()
	_lance = Node2D.new()
	_lance.set_script(preload("res://scripts/royal_lance.gd"))
	world.add_child(_lance)
	_lance.setup(world, def, _aim)


## Piston Fist: a punch out along a rod and back (piston_fist.gd); the next one no sooner than
## def.cooldown after it was thrown and never while one is still out.
func _use_piston(def: Dictionary, lmb: bool) -> void:
	_reset()
	if not lmb or _cool > 0.0 or (_piston != null and is_instance_valid(_piston)):
		return
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	_cool = float(def.get("cooldown", 0.2)) / Game.attack_speed()
	_piston = Node2D.new()
	_piston.set_script(preload("res://scripts/piston_fist.gd"))
	world.add_child(_piston)
	_piston.setup(world, def, _aim)


## S.E.A.P. Laser: a beam while held (laser_beam.gd), draining tide.
func _use_laser(def: Dictionary, lmb: bool) -> void:
	_reset()
	if absf(_aim.x) > 0.05 and lmb:
		player.facing = signf(_aim.x)
	if lmb and (_laser == null or not is_instance_valid(_laser)):
		_laser = Node2D.new()
		_laser.set_script(preload("res://scripts/laser_beam.gd"))
		world.add_child(_laser)
		_laser.setup(world, def)
	if _laser != null and is_instance_valid(_laser):
		_laser.active = lmb
		if lmb:
			_laser.aim = _aim


func _use_bloop(def: Dictionary, lmb: bool) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	var charging: bool = _bloop != null and is_instance_valid(_bloop) and _bloop.state == "charge"
	if charging:
		_bloop.aim = _aim
		_bloop.muzzle = player.global_position + Vector2(0, 1) + _aim * 22.0
		_thrust = 0.35 + 0.15 * sin(Time.get_ticks_msec() * 0.06)   # the cannon shudders
		_thrust_len = 0.2
		return
	if not lmb or _cool > 0.0:
		return
	var cost := float(def.get("tide_cost", 50))
	if not Game.god() and Game.tide + 0.001 < cost:
		Game.tide_short = 0.5                          # the tide orbs flash: not enough
		return
	_cool = (float(def.get("charge", 0.9)) + float(def.cooldown)) / Game.attack_speed()
	_bloop = Node2D.new()
	_bloop.set_script(preload("res://scripts/bloop_cannon.gd"))
	world.add_child(_bloop)
	_bloop.setup(world, def)
	_bloop.aim = _aim
	_bloop.muzzle = player.global_position + Vector2(0, 1) + _aim * 22.0


## Tentacle Hell: held = the tentacles lash toward the cursor; let go and they pull back in.
func _use_tentacles(def: Dictionary, lmb: bool) -> void:
	_reset()
	if absf(_aim.x) > 0.05 and lmb:
		player.facing = signf(_aim.x)
	if lmb and (_tentacles == null or not is_instance_valid(_tentacles)):
		_tentacles = Node2D.new()
		_tentacles.set_script(preload("res://scripts/tentacle_hell.gd"))
		world.add_child(_tentacles)
		_tentacles.setup(world, def)
	if _tentacles != null and is_instance_valid(_tentacles):
		_tentacles.active = lmb
		_tentacles.aim = _aim


## Jaws of Death: the staff jabs like a spear (its own cooldown) and, when the cursor is between
## bite_min and bite_max px away, a megalodon's jaws snap there (jaws_bite.gd, bite_cooldown).
## No knockback from either.
func _use_jaws(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_use_weapon(def, lmb)
	if not lmb or _jaw_cool > 0.0:
		return
	var d := mpos.distance_to(player.global_position)
	if d < float(def.get("bite_min", 40)) or d > float(def.get("bite_max", 400)):
		return
	_jaw_cool = float(def.get("bite_cooldown", 1.0)) / Game.attack_speed()
	var j := Sprite2D.new()
	j.set_script(preload("res://scripts/jaws_bite.gd"))
	world.add_child(j)
	j.setup(world, mpos, float(def.get("bite_damage", 1500)), float(def.get("bite_size", 40)))


## Crabarang: throw it toward the cursor; it comes back by itself (crabarang.gd). One at a time.
func _use_boomerang(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	if _rang != null and is_instance_valid(_rang):
		return                                         # still in the air
	if _rang != null:                                  # just caught: 0.5 s before the next throw
		_rang = null
		_cool = maxf(_cool, 0.5)
	if not lmb or _cool > 0.0:
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	_rang = Sprite2D.new()
	_rang.set_script(preload("res://scripts/crabarang.gd"))
	world.add_child(_rang)
	_rang.setup(world, def, player.global_position + Vector2(0, -2) + _aim * 8.0, mpos)
	_start_swing()


func _use_launcher(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	if not lmb or _cool > 0.0:
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	var ammo := Game.find_ammo(str(def.get("ammo", "ball")))
	if ammo == "":
		Game.popup.emit(player.global_position + Vector2(0, -14), "No " + Game.ammo_name(str(def.get("ammo", "ball"))), Color(0.9, 0.8, 0.6))
		return
	Game.use_ammo(ammo, 1)                    # ammo slots first, then the bag
	def = Game.with_ammo(def, ammo)
	var gc := Color(str(def.get("blob_col", "d9bc80")))
	_thrust_len = 0.25
	_thrust = 1.0
	var muzzle: Vector2 = player.global_position + Vector2(0, 1) + _aim * 20.0
	world.fire_sand(def, muzzle, mpos)
	for k in 10:                                               # the muzzle blast: a cone of sand and a puff
		var a := _aim.angle() + randf_range(-0.45, 0.45)
		world.dust.puff(muzzle, Vector2.from_angle(a) * randf_range(30, 90), gc, 1)
	world.dust.puff(muzzle, _aim * 8.0, gc.lightened(0.3), 6)
	world.dust.puff(player.global_position + Vector2(0, -6), Vector2(0, -10), gc.darkened(0.1), 2)   # spill from the hopper
	world._shake = maxf(world._shake, 0.18)
	player.velocity -= _aim * 25.0                             # recoil


## Guns (Kelp Gun, Turtle Launcher, Julium Gun; turtle_guns.py): hold to fire gun_shot.gd shots
## toward the cursor. `volley` shots fan out over `fan` rad, staggered VOLLEY_GAP s apart, each a
## random variant of `shots`; `ammo` (if any) is spent once per trigger pull.
const VOLLEY_GAP := 0.07

func _use_gun(def: Dictionary, lmb: bool, mpos: Vector2) -> void:
	_reset()
	if absf(_aim.x) > 0.05:
		player.facing = signf(_aim.x)
	if not lmb or _cool > 0.0:
		return
	_cool = float(def.cooldown) / Game.attack_speed()
	if def.has("tide_cost") and not Game.spend_tide(float(def.tide_cost)):
		return                                             # tidal guns (Gulper Gun): not enough tide
	if def.has("ammo"):
		var ammo := Game.find_ammo(str(def.ammo))
		if ammo == "":
			Game.popup.emit(player.global_position + Vector2(0, -14), "No " + Game.ammo_name(str(def.ammo)), Color(0.9, 0.8, 0.6))
			return
		Game.use_ammo(ammo, 1)
		def = Game.with_ammo(def, ammo)
	var n := int(def.get("volley", 1))
	var fan := float(def.get("fan", 0.0))
	var spread := float(def.get("spread", 0.0))
	var big := n > 1
	_thrust_len = 0.25 if big else 0.08
	_thrust = 1.0 if big else 0.5
	var muzzle: Vector2 = player.global_position + Vector2(0, 1) + _aim * (18.0 if big else 13.0)
	var variants: int = (def.get("shots", []) as Array).size()
	for i in n:
		var off := 0.0 if n == 1 else lerpf(-fan / 2.0, fan / 2.0, float(i) / (n - 1))
		var dir := Vector2.from_angle(_aim.angle() + off + randf_range(-spread, spread))
		var s := Sprite2D.new()
		s.set_script(preload("res://scripts/gun_shot.gd"))
		world.add_child(s)
		s.setup(world, def, muzzle, dir, randi() % maxi(1, variants), i * VOLLEY_GAP)
	var tr: Array = def.get("trail", [])
	var col := Color(str(tr[randi() % tr.size()])) if not tr.is_empty() else Color(0.8, 0.95, 0.7)
	for k in (8 if big else 3):                                  # muzzle flash
		world.dust.puff(muzzle, Vector2.from_angle(_aim.angle() + randf_range(-0.5, 0.5)) * randf_range(20, 70), col, 1)
	if big:
		world.dust.puff(muzzle, _aim * 6.0, Color(0.95, 0.9, 0.75), 6)
		world._shake = maxf(world._shake, 0.2)
		player.velocity -= _aim * 40.0                          # recoil
	else:
		player.velocity -= _aim * 4.0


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


## A summoning item (Empty Ghost Pearl): hold the use button and the pearl is raised; after
## `summon_time` s the item is used up and world.summon_boss starts the fight. world.summon_check
## refuses (popup) at the wrong time or place, also mid-hold if that changes.
var _summon_t := 0.0
var _summon_block := false


func _summon_at() -> Vector2:
	return player.global_position + Vector2(player.facing * 2.0, -15.0)


func _use_summon(def: Dictionary, lmb: bool, delta: float) -> void:
	_reset()
	if not lmb:
		_summon_t = 0.0
		_summon_block = false
		return
	if _summon_block:
		return
	var why: String = world.summon_check(str(def.summon))
	if why != "":
		_summon_block = true
		_summon_t = 0.0
		Game.popup.emit(player.global_position + Vector2(0, -18), why, Color(0.78, 0.72, 1.0))
		return
	_summon_t += delta
	var need := float(def.get("summon_time", 5.0))
	world.summon_charge(_summon_at(), _summon_t / need)
	if _summon_t >= need:
		_summon_block = true
		_summon_t = 0.0
		var at := _summon_at()
		Game.consume_selected()
		world.summon_boss(str(def.summon), at)


func centre_of(p: Vector2i) -> Vector2:
	return Vector2(p) * world.TILE + Vector2(4, 4)


## Held item. Icons are drawn as diagonals pointing up-right with the handle bottom-left,
## so the sprite is offset to put the handle in the mermaid's hand and rotated about it.
## Gold set bonus Shiny: a melee weapon or tool in use lights up round the held item.
const SHINE_HOLD := 0.35
var _shine: PointLight2D
var _shine_t := 0.0


func _tick_shine(def, using: bool, delta: float) -> void:
	if _shine == null:
		_shine = PointLight2D.new()
		_shine.texture = world._light_tex
		_shine.color = Color(1.0, 0.88, 0.55)
		_shine.texture_scale = 0.75
		_shine.energy = 0.0
		_shine.top_level = true
		add_child(_shine)
	var melee: bool = def != null and (def.type == "tool" or str(def.get("wclass", "")) == "Melee")
	if using and melee and Game.wearing_set("gold"):
		_shine_t = SHINE_HOLD
	_shine_t -= delta
	var want := 1.1 if _shine_t > 0.0 else 0.0
	_shine.energy = move_toward(_shine.energy, want, delta * 6.0)
	_shine.visible = _shine.energy > 0.01
	if _shine.visible:
		_shine.global_position = held.global_position if held.visible else player.global_position


func _update_held(def, delta: float) -> void:
	if _tentacles != null and is_instance_valid(_tentacles) and (def == null or def.get("style", "") != "tentacles" or Game.riding):
		_tentacles.active = false                      # switched away: the tentacles pull back in
	if _icebreaker != null and is_instance_valid(_icebreaker) and (def == null or def.get("style", "") != "icebreaker" or Game.riding):
		_icebreaker.active = false                     # switched away: the lance slides back in
	if _laser != null and is_instance_valid(_laser) and (def == null or def.get("style", "") != "laser" or Game.riding):
		_laser.active = false                          # switched away: the beam stops
	if _bloop != null and is_instance_valid(_bloop) and _bloop.state == "charge" \
			and (def == null or def.get("style", "") != "bloop" or Game.riding):
		_bloop.cancel = true                           # switched away mid-charge: no shot, nothing spent
		_cool = 0.0
	if _swing_t >= 0.0:
		_swing_t += delta * Game.attack_speed()
		if _swing_t >= SWING_TIME:
			_swing_t = -1.0
	_thrust = maxf(0.0, _thrust - delta / maxf(_thrust_len, 0.05))
	_slash = maxf(0.0, _slash - delta * 5.0)
	if _slash_spr != null:
		_slash_spr.visible = _slash > 0.0
		if _slash > 0.0:
			_slash_spr.global_position = player.global_position.round()
			_slash_spr.frame = _slash_row * SLASH_FRAMES + mini(SLASH_FRAMES - 1, int((1.0 - _slash) * SLASH_FRAMES))
	_whip = maxf(0.0, _whip - delta * 6.0)
	held.modulate = Color.WHITE
	if def != null and def.has("summon") and _summon_t > 0.0 and not Game.riding:
		var k := clampf(_summon_t / float(def.get("summon_time", 5.0)), 0.0, 1.0)   # raised overhead, glowing
		held.visible = true
		held.texture = def.world_tex
		held.scale = Vector2.ONE
		held.offset = Vector2.ZERO
		held.flip_h = false
		held.flip_v = false
		held.rotation = 0.0
		held.position = (_summon_at() + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * k * k).round()
		var b := 1.0 + k * (0.8 + 0.6 * sin(_summon_t * TAU * (1.0 + 3.0 * k)))
		held.modulate = Color(b, b, b * 1.1)
		return
	if def == null or def.type in ["armor", "accessory", "material", "mount", "hook"] or Game.riding:
		held.visible = false
		return
	held.visible = true
	held.texture = def.get("held_tex", def.world_tex)
	held.scale = Vector2.ONE
	var f: float = player.facing
	var ppos: Vector2 = player.global_position
	var sz: Vector2 = (held.texture as Texture2D).get_size()
	if def.type == "weapon" and ((def.get("style", "") == "icebreaker" and _icebreaker != null and is_instance_valid(_icebreaker)) \
			or (def.get("style", "") == "lance" and _lance != null and is_instance_valid(_lance)) \
			or (def.get("style", "") == "piston" and _piston != null and is_instance_valid(_piston))):
		held.visible = false                           # drawn by icebreaker.gd / royal_lance.gd while out
		return
	if def.type == "weapon" and def.get("style", "") == "tentacles":
		held.visible = false                           # the tentacles come straight out of the hand
		return
	if def.type == "weapon" and def.get("style", "") == "boomerang" and _rang != null and is_instance_valid(_rang):
		held.visible = false                           # the Crabarang is in the air
		return
	if def.type == "weapon" and def.get("style", "") == "harpoon" and _harpoon != null and is_instance_valid(_harpoon):
		held.visible = false
		return
	if def.type == "weapon" and def.get("style", "") == "pulser":
		held.offset = Vector2.ZERO                     # held out, crystal toward the cursor; a kick per wave
		held.flip_h = false
		held.flip_v = false
		held.position = ppos + Vector2(0, 1) + _aim * (8.0 - 3.0 * _thrust)
		held.rotation = _aim.angle() + PI / 2.0
		return
	if def.type == "weapon" and def.get("style", "") in ["launcher", "bloop", "gun"]:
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
	elif def.type == "weapon" and def.has("grip") and _thrust <= 0.0:
		held.texture = def.world_tex                   # resting: the short sprite, carried like a tool
		sz = (held.texture as Texture2D).get_size()
	elif def.type == "weapon" and def.has("grip"):
		# a long spear held by its shaft: `grip` px up the shaft from the butt stays in the hand,
		# the arm pulls back a little then jabs out at most JAB px (the spear never leaves the hand)
		var k := 1.0 - _thrust
		var out := 0.0
		if _thrust > 0.0:
			out = -2.0 + sin(clampf(k * 1.25, 0.0, 1.0) * PI) * (JAB + 2.0)
		var dir := _aim
		var half_diag := sz.x * 0.7071                 # sprite centre -> butt corner along the shaft
		held.offset = Vector2.ZERO
		held.flip_h = false
		held.position = ppos + Vector2(0, 1) + dir * (3.0 + out + half_diag - float(def.grip))
		held.rotation = dir.angle() + PI / 4.0
		return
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
	if def.type in ["block", "wall", "furniture", "rope", "charge"] or def.has("tile"):
		held.scale = Vector2.ONE * 0.75
		a = 0.0 if _swing_t < 0.0 else a * 0.5
	held.flip_h = f < 0.0
	held.offset = Vector2((sz.x / 2.0 - 2.0) * f, -(sz.y / 2.0 - 2.0))
	held.position = hand
	held.rotation = a * f


func _draw() -> void:
	var def = Game.selected_def()
	if big_piece(def) and not Game.input_locked:
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if not (hud and hud.get("inv_open") == true):
			_draw_big_ghost(def)
	var sdef = Game.selected_def()
	if sdef != null and sdef.has("summon") and _summon_t > 0.0:   # the summoning ring fills
		var k := clampf(_summon_t / float(sdef.get("summon_time", 5.0)), 0.0, 1.0)
		var c := _summon_at()
		draw_arc(c, 11.0, -PI / 2.0, -PI / 2.0 + TAU * k, 32, Color(0.75, 0.68, 1.0, 0.85), 1.0)
		draw_arc(c, 13.0, 0.0, TAU, 32, Color(0.6, 1.0, 0.9, 0.15 + 0.2 * k), 1.0)
	if show_cursor:                                    # placing: the grid round the spot + a strong box
		_grid(cursor)
		_strong(cursor, Color(1, 1, 1, 0.95) if cursor_ok else Color(1, 0.3, 0.3, 0.8))
	elif has_target and def != null and def.get("hammer", false):
		_grid(target)
		_strong(target, Color(1, 0.85, 0.4, 0.95))
	elif has_target and def != null and def.type == "tool":
		var bad: bool = world.protected.has(target) or (not mining_wall and world.solid.has(target) \
				and int(world.TIER[int(world.solid[target])]) > int(def.tier))
		_grid(target)                                  # mining: the same grid, the block being dug boxed
		_strong(target, Color(1, 0.3, 0.3, 0.95) if bad else Color(1, 1, 1, 0.95))
	if has_target and group.size() > 1 and def != null and def.type == "tool":
		for c in group:
			if c != target:
				_box(c, Color(1, 1, 1, 0.3))
	if progress > 0.0:                                  # the crack overlay (6 stages; gone when you stop: _reset)
		var fr := clampi(int(progress * 6.0), 0, 5)
		draw_texture_rect_region(crack_tex, Rect2(Vector2(target) * world.TILE, Vector2(8, 8)),
				Rect2(fr * 8, 0, 8, 8), Color(1, 1, 1, 0.5 if mining_wall else 0.9))


## Building / mining grid: faint cell lines over a round patch 5 cells across centred on `c`
## (a light line with a dark shadow so it reads on dark rock and bright water), fading out
## toward the rim. It moves with the cursor, so a row of blocks can be measured as you go.
const GRID_R := 2.5


func _grid(c: Vector2i) -> void:
	var T: float = world.TILE
	var inside := func(dx: int, dy: int) -> bool: return Vector2(dx, dy).length() <= GRID_R
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if not inside.call(dx, dy):
				continue
			var a := 0.34 * (1.0 - Vector2(dx, dy).length() / (GRID_R + 1.0))
			var p := (Vector2(c) + Vector2(dx, dy)) * T
			var lite := Color(1, 1, 1, a)
			var dark := Color(0, 0, 0, a * 0.8)
			draw_rect(Rect2(p, Vector2(T, 1)), lite)                       # top and left edges ...
			draw_rect(Rect2(p, Vector2(1, T)), lite)
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(T - 1, 1)), dark)   # ... with a shadow inside
			draw_rect(Rect2(p + Vector2(1, 1), Vector2(1, T - 1)), dark)
			if not inside.call(dx + 1, dy):                               # the rim closes the patch
				draw_rect(Rect2(p + Vector2(T, 0), Vector2(1, T + 1)), lite)
			if not inside.call(dx, dy + 1):
				draw_rect(Rect2(p + Vector2(0, T), Vector2(T + 1, 1)), lite)


## The cell being placed / mined: a bright box with a dark outline round it.
func _strong(c: Vector2i, col: Color) -> void:
	var p: Vector2 = Vector2(c) * world.TILE
	var T: float = world.TILE
	var o := Color(0, 0, 0, 0.75 * col.a)
	draw_rect(Rect2(p - Vector2(1, 1), Vector2(T + 2, 1)), o)
	draw_rect(Rect2(p + Vector2(-1, T), Vector2(T + 2, 1)), o)
	draw_rect(Rect2(p - Vector2(1, 0), Vector2(1, T)), o)
	draw_rect(Rect2(p + Vector2(T, 0), Vector2(1, T)), o)
	_box(c, col)


func _box(c: Vector2i, col: Color) -> void:
	var p: Vector2 = Vector2(c) * world.TILE
	draw_rect(Rect2(p, Vector2(8, 1)), col)
	draw_rect(Rect2(p + Vector2(0, 7), Vector2(8, 1)), col)
	draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 6)), col)
	draw_rect(Rect2(p + Vector2(7, 1), Vector2(1, 6)), col)
