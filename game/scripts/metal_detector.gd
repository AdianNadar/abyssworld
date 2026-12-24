extends Node2D
## Metal Detector accessory (stat `metal_detector`; world.detector, child of the world): ores, julium
## clusters, resonant crystals and chests on screen stand out through the dark. The node is unshaded,
## so the lightmap lifts it above its darkness overlay (lightmap.gd): chests / julium / crystals are
## redrawn at full brightness with a soft pulse, ore blocks get a glowing fill + outline in the ore's
## colour. The view is rescanned every SCAN_EVERY s; nothing runs while the accessory isn't worn.

const SCAN_EVERY := 0.3
## ore block material -> highlight colour
var ORE := {}
var world
var _t := 0.0
var _scan_t := 0.0
var cells: Array = []          # [cell, colour]
var sprites: Array = []        # Sprite2D (chests, julium, crystals)


func setup(w) -> void:
	world = w
	ORE = {w.Mat.IRON: Color(0.95, 0.62, 0.45), w.Mat.GOLD: Color(1.0, 0.86, 0.3), w.Mat.SULPHUR: Color(1.0, 0.96, 0.4)}
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m


func _process(delta: float) -> void:
	var on := float(Game.stats().get("metal_detector", 0.0)) > 0.0
	visible = on
	if not on:
		if not cells.is_empty() or not sprites.is_empty():
			cells.clear()
			sprites.clear()
		return
	_t += delta
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = SCAN_EVERY
		_scan()
	queue_redraw()


func _scan() -> void:
	cells.clear()
	sprites.clear()
	var v: Rect2 = world.view_rect().grow(8.0)
	var T: int = world.TILE
	var x0 := int(floor(v.position.x / T))
	var y0 := int(floor(v.position.y / T))
	var x1 := int(ceil(v.end.x / T))
	var y1 := int(ceil(v.end.y / T))
	var seen := {}
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var c := Vector2i(x, y)
			var m = world.solid.get(c)
			if m != null and ORE.has(int(m)):
				cells.append([c, ORE[int(m)]])
			if world.objects.has(c):
				var o: Dictionary = world.objects[c]
				if (o.has("storage") or o.get("resonant", false) or o.get("id", "") == "resonant_crystal") \
						and o.get("sprite") is Sprite2D and not seen.has(o.sprite):
					seen[o.sprite] = true
					sprites.append(o.sprite)
			if world.deco.has(c):
				for n in world.deco[c]:
					if is_instance_valid(n) and n is Sprite2D and str(n.get_meta("dkind", "")) == "julium" and not seen.has(n):
						seen[n] = true
						sprites.append(n)


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	var T: float = world.TILE
	for e in cells:
		var c: Vector2i = e[0]
		var col: Color = e[1]
		var r := Rect2(Vector2(c) * T, Vector2(T, T))
		draw_rect(r, Color(col, 0.16 + 0.12 * pulse))
		draw_rect(r.grow(-0.5), Color(col, 0.55 + 0.3 * pulse), false, 1.0)
	var inv := get_global_transform().affine_inverse()
	for s in sprites:
		if not is_instance_valid(s) or not s.is_visible_in_tree() or s.texture == null:
			continue
		var tex: Texture2D = s.texture
		var fw := tex.get_width() / maxi(1, s.hframes)
		var fh := tex.get_height() / maxi(1, s.vframes)
		var src := Rect2((s.frame % maxi(1, s.hframes)) * fw, (s.frame / maxi(1, s.hframes)) * fh, fw, fh)
		var dst := Rect2(s.offset - (Vector2(fw, fh) * 0.5 if s.centered else Vector2.ZERO), Vector2(fw, fh))
		if s.flip_h:
			dst = Rect2(dst.position.x + fw, dst.position.y, -fw, fh)
		draw_set_transform_matrix(inv * s.get_global_transform())
		draw_texture_rect_region(tex, dst, src, Color(1, 1, 1, 0.75 + 0.25 * pulse))
		draw_set_transform_matrix(Transform2D.IDENTITY)
