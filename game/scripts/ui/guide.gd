extends Control
## Crafting Guide (inventory side panel). Click any item - in the inventory, a recipe, your gear
## or inside this panel - to see what class it is, its full crafting tree ("Made from", every
## ingredient expandable down to raw materials, with how many you have / need) and what it is
## "Used in". Raw materials say where they are found. No history: it shows the last item
## clicked. Click the title to tuck it away (G). The HUD sizes the panel to fit (hud.fit_guide).

const Slot = preload("res://scripts/ui/slot.gd")
const ROW := 14
const MAX_DEPTH := 4
const C_TEXT := Color(0.86, 0.94, 1.0)
const C_DIM := Color(0.6, 0.72, 0.84, 0.85)
const C_HEAD := Color(0.55, 0.85, 1.0)
const C_OK := Color(0.55, 1.0, 0.65)
const C_LACK := Color(1.0, 0.55, 0.5)
const C_GOLD := Color(1.0, 0.84, 0.4)
const CLASS_COL := {"Block": Color(0.7, 0.8, 0.95), "Wall": Color(0.6, 0.7, 0.85), "Tool": Color(0.95, 0.8, 0.45),
	"Weapon": Color(1.0, 0.55, 0.45), "Armour": Color(0.6, 0.85, 1.0), "Accessory": Color(0.85, 0.65, 1.0),
	"Mount": Color(0.5, 0.95, 0.9), "Hook": Color(0.95, 0.6, 0.75), "Pet": Color(1.0, 0.75, 0.85),
	"Decor": Color(0.7, 1.0, 0.7), "Station": Color(1.0, 0.84, 0.4), "Consumable": Color(1.0, 0.5, 0.55),
	"Material": Color(0.8, 0.8, 0.8)}

var hud: Control
var item := ""
var _hits: Array = []          # [Rect2 (scrolled), item id]
var _hide := Rect2()           # the title: click to tuck the guide away
var _scroll := 0.0
var _content_h := 0.0
var _hover_id := ""
var _press = null              # where a left press landed (it acts on release unless it dragged)
var _dragged := false          # the press became a drag: it scrolls the guide


func _init(h: Control) -> void:
	hud = h
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	Game.inventory_changed.connect(queue_redraw)    # have / need counts follow the bag


func show_item(id: String, _push := true) -> void:
	if id == "" or not Game.items.has(id) or id == item:
		return
	item = id
	_scroll = 0.0
	queue_redraw()


## The recipe shown for an item. Raw materials (found in the world) never show one, even if
## something converts back into them (e.g. kelp rope -> kelp).
static func recipe_for(id: String) -> Dictionary:
	if Game.items.has(id) and Game.items[id].get("raw", false):
		return {}
	for r in Game.recipes:
		if r.output == id:
			return r
	return {}


static func used_in(id: String) -> Array:
	var out := []
	for r in Game.recipes:
		if r.inputs.any(func(g): return g[0] == id) and not out.has(r.output):
			out.append(r.output)
	return out


## Small 1x icon (12px art stays 1:1; bigger furniture shrinks to fit).
func _icon(id: String, p: Vector2, box := 12.0) -> void:
	var tex: Texture2D = Game.items[id].tex
	var ts := tex.get_size()
	var k := minf(1.0, box / maxf(ts.x, ts.y))
	var sz := (ts * k).round()
	draw_texture_rect(tex, Rect2((p + (Vector2(box, box) - sz) / 2.0).round(), sz), false)


func _text(s: String, p: Vector2, c := C_TEXT, sz := 8) -> void:
	draw_string(Game.font, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func _wrap(s: String, p: Vector2, c := C_DIM, lines := 4) -> float:
	var w := size.x - p.x - 4.0
	draw_multiline_string(Game.font, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, w, 8, lines, c)
	var n := mini(lines, ceili(Game.font.get_multiline_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, w, 8).y / 10.0))
	return n * 10.0


func _draw() -> void:
	_hits.clear()
	var f := Game.font
	_text("Crafting Guide", Vector2(4, 10), C_HEAD)
	_hide = Rect2(0, 0, size.x, 13)
	draw_line(Vector2(2, 14), Vector2(size.x - 2, 14), Color(0.32, 0.64, 0.86, 0.4))
	if item == "":
		var hh := _wrap(hud.touch_words("Click any item - in your bag, a recipe or your gear - to see its crafting tree, "
				+ "what it is used in, and where raw materials are found."), Vector2(4, 28), C_DIM, 8)
		_content_h = 20.0 + hh + 8.0
		hud.fit_guide.call_deferred(_content_h)
		return
	var y := 20.0 - _scroll
	var d: Dictionary = Game.items[item]
	# header: big icon, name, class, how many you carry
	draw_rect(Rect2(4, y, 28, 28), Color(0.05, 0.11, 0.22, 0.9))
	draw_rect(Rect2(4, y, 28, 28), Color(0.28, 0.52, 0.72, 0.9), false, 1.0)
	Slot.draw_icon(self, d.tex, Rect2(Vector2(6, y + 2), Vector2(24, 24)))
	_text(d.display, Vector2(36, y + 9), C_TEXT)
	var cls: String = d.get("class", "Material")
	var shown: String = "%s %s" % [d.wclass, cls] if d.has("wclass") else cls    # e.g. "Tidal Weapon"
	_text(shown, Vector2(36, y + 19), CLASS_COL.get(cls, C_TEXT))
	_text("have %d" % Game.count_item(item), Vector2(36 + f.get_string_size(shown, 0, -1, 8).x + 8, y + 19), C_DIM)
	y += 32.0
	y += _wrap(hud.touch_words(d.desc), Vector2(4, y + 8), C_DIM, 4) + 8.0
	# made from
	var r := recipe_for(item)
	_text("Made from" if not r.is_empty() else "Raw material", Vector2(4, y + 8), C_HEAD)
	y += 14.0
	if r.is_empty():
		y += _wrap("Found: " + str(d.get("source", "somewhere in the deep...")), Vector2(8, y + 8), C_TEXT, 5) + 4.0
	else:
		y = _tree(item, int(r.count), 0, y, [])
	# used in
	var uses := used_in(item)
	y += 4.0
	_text("Used in" if not uses.is_empty() else "Not used in any recipe", Vector2(4, y + 8), C_HEAD)
	y += 13.0
	var x := 4.0
	for id in uses:
		if x + 18.0 > size.x:
			x = 4.0
			y += 18.0
		var rr := Rect2(x, y, 17, 17)
		var hov: bool = _hover_id == id
		draw_rect(rr, Color(0.08, 0.16, 0.3, 0.9) if not hov else Color(0.16, 0.3, 0.5, 0.95))
		draw_rect(rr, Color(0.28, 0.52, 0.72, 0.8) if not Game.can_craft(recipe_for(id)) else Color(1, 1, 1, 0.9), false, 1.0)
		_icon(id, Vector2(x + 2.5, y + 2.5))
		_hits.append([rr, id])
		x += 19.0
	if not uses.is_empty():
		y += 20.0
	_content_h = y + _scroll + 6.0
	hud.fit_guide.call_deferred(_content_h)            # the panel is only as tall as its content


## One row per ingredient: indent per depth, icon, name, have/need (green when you have enough).
## Craftable ingredients expand into their own ingredients below (up to MAX_DEPTH).
func _tree(id: String, n: int, depth: int, y: float, path: Array) -> float:
	var r := recipe_for(id)
	var mult := ceili(float(n) / float(maxi(1, int(r.count))))
	var x0 := 6.0 + depth * 9.0
	for g in r.inputs:
		var gid: String = g[0]
		var need: int = int(g[1]) * mult
		var have := Game.count_item(gid)
		var row := Rect2(x0, y, size.x - x0 - 3.0, ROW - 1)
		if _hover_id == gid:
			draw_rect(row, Color(0.16, 0.3, 0.5, 0.6))
		draw_line(Vector2(x0 - 4, y - 2), Vector2(x0 - 4, y + 6), Color(0.32, 0.64, 0.86, 0.45))
		draw_line(Vector2(x0 - 4, y + 6), Vector2(x0 - 1, y + 6), Color(0.32, 0.64, 0.86, 0.45))
		_icon(gid, Vector2(x0, y))
		var nm: String = Game.items[gid].display
		var cnt := "%d/%d" % [have, need]
		var cw := Game.font.get_string_size(cnt, 0, -1, 8).x
		var room := size.x - 4.0 - cw - (x0 + 15.0) - 4.0
		while nm.length() > 3 and Game.font.get_string_size(nm, 0, -1, 8).x > room:
			nm = nm.substr(0, nm.length() - 2) + "."
		_text(nm, Vector2(x0 + 15, y + 9), C_TEXT)
		_text(cnt, Vector2(size.x - 4.0 - cw, y + 9), C_OK if have >= need else C_LACK)
		_hits.append([row, gid])
		y += ROW
		if depth + 1 < MAX_DEPTH and not recipe_for(gid).is_empty() and not path.has(gid):
			y = _tree(gid, need, depth + 1, y, path + [id])
	var st: String = r.get("station", "")
	if st != "":
		var ok := Game.has_station(st)
		var row := Rect2(x0, y, size.x - x0 - 3.0, ROW - 1)
		if _hover_id == st:
			draw_rect(row, Color(0.16, 0.3, 0.5, 0.6))
		_icon(st, Vector2(x0, y))
		_text("at " + Game.items[st].display + (" or Workshop" if st == "coral_shelf" else ""), Vector2(x0 + 15, y + 9), C_GOLD if ok else Color(0.85, 0.7, 0.45, 0.8))
		_hits.append([row, st])
		y += ROW
	return y


func _hit(p: Vector2) -> String:
	for h in _hits:
		if h[0].has_point(p):
			return h[1]
	return ""


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and _press != null:          # drag (finger / held mouse) scrolls
		if _dragged or (e.position as Vector2).distance_to(_press) > 6.0:
			_dragged = true
			_scroll = clampf(_scroll - e.relative.y, 0.0, maxf(0.0, _content_h - size.y))
			queue_redraw()
			accept_event()
			return
	if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _press != null and not _dragged:
			if _hide.has_point(e.position):
				hud.set_guide_hidden(true)
			else:
				var id := _hit(e.position)
				if id != "":
					show_item(id)
					hud.focus_item(id, false)
		_press = null
		_dragged = false
		accept_event()
		return
	if e is InputEventMouseMotion:
		if _hide.has_point(e.position):
			if _hover_id != "#hide":
				_hover_id = "#hide"
				hud.tip_text("Hide the Crafting Guide  (G)")
			return
		var id := _hit(e.position)
		if id != _hover_id:
			_hover_id = id
			hud.tip_text(hud.short(id) if id != "" else "")
			queue_redraw()
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP:
			var dy := 14.0 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -14.0
			_scroll = clampf(_scroll + dy, 0.0, maxf(0.0, _content_h - size.y))
			queue_redraw()
			accept_event()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			_press = e.position                      # acts on release (a drag scrolls instead)
			_dragged = false
			accept_event()


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT and _hover_id != "":
		_hover_id = ""
		hud.tip_text("")
		queue_redraw()
