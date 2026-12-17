extends Control
## Saving screen (Saves.leave / Saves.quit_game): shown for TIME s after the save is written. A
## framed window in the middle looks in on the Cursed Merfolk Boy: a live, zoomed-in view of him
## (a SubViewport sharing the world's World2D, its camera on him) when he is alive and loaded
## near you, otherwise a live view of the spawn with him idling there
## (a Sprite2D added to the world, freed on exit); the made-up scene only if there is no world. A progress bar fills along
## the bottom. Drawn at 640x360 (the UI size).

const TIME := 5.0
const WIN := Vector2(320, 192)            # the window, UI px (its view is half that in world px)
const BG := Color(0.02, 0.05, 0.11)
const FRAME := Color(0.38, 0.62, 0.82)
const GOLD := Color(1.0, 0.86, 0.45)

var t := 0.0
var npc: Node2D = null
var live := false
var _vp: SubViewport
var _cam: Camera2D
var _box: SubViewportContainer
var _boy: Texture2D
var _frames := 1
var _bubbles: Array = []
var _name := "Finn"
var _stand: Sprite2D = null              # the boy idling at spawn (only when he isn't loaded)
var _stand_y := 0.0


func setup(world: Node2D) -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var d: Dictionary = Game.creatures.get("merfolk_boy", {})
	_frames = int(d.get("frames", 1))
	if d.has("tex"):
		_boy = d.tex
	if world and is_instance_valid(world):
		var n = world.get("npc")
		if n and is_instance_valid(n):
			_name = str(n.npc_name)
			if not n.dead and n.visible and n.is_in_group("creatures"):
				npc = n
	live = npc != null
	var at := Vector2.ZERO
	if live:
		at = npc.global_position
	elif world and is_instance_valid(world) and world.get("spawn_point") != null and _boy:
		var n = world.get("npc")                       # not loaded / dead: he chills at spawn
		at = n.home if n and is_instance_valid(n) and n.home != Vector2.ZERO else world.spawn_point + Vector2(20, -6)
		_stand = Sprite2D.new()
		_stand.texture = _boy
		_stand.hframes = maxi(1, _frames)
		_stand.top_level = true
		_stand.z_index = 50
		_stand.global_position = at
		world.add_child(_stand)
		_stand_y = at.y
		live = true
	if live:
		_box = SubViewportContainer.new()
		_box.stretch = true
		_box.stretch_shrink = 2
		_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_box)
		_vp = SubViewport.new()
		_vp.world_2d = world.get_viewport().world_2d
		_vp.transparent_bg = true
		_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		_box.add_child(_vp)
		_cam = Camera2D.new()
		_vp.add_child(_cam)
		_cam.make_current()
		_cam.global_position = at.round()
	for i in 14:
		_bubbles.append([Vector2(randf_range(0, WIN.x / 2.0), randf_range(0, WIN.y / 2.0)), randf_range(8, 20)])


func _win() -> Rect2:
	var S := size if size.x > 0.0 else Vector2(640, 360)
	return Rect2(((S - WIN) / 2.0 - Vector2(0, 14)).floor(), WIN)


func _process(delta: float) -> void:
	t += delta
	var w := _win()
	if _stand and is_instance_valid(_stand):
		_stand.position.y = roundf(_stand_y + sin(t * 1.6) * 2.0)    # a slow, lazy bob
		_stand.frame = int(t * 3.0) % mini(4, _stand.hframes)
	if live:
		if npc and is_instance_valid(npc) and not npc.dead:
			_cam.global_position = _cam.global_position.lerp(npc.global_position, minf(1.0, delta * 6.0)).round()
		_box.position = w.position
		_box.size = w.size
	for b in _bubbles:
		b[0].y -= b[1] * delta
		if b[0].y < -4:
			b[0] = Vector2(randf_range(0, WIN.x / 2.0), WIN.y / 2.0 + 4)
	queue_redraw()


func _draw() -> void:
	var S := size if size.x > 0.0 else Vector2(640, 360)
	draw_rect(Rect2(Vector2.ZERO, S), BG)
	var f: Font = Game.font
	var w := _win()
	var head := "Saving your world..." if t < TIME - 0.6 else "Saved!"
	var hw := f.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	draw_string(f, Vector2(roundf((S.x - hw) / 2.0), w.position.y - 12), head, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GOLD)
	if live:
		draw_rect(w, Color(0.04, 0.14, 0.26))           # behind the live view (its own backdrop is the game's)
	else:
		_draw_scene(w)
	draw_rect(w.grow(1), FRAME, false, 2.0)
	var cap := "%s, the Cursed Merfolk Boy" % _name
	var cw := f.get_string_size(cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(f, Vector2(roundf((S.x - cw) / 2.0), w.end.y + 14), cap, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.88, 1.0))
	var bar := Rect2(roundf(S.x / 2.0 - 160.0), S.y - 30.0, 320.0, 8.0)   # the bar along the bottom
	var k := clampf(t / TIME, 0.0, 1.0)
	draw_rect(bar, Color(0.05, 0.12, 0.22))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * k), bar.size.y)), Color(0.4, 0.85, 1.0))
	draw_rect(bar.grow(1), FRAME, false, 1.0)
	var pct := "%d%%" % int(k * 100.0)
	draw_string(f, Vector2(bar.end.x + 6, bar.end.y), pct, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.75, 0.88, 1.0))


## The made-up scene (he is dead, or off somewhere unloaded): sea, a sandy floor, swaying kelp
## and bubbles, and the boy swimming back and forth across the window with a bob, turning at
## each end. Everything at 2x so it matches the live view's pixels.
func _draw_scene(w: Rect2) -> void:
	var o := w.position
	for y in 12:                                       # sea: lighter at the top
		var c := Color(0.06, 0.2, 0.36).lerp(Color(0.02, 0.07, 0.16), y / 11.0)
		draw_rect(Rect2(o + Vector2(0, y * w.size.y / 12.0), Vector2(w.size.x, ceilf(w.size.y / 12.0))), c)
	var floor_y := w.size.y - 28.0
	draw_rect(Rect2(o + Vector2(0, floor_y), Vector2(w.size.x, 28)), Color(0.55, 0.47, 0.32))
	draw_rect(Rect2(o + Vector2(0, floor_y), Vector2(w.size.x, 2)), Color(0.75, 0.66, 0.46))
	for kx in [40.0, 70.0, 236.0, 280.0]:              # kelp
		var px := o + Vector2(kx, floor_y)
		for s in 12:
			var a := px + Vector2(sin(t * 1.3 + s * 0.5 + kx) * s * 0.6, -s * 8.0)
			var b := px + Vector2(sin(t * 1.3 + (s + 1) * 0.5 + kx) * (s + 1) * 0.6, -(s + 1) * 8.0)
			draw_line(a.round(), b.round(), Color(0.2, 0.55, 0.3), 4.0)
	for b in _bubbles:
		draw_rect(Rect2((o + b[0] * 2.0).round(), Vector2(2, 2)), Color(0.7, 0.9, 1.0, 0.6))
	if _boy:
		var fw := _boy.get_width() / float(maxi(1, _frames))
		var fh := float(_boy.get_height())
		var span := w.size.x - 80.0
		var ph := fmod(t / 4.0, 2.0)                    # 4 s each way
		var dir := 1.0 if ph < 1.0 else -1.0
		var x := 40.0 + span * (ph if ph < 1.0 else 2.0 - ph)
		var y := w.size.y * 0.45 + sin(t * 2.4) * 6.0
		var fr := int(t * 6.0) % mini(4, _frames)
		var dst := Rect2(o + Vector2(x - fw, y - fh), Vector2(fw * 2.0, fh * 2.0))
		if dir < 0.0:
			dst = Rect2(dst.position + Vector2(dst.size.x, 0), Vector2(-dst.size.x, dst.size.y))
		draw_texture_rect_region(_boy, dst.abs() if dir > 0.0 else dst, Rect2(fr * fw, 0, fw, fh))


func _exit_tree() -> void:
	if _stand and is_instance_valid(_stand):
		_stand.queue_free()
