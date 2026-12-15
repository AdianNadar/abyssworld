extends Panel
## Controls settings (in-game Settings > Controls, and Settings on the title screen): every
## touch-control option, saved per device by the Touch autoload (user://settings.json).
## Edit Layout (in game only) lets the player drag each control where it feels right.

const PANEL_BG := Color(0.03, 0.08, 0.16, 0.94)
const PANEL_BORDER := Color(0.32, 0.64, 0.86, 0.75)
const TXT := Color(0.85, 0.95, 1.0)
const DIM := Color(0.6, 0.75, 0.88)
const W := 300.0

var on_back: Callable
var on_edit: Callable               # empty on the title screen (layouts are edited in game)
var _rows: Array = []


func _init(back: Callable, edit := Callable()) -> void:
	on_back = back
	on_edit = edit


func _ready() -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = PANEL_BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	add_theme_stylebox_override("panel", sb)
	mouse_filter = Control.MOUSE_FILTER_STOP
	size = Vector2(W, 346)
	_build()
	Touch.changed.connect(_sync)


func _label(t: String, p: Vector2, sz := 8, col := TXT, w := 0.0) -> Label:
	var l := Label.new()
	l.text = t
	l.position = p
	l.add_theme_font_override("font", Game.font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if w > 0.0:
		l.size = Vector2(w, sz + 4)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	return l


func _sbx(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(2)
	return s


func _button(t: String, r: Rect2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = t
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Game.font)
	b.add_theme_font_size_override("font_size", 8)
	b.add_theme_stylebox_override("normal", _sbx(Color(0.05, 0.15, 0.28, 0.92), PANEL_BORDER))
	b.add_theme_stylebox_override("hover", _sbx(Color(0.1, 0.3, 0.46, 0.95), Color(0.65, 0.97, 1.0)))
	b.add_theme_stylebox_override("pressed", _sbx(Color(0.03, 0.08, 0.16, 0.95), Color(0.65, 0.97, 1.0)))
	b.add_theme_stylebox_override("disabled", _sbx(Color(0.04, 0.08, 0.13, 0.7), Color(0.2, 0.3, 0.4, 0.6)))
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.5, 0.6))
	b.pressed.connect(cb)
	add_child(b)
	return b


## [key, label, kind, extra]: kind slider (min, max, step, format) | toggle | choice (values, names)
const ROWS := [
	["mode", "Touch controls", "choice", [["auto", "on", "off"], ["Auto", "On", "Off"]]],
	["button_scale", "Button size", "slider", [0.6, 1.8, 0.1, "%d%%"]],
	["stick_scale", "Joystick size", "slider", [0.6, 1.8, 0.1, "%d%%"]],
	["opacity", "Opacity", "slider", [0.2, 1.0, 0.05, "%d%%"]],
	["deadzone", "Stick dead zone", "slider", [0.05, 0.5, 0.01, "%d%%"]],
	["aim_reach", "Aim reach", "slider", [0.5, 1.5, 0.05, "%d%%"]],
	["left_y", "Left side up / down", "slider", [-0.6, 0.6, 0.05, "%d"]],
	["right_y", "Right side up / down", "slider", [-0.6, 0.6, 0.05, "%d"]],
	["floating", "Move stick", "choice", [[true, false], ["Floating", "Fixed"]]],
	["smart_mining", "Smart mining", "toggle", []],
	["smart_aim", "Smart aim (weapons)", "toggle", []],
	["tap_to_use", "Tap world to use", "toggle", []],
	["left_handed", "Left-handed layout", "toggle", []],
	["haptics", "Vibration", "toggle", []],
]


func _build() -> void:
	_label("Controls", Vector2(0, 6), 16, TXT, W)
	_label("Mining, touch screen and phone controls", Vector2(0, 24), 8, DIM, W)
	var y := 38.0
	for r in ROWS:
		var key: String = r[0]
		_label(r[1], Vector2(14, y + 4), 8, TXT)
		var row := {"key": key, "kind": r[2], "extra": r[3]}
		match str(r[2]):
			"slider":
				var ex: Array = r[3]
				var sl := HSlider.new()
				sl.min_value = ex[0]
				sl.max_value = ex[1]
				sl.step = ex[2]
				sl.position = Vector2(140, y + 3)
				sl.size = Vector2(110, 14)
				sl.focus_mode = Control.FOCUS_NONE
				sl.add_theme_stylebox_override("slider", _sbx(Color(0.01, 0.05, 0.1), PANEL_BORDER))
				var fill := _sbx(Color(0.16, 0.5, 0.72), Color(0.4, 0.8, 1.0))
				sl.add_theme_stylebox_override("grabber_area", fill)
				sl.add_theme_stylebox_override("grabber_area_highlight", fill)
				sl.value = float(Touch.cfg[key])
				sl.value_changed.connect(func(v): Touch.set_cfg(key, v))
				add_child(sl)
				row["ctl"] = sl
				row["val"] = _label("", Vector2(254, y + 4), 8, DIM)
			"toggle":
				row["ctl"] = _button("", Rect2(214, y, 72, 18), func(): Touch.set_cfg(key, not bool(Touch.cfg[key])))
			"choice":
				var ex2: Array = r[3]
				row["ctl"] = _button("", Rect2(214, y, 72, 18), func():
					var vals: Array = ex2[0]
					var i := vals.find(Touch.cfg[key])
					Touch.set_cfg(key, vals[(i + 1) % vals.size()]))
		_rows.append(row)
		y += 18.0
	var eb := _button("Edit Layout", Rect2(14, y + 6, 132, 22), func(): if on_edit.is_valid(): on_edit.call())
	eb.disabled = not on_edit.is_valid()
	if not on_edit.is_valid():
		eb.tooltip_text = "Drag the controls around in game: Settings (gear) > Controls > Edit Layout"
	_button("Reset All", Rect2(154, y + 6, 132, 22), func():
		Touch.cfg = Touch.DEFAULTS.duplicate(true)
		Touch.save()
		Touch.changed.emit())
	_button("Back", Rect2(90, y + 34, 120, 22), func(): on_back.call())
	size.y = y + 64
	_sync()


func _sync() -> void:
	for row in _rows:
		var v = Touch.cfg[row.key]
		match str(row.kind):
			"slider":
				(row.ctl as HSlider).set_value_no_signal(float(v))
				(row.val as Label).text = str(row.extra[3]) % int(round(float(v) * 100.0))
			"toggle":
				(row.ctl as Button).text = "On" if bool(v) else "Off"
			"choice":
				var i: int = (row.extra[0] as Array).find(v)
				(row.ctl as Button).text = str(row.extra[1][maxi(i, 0)])
	var mode_row = _rows[0]
	if str(Touch.cfg.mode) == "auto":
		(mode_row.ctl as Button).text = "Auto (%s)" % ("on" if Touch.active() else "off")
