extends CharacterBody2D
## Merfolk swimming: W/A/S/D swim in any direction, Space/Shift dash.
## Water drag + gentle sinking when idle. The sprite tilts toward the swim direction.

@export var swim_speed := 72.0
@export var swim_accel := 260.0
@export var water_drag := 140.0
@export var sink_speed := 6.0
@export var dash_speed := 175.0
@export var dash_time := 0.22
@export var dash_cooldown := 0.55
@export var turn_rate := 9.0

const FRAME := Vector2i(32, 32)
# body-edge probe points (capsule r=4, h=20, tail reaches a bit further down)
const PROBES: Array[Vector2] = [Vector2(0, 15), Vector2(0, -13), Vector2(7, 0), Vector2(-7, 0),
	Vector2(6, 11), Vector2(-6, 11), Vector2(6, -9), Vector2(-6, -9)]

@onready var sprite: AnimatedSprite2D = $Sprite
var _hat: Sprite2D
var _hat_path := ""
var _heads := {}                       # anim -> [[x, y], ...] head anchors per frame

var facing := 1.0
var _dash_t := 0.0
var _dash_cd := 0.0
var light: PointLight2D
var bubbles: CPUParticles2D
var _speed_mult := 1.0
var _dash_range_k := 1.0
var _dash_cd_k := 1.0
var _dash_speed_k := 1.0
# --- kelp rope: swim up/down onto a rope to climb it; left/right or dash lets go
var climbing := false
var _rope_x := 0
const CLIMB_SPEED := 46.0
var _flash := 0.0
var held_by: Node2D = null      # an octopus holding on: pulled to hold_at; dash or struggle breaks free
var hold_at := Vector2.ZERO
const HOLD_PULL := 180.0       # px/s cap on the pull toward hold_at (a far hold point never flings you)
var struggle := 0.0             # rises with each swim key tap while held
# --- dolphin mount (R / click the whistle)
var ride_speed := 165.0
var _dolphin: Sprite2D
var _boat := false                       # the mount is the Row Boat (its own rowing physics)
var _ride_accel := 1.8
var _ride_sink := 6.0
var _hover := false                      # the mount holds still in the water (Dragon Kelp's seadragon)
var _row_t := 0.0
var _dol_anim := 0.0
# --- Octo's Arm hook (Q / click it): a curling tentacle fired toward the cursor
var hook := {}                  # {} = idle; state fly / block / grab / back
var _hook_cd := 0.0
var _arm: Node2D
var _drink_t := 0.0
var seat := Vector2.INF            # sitting on a Gold Throne here (world.sit); any move stands you up
var seat_face := 1.0
const HOOK_SPEED := 300.0
const HOOK_COL := Color("#a4483a")
const HOOK_RIM := Color("#3c1416")
const HOOK_SUCK := Color("#f0c0aa")


func _ready() -> void:
	var frames := SpriteFrames.new()
	_add_anim(frames, "idle", Game.tex("res://assets/characters/mer_idle.png"), 8, 7.0)
	_add_anim(frames, "swim", Game.tex("res://assets/characters/mer_swim.png"), 8, 12.0)
	_add_anim(frames, "ride", Game.tex("res://assets/characters/mer_ride.png"), 6, 7.0)
	_add_anim(frames, "cast", Game.tex("res://assets/characters/mer_cast.png"), 3, 1.0)
	_add_anim(frames, "drink", Game.tex("res://assets/characters/mer_drink.png"), 4, 7.0)
	_add_anim(frames, "sit", Game.tex("res://assets/characters/mer_sit.png"), 4, 2.0)
	sprite.sprite_frames = frames
	sprite.material = Game.look_material()          # the character's chosen colours
	Game.look_changed.connect(func(): Game.set_look(sprite.material, Game.look))
	sprite.play("idle")
	_make_bubbles()
	_arm = Node2D.new()
	_arm.z_index = 1
	_arm.draw.connect(_draw_arm)
	add_child(_arm)
	Game.stats_changed.connect(_on_stats)
	_on_stats()
	_hat = Sprite2D.new()                            # a worn hat (head item with `hat`): child of the sprite
	_hat.visible = false
	sprite.add_child(_hat)
	var f := FileAccess.open("res://assets/characters/characters.json", FileAccess.READ)
	if f:
		for e in JSON.parse_string(f.get_as_text()):
			_heads[StringName(str(e.name).trim_prefix("mer_"))] = e.get("heads", [])


func _on_stats() -> void:
	var st := Game.stats()
	_speed_mult = st.speed / 100.0                  # every speed item adds % over base speed
	_dash_range_k = st.dash_range / 100.0
	_dash_cd_k = 100.0 / st.dash_recharge           # +70% recharge speed -> cooldown / 1.7
	_dash_speed_k = float(st.get("dash_speed", 100.0)) / 100.0
	_jetpack = float(st.get("jetpack", 0.0)) > 0.0


## Sea Jetpack: the dash key is a rocket. Holding it builds thrust (JET_BUILD s to full) carrying
## you up - or down while you swim down - at up to JET_K x your swim speed; left / right as usual.
## Pressure Jet (hook slot, `jet`): Q blasts you away from where you aim; buff `jetting` for its
## jet_time (you steer, but can't use items).
const JET_K := 3.0
const JET_BUILD := 1.2
var _jetpack := false
var _jet_k := 0.0
var _jet_cd := 0.0


func _pressure_jet(at: Vector2, d: Dictionary) -> void:
	if _jet_cd > 0.0:
		return
	var aim := (at - global_position).normalized() if at.distance_to(global_position) > 1.0 else Vector2(facing, 0)
	velocity = -aim * float(d.get("force", 430))
	_jet_cd = float(d.get("cooldown", 1.2))
	Game.add_buff("jetting", float(d.get("jet_time", 0.5)))
	bubbles.restart()
	_steam_fx().burst(global_position + aim * 5.0, aim)


## Steam jets for the Sea Jetpack / Pressure Jet (jet_steam.gd), made on first use.
var _steam: Node2D = null


func _steam_fx() -> Node2D:
	if _steam == null or not is_instance_valid(_steam):
		_steam = Node2D.new()
		_steam.set_script(load("res://scripts/jet_steam.gd"))
		add_child(_steam)
	return _steam


## Dash streaks + afterimages (dash_fx.gd), made on first dash.
const DASH_FX := preload("res://scripts/dash_fx.gd")
var _dfx: Node2D = null


func _dash_fx() -> Node2D:
	if _dfx == null or not is_instance_valid(_dfx):
		_dfx = DASH_FX.new()
		_dfx.player = self
		add_child(_dfx)
	return _dfx


## Rope climbing. Returns true while holding a rope (movement handled here).
func _tick_rope(delta: float, dir: Vector2) -> bool:
	var world: Node2D = get_parent()
	var c := Vector2i((global_position / 8.0).floor())
	if not climbing:
		if Game.riding or dir.y == 0.0 or absf(dir.x) > 0.4 or _dash_t > 0.0:
			return false
		for dx in [0, -1, 1]:
			for dy in [0, -1, 1]:
				if world.ropes.has(c + Vector2i(dx, dy)):
					climbing = true
					_rope_x = c.x + dx
					break
			if climbing:
				break
		if not climbing:
			return false
	var span: Vector2i = world.rope_span_near(_rope_x, c.y)
	if span.x > span.y or _pressed("dash") or absf(dir.x) > 0.5 or held_by != null or Game.riding:
		climbing = false
		return false
	var row := clampi(c.y, span.x, span.y)
	var tx: float = _rope_x * 8.0 + 4.0 + world.rope_sway(Vector2i(_rope_x, row))
	var top := span.x * 8.0 + 2.0
	var bot := (span.y + 1) * 8.0 - 2.0
	var vy := dir.y * CLIMB_SPEED * maxf(1.0, _speed_mult * 0.5)
	if (global_position.y <= top and vy < 0.0) or (global_position.y >= bot and vy > 0.0):
		vy = 0.0
	velocity = Vector2((tx - global_position.x) * 14.0, vy + (clampf(global_position.y, top, bot) - global_position.y) * 8.0)
	return true


func flash(t: float) -> void:
	_flash = t


## Worn hats: the head item's `hat` texture sits on the head, following each frame's head anchor
## (characters.json `heads`, the 7x7 head's top-left; mermaid.py), the flip and the sprite's tilt.
func _process(_delta: float) -> void:
	var it = Game.equip.get("head")
	var hat: String = str(Game.items[it.id].get("hat", "")) if it != null and Game.items.has(it.id) else ""
	if hat == "":
		_hat.visible = false
		return
	if _hat_path != hat:
		_hat_path = hat
		_hat.texture = load(hat)
	var hs: Array = _heads.get(sprite.animation, [])
	if hs.is_empty():
		_hat.visible = false
		return
	var h: Array = hs[sprite.frame % hs.size()]
	var tw := float(_hat.texture.get_width())
	var th := float(_hat.texture.get_height())
	# hat centred over the head (x + 3.5), its bottom 2 px into the hair (y + 2); frames are 32 x 32, centred
	var c := Vector2(float(h[0]) + 3.5 - 16.0, float(h[1]) + 2.0 - th / 2.0 - 16.0)
	if sprite.flip_h:
		c.x = -c.x
	_hat.flip_h = sprite.flip_h
	_hat.position = (c - Vector2(tw, th) / 2.0).round() + Vector2(tw, th) / 2.0
	_hat.visible = true


func _add_anim(frames: SpriteFrames, anim: StringName, tex: Texture2D, count: int, fps: float) -> void:
	frames.add_animation(anim)
	frames.set_animation_speed(anim, fps)
	frames.set_animation_loop(anim, true)
	for i in count:
		var at := AtlasTexture.new()
		at.atlas = tex
		at.region = Rect2(i * FRAME.x, 0, FRAME.x, FRAME.y)
		frames.add_frame(anim, at)


func _make_bubbles() -> void:
	bubbles = CPUParticles2D.new()
	bubbles.amount = 10
	bubbles.lifetime = 1.6
	bubbles.emitting = false
	bubbles.local_coords = false
	bubbles.direction = Vector2.UP
	bubbles.spread = 25.0
	bubbles.initial_velocity_min = 6.0
	bubbles.initial_velocity_max = 14.0
	bubbles.gravity = Vector2(0, -18)
	bubbles.scale_amount_min = 1.0
	bubbles.scale_amount_max = 2.0
	bubbles.color = Color(0.85, 0.97, 1.0, 0.75)
	bubbles.position = Vector2(0, -6)
	add_child(bubbles)


## An action pressed this frame (never while the world map is open).
func _pressed(a: String) -> bool:
	return Input.is_action_just_pressed(a) and not Game.input_locked


func _physics_process(delta: float) -> void:
	var cold_k := (1.0 - Game.cold_slow()) * (0.5 if Game.buffs.has("angel_sting") else 1.0)   # sea angel sting
	var dir := (Input.get_vector("move_left", "move_right", "swim_up", "swim_down") + Touch.move).limit_length(1.0)
	if Game.input_locked:
		dir = Vector2.ZERO                       # world map open: hold still
	if seat != Vector2.INF:                      # sitting: still on the throne until you move
		if dir.length() > 0.3 or _pressed("dash") or _pressed("ride") or Game.riding or held_by != null:
			stand_up()
		else:
			global_position = seat
			velocity = Vector2.ZERO
			_animate(delta)
			return
	if Game.buffs.has("burst"):                  # launched by a Burst Statue: no control for the second
		velocity = velocity.move_toward(Vector2.ZERO, BURST_DRAG * delta)
		move_and_slide()
		_animate(delta)
		return
	_dash_cd -= delta
	if _dfx != null:                             # every path (rope, hook, held) keeps the dash fx fading
		_dfx.tick(_dash_t > 0.0, delta)
	_hook_cd -= delta
	_jet_cd -= delta
	_drink_t -= delta
	if _pressed("ride") and Game.equip.get("mount") != null:
		toggle_ride(Game.items[Game.equip.mount.id])
	if _pressed("hook") and Game.equip.get("hook") != null:
		var hd: Dictionary = Game.items[Game.equip.hook.id]
		var at := get_global_mouse_position()
		if Touch.active():                       # touch: along the use stick / toward the finger
			at = global_position + Touch.aim_dir(global_position) * float(hd.get("range", 10)) * 8.0
		if hd.get("jet", false):
			_pressure_jet(at, hd)
		else:
			fire_hook(at, hd)
	if _tick_hook(delta, dir):
		move_and_slide()
		_animate(delta)
		return

	if held_by != null:
		if not is_instance_valid(held_by) or not held_by.is_in_group("creatures"):
			held_by = null
		else:
			for a in ["move_left", "move_right", "swim_up", "swim_down"]:
				if _pressed(a):
					struggle += 0.18
			if _pressed("dash") and _dash_cd <= 0.0:
				struggle += 1.0
				_dash_cd = dash_cooldown * 0.5
			var pull := ((hold_at - global_position) * 9.0).limit_length(HOLD_PULL) + dir * 22.0
			velocity = velocity.lerp(pull, 1.0 - exp(-10.0 * delta))
			move_and_slide()
			_animate(delta)
			return

	if _tick_rope(delta, dir):
		move_and_slide()
		_animate(delta)
		return

	if _pressed("dash") and _dash_cd <= 0.0 and not _jetpack:
		var d := dir if dir != Vector2.ZERO else Vector2(facing, 0)
		velocity = d.normalized() * dash_speed * _dash_speed_k * _speed_mult * cold_k
		_dash_t = dash_time * _dash_range_k
		_dash_cd = dash_cooldown * _dash_cd_k
		bubbles.restart()
		_dash_fx().start(d)
		var wd = get_parent()
		if wd.get("amb"):
			wd.amb.burst(global_position - d.normalized() * 5.0, 6, 3.0, 18.0)

	if Game.riding and _boat:
		_row(delta, dir)
		move_and_slide()
		_animate(delta)
		return

	var top := ride_speed if Game.riding else swim_speed
	var sm := 1.0 if Game.riding else _speed_mult     # mounts keep their own speed: no speed items or buffs
	var acc := swim_accel * (_ride_accel if Game.riding else 1.0) * maxf(1.0, sm)
	Game.dashing = _dash_t > 0.0
	var rocket := _jetpack and not Game.riding and Input.is_action_pressed("dash") and not Game.input_locked
	_jet_k = move_toward(_jet_k, 1.0 if rocket else 0.0, delta / (JET_BUILD if rocket else 0.3))
	if Game.buffs.has("jetting"):                    # Pressure Jet: flung, steering a little
		velocity += dir * swim_accel * 0.6 * delta
		velocity = velocity.move_toward(Vector2.ZERO, water_drag * 0.35 * delta)
	elif _jet_k > 0.0 and not Game.riding:           # Sea Jetpack: thrust builds up, mostly vertical
		var up := 1.0 if dir.y > 0.3 else -1.0
		velocity.x = move_toward(velocity.x, dir.x * top * sm * cold_k, acc * cold_k * delta)
		velocity.y = move_toward(velocity.y, up * swim_speed * JET_K * _jet_k, swim_accel * 2.5 * _jet_k * delta)
		var sd := Vector2(-velocity.x * 0.004, -up).normalized()        # steam streams out behind the thrust
		_steam_fx().stream(global_position + Vector2(-facing * 3.0, 2.0) + sd * 4.0, sd, _jet_k)
	elif _dash_t > 0.0:
		_dash_t -= delta
	elif dir != Vector2.ZERO:
		velocity = velocity.move_toward(dir * top * sm * cold_k, acc * cold_k * delta)
	else:
		var rest := Vector2(0, sink_speed)
		if Game.riding:
			rest = Vector2.ZERO if _hover else Vector2(0, _ride_sink)   # a seadragon doesn't sink; a ray sinks fast
		elif float(Game.stats().get("hover", 0.0)) > 0.0:
			rest = Vector2.ZERO                          # Ray Wings: you hold still in the water
		velocity = velocity.move_toward(rest, water_drag * delta)

	move_and_slide()
	_unwedge(delta, dir)
	_kick_sediment(delta)
	_animate(delta)


## Never stay pinned: a dash that runs into rock ends at once, and when you push (or are pushed)
## against terrain but barely move for UNWEDGE_T, slide up to 3 px sideways to the nearest spot
## that lets you move on (corners, 1-wide gaps, tile seams).
const UNWEDGE_T := 0.12
var _wedge_t := 0.0


func _unwedge(delta: float, dir: Vector2) -> void:
	if get_slide_collision_count() == 0:
		_wedge_t = 0.0
		return
	var real := get_real_velocity().length()
	if _dash_t > 0.0 and real < velocity.length() * 0.35 + 5.0:
		_dash_t = 0.0                                # dashed into a wall: the dash is over
	# only while you swim (or are flung): resting on the floor, the gentle sink must not count as pushing
	var want := dir if dir.length() > 0.3 else (velocity.normalized() if velocity.length() > 40.0 else Vector2.ZERO)
	if want == Vector2.ZERO or real > 6.0:
		_wedge_t = 0.0
		return
	_wedge_t += delta
	if _wedge_t < UNWEDGE_T:
		return
	_wedge_t = 0.0
	var side := want.orthogonal()
	for d in [1.0, 2.0, 3.0]:
		for s in [side, -side, -want]:
			var off: Vector2 = s * d
			var t := global_transform.translated(off)
			if not test_move(global_transform, off) and not test_move(t, want * 2.0):
				global_position += off
				return


## Swimming close to the seabed/walls stirs up sediment; faster = more, sand = most.
func _kick_sediment(delta: float) -> void:
	var world := get_parent()
	if not world.has_method("solid_at"):
		return
	var speed := velocity.length()
	if speed < 10.0:
		return
	var k := speed / swim_speed
	for off in PROBES:
		var pt := global_position + off
		var m: int = world.solid_at(pt)
		if m < 0:
			continue
		var chance := k * k * 0.45 * delta * 60.0 * (1.8 if m == 0 else 0.6)
		if randf() < chance:
			var out := -off.normalized()
			world.dust.puff(pt + out * 2.0, out * (8.0 + speed * 0.2) + velocity * 0.35,
					world.mat_color(m), 1 + int(k * 2.5))


func _animate(delta: float) -> void:
	var speed := velocity.length()
	_flash = maxf(0.0, _flash - delta)
	sprite.modulate.a = 0.35 if _flash > 0.0 and int(_flash * 16.0) % 2 == 0 else 1.0
	var anim_k := 1.0 - Game.cold * float(Game.COLD.anim_slow)   # chilled: slower strokes (debuff icon in the HUD)
	var aiming := (Touch.using() if Touch.active() else Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)) and not Game.input_locked
	if absf(velocity.x) > 4.0 and not aiming:
		facing = signf(velocity.x)
	sprite.flip_h = facing < 0.0
	var target := 0.0
	_arm.queue_redraw()
	if Game.riding and _boat:
		sprite.play("ride")
		sprite.speed_scale = 0.0
		sprite.frame = 0
		if absf(velocity.x) > 4.0:
			facing = signf(velocity.x)
		sprite.flip_h = facing < 0.0
		var stroke := sin(_row_t * TAU)                   # lean into each pull of the oars
		var tilt := clampf(velocity.x / maxf(1.0, ride_speed), -1.0, 1.0) * 0.06
		sprite.rotation = lerp_angle(sprite.rotation, stroke * 0.12 * facing - tilt, 1.0 - exp(-10.0 * delta))
		sprite.position.y = -1.0 + absf(stroke)
		_dolphin.frame = int(fposmod(_row_t, 1.0) * _dolphin.hframes) % _dolphin.hframes
		_dolphin.flip_h = facing < 0.0
		_dolphin.rotation = -tilt
		_dolphin.position = Vector2(0, 7)
		_dolphin.modulate.a = sprite.modulate.a
		bubbles.emitting = false
		if absf(velocity.x) > 30.0 and randf() < delta * 14.0:   # a little white wake off the stern
			get_parent().dust.puff(global_position + Vector2(-17.0 * signf(velocity.x), 12), Vector2(-velocity.x * 0.2, -4),
					Color(0.95, 0.98, 1.0), 1)
		return
	sprite.position.y = 0.0
	if seat != Vector2.INF:
		sprite.play("sit")
		sprite.speed_scale = 1.0
		facing = seat_face
		sprite.flip_h = facing < 0.0
		sprite.rotation = 0.0
		bubbles.emitting = false
		return
	if Game.riding:
		sprite.play("ride")
		sprite.speed_scale = clampf(0.6 + speed / ride_speed, 0.6, 1.8)
		var ra := atan2(velocity.y, absf(velocity.x)) if speed > 15.0 else 0.0
		target = clampf(ra, -0.7, 0.7) * facing
		sprite.rotation = lerp_angle(sprite.rotation, target, 1.0 - exp(-turn_rate * delta))
		_dol_anim += delta * (5.0 + speed * 0.06)
		_dolphin.frame = int(_dol_anim) % _dolphin.hframes
		_dolphin.flip_h = facing < 0.0
		_dolphin.rotation = sprite.rotation
		_dolphin.position = Vector2(-2.0 * facing, 8.0).rotated(sprite.rotation)
		_dolphin.modulate.a = sprite.modulate.a
		bubbles.emitting = speed > 60.0
		return
	if not hook.is_empty() and hook.state != "back":
		sprite.play("cast")
		sprite.speed_scale = 0.0
		sprite.frame = 0 if hook.state == "fly" and hook.s < 10.0 else (1 if hook.state == "fly" else 2)
		var ha: Vector2 = hook.tip - global_position
		if absf(ha.x) > 2.0:
			facing = signf(ha.x)
			sprite.flip_h = facing < 0.0
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, 1.0 - exp(-turn_rate * delta))
		bubbles.emitting = speed > 40.0
		return
	if _drink_t > 0.0:
		sprite.play("drink")
		sprite.speed_scale = 1.0
		sprite.rotation = lerp_angle(sprite.rotation, 0.0, 1.0 - exp(-turn_rate * delta))
		return
	if speed > 22.0:
		sprite.play("swim")
		sprite.speed_scale = clampf(speed / swim_speed, 0.7, 2.2) * anim_k
		var ang := atan2(velocity.y, absf(velocity.x))
		target = clampf(ang, -1.45, 1.45) * facing
	else:
		sprite.play("idle")
		sprite.speed_scale = anim_k
	sprite.rotation = lerp_angle(sprite.rotation, target, 1.0 - exp(-turn_rate * delta))
	bubbles.emitting = speed > 40.0



## Row Boat: rows sideways only. Speed builds slowly (full after 4 s) and momentum carries -
## turning round, the boat keeps sliding the old way while you row against it. It sinks
## slowly as you row (half a tile a second), a little faster when you stop.
func _row(delta: float, dir: Vector2) -> void:
	var top := ride_speed                          # the boat's own speed (speed items don't apply)
	var acc := top / 4.0
	if absf(dir.x) > 0.1:
		velocity.x = move_toward(velocity.x, signf(dir.x) * top, acc * delta)
		velocity.y = move_toward(velocity.y, 4.0, 20.0 * delta)
		_row_t += delta * (1.6 + absf(velocity.x) / top * 1.4)
	else:
		velocity.x = move_toward(velocity.x, 0.0, acc * 0.5 * delta)     # glides to a stop
		velocity.y = move_toward(velocity.y, 10.0, 20.0 * delta)
	if is_on_wall():
		velocity.x = 0.0


# ------------------------------------------------------------------ drink
func drink() -> void:
	_drink_t = 0.6


# ------------------------------------------------------------------ throne / burst statue
const BURST_DRAG := 200.0               # px/s^2: a 300 px/s launch carries ~25 blocks in its second


func sit(at: Vector2, face: float) -> void:
	seat = at
	seat_face = face
	global_position = at
	velocity = Vector2.ZERO


func stand_up() -> void:
	if seat == Vector2.INF:
		return
	seat = Vector2.INF
	global_position.y -= 2.0


## Burst Statue: flung along v (px/s), Burst! for its time (no swimming, attacking or items).
func burst(v: Vector2) -> void:
	stand_up()
	velocity = v
	_dash_t = 0.0
	bubbles.restart()


# ------------------------------------------------------------------ dolphin mount
func toggle_ride(def: Dictionary) -> void:
	var w := get_parent()
	if Game.riding:
		Game.riding = false
		_boat = false
		_hover = false
		sprite.position.y = 0.0
		if _dolphin:
			_dolphin.queue_free()
			_dolphin = null
		w.dust.puff(global_position + Vector2(0, 8), Vector2(0, -8), Color(0.85, 0.95, 1.0), 10)
		return
	Game.riding = true
	ride_speed = float(def.get("speed", 165.0))
	_hover = bool(def.get("hover", false))
	_ride_accel = float(def.get("accel", 1.8))             # x swim acceleration while riding
	_ride_sink = float(def.get("sink", sink_speed))          # px/s it sinks when you let go
	_dolphin = Sprite2D.new()
	_boat = str(def.get("mount", "")) == "boat"
	if _boat:                                         # the boat sits over the rider's lower half
		_dolphin.texture = load("res://assets/items/row_boat_ride.png")
		_dolphin.hframes = 4
		add_child(_dolphin)
		velocity = Vector2(velocity.x * 0.3, 0.0)
	else:
		var dd: Dictionary = Game.creatures.get(str(def.get("mount", "dolphin")), {})
		_dolphin.texture = dd.get("tex")
		_dolphin.hframes = int(dd.get("frames", 8))
		if def.has("ride_tex"):                       # a mount with its own riding sheet
			_dolphin.texture = load("res://" + str(def.ride_tex))
			_dolphin.hframes = int(def.get("ride_frames", 6))
		add_child(_dolphin)
		move_child(_dolphin, sprite.get_index())      # under the rider
	w.dust.puff(global_position + Vector2(0, 8), Vector2(0, -8), Color(0.85, 0.95, 1.0), 14)
	Game.popup.emit(global_position + Vector2(0, -16), "Riding", Color(0.7, 0.95, 1.0))


# ------------------------------------------------------------------ Octo's Arm
## Where the tentacle leaves the mermaid (her front hand in the cast / ride poses).
func hand() -> Vector2:
	return global_position + (Vector2(7.0 * facing, -2.5) if Game.riding else Vector2(7.5 * facing, -7.0))


## The arm's path from the hand: out along `dir`, curling more the further it reaches.
func _hook_point(s: float) -> Vector2:
	var d: Vector2 = hook.dir
	var perp := Vector2(-d.y, d.x) * float(hook.bend)
	var R := float(hook.range)
	return hand() + d * s + perp * (s * s / R) * 0.45


func fire_hook(target: Vector2, def: Dictionary) -> void:
	var wn = get_parent()
	if wn != null and wn.get("tanks") != null and wn.tanks.holding():
		return                                           # a creature in your net: hands full
	if not hook.is_empty():
		unhook()                                         # second press lets go
		return
	if _hook_cd > 0.0:
		return
	var d := (target - hand()).normalized() if target != hand() else Vector2(facing, 0)
	facing = signf(d.x) if absf(d.x) > 0.05 else facing
	var perp := Vector2(-d.y, d.x)
	var bend := -1.0 if perp.y > 0.0 else 1.0          # curls upward
	if absf(perp.y) < 0.2:
		bend = facing * (1.0 if d.y < 0.0 else -1.0)
	hook = {"state": "fly", "dir": d, "bend": bend, "s": 0.0, "tip": hand(), "t": 0.0,
			"range": float(def.get("range", 10)) * 8.0, "hold": float(def.get("hold", 5.0)),
			"cd": float(def.get("cooldown", 2.0)), "anchor": Vector2.ZERO, "c": null}


func unhook() -> void:
	if hook.is_empty():
		return
	if hook.state in ["block", "grab"]:
		hook.state = "back"
		hook.s = hook.tip.distance_to(hand())
	elif hook.state == "fly":
		hook.state = "back"


## Advances the hook. Returns true when it is steering the player this frame.
func _tick_hook(delta: float, dir: Vector2) -> bool:
	if hook.is_empty():
		return false
	var w := get_parent()
	hook.t += delta
	match hook.state:
		"fly":
			var prev: Vector2 = hook.tip
			hook.s += HOOK_SPEED * delta
			var tip := _hook_point(hook.s)
			if w.ray_first_solid(prev, tip) != null:     # grabbed a block
				hook.anchor = w.clip_to_solid(prev, tip) - (tip - prev).normalized() * 1.0
				hook.tip = hook.anchor
				hook.state = "block"
				hook.t = 0.0
				_hook_cd = hook.cd
				w.dust.puff(hook.anchor, Vector2.ZERO, Color(0.8, 0.6, 0.6), 5)
				return false
			for c in w.get_tree().get_nodes_in_group("props"):   # dummies / cushions: struck, the hook returns
				var ph := false
				if c.has_method("hit_test"):
					ph = c.hit_test(prev, tip)
				else:
					ph = Geometry2D.get_closest_point_to_segment(c.global_position, prev, tip).distance_to(c.global_position) < 7.0
				if ph:
					c.hurt(3.0 * Game.damage_mult(), hand(), 0.0)
					hook.state = "back"
					_hook_cd = hook.cd
					return false
			for c in Game.live_creatures():
				if not c.visible or c.get("def") == null:
					continue
				var hit := false
				if c.has_method("hit_test"):
					hit = c.hit_test(prev, tip)
				else:
					var hq := Geometry2D.get_closest_point_to_segment(c.global_position, prev, tip)
					hit = hq.distance_to(c.global_position) < 7.0 and w.hits_open(hq, c)
				if hit:
					hook.c = c
					hook.state = "grab"
					hook.t = 0.0
					hook.off = tip - c.global_position
					_hook_cd = hook.cd
					c.hurt(3.0 * Game.damage_mult(), hand(), 0.0)
					Game.encounter(c.def)
					break
			hook.tip = tip
			if hook.state == "fly" and hook.s >= hook.range:
				hook.state = "back"
			return false
		"back":
			hook.s -= HOOK_SPEED * 1.8 * delta
			if hook.s <= 0.0:
				hook = {}
				return false
			hook.tip = hand() + (hook.tip - hand()).limit_length(hook.s)
			return false
		"block":                                        # reel in, then hang there
			hook.tip = hook.anchor
			var to: Vector2 = hook.anchor - hand()
			if (dir != Vector2.ZERO and hook.t > 0.25) or hook.t > hook.hold or _pressed("dash"):
				unhook()
				return false
			if to.length() > 6.0:
				velocity = velocity.move_toward(to.normalized() * 230.0, 900.0 * delta)
			else:
				velocity = Vector2.ZERO                  # stuck fast
			return true
		"grab":
			var c = hook.c
			if c == null or not is_instance_valid(c) or not c.is_in_group("creatures") \
					or hook.t > hook.hold or (dir != Vector2.ZERO and hook.t > 0.25) or _pressed("dash"):
				unhook()
				return false
			hook.tip = c.global_position + hook.off
			var kg: float = float(c.def.get("kg", 1.0))
			if kg > Game.PLAYER_KG:                         # it's heavier: it drags you along
				var to: Vector2 = hook.tip - hand()
				var gap := to.length() - 10.0
				velocity = velocity.move_toward(to.normalized() * clampf(gap * 6.0, 0.0, 260.0), 1200.0 * delta)
				return true
			var want: Vector2 = hand() + (hook.tip - hand()).normalized() * 10.0 - hook.off
			var np: Vector2 = c.global_position.move_toward(want, (200.0 - kg * 4.0) * delta)
			if w.box_free(np, Vector2(3, 3)):
				c.global_position = np
			return false
	return false


func _draw_arm() -> void:
	if hook.is_empty():
		return
	var h := hand() - global_position
	var tip: Vector2 = hook.tip - global_position
	var pts: Array[Vector2] = []
	var n := maxi(6, int(h.distance_to(tip) / 1.5))
	var taut := 1.0
	if hook.state == "fly":
		for i in n + 1:
			var s: float = hook.s * i / n
			pts.append(_hook_point(s) - global_position)
	else:
		taut = 0.35 if hook.state in ["block", "grab"] else 0.6
		var d := tip - h
		var perp := Vector2(-d.y, d.x).normalized() * float(hook.bend)
		for i in n + 1:
			var t := float(i) / n
			pts.append(h.lerp(tip, t) + perp * sin(t * PI) * d.length() * 0.12 * taut
					+ perp * sin(t * PI * 3.0 + hook.t * 8.0) * 0.8 * t)
	var rad: Array[float] = []
	for i in pts.size():
		rad.append(lerpf(1.9, 0.8, float(i) / maxf(1, pts.size() - 1)))
	for i in pts.size():
		_arm.draw_circle(pts[i].round(), rad[i] + 1.0, HOOK_RIM)
	for i in pts.size():
		_arm.draw_circle(pts[i].round(), rad[i], HOOK_COL.darkened(0.12 if i % 4 < 2 else 0.0))
	for i in range(3, pts.size() - 1, 3):
		var d2: Vector2 = (pts[i + 1] - pts[i - 1]).normalized()
		var side := Vector2(-d2.y, d2.x) * float(hook.bend)
		_arm.draw_rect(Rect2((pts[i] + side * rad[i] * 0.7).round(), Vector2.ONE), HOOK_SUCK)
	var e: Vector2 = pts[pts.size() - 1]                 # curled tip
	_arm.draw_circle(e.round(), 1.6, HOOK_RIM)
	_arm.draw_circle(e.round(), 1.0, HOOK_COL.lightened(0.15))
