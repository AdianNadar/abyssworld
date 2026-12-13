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

var facing := 1.0
var _dash_t := 0.0
var _dash_cd := 0.0
var light: PointLight2D
var bubbles: CPUParticles2D
var _speed_mult := 1.0
var _flash := 0.0


func _ready() -> void:
	var frames := SpriteFrames.new()
	_add_anim(frames, "idle", load("res://assets/characters/mer_idle.png"), 8, 7.0)
	_add_anim(frames, "swim", load("res://assets/characters/mer_swim.png"), 8, 12.0)
	sprite.sprite_frames = frames
	sprite.play("idle")
	_make_bubbles()
	Game.stats_changed.connect(_on_stats)
	_on_stats()


func _on_stats() -> void:
	_speed_mult = Game.stats().speed / 100.0


func flash(t: float) -> void:
	_flash = t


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


func _physics_process(delta: float) -> void:
	var cold_k := 1.0 - Game.cold_slow()
	var dir := Input.get_vector("move_left", "move_right", "swim_up", "swim_down")
	_dash_cd -= delta

	if Input.is_action_just_pressed("dash") and _dash_cd <= 0.0:
		var d := dir if dir != Vector2.ZERO else Vector2(facing, 0)
		velocity = d.normalized() * dash_speed * _speed_mult * cold_k
		_dash_t = dash_time
		_dash_cd = dash_cooldown
		bubbles.restart()

	if _dash_t > 0.0:
		_dash_t -= delta
	elif dir != Vector2.ZERO:
		velocity = velocity.move_toward(dir * swim_speed * _speed_mult * cold_k, swim_accel * cold_k * delta)
	else:
		velocity = velocity.move_toward(Vector2(0, sink_speed), water_drag * delta)

	move_and_slide()
	_kick_sediment(delta)
	_animate(delta)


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
	if absf(velocity.x) > 4.0 and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		facing = signf(velocity.x)
	sprite.flip_h = facing < 0.0
	var target := 0.0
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
