extends Control
## Main menu (the game's first scene), Terraria-style:
##   splash (logo loading screen) -> title -> characters -> [new character] -> worlds -> [new world]
##   -> Saves.play(character, world). Up to Saves.MAX_CHARS characters and MAX_WORLDS worlds;
##   any character can enter any world.
## Behind it all: the living ocean of ui/menu_bg.gd. Smoke tests (--shot / --biome / --start / --swarm / --pearls)
## skip the menu and go straight into the test world.

const Loading = preload("res://scripts/ui/loading.gd")
const MenuBG = preload("res://scripts/ui/menu_bg.gd")
const PANEL_BG := Color(0.03, 0.08, 0.16, 0.88)
const PANEL_BORDER := Color(0.32, 0.64, 0.86, 0.75)
const TXT := Color(0.85, 0.95, 1.0)
const DIM := Color(0.6, 0.75, 0.88)
const SLOTS := ["hair", "skin", "tail", "top"]
const SLOT_NAMES := {"hair": "Hair", "skin": "Skin", "tail": "Tail", "top": "Top"}

var ui: Control
var screen := ""
var splash: Control
var logo: Texture2D
var logo_glow: Texture2D
var idle_tex: Texture2D
var _t := 0.0
var sel_char := ""                 # character chosen on the character screen
var new_look := {"hair": 0, "skin": 0, "tail": 0, "top": 0}
var _armed := ""                   # delete buttons ask twice: id armed for deletion
var _name_edit: LineEdit
var _seed_edit: LineEdit
var _focus_after := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var args: Array = Array(OS.get_cmdline_args()) + Array(OS.get_cmdline_user_args())
	for a in args:                                 # --preset=<id>: straight into a Preset World (presets.gd)
		if str(a).begins_with("--preset="):
			var P = preload("res://scripts/presets.gd")
			var want := str(a).substr(9)
			for pr in P.BOSSES + P.TESTS + [P.PARADISE]:
				if str(pr.id) == want:
					Saves.start_preset.call_deferred(pr)
					return
	if args.any(func(a): return str(a).begins_with("--shot") or str(a).begins_with("--structs") or str(a).begins_with("--survey") or str(a).begins_with("--biome") or str(a).begins_with("--start") or str(a).begins_with("--swarm") or str(a).begins_with("--bosstest") or str(a) == "--props" or str(a).begins_with("--pearls") or str(a).begins_with("--tank") or str(a) == "--zoo" or str(a) == "--gallery" or str(a).begins_with("--perf")):
		Saves.start_dev.call_deferred()
		return
	Game.world = null
	logo = load("res://assets/ui/logo.png")
	logo_glow = load("res://assets/ui/logo_glow.png")
	idle_tex = load("res://assets/characters/mer_idle.png")
	theme = _theme()
	var view := SubViewportContainer.new()
	view.stretch = true
	view.stretch_shrink = 2
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	view.set_anchors_preset(Control.PRESET_FULL_RECT)
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	var vp := SubViewport.new()
	vp.size = Vector2i(320, 180)
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.handle_input_locally = false
	view.add_child(vp)
	var bg := Node2D.new()
	bg.set_script(MenuBG)
	vp.add_child(bg)
	ui = Control.new()                         # the menu's 640x360 design, centred on any screen shape
	ui.size = Vector2(640, 360)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui)
	_center()
	get_tree().root.size_changed.connect(_center)
	_crash_note()
	if Saves.loading.visible:                 # back from a world: the curtain is lifting already
		show_screen("title")
		return
	splash = Loading.new()
	add_child(splash)
	splash.intro = 0.0
	splash.show_text("", "Loading...")
	splash.intro = 0.0
	splash.gui_input.connect(func(e): if (e is InputEventMouseButton and e.pressed): _end_splash())
	show_screen("title")


## The last session crashed (Crumbs): say where and what was going on, with Copy / Dismiss.
func _crash_note() -> void:
	if Crumbs.crashed == "":
		return
	var box := PanelContainer.new()
	box.position = Vector2(6, 6)
	box.z_index = 50
	add_child(box)
	var row := HBoxContainer.new()
	box.add_child(row)
	var l := Label.new()
	l.text = "Last session crashed: " + Crumbs.crashed
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.6, 0.55))
	row.add_child(l)
	var copy := Button.new()
	copy.text = "Copy"
	copy.add_theme_font_size_override("font_size", 8)
	copy.pressed.connect(func(): DisplayServer.clipboard_set(Crumbs.crash_text); copy.text = "Copied")
	row.add_child(copy)
	var ok := Button.new()
	ok.text = "X"
	ok.add_theme_font_size_override("font_size", 8)
	ok.pressed.connect(func(): Crumbs.crashed = ""; box.queue_free())
	row.add_child(ok)


func _center() -> void:
	var vs := get_viewport_rect().size
	ui.position = ((vs - ui.size) / 2.0).floor()


func _unhandled_key_input(e: InputEvent) -> void:
	if splash and e.is_pressed():
		_end_splash()
	elif e.is_pressed() and not e.is_echo() and (e as InputEventKey).keycode == KEY_ESCAPE:
		match screen:
			"chars", "settings", "presets": show_screen("title")
			"new_char": show_screen("chars")
			"worlds": show_screen("chars")
			"new_world": show_screen("worlds")
	elif e.is_pressed() and not e.is_echo() and ((e as InputEventKey).keycode == KEY_F11 or \
			((e as InputEventKey).keycode == KEY_ENTER and (e as InputEventKey).alt_pressed)):
		_toggle_fullscreen()


func _end_splash() -> void:
	if splash == null:
		return
	var s := splash
	splash = null
	var tw := create_tween()
	tw.tween_property(s, "modulate:a", 0.0, 0.7)
	tw.tween_callback(s.queue_free)


func _process(delta: float) -> void:
	_t += delta
	if splash:
		splash.intro = minf(1.0, splash.intro + delta / 1.4)
		if _t > 3.2:
			splash.sub = ""
			_end_splash()
	if _focus_after != "":
		var le = _name_edit if _focus_after == "name" else null
		_focus_after = ""
		if le and is_instance_valid(le):
			le.grab_focus()


# ------------------------------------------------------------------ look & feel
func _sb(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	return sb


func _theme() -> Theme:
	var th := Theme.new()
	th.default_font = Game.font
	th.default_font_size = 8
	th.set_stylebox("normal", "Button", _sb(Color(0.05, 0.15, 0.28, 0.92), PANEL_BORDER))
	th.set_stylebox("hover", "Button", _sb(Color(0.1, 0.3, 0.46, 0.95), Color(0.65, 0.97, 1.0)))
	th.set_stylebox("pressed", "Button", _sb(Color(0.03, 0.08, 0.16, 0.95), Color(0.65, 0.97, 1.0)))
	th.set_stylebox("disabled", "Button", _sb(Color(0.04, 0.08, 0.13, 0.7), Color(0.2, 0.3, 0.4, 0.6)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	th.set_color("font_color", "Button", TXT)
	th.set_color("font_hover_color", "Button", Color(0.9, 1.0, 1.0))
	th.set_color("font_disabled_color", "Button", Color(0.4, 0.5, 0.6))
	th.set_stylebox("normal", "LineEdit", _sb(Color(0.01, 0.05, 0.1, 0.95), PANEL_BORDER))
	th.set_stylebox("focus", "LineEdit", _sb(Color(0.01, 0.05, 0.1, 0.95), Color(0.65, 0.97, 1.0)))
	th.set_color("font_color", "LineEdit", TXT)
	th.set_color("font_placeholder_color", "LineEdit", Color(0.45, 0.6, 0.72))
	th.set_color("caret_color", "LineEdit", Color(0.6, 1.0, 1.0))
	th.set_color("font_color", "Label", TXT)
	return th


func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	var sb := _sb(PANEL_BG, PANEL_BORDER)
	p.add_theme_stylebox_override("panel", sb)
	p.position = r.position
	p.size = r.size
	ui.add_child(p)
	return p


func _label(text: String, pos: Vector2, sz := 8, parent: Node = null, col := TXT, w := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w > 0.0:
		l.size = Vector2(w, sz + 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	(parent if parent else ui).add_child(l)
	return l


func _button(text: String, r: Rect2, on: Callable, parent: Node = null, big := false) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	if big:
		b.add_theme_font_size_override("font_size", 16)
	if on.is_valid():
		b.pressed.connect(on)
	(parent if parent else ui).add_child(b)
	return b


## A mermaid portrait in `lk` colours, idling (k = pixel scale).
func _portrait(lk: Dictionary, pos: Vector2, k: float, parent: Node) -> Control:
	var c := Control.new()
	c.position = pos
	c.size = Vector2(32, 32) * k
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.material = Game.look_material(lk)
	c.draw.connect(func():
		var fr := int(_t * 7.0) % 8
		c.draw_texture_rect_region(idle_tex, Rect2(Vector2.ZERO, c.size), Rect2(fr * 32, 0, 32, 32)))
	c.set_process(true)
	parent.add_child(c)
	var tw := c.create_tween().set_loops()
	tw.tween_callback(c.queue_redraw).set_delay(1.0 / 14.0)
	return c


func _toggle_fullscreen() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _date(t: float) -> String:
	var d := Time.get_datetime_dict_from_unix_time(int(t) + int(Time.get_time_zone_from_system().bias) * 60)
	return "%d-%02d-%02d %02d:%02d" % [d.year, d.month, d.day, d.hour, d.minute]


# ------------------------------------------------------------------ screens
func show_screen(s: String) -> void:
	screen = s
	_armed = ""
	for c in ui.get_children():
		c.queue_free()
	call("_screen_" + s)


func _logo(y: float, k := 3.0) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz := logo.get_size() * k
	c.position = Vector2(roundf(320 - sz.x / 2.0), y)
	c.size = sz
	c.draw.connect(func():
		var bob := roundf(sin(_t * 1.4) * 2.0)
		var pulse := 0.6 + 0.4 * sin(_t * 2.2)
		c.draw_texture_rect(logo_glow, Rect2(Vector2(0, bob), sz), false, Color(1, 1, 1, pulse))
		c.draw_texture_rect(logo, Rect2(Vector2(0, bob), sz), false))
	var tw := c.create_tween().set_loops()
	tw.tween_callback(c.queue_redraw).set_delay(1.0 / 20.0)
	ui.add_child(c)


func _screen_title() -> void:
	_logo(34)
	var tag := _label("An underwater adventure", Vector2(0, 118), 8, null, DIM, 640)
	tag.modulate.a = 0.85
	var y := 140.0
	var rows := [["Play", func(): show_screen("chars")], ["Preset Worlds", func(): show_screen("presets")],
			["Settings", func(): show_screen("settings")], ["Fullscreen", _toggle_fullscreen], ["Quit", func(): get_tree().quit()]]
	if OS.has_feature("mobile"):
		rows.remove_at(3)                          # phones are always full screen
	for b in rows:
		var btn := _button(b[0], Rect2(240, y, 160, 30 if b[0] == "Play" else 24), b[1], null, b[0] == "Play")
		if b[0] == "Preset Worlds":
			btn.tooltip_text = "Boss fights with a ready loadout, fresh test worlds and Ocean Paradise. Nothing is saved."
		y += 36.0 if b[0] == "Play" else 30.0
	_label("v0.1", Vector2(6, 346), 8, null, Color(0.5, 0.65, 0.8, 0.7))
	_label("Characters %d   Worlds %d/%d" % [Saves.list_chars().size(), Saves.list_worlds().size(), Saves.MAX_WORLDS],
			Vector2(470, 346), 8, null, Color(0.5, 0.65, 0.8, 0.7))


## Preset Worlds (presets.gd): boss fights with a loadout suited to each, fresh test worlds you
## enter with nothing, and Ocean Paradise. Every one is rebuilt fresh on entry and never saved.
func _screen_presets() -> void:
	var P = preload("res://scripts/presets.gd")
	var p := _panel(Rect2(40, 14, 560, 332))
	_label("Preset Worlds", Vector2(0, 8), 16, p, TXT, 560)
	_label("Rebuilt fresh every time you enter. Nothing is saved.", Vector2(0, 28), 8, p, DIM, 560)
	_label("Boss Fights", Vector2(16, 46), 16, p, Color(1.0, 0.85, 0.55))
	_label("Start where it's summoned, geared for the fight.", Vector2(16, 64), 8, p, DIM)
	var y := 78.0
	for b in P.BOSSES:
		var pr: Dictionary = b
		var btn := _button(str(pr.title), Rect2(16, y, 250, 26), func(): Saves.start_preset(pr), p)
		btn.tooltip_text = str(pr.sub)
		y += 31.0
	_label("Test Worlds", Vector2(296, 46), 16, p, Color(0.6, 0.95, 0.8))
	_label("Fresh worlds, and you start with nothing.", Vector2(296, 64), 8, p, DIM)
	var x := 296.0
	y = 78.0
	var col := 0
	for t in P.TESTS:
		var pr: Dictionary = t
		_button(str(pr.title), Rect2(x + col * 128, y, 122, 24), func(): Saves.start_preset(pr), p)
		col += 1
		if col == 2:
			col = 0
			y += 29.0
	y += 29.0 if col == 1 else 0.0
	y += 8.0
	var para: Dictionary = P.PARADISE
	var pb := _button("Ocean Paradise", Rect2(296, y, 250, 34), func(): Saves.start_preset(para), p, true)
	pb.tooltip_text = "A finished base: houses in every style, block statues, a sorted storage hall, an accessory chest, workshop, trophy hall and training grounds."
	_label("A finished, polished base to explore.", Vector2(296, y + 38), 8, p, DIM)
	_button("Dev Sandbox", Rect2(296, 296, 120, 24), func(): Saves.start_dev(), p).tooltip_text = \
			"The old developer test world (F1-F12) with the test kit."
	_button("Back", Rect2(426, 296, 120, 24), func(): show_screen("title"), p)


func _screen_settings() -> void:
	var cp: Panel = preload("res://scripts/ui/controls_panel.gd").new(func(): show_screen("title"))
	cp.position = Vector2(170, 7)
	ui.add_child(cp)


func _screen_chars() -> void:
	var chars := Saves.list_chars()
	var p := _panel(Rect2(150, 30, 340, 300))
	_label("Select Character", Vector2(0, 8), 16, p, TXT, 340)
	_label("%d / %d characters" % [chars.size(), Saves.MAX_CHARS], Vector2(0, 28), 8, p, DIM, 340)
	if chars.is_empty():
		_label("No characters yet.\nCreate one to begin your dive!", Vector2(0, 110), 8, p, DIM, 340).size.y = 30
	var y := 44.0
	for c in chars:
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.1, 0.2, 0.9), Color(0.2, 0.42, 0.6, 0.7)))
		row.position = Vector2(10, y)
		row.size = Vector2(320, 42)
		p.add_child(row)
		var lk: Dictionary = c.get("look", {})
		_portrait(lk, Vector2(4, 1), 1.25, row)
		_label(str(c.get("name", "?")), Vector2(48, 5), 16, row)
		var items := 0
		for st in c.get("inv", []):
			if st != null:
				items += 1
		_label("Life %d   %d items" % [int(c.get("life", 100)), items], Vector2(48, 22), 8, row, DIM)
		_label("Played %s" % _date(float(c.get("played", 0))), Vector2(48, 31), 8, row, DIM)
		var id: String = c.id
		_button("Play", Rect2(196, 6, 52, 30), func(): sel_char = id; show_screen("worlds"), row)
		var del := _button("Delete", Rect2(252, 6, 62, 30), Callable(), row)
		del.pressed.connect(func():
			if _armed == "c" + id:
				Saves.delete_char(id)
				show_screen("chars")
			else:
				_armed = "c" + id
				del.text = "Sure?")
		y += 48.0
	var nb := _button("New Character", Rect2(20, 266, 150, 24), func(): new_look = {"hair": 0, "skin": 0, "tail": 0, "top": 0}; show_screen("new_char"), p)
	nb.disabled = chars.size() >= Saves.MAX_CHARS
	_button("Back", Rect2(230, 266, 90, 24), func(): show_screen("title"), p)


func _screen_new_char() -> void:
	var p := _panel(Rect2(110, 36, 420, 290))
	_label("Create Character", Vector2(0, 8), 16, p, TXT, 420)
	var frame := Panel.new()
	frame.add_theme_stylebox_override("panel", _sb(Color(0.01, 0.06, 0.13, 0.95), Color(0.2, 0.42, 0.6, 0.8)))
	frame.position = Vector2(16, 36)
	frame.size = Vector2(140, 140)
	p.add_child(frame)
	var prev := _portrait(new_look, Vector2(6, 6), 4.0, frame)
	_label("Name", Vector2(176, 38), 8, p, DIM)
	_name_edit = LineEdit.new()
	_name_edit.position = Vector2(176, 50)
	_name_edit.size = Vector2(224, 24)
	_name_edit.max_length = 16
	_name_edit.placeholder_text = "Your name"
	_name_edit.add_theme_font_size_override("font_size", 16)
	p.add_child(_name_edit)
	_focus_after = "name"
	var y := 86.0
	var names := {}
	for slot in SLOTS:
		_label(SLOT_NAMES[slot], Vector2(176, y + 6), 8, p, DIM)
		var nl := _label("", Vector2(236, y + 6), 8, p, TXT, 124)
		names[slot] = nl
		var sl: String = slot
		_button("<", Rect2(214, y, 22, 20), func(): _cycle(sl, -1, prev, names), p)
		_button(">", Rect2(362, y, 22, 20), func(): _cycle(sl, 1, prev, names), p)
		y += 26.0
	_refresh_look_names(names)
	_button("Randomize", Rect2(16, 186, 140, 22), func():
		for s in SLOTS:
			new_look[s] = randi() % Game.looks.options[s].size()
		Game.set_look(prev.material, new_look)
		_refresh_look_names(names), p)
	var err := _label("", Vector2(176, 186), 8, p, Color(1.0, 0.55, 0.5), 224)
	var create := func():
		var n := _name_edit.text.strip_edges()
		if n == "":
			err.text = "Give your character a name."
			return
		if Saves.list_chars().size() >= Saves.MAX_CHARS:
			err.text = "Character limit reached."
			return
		sel_char = Saves.create_char(n, new_look)
		show_screen("worlds")
	_name_edit.text_submitted.connect(func(_t_): create.call())
	_button("Create", Rect2(176, 246, 110, 28), create, p, true)
	_button("Back", Rect2(296, 246, 104, 28), func(): show_screen("chars"), p)
	_label("Starts with: Coral Pickaxe, Coral Shovel, Home Pearl.\nYour trident waits in the starting chest of every new world.",
			Vector2(16, 216), 8, p, DIM).size = Vector2(390, 24)


func _cycle(slot: String, d: int, prev: Control, names: Dictionary) -> void:
	var n: int = Game.looks.options[slot].size()
	new_look[slot] = posmod(int(new_look[slot]) + d, n)
	Game.set_look(prev.material, new_look)
	_refresh_look_names(names)


func _refresh_look_names(names: Dictionary) -> void:
	for slot in names:
		names[slot].text = str(Game.looks.options[slot][int(new_look[slot])].name)


func _screen_worlds() -> void:
	var worlds := Saves.list_worlds()
	var cd = Saves._read_json(Saves.CDIR + sel_char + ".json")
	var cname: String = str(cd.get("name", "?")) if cd is Dictionary else "?"
	var p := _panel(Rect2(130, 40, 380, 270))
	_label("Select World", Vector2(0, 8), 16, p, TXT, 380)
	_label("Playing as %s   -   %d / %d worlds" % [cname, worlds.size(), Saves.MAX_WORLDS], Vector2(0, 28), 8, p, DIM, 380)
	if cd is Dictionary:
		_portrait(cd.get("look", {}), Vector2(8, 4), 1.0, p)
	if worlds.is_empty():
		var nl := _label("No worlds yet.\nCreate one: a whole ocean,\nfrom the Arctic to the Wrecks.", Vector2(20, 96), 8, p, DIM, 340)
		nl.size.y = 40
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var y := 46.0
	for w in worlds:
		var row := Panel.new()
		row.add_theme_stylebox_override("panel", _sb(Color(0.02, 0.1, 0.2, 0.9), Color(0.2, 0.42, 0.6, 0.7)))
		row.position = Vector2(10, y)
		row.size = Vector2(360, 52)
		p.add_child(row)
		_label(str(w.get("name", "?")), Vector2(10, 6), 16, row)
		_label("Seed %d" % int(w.get("seed", 0)), Vector2(10, 26), 8, row, DIM)
		_label("Played %s" % ("never" if w.get("fresh", false) else _date(float(w.get("played", 0)))), Vector2(10, 37), 8, row, DIM)
		row.tooltip_text = "Created %s" % _date(float(w.get("created", 0)))
		var id: String = w.id
		_button("Play", Rect2(222, 10, 64, 32), func(): Saves.play(sel_char, id), row, true)
		var del := _button("Delete", Rect2(290, 10, 64, 32), Callable(), row)
		del.pressed.connect(func():
			if _armed == "w" + id:
				Saves.delete_world(id)
				show_screen("worlds")
			else:
				_armed = "w" + id
				del.text = "Sure?")
		y += 58.0
	var full := worlds.size() >= Saves.MAX_WORLDS
	var nb := _button("New World", Rect2(20, 230, 150, 26), func(): show_screen("new_world"), p)
	nb.disabled = full
	if full:
		_label("World limit reached (%d). Delete one to make room." % Saves.MAX_WORLDS, Vector2(0, 216), 8, p,
				Color(1.0, 0.75, 0.5), 380)
	_button("Back", Rect2(270, 230, 90, 26), func(): show_screen("chars"), p)


func _screen_new_world() -> void:
	var p := _panel(Rect2(170, 80, 300, 190))
	_label("Create World", Vector2(0, 8), 16, p, TXT, 300)
	_label("Name", Vector2(20, 36), 8, p, DIM)
	_name_edit = LineEdit.new()
	_name_edit.position = Vector2(20, 48)
	_name_edit.size = Vector2(260, 24)
	_name_edit.max_length = 20
	_name_edit.text = "World %d" % (Saves.list_worlds().size() + 1)
	_name_edit.select_all_on_focus = true
	_name_edit.add_theme_font_size_override("font_size", 16)
	p.add_child(_name_edit)
	_focus_after = "name"
	_label("Seed (optional)", Vector2(20, 82), 8, p, DIM)
	_seed_edit = LineEdit.new()
	_seed_edit.position = Vector2(20, 94)
	_seed_edit.size = Vector2(260, 20)
	_seed_edit.placeholder_text = "Random"
	_seed_edit.max_length = 24
	p.add_child(_seed_edit)
	var err := _label("", Vector2(0, 120), 8, p, Color(1.0, 0.55, 0.5), 300)
	var create := func():
		var n := _name_edit.text.strip_edges()
		if n == "":
			err.text = "Give your world a name."
			return
		var id := Saves.create_world(n, _seed_edit.text)
		if id == "":
			err.text = "World limit reached."
			return
		Saves.play(sel_char, id)
	_name_edit.text_submitted.connect(func(_t_): create.call())
	_seed_edit.text_submitted.connect(func(_t_): create.call())
	_button("Create", Rect2(20, 146, 140, 28), create, p, true)
	_button("Back", Rect2(170, 146, 110, 28), func(): show_screen("worlds"), p)
