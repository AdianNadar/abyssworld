extends Node2D
## The Crumpler's two rams, drawn over its frame sprite (a child of it, in the sprite's pixel
## space: logical x/y + 1 for the outline). Idle, the rams pump slowly in turn. `crush()`
## (from world.gd `_tick_crumplers`) runs the 2 s press: a reef rock block appears on the bed,
## both rams slam down onto it, squash it flat in a burst of steam and lift again; `finished`
## fires at the end and the world drops the reef rock out of the chute.

signal finished

const CRUSH := 2.0                    # seconds, whatever the stack size
const PERIOD := 3.6                   # idle pump cycle
const TOP := 7.0                      # ram head top (logical px) when fully up
const LOW := 12.0                     # ...when an idle stroke bottoms out
const TOUCH := 10.0                   # head resting on top of the 8 px block
const FLAT := 16.0                    # block squashed to 2 px
const RAM_X := [2, 8]
const ROD_LIT := Color8(158, 172, 186)
const ROD_DARK := Color8(104, 116, 130)
const STEAM := Color(0.9, 0.95, 1.0)

var world: Node2D
var ram: Texture2D
var rock: Texture2D
var rock_col := Color8(66, 92, 120)
var t := randf() * PERIOD
var ct := -1.0                        # crush clock (< 0: idle)
var _h := [TOP, TOP]
var _from := [TOP, TOP]
var _low := [false, false]
var _steam := 0.0


func crushing() -> bool:
	return ct >= 0.0


func crush() -> void:
	ct = 0.0
	_from = _h.duplicate()
	_puff(Vector2(9, 14), Vector2(0, -4), rock_col, 4)


func _process(delta: float) -> void:
	t += delta
	if ct >= 0.0:
		_tick_crush(delta)
	else:
		for i in 2:
			var k := 0.5 - 0.5 * cos(t * TAU / PERIOD + PI * i)
			_h[i] = lerpf(TOP, LOW, k)
			var low := k > 0.97
			if low and not _low[i]:
				_puff(Vector2(RAM_X[i] + 2.5, 0), Vector2(0, -12), STEAM, 2)   # a soft hiss each stroke
			_low[i] = low
	queue_redraw()


func _tick_crush(delta: float) -> void:
	var was := ct
	ct += delta
	var h := TOP
	if ct < 0.3:                                       # lift clear while the block settles
		for i in 2:
			_h[i] = lerpf(float(_from[i]), TOP, ct / 0.3)
		return
	elif ct < 0.75:                                    # slam down (accelerating)
		var k := (ct - 0.3) / 0.45
		h = lerpf(TOP, TOUCH, k * k)
	elif ct < 1.45:                                    # press: the block squashes flat
		h = lerpf(TOUCH, FLAT, smoothstep(0.0, 1.0, (ct - 0.75) / 0.7)) + (randf() - 0.5) * 0.8
	elif ct < 1.6:
		h = FLAT
	else:                                              # lift
		h = lerpf(FLAT, TOP, smoothstep(0.0, 1.0, (ct - 1.6) / 0.4))
	_h = [h, h]
	if was < 0.75 and ct >= 0.75:                      # impact: chips and a big blast of steam
		_puff(Vector2(4, 13), Vector2(-14, -6), rock_col, 5)
		_puff(Vector2(13, 13), Vector2(14, -6), rock_col, 5)
		for vx in [3.5, 11.5]:
			_puff(Vector2(vx, 0), Vector2(0, -18), STEAM, 6)
	if ct >= 0.75 and ct < 1.6:
		_steam -= delta
		if _steam <= 0.0:
			_steam = 0.06
			for vx in [3.5, 11.5]:
				_puff(Vector2(vx, 0), Vector2(randf_range(-4, 4), -16), STEAM, 2)
			_puff(Vector2(1 if randf() < 0.5 else 14, 19), Vector2(0, -6), STEAM, 1)   # leaking from the sides
	if ct >= CRUSH:
		ct = -1.0
		t = 0.0
		_puff(Vector2(15, 19), Vector2(10, -4), rock_col, 4)
		finished.emit()


## Block height on the bed (0 = none).
func _block() -> float:
	if ct < 0.0:
		return 0.0
	return clampf(8.0 - (float(_h[0]) - TOUCH), 2.0, 8.0) if ct >= 0.75 else 8.0


func _draw() -> void:
	var bh := _block()
	if bh > 0.0 and rock:
		var w := 8.0 + (8.0 - bh) * 0.5                    # bulges as it flattens
		w = roundf(w / 2.0) * 2.0
		bh = roundf(bh)
		var r := Rect2(9.0 - w / 2.0, 22.0 - bh, w, bh)
		if ct < 0.3:                                       # drops onto the bed
			r.position.y -= (1.0 - ct / 0.3) * 3.0
		draw_texture_rect(rock, r, false)
		if bh < 7.0:                                       # cracks
			var c := Color(0.08, 0.1, 0.16, 0.8)
			draw_rect(Rect2(r.position + Vector2(2, 0), Vector2(1, bh)), c)
			draw_rect(Rect2(r.position + Vector2(r.size.x - 3, 1), Vector2(1, bh - 1)), c)
	for i in 2:
		var x: float = RAM_X[i]
		var h := roundf(float(_h[i]))
		draw_rect(Rect2(x + 3, 7, 1, h - 6), ROD_LIT)     # the rod out of the housing
		draw_rect(Rect2(x + 4, 7, 1, h - 6), ROD_DARK)
		if ram:
			draw_texture(ram, Vector2(x, h))


func _puff(at: Vector2, vel: Vector2, col: Color, n: int) -> void:
	if world and world.get("dust"):
		world.dust.puff(global_position + at + Vector2(1, 1), vel, col, n)
