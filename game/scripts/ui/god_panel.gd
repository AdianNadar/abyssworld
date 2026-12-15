extends Panel
## God mode item browser (Settings > God Mode, then the star button): search every item and
## click one to take 1 of it (into the bag; dropped at your feet if the bag is full).

const CELL := 24
const COLS := 11

var hud: Control
var search: LineEdit
var grid: GridContainer
var _ids: Array = []


func _init(h: Control) -> void:
	hud = h


func _ready() -> void:
	position = Vector2(170, 40)
	size = Vector2(COLS * (CELL + 2) + 16, 254)
	z_index = 22
	mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.08, 0.16, 0.96)
	sb.border_color = Color(1.0, 0.84, 0.4)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	add_theme_stylebox_override("panel", sb)
	var t := Label.new()
	t.text = "God Mode items  -  click to take 1"
	t.position = Vector2(8, 5)
	t.add_theme_font_size_override("font_size", 8)
	t.modulate = Color(1.0, 0.9, 0.55)
	add_child(t)
	var x := Button.new()
	x.text = "Close"
	x.focus_mode = Control.FOCUS_NONE
	x.add_theme_font_override("font", Game.font)
	x.add_theme_font_size_override("font_size", 8)
	x.position = Vector2(size.x - 44, 3)
	x.size = Vector2(38, 14)
	x.pressed.connect(func(): hud.toggle_god(false))
	add_child(x)
	search = LineEdit.new()
	search.placeholder_text = "Search items..."
	search.position = Vector2(8, 20)
	search.size = Vector2(size.x - 16, 18)
	search.add_theme_font_override("font", Game.font)
	search.add_theme_font_size_override("font_size", 8)
	search.text_changed.connect(_fill)
	search.focus_entered.connect(func(): Game.input_locked = true)    # typing never swims or hotkeys
	search.focus_exited.connect(func(): Game.input_locked = false)
	add_child(search)
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(8, 42)
	scroll.size = Vector2(size.x - 10, size.y - 48)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	grid = GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	scroll.add_child(grid)
	_ids = Game.items.keys().filter(func(id): return Game.items[id].get("tex") != null and Game.items[id].type != "group")
	_ids.sort_custom(func(a, b): return str(Game.items[a].name) < str(Game.items[b].name))
	_fill("")


func _fill(q: String) -> void:
	for c in grid.get_children():
		c.queue_free()
	q = q.strip_edges().to_lower()
	for id in _ids:
		var d: Dictionary = Game.items[id]
		if q != "" and not (q in str(d.name).to_lower() or q in str(id) or q in str(d.get("type", ""))):
			continue
		grid.add_child(_cell(id))


func _cell(id: String) -> Control:
	var d: Dictionary = Game.items[id]
	var c := Control.new()
	c.custom_minimum_size = Vector2(CELL, CELL)
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.draw.connect(func():
		var hov := c.get_global_rect().has_point(c.get_global_mouse_position())
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(0.1, 0.28, 0.42) if hov else Color(0.05, 0.14, 0.26))
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(1.0, 0.84, 0.4) if hov else Color(0.2, 0.4, 0.55), false)
		var tex: Texture2D = d.tex
		var ts := tex.get_size()
		var k := minf(1.0, 18.0 / maxf(ts.x, ts.y))
		if k >= 1.0:
			c.draw_texture(tex, ((c.size - ts) / 2.0).floor())
		else:
			c.draw_texture_rect(tex, Rect2(((c.size - ts * k) / 2.0).floor(), ts * k), false))
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			_give(id, 1)
			c.accept_event())
	c.mouse_entered.connect(func():
		c.queue_redraw()
		hud.tip_text(hud.short(id)))                       # the full item tooltip: name, stats, description
	c.mouse_exited.connect(func():
		c.queue_redraw()
		hud.tip_text(""))
	return c


func _give(id: String, n: int) -> void:
	var w = Game.world
	var left := Game.add_item(id, n)
	if left > 0 and w:
		w.spawn_drop(w.player.global_position, id, left)
	if w:
		Game.popup.emit(w.player.global_position + Vector2(0, -16), "+%d %s" % [n, Game.items[id].name], Color(1.0, 0.9, 0.45))
