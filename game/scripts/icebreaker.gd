extends Node2D
## The Icebreaker (Tidal; Giant Tusk + Icecaster): a spinning ice lance held out toward the cursor
## like a drill while the use button is held (interact `_use_icebreaker`).
##   drill  everything the lance touches takes def.damage every def.cooldown s (fast, mid damage)
##   shard  every def.shard_every s while drilling it spends def.tide_cost tide (if you have it)
##          and fires an icicle (icicle_shot.gd) from its tip: def.shard_damage, pierces
##          def.shard_pierce creatures. With no tide it still drills, just without the shards.
## Drawn from pre-rotated pixel-art frames (assets/items/icebreaker_fx.png: ANGLES columns x SPIN
## rows of the spiral turning) plus their additive glow. Fish schools are drilled too.
## Freed when you switch away (interact sets `active` false; it fades and frees itself).

var world: Node2D
var player: Node2D
var def: Dictionary
var active := true
var aim := Vector2.RIGHT
var _t := 0.0
var _hit_t := 0.0
var _shard_t := 0.0
var _out := 0.0                       # 0 -> 1: the lance sliding out of the hand
var spr: Sprite2D
var glow: Sprite2D
var _idx := 0
const LEN := 46.0
const BASE := 2.0                     # px from the diver to the grip
const ANGLES := 32
const SPIN := 4


func setup(w: Node2D, d: Dictionary) -> void:
	world = w
	player = w.player
	def = d
	z_index = 6
	top_level = true
	_shard_t = float(d.get("shard_every", 0.35)) * 0.5    # the first shard comes quickly
	spr = Sprite2D.new()
	spr.texture = load("res://assets/items/icebreaker_fx.png")
	spr.hframes = ANGLES
	spr.vframes = SPIN
	add_child(spr)
	glow = Sprite2D.new()
	glow.texture = load("res://assets/items/icebreaker_fx_glow.png")
	glow.hframes = ANGLES
	glow.vframes = SPIN
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = m
	add_child(glow)


func _dir() -> Vector2:
	return Vector2.from_angle(float(_idx) * TAU / ANGLES)


func _base() -> Vector2:
	return player.global_position + Vector2(0, 1) + _dir() * BASE


func tip() -> Vector2:
	return _base() + _dir() * LEN * _out


func _process(delta: float) -> void:
	_t += delta
	_out = move_toward(_out, 1.0 if active else 0.0, delta * 8.0)
	if not active and _out <= 0.0:
		queue_free()
		return
	_idx = posmod(roundi(aim.angle() / (TAU / ANGLES)), ANGLES)
	var f := _idx + ANGLES * (int(_t * 24.0) % SPIN)
	spr.frame = f
	glow.frame = f
	global_position = (_base() - _dir() * LEN * (1.0 - _out)).round()
	modulate.a = _out
	glow.modulate.a = 0.6 + 0.4 * sin(_t * 25.0)
	if active and _out > 0.9 and randf() < delta * 40.0:     # frost spray off the spinning tip
		world.dust.puff(tip(), _dir().rotated(randf_range(-1.4, 1.4)) * 60.0, Color(0.85, 0.97, 1.0), 1)
	if not active or _out < 0.9:
		return
	_hit_t -= delta * Game.attack_speed()
	if _hit_t <= 0.0:
		_hit_t = float(def.get("cooldown", 0.12))
		var a := _base()
		var b := tip()
		var dmg := float(def.damage) * Game.damage_mult()
		for c in world.targets():
			if not is_instance_valid(c) or c.is_in_group("npcs"):
				continue
			if world.hit_body(c, a, b, 5.0) and world.hits_open(player.global_position, c):
				c.hurt(dmg * randf_range(0.92, 1.08), b, float(def.get("knockback", 20)))
				if randf() < 0.5:
					world.dust.puff(b, Vector2.from_angle(randf() * TAU) * 30.0, Color(0.85, 0.97, 1.0), 1)
		for sc in world.fish_root.get_children():
			if sc.has_method("hit_segment"):
				sc.hit_segment(a, b, dmg)
	_shard_t -= delta
	if _shard_t <= 0.0:
		_shard_t = float(def.get("shard_every", 0.35))
		if Game.spend_tide(float(def.get("tide_cost", 2))):
			var s := Node2D.new()
			s.set_script(preload("res://scripts/icicle_shot.gd"))
			world.add_child(s)
			s.setup(world, tip(), _dir().rotated(randf_range(-0.06, 0.06)), float(def.get("shard_damage", 70)) * Game.damage_mult(),
					int(def.get("shard_pierce", 5)), float(def.get("shard_speed", 260)), float(def.get("shard_range", 320)))
			for i in 5:
				world.dust.puff(tip(), _dir().rotated(randf_range(-0.8, 0.8)) * 50.0, Color(0.8, 0.95, 1.0), 1)
