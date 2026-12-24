extends Node2D
## Cursed Merfolk Boy (art/creatures/npcs.py -> npcs.json, ai "npc"): the first NPC. One per world,
## made by world._spawn_npc beside the Tide Beacon (spawn). Groups "creatures" (so every weapon can
## hit him, and the Fishapedia records him) + "npcs" (homing shots / smart aim skip him).
##   - lives around `home` (the beacon) and never goes more than def.leash px from it
##   - player within def.notice px (10 blocks): swims over, follows a little, a speech bubble pops up
##   - hostile creatures within def.fight px (5 blocks): jabs them with his mini trident (hit and run)
##   - a creature coming for him from further off (or low life): swims away from it, toward you
##   - creatures notice him from def.aggro_bonus x as far as they notice you (world._tick_decoy
##     points their `player` at him; world.decoy_k scales their notice ranges)
##   - 20 life. Dies -> red message, remains, then def.respawn s later his flesh and bones pull back
##     together from thin air at the beacon. Killed by the player: drops def.drops (a Mermaid Scale)
##   - right-click / click right on him: talk (world.talk_npc -> HUD dialogue). Name fixed per world.

var def: Dictionary
var world: Node2D
var npc_name := "Finn"
var hp := 20.0
var velocity := Vector2.ZERO        # named like the player's, so creatures' knockback works on him
var home := Vector2.ZERO
var dead := false
var talking := false                # the HUD dialogue is open: he stays put and faces you
var sprite: Sprite2D
var half := Vector2(5, 7)
var _t := 0.0
var _atk := 0.0
var _jab := -1.0                    # >= 0 while a jab plays: 0-0.18 wind-up, then the thrust
var _jab_hit := false
var _foe: Node2D = null
var _threat: Node2D = null
var _scan := 0.0
var _wander := Vector2.ZERO
var _hurt_t := 0.0
var _hp_show := 0.0
var _bubble := 0.0                  # speech bubble seconds left
var _greet_cd := 0.0
var _near := false
var _respawn := 0.0
var _rebuild := -1.0                # >= 0 while the respawn reassembly plays
var _frags: Array = []              # reassembly: [src Rect2, local offset, start offset, delay, spin]
var _last_line := -1
var _rng := RandomNumberGenerator.new()
const REBUILD := 1.3


func setup(w: Node2D, d: Dictionary, at: Vector2, name_: String) -> void:
	world = w
	def = d
	npc_name = name_
	home = at
	position = at
	hp = float(d.hp)
	_rng.randomize()
	sprite = Sprite2D.new()
	var short := name_ == "Harry" and d.has("short_file")    # easter egg: Harry is half a tile shorter
	sprite.texture = Game.tex("res://" + str(d.short_file if short else d.file))
	sprite.hframes = int(d.frames)
	add_child(sprite)
	if short:
		half = Vector2(5, 5)
	_wander = home
	add_to_group("creatures")
	add_to_group("npcs")
	set_meta("pts", 0)                  # never counts against the spawn director's caps
	set_meta("cls", "passive")
	set_meta("spawn_key", "npc")
	z_index = 1


func hit_radius() -> float:
	return half.y + 1.0


func aggressive() -> bool:
	return false


## Over him (for clicks): his body box, a little generous.
func covers(p: Vector2) -> bool:
	return not dead and _rebuild < 0.0 and absf(p.x - global_position.x) <= half.x + 3.0 \
			and absf(p.y - global_position.y) <= half.y + 2.0


func hovered() -> bool:
	return covers(get_global_mouse_position())


## A line of dialogue (never the same one twice in a row).
func next_line() -> String:
	var lines: Array = def.get("lines", ["..."])
	var i := _rng.randi() % lines.size()
	if lines.size() > 1 and i == _last_line:
		i = (i + 1 + _rng.randi() % (lines.size() - 1)) % lines.size()
	_last_line = i
	_bubble = 0.0
	return str(lines[i])


func _hostile(c) -> bool:
	if not is_instance_valid(c) or c == self or c.is_in_group("npcs") or not c.visible or c.get("def") == null:
		return false
	if c.get("player") == self:
		return true                                         # it's after him
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	_t += delta
	if dead:
		_tick_dead(delta)
		return
	_atk -= delta
	_hurt_t = maxf(0.0, _hurt_t - delta)
	_hp_show = maxf(0.0, _hp_show - delta)
	_bubble = maxf(0.0, _bubble - delta)
	_greet_cd -= delta
	var pp: Vector2 = world.player.global_position
	var to_p := pp - global_position
	var near := to_p.length() < float(def.notice)
	if near and not _near and _greet_cd <= 0.0:
		_bubble = 2.5                                       # you came by: he wants to talk
		_greet_cd = 25.0
	_near = near
	_scan -= delta
	if _scan <= 0.0:
		_scan = 0.2
		_pick_targets()
	var speed := float(def.speed)
	var goal := global_position
	var face := 0.0
	var low := hp < float(def.hp) * 0.35
	if talking:
		goal = global_position
		face = signf(to_p.x)
	elif _jab >= 0.0:
		goal = global_position
	elif _foe and not low:                                  # fight: close in, jab, back off
		var d := _foe.global_position - global_position
		var r: float = float(def.reach) + (_foe.hit_radius() if _foe.has_method("hit_radius") else 6.0) * 0.6
		goal = _foe.global_position - d.normalized() * (r * 0.8 if _atk <= 0.0 else r * 2.2)
		face = signf(d.x)
		speed *= 1.5
		if _atk <= 0.0 and d.length() < r + 4.0 and world.ray_first_solid(global_position, _foe.global_position) == null:
			_jab = 0.0
			_jab_hit = false
			_atk = float(def.attack_cooldown)
	elif _threat or (_foe and low):                         # run: away from it, toward you if you're close
		var th: Node2D = _threat if _threat else _foe
		var away := (global_position - th.global_position).normalized()
		if to_p.length() < 120.0 and to_p.normalized().dot(away) > -0.3:
			away = (away + to_p.normalized()).normalized()
		goal = global_position + away * 60.0
		speed *= 1.8
	elif near:                                              # you're here: follow a little
		var side := signf(home.x - pp.x) if absf(home.x - pp.x) > 4.0 else -signf(to_p.x)
		goal = pp + Vector2(side * 18.0, -4.0)
		if to_p.length() < 26.0:
			goal = global_position
		face = signf(to_p.x)
	else:                                                   # pottering about by the beacon
		if global_position.distance_to(_wander) < 6.0 or _rng.randf() < delta * 0.25:
			for i in 8:
				var w: Vector2 = home + Vector2(_rng.randf_range(-48, 48), _rng.randf_range(-28, 6))
				if world.box_free(w, half):
					_wander = w
					break
		goal = _wander
		speed *= 0.45
	var leash := float(def.leash)                           # never far from spawn
	if goal.distance_to(home) > leash:
		goal = home + (goal - home).limit_length(leash)
	var want := goal - global_position
	var k := clampf(want.length() / 24.0, 0.0, 1.0)
	want = want.normalized() * speed * k if want.length() > 2.0 else Vector2.ZERO
	want.y += sin(_t * 2.2) * 4.0                           # treading water
	velocity = velocity.move_toward(want, 260.0 * delta)
	position = world.unstick(position, half)
	var r2: Array = world.slide_move(position, velocity, half, delta)
	position = r2[0]
	velocity = r2[1]
	if _jab >= 0.0:
		_tick_jab(delta)
	_animate(face)
	queue_redraw()


func _pick_targets() -> void:
	_foe = null
	_threat = null
	var bf := float(def.fight)
	var bt := float(def.notice) * 1.2
	for c in Game.live_creatures():
		if not is_instance_valid(c) or not _hostile(c):
			continue
		var d: float = c.global_position.distance_to(global_position)
		if d < bf and world.ray_first_solid(global_position, c.global_position) == null:
			bf = d
			_foe = c
		elif d < bt and c.get("player") == self:
			bt = d
			_threat = c


func _tick_jab(delta: float) -> void:
	_jab += delta
	if _jab >= 0.18 and not _jab_hit:
		_jab_hit = true
		if _foe and is_instance_valid(_foe) and _foe.is_in_group("creatures"):
			var d := _foe.global_position - global_position
			var r: float = float(def.reach) + (_foe.hit_radius() if _foe.has_method("hit_radius") else 6.0)
			if d.length() < r + 6.0:
				_foe.set_meta("npc_foe", true)                 # it'll come for him now
				_foe.hurt(float(def.damage), global_position, 70.0)
				world.dust.puff(global_position + d.limit_length(r), Vector2(signf(d.x) * 8.0, -4.0), Color(0.9, 0.95, 1.0), 4)
	if _jab >= 0.42:
		_jab = -1.0


func _animate(face: float) -> void:
	if face == 0.0 and absf(velocity.x) > 3.0:
		face = signf(velocity.x)
	if face != 0.0:
		sprite.flip_h = face < 0.0
	var fr := int(_t * 3.0) % 2
	if _jab >= 0.0:
		fr = 4 if _jab < 0.18 else 5
	elif _hurt_t > 0.0:
		fr = 6
	elif velocity.length() > 24.0 and absf(velocity.x) > absf(velocity.y) * 0.8:
		fr = 2 + int(_t * 7.0) % 2                          # swimming level
	sprite.frame = fr
	sprite.modulate = Color(3, 3, 3) if _hurt_t > 0.18 else Color.WHITE


# ------------------------------------------------------------------ damage, death, respawn
## Player weapons, explosions etc. (everything that hurts creatures). Killed this way he drops loot.
func hurt(amount: float, from: Vector2, knock: float) -> bool:
	return _take(amount, from, knock, null, true)


## A creature hit him (world.hurt_player redirects attacks aimed at him here).
func hurt_by(amount: float, from: Vector2, src: Node) -> void:
	_take(amount, from, 110.0, src, false)


func _take(amount: float, from: Vector2, knock: float, src: Node, by_player: bool) -> bool:
	if dead or _rebuild >= 0.0:
		return false
	hp -= amount
	_hurt_t = 0.25
	_hp_show = 4.0
	velocity += (global_position - from).normalized() * knock
	Game.popup.emit(global_position + Vector2(0, -10), str(int(round(amount))), Color(1, 0.55, 0.45))
	world.dust.puff(global_position, velocity * 0.2, Color(0.95, 0.8, 0.8), 4)
	if hp <= 0.0:
		_die(src, by_player)
		return true
	return false


func _die(src: Node, by_player: bool, why := "") -> void:
	dead = true
	talking = false
	_jab = -1.0
	remove_from_group("creatures")
	var who := ""
	if src != null and is_instance_valid(src) and src.get("def") != null:
		who = str(src.def.get("title", "")) if src.def.has("title") else str(src.def.name).replace("_", " ").capitalize()
	if why != "":
		Game.message(why % npc_name, Color(0.9, 0.12, 0.12))
	else:
		Game.message("%s was slain%s" % [npc_name, (" by a %s." % who) if who != "" else "..."], Color(0.9, 0.12, 0.12))
	world.bleed_from(self, 8.0)
	world.spawn_remains(global_position, sprite, false)
	if by_player:
		world.roll_drops(def.get("drops", []), global_position)
	sprite.visible = false
	_respawn = float(def.get("respawn", 5.0))
	velocity = Vector2.ZERO


func _tick_dead(delta: float) -> void:
	if _rebuild >= 0.0:
		_rebuild += delta
		if _rebuild >= REBUILD:
			_rebuild = -1.0
			dead = false
			hp = float(def.hp)
			sprite.visible = true
			_hurt_t = 0.3
			add_to_group("creatures")
			world.dust.puff(global_position, Vector2(0, -6), Color(0.9, 0.95, 1.0), 10)
		queue_redraw()
		return
	_respawn -= delta
	if _respawn <= 0.0:
		position = world.unstick(home, half)
		velocity = Vector2.ZERO
		_make_frags()
		_rebuild = 0.0


## Cut his first frame into 2x2 bits that fly in from thin air and knit back together.
func _make_frags() -> void:
	_frags.clear()
	var tex: Texture2D = sprite.texture
	var img := tex.get_image()
	if img == null:
		return
	var fw := tex.get_width() / sprite.hframes
	var fh := tex.get_height()
	var k := img.get_width() / tex.get_width()             # HD textures: 2 image px per texture px
	for y in range(0, fh, 2):
		for x in range(0, fw, 2):
			var any := false
			for yy in 2:
				for xx in 2:
					if x + xx < fw and y + yy < fh and img.get_pixel((x + xx) * k, (y + yy) * k).a > 0.1:
						any = true
			if not any:
				continue
			var local := Vector2(x - fw / 2.0, y - fh / 2.0)
			if sprite.flip_h:
				local.x = fw / 2.0 - x - 2.0
			var from := Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(18.0, 46.0)
			_frags.append([Rect2(x, y, 2, 2), local, from, _rng.randf_range(0.0, 0.45), _rng.randf_range(-6.0, 6.0)])


func _draw() -> void:
	if _rebuild >= 0.0:
		var tex: Texture2D = sprite.texture
		for f in _frags:
			var u := clampf((_rebuild - float(f[3])) / (REBUILD - 0.5), 0.0, 1.0)
			if u <= 0.0:
				continue
			var e := 1.0 - pow(1.0 - u, 3.0)                # ease out: rushing in, settling
			var off: Vector2 = f[2] * (1.0 - e)
			var flesh := Color(1.0, 0.45, 0.45).lerp(Color.WHITE, e)   # raw flesh -> healed
			flesh.a = minf(1.0, u * 2.5)
			var src: Rect2 = f[0]
			draw_set_transform(f[1] + off + Vector2.ONE, float(f[4]) * (1.0 - e), Vector2.ONE)
			var dst := Rect2(1, -1, -2, 2) if sprite.flip_h else Rect2(-1, -1, 2, 2)   # negative width = mirrored
			draw_texture_rect_region(tex, dst, src, flesh)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		if _rebuild > REBUILD - 0.25:                       # the last moment: a soft flash
			draw_circle(Vector2.ZERO, 9.0, Color(1, 1, 1, (_rebuild - (REBUILD - 0.25)) * 1.6))
		return
	if dead:
		return
	if _hp_show > 0.0 and hp < float(def.hp):
		var w := 12.0
		var y := -half.y - 6.0
		draw_rect(Rect2(-w / 2, y, w, 2), Color(0.1, 0.05, 0.1, 0.8))
		draw_rect(Rect2(-w / 2, y, w * hp / float(def.hp), 2), Color(0.35, 0.9, 0.45))
	if _bubble > 0.0 and not talking:                      # a little speech bubble: "..."
		var by := -half.y - 10.0 + sin(_t * 4.0) * 0.5
		var a := clampf(_bubble * 2.0, 0.0, 1.0)
		draw_rect(Rect2(-5, by, 11, 6), Color(0.95, 0.97, 1.0, a))
		draw_rect(Rect2(-2, by + 6, 2, 1), Color(0.95, 0.97, 1.0, a))
		for i in 3:
			if int(_t * 3.0) % 4 > i:
				draw_rect(Rect2(-3 + i * 3, by + 2, 1, 1), Color(0.2, 0.3, 0.45, a))
