extends Control
## God mode item browser (Settings > God Mode, then the star button): search every item and
## click / tap one to take 1 of it (into the bag; dropped at your feet if the bag is full).
## The grid is drawn in one pass and scrolled by hand (wheel, drag, or the scroll bar), so a
## finger dragging the list scrolls it instead of taking items. Never open together with the
## inventory or the world map (hud.toggle_god closes them).

const CELL := 24
const GAP := 2
const STEP := CELL + GAP
const COLS := 11
const PAD := 8
const BAR_W := 4                      # scroll bar
const DRAG := 5.0                     # px a press may wander before it becomes a scroll
const GOLD := Color(1.0, 0.84, 0.4)

var hud: Control
var search: LineEdit
var grid: Control                     # the visible window onto the item cells
var _ids: Array = []                  # every browsable item, by name
var _shown: Array = []                # the ones matching the search
var _scroll := 0.0
var _hover := -1
var _press := {}                      # {pos, scroll, drag, bar} while a press is held
var _last := ""                       # footer: the last item taken


func _init(h: Control) -> void:
	hud = h


func _ready() -> void:
	size = Vector2(PAD * 2 + COLS * STEP - GAP + 4 + BAR_W, 254)
	position = Vector2(roundf((640.0 - size.x) / 2.0), 40)
	z_index = 22
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_panel_input)
	mouse_exited.connect(queue_redraw)
	search = LineEdit.new()
	search.placeholder_text = "Search items..."
	search.size.x = size.x - PAD * 2
	search.focus_mode = Control.FOCUS_CLICK
	search.add_theme_font_size_override("font_size", 8)
	search.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0))
	search.add_theme_color_override("font_placeholder_color", Color(0.55, 0.7, 0.85, 0.7))
	search.add_theme_color_override("caret_color", GOLD)
	search.add_theme_color_override("selection_color", Color(0.25, 0.5, 0.7))
	for st in ["normal", "focus", "read_only"]:      # invisible: the 18 px box is drawn by _draw (a LineEdit
		var sb := StyleBoxEmpty.new()                # with the pixel font won't go under ~31 px tall)
		sb.content_margin_left = 4
		sb.content_margin_right = 4
		search.add_theme_stylebox_override(st, sb)
	search.text_changed.connect(_fill)
	search.text_submitted.connect(func(_t): search.release_focus())
	search.focus_entered.connect(func():
		Game.input_locked = true                     # typing never swims or hotkeys
		queue_redraw())
	search.focus_exited.connect(func():
		Game.input_locked = false
		queue_redraw())
	add_child(search)
	var h := search.get_combined_minimum_size().y      # centred on the drawn box
	search.size.y = h
	search.position = Vector2(PAD, roundf(_search_rect().get_center().y - h / 2.0))
	grid = Control.new()
	grid.position = Vector2(PAD, 46)
	grid.size = Vector2(COLS * STEP - GAP + 4 + BAR_W, size.y - 46 - 18)
	grid.clip_contents = true
	grid.mouse_filter = Control.MOUSE_FILTER_STOP
	grid.draw.connect(_draw_grid)
	grid.gui_input.connect(_grid_input)
	grid.mouse_exited.connect(func():
		_hover = -1
		hud.tip_text("")
		grid.queue_redraw())
	add_child(grid)
	_ids = Game.items.keys().filter(func(id): return Game.items[id].get("tex") != null and Game.items[id].type != "group")
	_ids.sort_custom(func(a, b): return str(Game.items[a].name) < str(Game.items[b].name))
	_fill("")


func _fill(q: String) -> void:
	q = q.strip_edges().to_lower()
	_shown = _ids.filter(func(id):
		var d: Dictionary = Game.items[id]
		return q == "" or q in str(d.name).to_lower() or q in str(id) or q in str(d.get("type", "")))
	_scroll = 0.0
	_hover = -1
	hud.tip_text("")
	grid.queue_redraw()
	queue_redraw()


# ------------------------------------------------------------------ scrolling
func _max_scroll() -> float:
	var rows := ceili(_shown.size() / float(COLS))
	return maxf(0.0, rows * STEP - GAP - grid.size.y)


func _set_scroll(v: float) -> void:
	_scroll = clampf(roundf(v), 0.0, _max_scroll())
	grid.queue_redraw()


func _bar_rect() -> Rect2:
	var h := grid.size.y
	var total := h + _max_scroll()
	var th := maxf(16.0, roundf(h * h / total))
	var y := 0.0 if _max_scroll() <= 0.0 else roundf((h - th) * _scroll / _max_scroll())
	return Rect2(grid.size.x - BAR_W, y, BAR_W, th)


func _index_at(p: Vector2) -> int:
	if p.x < 0.0 or p.x >= COLS * STEP or p.y < 0.0:
		return -1
	var col := int(p.x) / STEP
	var row := int(p.y + _scroll) / STEP
	if int(p.x) % STEP >= CELL or int(p.y + _scroll) % STEP >= CELL:
		return -1                                  # the gap between cells
	var i := row * COLS + col
	return i if i < _shown.size() else -1


func _grid_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_set_scroll(_scroll + (STEP if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -STEP) * 2)
		elif e.button_index == MOUSE_BUTTON_LEFT and e.pressed:
			search.release_focus()
			var on_bar: bool = e.position.x >= grid.size.x - BAR_W - 4 and _max_scroll() > 0.0
			_press = {"pos": e.position, "scroll": _scroll, "drag": on_bar, "bar": on_bar}
			if on_bar:                             # grab the bar (a click on its track jumps there)
				var br := _bar_rect()
				if not br.grow(2).has_point(e.position):
					_set_scroll((e.position.y - br.size.y / 2.0) / (grid.size.y - br.size.y) * _max_scroll())
					_press.scroll = _scroll
		elif e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
			if not _press.is_empty() and not _press.drag:
				_take(_index_at(e.position))       # a tap that did not scroll takes the item
			_press = {}
			grid.queue_redraw()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			_take(_index_at(e.position))
		grid.accept_event()
	elif e is InputEventMouseMotion:
		if not _press.is_empty() and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			var dy: float = e.position.y - _press.pos.y
			if not _press.drag and absf(dy) + absf(e.position.x - _press.pos.x) > DRAG:
				_press.drag = true
				_press.pos = e.position            # no jump when the drag starts
				dy = 0.0
			if _press.drag:
				if _press.bar:
					var br := _bar_rect()
					var room := maxf(1.0, grid.size.y - br.size.y)
					_set_scroll(_press.scroll + dy * _max_scroll() / room)
				else:
					_set_scroll(_press.scroll - dy)
			_set_hover(-1)
		elif not Touch.active():
			_set_hover(_index_at(e.position))
		grid.accept_event()


func _set_hover(i: int) -> void:
	if i == _hover:
		return
	_hover = i
	hud.tip_text(hud.short(_shown[i]) if i >= 0 else "")    # the full item tooltip: name, stats, description
	grid.queue_redraw()


func _take(i: int) -> void:
	if i < 0:
		return
	var id: String = _shown[i]
	_last = id
	Touch.buzz()
	var w = Game.world
	var left := Game.add_item(id, 1)
	if left > 0 and w:
		w.spawn_drop(w.player.global_position, id, left)
	if w:
		Game.popup.emit(w.player.global_position + Vector2(0, -16), "+1 %s" % Game.items[id].name, Color(1.0, 0.9, 0.45))
	queue_redraw()


func _search_rect() -> Rect2:
	return Rect2(PAD, 22, size.x - PAD * 2, 18)


## The drawn Close button, top right (a Button would grow past its box with the pixel font).
func _close_rect() -> Rect2:
	return Rect2(size.x - 6 - 40, 4, 40, 13)


func _panel_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT and _close_rect().has_point(e.position):
		search.release_focus()
		accept_event()
		hud.toggle_god(false)


# ------------------------------------------------------------------ drawing
func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Color(0.03, 0.08, 0.16, 0.96))
	draw_rect(r, GOLD, false, 1.0)
	draw_rect(Rect2(1, 1, size.x - 2, 1), Color(1, 1, 1, 0.08))
	var f := Game.font
	var hint := "tap to take 1, drag to scroll" if Touch.active() else "click to take 1"
	draw_string(f, Vector2(PAD, 13), "God Mode", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, GOLD)
	var tx := PAD + f.get_string_size("God Mode", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x + 8.0
	draw_string(f, Vector2(roundf(tx), 13), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.85, 1.0, 0.7))
	var sr := _search_rect()
	draw_rect(sr, Color(0.02, 0.05, 0.11))
	draw_rect(sr, GOLD if search.has_focus() else hud.PANEL_BORDER, false, 1.0)
	var cr := _close_rect()
	var hov := cr.has_point(get_local_mouse_position()) and not Touch.active()
	draw_rect(cr, Color(0.1, 0.28, 0.42) if hov else Color(0.05, 0.14, 0.26))
	draw_rect(cr, Color(0.6, 0.95, 1.0) if hov else hud.PANEL_BORDER, false, 1.0)
	var cw := f.get_string_size("Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	draw_string(f, Vector2(roundf(cr.get_center().x - cw / 2.0), cr.position.y + 10), "Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Color(0.85, 1.0, 1.0) if hov else Color(0.85, 0.9, 1.0))
	var foot := "%d items" % _shown.size()
	if _last != "":
		foot = "Took: %s" % Game.items[_last].name
	draw_string(f, Vector2(PAD, size.y - 6), foot, HORIZONTAL_ALIGNMENT_LEFT, size.x - PAD * 2, 8,
			GOLD if _last != "" else Color(0.7, 0.85, 1.0, 0.7))


func _draw_grid() -> void:
	var f := Game.font
	if _shown.is_empty():
		var msg := "No items match"
		var w := f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		grid.draw_string(f, Vector2(roundf((COLS * STEP - w) / 2.0), 30), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.7, 0.85, 1.0, 0.7))
		return
	var first := int(_scroll) / STEP * COLS
	var last := mini(_shown.size(), (int(_scroll + grid.size.y) / STEP + 1) * COLS)
	for i in range(first, last):
		var p := Vector2((i % COLS) * STEP, (i / COLS) * STEP - _scroll)
		var cr := Rect2(p, Vector2(CELL, CELL))
		var hov: bool = i == _hover or (_press.has("pos") and not _press.drag and _index_at(_press.pos) == i)
		grid.draw_rect(cr, Color(0.1, 0.28, 0.42) if hov else Color(0.05, 0.14, 0.26))
		grid.draw_rect(cr, GOLD if hov else Color(0.2, 0.4, 0.55), false, 1.0)
		var tex: Texture2D = Game.items[_shown[i]].tex
		var ts := tex.get_size()
		var k := minf(1.0, 18.0 / maxf(ts.x, ts.y))
		var sz := (ts * k).round()
		grid.draw_texture_rect(tex, Rect2((p + (cr.size - sz) / 2.0).floor(), sz), false)
	if _max_scroll() > 0.0:                        # scroll bar
		grid.draw_rect(Rect2(grid.size.x - BAR_W, 0, BAR_W, grid.size.y), Color(0.02, 0.05, 0.11))
		var br := _bar_rect()
		grid.draw_rect(br, GOLD if _press.get("bar", false) else Color(0.32, 0.64, 0.86))
