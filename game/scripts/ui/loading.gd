extends Control
## Loading screen (boot splash and the curtain over world loads / saves): the ABYSSAL logo
## rising out of the dark with a pulsing glow, light shafts, rising bubbles, drifting motes,
## silhouette fish crossing behind, and a ring of bubbles turning under the status text.
## While a world is built (`set_progress`) the ring becomes a progress bar with a fish swimming
## along its fill edge, the current stage and an estimate of the time left.
## Drawn at 640x360 (the UI size); the logo at 3x so it stays pixel-crisp.

const K := 3.0
var logo: Texture2D
var glow: Texture2D
var title := ""
var sub := ""
var t := 0.0
var intro := 0.0                  # 0..1 logo rise-in (boot splash); 1 = already shown
var _bubbles: Array = []          # [pos, speed, size, wobble phase]
var _motes: Array = []
var _fish: Array = []             # [pos, speed, size, frames texture, frames, phase]
var _fish_t := 0.6
var _fish_tex: Array = []
var progress := -1.0              # < 0 = no bar (spinner); 0..1 = world build progress
var stage := ""
var _shown := 0.0                 # the bar's drawn fill, easing toward `progress`
var _p_start := 0                 # ms when the build started (for the time-left estimate)
var _left := ""


## Called by the world build per stage (and by Saves.play at 0 before the scene change).
func set_progress(p: float, label: String) -> void:
	if progress < 0.0 or p <= 0.0:
		_p_start = Time.get_ticks_msec()
		_shown = 0.0
	progress = clampf(p, 0.0, 1.0)
	stage = label
	var el := (Time.get_ticks_msec() - _p_start) / 1000.0
	if progress >= 1.0:
		_left = ""
	elif progress > 0.05 and el > 0.5:
		var rest := ceili(el * (1.0 - progress) / progress)
		_left = "about %d s left" % rest if rest > 1 else "almost there"
	else:
		_left = "estimating..."


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	logo = load("res://assets/ui/logo.png")
	glow = load("res://assets/ui/logo_glow.png")
	for n in 46:
		_bubbles.append(_new_bubble(true))
	for n in 60:
		_motes.append([Vector2(randf() * 640, randf() * 360), randf_range(4, 12), randf() * TAU])
	for n in ["fish_yellow", "fish_blue", "spikefin", "seabass", "whitetip", "sunfish", "tang"]:
		var d: Dictionary = Game.creatures.get(n, {})
		if d.has("tex"):
			_fish_tex.append([d.tex, int(d.get("frames", 1))])


func show_text(a: String, b: String) -> void:
	title = a
	sub = b
	intro = 1.0


func _sz() -> Vector2:
	return size if size.x > 0.0 else Vector2(640, 360)


func _new_bubble(anywhere: bool) -> Array:
	var S := _sz()
	var y := randf_range(0, S.y) if anywhere else randf_range(S.y + 2, S.y + 60)
	return [Vector2(randf_range(0, S.x), y), randf_range(14, 46), 1 + randi() % 3, randf() * TAU]


func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	for b in _bubbles:
		b[0].y -= b[1] * delta
		b[0].x += sin(t * 2.0 + b[3]) * 6.0 * delta
		if b[0].y < -8:
			var nb := _new_bubble(false)
			b[0] = nb[0]
			b[1] = nb[1]
	for m in _motes:
		m[0].y += m[1] * 0.25 * delta
		m[0].x += sin(t * 0.7 + m[2]) * 2.0 * delta
		if m[0].y > _sz().y + 2:
			m[0].y = -2
	_fish_t -= delta
	if _fish_t <= 0.0 and not _fish_tex.is_empty():
		_fish_t = randf_range(0.8, 2.2)
		var ft: Array = _fish_tex[randi() % _fish_tex.size()]
		var dir := 1.0 if randf() < 0.5 else -1.0
		var sc := float(1 + randi() % 2)
		_fish.append([Vector2(-80.0 if dir > 0 else _sz().x + 80.0, randf_range(40, _sz().y - 40)), dir * randf_range(30, 70) * sc,
				sc, ft[0], ft[1], randf() * 10.0])
	for f in _fish:
		f[0].x += f[1] * delta
	if progress >= 0.0:                          # glide toward the reported progress (the build stalls between stages)
		_shown = move_toward(_shown, progress, maxf(delta * 0.6, (progress - _shown) * minf(delta * 6.0, 1.0)))
	_fish = _fish.filter(func(f): return f[0].x > -120 and f[0].x < _sz().x + 120)
	queue_redraw()


func _draw() -> void:
	var S := _sz()
	var C := (S / 2.0).floor()
	# deep water gradient
	var top := Color(0.03, 0.12, 0.22)
	var bot := Color(0.0, 0.015, 0.04)
	var band := ceilf(S.y / 24.0)
	for i in 24:
		draw_rect(Rect2(0, i * band, S.x, band), top.lerp(bot, i / 23.0))
	# slanted light shafts, slowly swaying
	for i in int(ceil(S.x / 128.0)):
		var x := 90.0 + i * 120.0 + sin(t * 0.3 + i * 1.7) * 30.0
		var a := 0.035 + 0.025 * sin(t * 0.8 + i * 2.1)
		var pts := PackedVector2Array([Vector2(x, 0), Vector2(x + 26 + i * 4, 0), Vector2(x - 60, S.y), Vector2(x - 110, S.y)])
		draw_colored_polygon(pts, Color(0.5, 0.85, 1.0, maxf(a, 0.0)))
	# silhouettes far behind
	for f in _fish:
		var tex: Texture2D = f[3]
		var n: int = f[4]
		var fw := tex.get_width() / n
		var fr := int(t * 6.0 + f[5]) % n
		var sz: Vector2 = Vector2(fw, tex.get_height()) * f[2]
		var r := Rect2(f[0], sz)
		if f[1] < 0:
			r = Rect2(f[0] + Vector2(sz.x, 0), Vector2(-sz.x, sz.y))
		draw_texture_rect_region(tex, r, Rect2(fr * fw, 0, fw, tex.get_height()), Color(0.05, 0.16, 0.26, 0.85))
	for m in _motes:
		draw_rect(Rect2(m[0].floor(), Vector2.ONE), Color(0.7, 0.9, 1.0, 0.25 + 0.2 * sin(t * 1.3 + m[2])))
	# the logo: rises and fades in, then bobs; glow pulses behind it
	var ease_ := 1.0 - pow(1.0 - clampf(intro, 0.0, 1.0), 3.0)
	var lsz := logo.get_size() * K
	var lp := Vector2(roundf(C.x - lsz.x / 2.0), roundf(C.y - 70 - lsz.y / 2.0 + (1.0 - ease_) * 30.0 + sin(t * 1.4) * 3.0))
	var pulse := 0.55 + 0.45 * sin(t * 2.2)
	draw_texture_rect(glow, Rect2(lp, lsz), false, Color(1, 1, 1, ease_ * (0.5 + 0.5 * pulse)))
	draw_texture_rect(logo, Rect2(lp, lsz), false, Color(1, 1, 1, ease_))
	# a glint sweeping across the letters now and then
	var gx := fmod(t * 160.0, 1400.0) - 200.0
	if gx > lp.x and gx < lp.x + lsz.x:
		draw_rect(Rect2(gx, lp.y + 24, 3, lsz.y - 30), Color(1, 1, 1, 0.18 * ease_))
	for b in _bubbles:
		var s: int = b[2]
		var p: Vector2 = b[0].floor()
		draw_rect(Rect2(p, Vector2(s, s) + Vector2.ONE), Color(0.6, 0.9, 1.0, 0.35))
		draw_rect(Rect2(p, Vector2.ONE), Color(1, 1, 1, 0.7))
	# status
	var f := Game.font
	if title != "":
		var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(f, Vector2(roundf(C.x - w / 2.0), C.y + 52), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.75, 0.95, 1.0, ease_))
	if sub != "":
		var w2 := f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(f, Vector2(roundf(C.x - w2 / 2.0), C.y + 70), sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.55, 0.75, 0.9, ease_))
	if progress >= 0.0:
		_draw_bar(C, f, ease_)
		return
	for i in 8:                                    # spinner: a ring of bubbles chasing round
		var a := t * 3.0 - i * 0.45
		var q := Vector2(C.x, C.y + 104) + Vector2(cos(a), sin(a)) * 10.0
		var al := (1.0 - i / 8.0) * ease_
		draw_rect(Rect2(q.floor() - Vector2.ONE, Vector2(3 - i / 4, 3 - i / 4)), Color(0.55, 0.95, 1.0, al))


## The progress bar: a framed trough with a glowing fill, a fish swimming at its edge,
## the stage under it and the estimated time left.
func _draw_bar(C: Vector2, f: Font, a: float) -> void:
	var bw := 220.0
	var r := Rect2(roundf(C.x - bw / 2.0), C.y + 100, bw, 8)
	draw_rect(r.grow(2), Color(0.0, 0.03, 0.07, 0.85 * a))
	draw_rect(r.grow(2), Color(0.35, 0.65, 0.85, 0.7 * a), false, 1.0)
	var fw := roundf(bw * _shown)
	if fw > 0.0:
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), Color(0.12, 0.55, 0.8, a))
		draw_rect(Rect2(r.position, Vector2(fw, 2)), Color(0.45, 0.9, 1.0, a))
		for i in int(fw / 12.0):                  # bubbles drifting up inside the fill
			var bx := r.position.x + fmod(i * 12.0 + t * 9.0, maxf(fw - 2.0, 1.0))
			var by := r.position.y + 6.0 - fmod(t * 7.0 + i * 3.7, 5.0)
			draw_rect(Rect2(Vector2(bx, by).floor(), Vector2.ONE), Color(0.8, 1.0, 1.0, 0.6 * a))
	if not _fish_tex.is_empty():                  # the fish, nose at the fill edge, bobbing
		var ft: Array = _fish_tex[0]
		var tex: Texture2D = ft[0]
		var n: int = ft[1]
		var w := tex.get_width() / n
		var h := tex.get_height()
		var fr := int(t * 8.0) % n
		var sz := Vector2(w, h) * 2.0
		var p := Vector2(r.position.x + fw - sz.x * 0.75, r.position.y + r.size.y / 2.0 - sz.y / 2.0 + sin(t * 4.0) * 1.5).round()
		draw_texture_rect_region(tex, Rect2(p, sz), Rect2(fr * w, 0, w, h), Color(1, 1, 1, a))
	var pct := "%d%%" % int(round(_shown * 100.0))
	draw_string(f, Vector2(r.end.x + 8, r.position.y + 7), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.95, 1.0, a))
	for row in [[stage, 22.0, Color(0.6, 0.85, 1.0, a)], [_left, 32.0, Color(0.45, 0.65, 0.8, a)]]:
		if row[0] == "":
			continue
		var tw := f.get_string_size(row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		draw_string(f, Vector2(roundf(C.x - tw / 2.0), r.position.y + row[1]), row[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, row[2])
