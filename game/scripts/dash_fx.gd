extends Node2D
## The diver's dash look (made by player.gd, top_level): `start(dir)` when a dash begins, `tick(on)`
## every frame. While dashing: the `dash_fx` sheet (art/items/sword_fx.py: speed lines, 16 angles x 4 frames, additive aqua) rides on the diver, and every GHOST_EVERY s an
## afterimage of the current sprite frame is left behind as a pale aqua silhouette that fades
## (additive shader: colour = modulate, alpha = frame alpha x modulate alpha).

const FRAMES := 4
const ANGLES := 16
const GHOST_EVERY := 0.035
const GHOST_LIFE := 0.22
const TINT := Color(0.55, 0.95, 1.0)

var player                             # player.gd
var _streak: Sprite2D
var _ai := 0
var _t := 0.0
var _gt := 0.0
var _ghosts: Array = []                # [Sprite2D, age]
var _ghost_mat: ShaderMaterial


func _ready() -> void:
	top_level = true
	z_index = 4
	_streak = Sprite2D.new()
	_streak.texture = load("res://assets/items/dash_fx.png")
	_streak.hframes = ANGLES * FRAMES
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	add.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_streak.material = add
	_streak.modulate = TINT
	_streak.visible = false
	add_child(_streak)
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
render_mode blend_add, unshaded;
varying vec4 m;
void vertex() { m = COLOR; }
void fragment() { COLOR = vec4(m.rgb, m.a * texture(TEXTURE, UV).a); }"""
	_ghost_mat = ShaderMaterial.new()
	_ghost_mat.shader = sh


func start(dir: Vector2) -> void:
	_ai = int(round(fposmod(dir.angle(), TAU) / TAU * ANGLES)) % ANGLES
	_t = 0.0
	_gt = 0.0
	_streak.visible = true


func tick(on: bool, delta: float) -> void:
	if on:
		_t += delta
		var v: Vector2 = player.velocity
		if v.length() > 20.0:
			_ai = int(round(fposmod(v.angle(), TAU) / TAU * ANGLES)) % ANGLES
		var at: Vector2 = player.global_position
		_streak.global_position = at.round()
		_streak.frame = _ai * FRAMES + mini(FRAMES - 1, int(_t / 0.06))
		_gt -= delta
		if _gt <= 0.0 and not Game.riding:
			_gt = GHOST_EVERY
			_ghost()
	else:
		_streak.visible = false
	for g in _ghosts:
		g[1] += delta
		var k: float = g[1] / GHOST_LIFE
		(g[0] as Sprite2D).modulate = Color(TINT, 0.55 * (1.0 - k))
	while not _ghosts.is_empty() and _ghosts[0][1] >= GHOST_LIFE:
		_ghosts.pop_front()[0].queue_free()


## An afterimage of the diver's current frame, exactly where it is drawn now.
func _ghost() -> void:
	var src: AnimatedSprite2D = player.sprite
	var tex := src.sprite_frames.get_frame_texture(src.animation, src.frame)
	if tex == null:
		return
	var g := Sprite2D.new()
	g.texture = tex
	g.centered = src.centered
	g.offset = src.offset
	g.flip_h = src.flip_h
	g.flip_v = src.flip_v
	g.material = _ghost_mat
	g.modulate = Color(TINT, 0.55)
	g.z_index = -1
	add_child(g)
	g.global_transform = src.global_transform
	_ghosts.append([g, 0.0])
