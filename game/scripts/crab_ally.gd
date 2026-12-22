extends Sprite2D
## Crabulet ally: a Crab Knight (King Crabnaut's knight sheet in a random colour each time it's
## equipped; frames 0-1 walk, 2 jump, 4-5 claw hook) that guards
## you. On the floor it scuttles after you and hops up ledges; it goes for any hostile
## creature within GUARD px of you and hooks it with a claw (dmg, once a second). When you swim up
## where it can't follow on foot, it paddles after you; if it falls far behind it digs up out
## of the floor beside you. Drawn at 70% of the boss's knights (knight_<col>_ally.png), and it
## stands on the real surface of half blocks and slopes (world.point_solid), feet sunk a pixel.
## How it fights (unlike the swimming minions, it is a ground brawler):
##   hook combo  in reach it cocks a claw and hooks (dmg), then follows up at once with a second,
##               harder hook (COMBO_K x dmg) before resting.
##   leap        a target swimming above it (out of claw reach) gets a jumping claw strike: it
##               springs up at it and hooks whatever its claw touches on the way (LEAP_K x dmg).

var world: Node2D
var dmg := 15.0
var vel := Vector2.ZERO
var state := "air"
var target: Node2D = null
var _roam_t := 0.0
var _roam_x := -20.0
var t := 0.0
var _bite := 0.0
var _hop := 0.0
var _swing := -1.0                 # claw hook: <0.3 s cocked back (frame 4), then hooked out (frame 5)
var _face := 1.0
var HALF := 12.0                    # body centre above the floor: half the frame height, feet sunk in
const SINK := 2.0                    # px the feet sit into the floor (the tile tops are rough)
const GUARD := 110.0
const SPEED := 70.0
const G := 620.0
const COMBO_K := 1.4
const LEAP_K := 1.6
var _combo := 0                     # hooks left in this combo
var _leap := false                  # mid-leap at a target above


func setup(w: Node2D, damage: float) -> void:
	world = w
	dmg = damage
	var col: String = ["purple", "brown", "grey"][randi() % 3]  # a new colour every time it's equipped
	texture = load("res://assets/creatures/crab_boss/knight_%s_ally.png" % col)
	hframes = 6
	HALF = texture.get_height() / 2.0 - SINK
	position = w.player.global_position + Vector2(-16, -6)
	z_index = 2
	var gp := "res://assets/creatures/crab_boss/knight_%s_ally_glow.png" % col
	if ResourceLoader.exists(gp):
		var g := Sprite2D.new()
		g.texture = load(gp)
		g.hframes = 6
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		g.material = m
		g.name = "Glow"
		add_child(g)


func _hostile(c) -> bool:
	if not is_instance_valid(c):
		return false
	if not c.is_in_group("creatures") or not "def" in c:
		return false
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


## The floor's surface y under x (searching max_tiles down from y): the top of a full block,
## or where a half block / slope actually starts at that x.
func _floor_below(x: float, y: float, max_tiles: int) -> float:
	var cx := int(floor(x / world.TILE))
	var cy := int(floor(y / world.TILE))
	for k in max_tiles:
		var c := Vector2i(cx, cy + k)
		if world.solid.has(c):
			var top := float(c.y * world.TILE)
			if int(world.shape.get(c, 0)) == 0:
				return top
			for py in world.TILE:                          # shaped: first solid pixel row at x
				if world.point_solid(Vector2(x, top + py + 0.5)):
					return top + py
			return top + world.TILE
	return NAN


func _physics_process(delta: float) -> void:
	delta = minf(delta, 0.05)
	t += delta
	_bite -= delta
	_hop -= delta
	var p: Vector2 = world.player.global_position
	var focus: Node2D = world.player_focus(GUARD * 2.0)
	if focus and focus != target:
		target = focus                                       # whatever you're hitting, it goes for too
	if target == null or not is_instance_valid(target) or not target.is_in_group("creatures") \
			or target.global_position.distance_to(p) > GUARD * 1.6:
		target = null
		var bd := GUARD
		for c in Game.live_creatures():
			if _hostile(c) and c.global_position.distance_to(p) < bd:
				bd = c.global_position.distance_to(p)
				target = c
		if target == null:                                   # nothing hostile: practise on a Training Dummy
			for c in get_tree().get_nodes_in_group("props"):
				if c.has_method("is_dummy") and c.global_position.distance_to(p) < bd:
					bd = c.global_position.distance_to(p)
					target = c
	_roam_t -= delta
	if _roam_t <= 0.0:                                       # idle: wanders about near you, poking around
		_roam_t = randf_range(1.5, 3.5)
		_roam_x = randf_range(-40.0, 40.0)
	var goal: Vector2 = target.global_position if target else p + Vector2(_roam_x, 0)
	if target == null:
		goal.x += world.ally_push(self, 18.0).x * 2.0         # idle only: not on top of another minion
	var player_floor := _floor_below(p.x, p.y, 14)
	if position.distance_to(p) > 300.0:                      # left far behind: back beside you
		var fy := _floor_below(p.x - world.player.facing * 20.0, p.y, 14)
		if not is_nan(fy):
			position = Vector2(p.x - world.player.facing * 20.0, fy - HALF)
			state = "walk"
			world.dust.puff(position + Vector2(0, HALF), Vector2(0, -10), Color(0.6, 0.5, 0.42), 6)
		else:
			state = "swim"
	match state:
		"walk": _walk(goal, delta)
		"air": _air(delta)
		"swim":
			frame = 2
			var want := (goal + Vector2(0, -6) - position).limit_length(110.0)
			vel = vel.lerp(want * 2.0, 1.0 - exp(-3.0 * delta)).limit_length(110.0)
			position += vel * delta
			if not is_nan(player_floor) and position.distance_to(p) < 70.0 and \
					not world.solid.has(Vector2i((position / world.TILE).floor())):
				state = "air"                                  # back over a floor: drop onto it
	if is_nan(player_floor) and state != "swim" and absf(p.y - position.y) > 80.0:
		state = "swim"                                        # you swam up out of reach
	if _swing >= 0.0:                                         # mid-swing: face the target, show the hook
		_swing += delta
		flip_h = _face < 0.0
		frame = 4 if _swing < 0.3 else 5
		if _swing >= 0.55:
			_swing = -1.0
	elif absf(vel.x) > 4.0:
		flip_h = vel.x < 0.0
	var gl := get_node_or_null("Glow") as Sprite2D
	if gl:
		gl.frame = frame
		gl.flip_h = flip_h
	var reach: float = 30.0 + (target.hit_radius() if target and target.has_method("hit_radius") else 6.0)
	if _leap:                                                 # jumping claw strike
		frame = 5
		flip_h = _face < 0.0
		if target and is_instance_valid(target) and world._hit_body(target, position, position + Vector2(_face * 14.0, -6.0), 5.0):
			_leap = false
			target.hurt(maxf(1.0, roundf(dmg * LEAP_K * Game.damage_mult())), position, 110.0)
			world.dust.puff(position + Vector2(_face * 14.0, -6.0), Vector2(_face * 20.0, -10.0), Color(0.9, 0.85, 1.0), 6)
			world._shake = maxf(world._shake, 0.1)
		if state == "walk":
			_leap = false
	elif target and is_instance_valid(target) and state == "walk" and _bite <= 0.0 and _swing < 0.0 \
			and target.global_position.y < position.y - 22.0 and absf(target.global_position.x - position.x) < 70.0 \
			and target.global_position.distance_to(position) > reach:
		_face = signf(target.global_position.x - position.x) if target.global_position.x != position.x else 1.0
		var up := clampf(position.y - target.global_position.y, 24.0, 110.0)
		vel = Vector2((target.global_position.x - position.x) * 2.2, -sqrt(2.0 * G * (up + 8.0)))
		state = "air"
		_leap = true
		_bite = 1.4
		_hop = 0.8
	if target and _bite <= 0.0 and _swing < 0.0 and not _leap and target.global_position.distance_to(position) < reach:
		_bite = 1.1                                           # wind up a claw hook (lands at 0.3 s)
		_swing = 0.0
		_combo = 1                                            # and a second, harder hook straight after
		_face = signf(target.global_position.x - position.x) if target.global_position.x != position.x else 1.0
	if _swing >= 0.3 and _swing - delta < 0.3 and target and is_instance_valid(target) \
			and target.global_position.distance_to(position) < reach + 8.0:
		var k := 1.0 if _combo > 0 else COMBO_K
		target.hurt(maxf(1.0, roundf(dmg * k * Game.damage_mult())), position, 60.0 if _combo > 0 else 120.0)
		world.dust.puff(position + Vector2(_face * 16.0, 0), Vector2(_face * 10.0, -4.0), Color(0.9, 0.85, 1.0), 4)
	if _swing < 0.0 and _combo > 0 and target and is_instance_valid(target) \
			and target.global_position.distance_to(position) < reach + 8.0:
		_combo -= 1                                           # the follow-up hook
		_swing = 0.12


func _walk(goal: Vector2, delta: float) -> void:
	var dx := goal.x - position.x
	var want := signf(dx) * SPEED * (1.4 if target else 1.0) if absf(dx) > 8.0 else 0.0
	vel.x = move_toward(vel.x, want, 300.0 * delta)
	var nx := position.x + vel.x * delta
	var wall: bool = world.solid.has(Vector2i(int(floor((nx + signf(vel.x) * 7.0) / world.TILE)), int(floor(position.y / world.TILE))))
	if wall:
		nx = position.x
	position.x = nx
	var fy := _floor_below(position.x, position.y, 3)
	if is_nan(fy):
		state = "air"                                          # walked off an edge
		vel.y = 0.0
		return
	position.y = move_toward(position.y, fy - HALF, 90.0 * delta)
	frame = int(t * 8.0) % 2 if absf(vel.x) > 3.0 else 0
	if _hop <= 0.0 and (wall and absf(vel.x) < 1.0 and absf(dx) > 8.0 or (target and goal.y < position.y - 24.0 and absf(dx) < 60.0)):
		_hop = 0.8                                             # hop up a ledge or at a target above
		vel = Vector2(signf(dx) * 90.0, -230.0)
		state = "air"


func _air(delta: float) -> void:
	vel.y += G * delta
	vel.y = minf(vel.y, 300.0)
	var nx := position.x + vel.x * delta
	if world.solid.has(Vector2i(int(floor(nx / world.TILE)), int(floor(position.y / world.TILE)))):
		vel.x = 0.0
		nx = position.x
	position.x = nx
	position.y += vel.y * delta
	frame = 2
	var fy := _floor_below(position.x, position.y - HALF, 6)
	if vel.y > 0.0 and not is_nan(fy) and position.y >= fy - HALF:
		position.y = fy - HALF
		vel.y = 0.0
		state = "walk"
