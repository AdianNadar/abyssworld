extends Control
## On-screen touch controls (mobile), Terraria-style. Full screen, above the HUD; drawn in
## one pass and driven by raw multi-touch so a thumb can steer while the other aims.
##   move stick (left)    swim; floating: it appears where your thumb lands in the left zone
##   use stick (right)    push to aim + use the selected item (mine, attack, place: for blocks,
##                        how far you push = how far away it is placed); hold in the centre
##                        for smart aim (weapons) or straight ahead
##   tap the world        use the item right there (tap a chest / door / fuse to open / light it)
##   Dash, Hook (equipped hook's icon), Ride (equipped mount),
##   Interact (hand: uses become right-click: dig walls, open chests, light fuses)
##   Potion (left, above the move stick): drinks the Potion slot (else the best healer in the bag)
##   pinch with two fingers on the world (or the world map) to zoom
##   top bar (next to the gear): Inventory, Armour (+ the hud's God Mode star when it is on);
##   tap the minimap for the world map
## Positions are anchored to the screen corners inside the device's safe area, so every phone
## shape works; Edit Layout (Controls settings) lets players drag each control anywhere.

const TEX := "res://assets/ui/touch/%s.png"
const R_STICK := 40.0                 # base stick radius (x stick size)
const R_BTN := 16.0                   # base button radius (x button size)
## id -> kind, anchor corner, centre offset from that corner (right-handed, scale 1)
const DEFS := {
	"move": {"kind": "stick", "a": "bl", "o": Vector2(78, -84)},
	"use": {"kind": "stick", "a": "br", "o": Vector2(-78, -84)},
	"dash": {"kind": "btn", "a": "br", "o": Vector2(-162, -38), "icon": "touch_dash", "name": "Dash"},
	"hook": {"kind": "btn", "a": "br", "o": Vector2(-170, -94), "name": "Hook"},
	"ride": {"kind": "btn", "a": "br", "o": Vector2(-142, -146), "name": "Ride"},
	"alt": {"kind": "btn", "a": "br", "o": Vector2(-60, -170), "icon": "touch_hand", "name": "Interact"},
	"potion": {"kind": "btn", "a": "bl", "o": Vector2(30, -168), "icon": "touch_heal", "name": "Potion"},
}
## touch-only top-bar buttons (HUD box coordinates, beside the Fishapedia and the gear)
const BAR := [["inv", 348, "touch_bag", "Inventory"], ["armour", 376, "touch_armour", "Armour"]]
const PINCH_STEP := 1.18              # finger spread ratio per zoom step

var hud: Control
var tex := {}
var pos := {}                         # id -> centre (screen)
var fingers := {}                     # touch index -> {kind, id, ...}
var held := {}                        # id -> true while pressed
var stick_c := {}                     # stick id -> current centre (floating move stick moves)
var knob := {"move": Vector2.ZERO, "use": Vector2.ZERO}
var _drag := ""                       # Edit Layout: the control being moved
var _edit_btns := {}                  # Edit Layout: "done" / "reset" rects
var _pinch_d := 0.0                   # finger distance at the last zoom step


func _init(h: Control) -> void:
	hud = h


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	for n in ["touch_btn", "touch_btn_on", "touch_stick", "touch_knob", "touch_dash", "touch_heal", "touch_hand", "touch_bag",
			"touch_armour"]:
		tex[n] = load(TEX % n)
	Touch.changed.connect(relayout)
	relayout()


# ------------------------------------------------------------------ layout
func _scr() -> Rect2:
	var vs := get_viewport_rect().size
	var r := Rect2(Vector2.ZERO, vs)
	if OS.has_feature("mobile"):                  # keep clear of notches and rounded corners
		var ws := Vector2(DisplayServer.window_get_size())
		var safe := Rect2(DisplayServer.get_display_safe_area())
		if ws.x > 0 and safe.size.x > 0:
			var k := vs / ws
			r = Rect2(safe.position * k, safe.size * k).intersection(r)
	return r


func radius(id: String) -> float:
	return R_STICK * float(Touch.cfg.stick_scale) if DEFS[id].kind == "stick" else R_BTN * float(Touch.cfg.button_scale)


func _corner(a: String, r: Rect2) -> Vector2:
	return Vector2(r.position.x if a[1] == "l" else r.end.x, r.position.y if a[0] == "t" else r.end.y)


func _mirror(a: String) -> String:
	return a[0] + ("r" if a[1] == "l" else "l")


func relayout() -> void:
	if not is_inside_tree():
		return
	var r := _scr()
	var lh: bool = Touch.cfg.left_handed
	var k := (float(Touch.cfg.button_scale) + float(Touch.cfg.stick_scale)) * 0.5
	for id in DEFS:
		var a: String = DEFS[id].a
		var o: Vector2 = DEFS[id].o * k
		var cust = Touch.cfg.layout.get(id)
		if cust is Array and cust.size() == 3:
			a = str(cust[0])
			o = Vector2(float(cust[1]), float(cust[2]))
		if lh:
			a = _mirror(a)
			o.x = -o.x
		var p := _corner(a, r) + o
		var rad := radius(id)
		p.x = clampf(p.x, r.position.x + rad, r.end.x - rad)
		p.y = clampf(p.y, r.position.y + rad, r.end.y - rad)
		pos[id] = p
		stick_c[id] = p
	queue_redraw()


## Save a moved control: anchored to its nearest corner, stored right-handed.
func _store(id: String, p: Vector2) -> void:
	var r := _scr()
	var a := ("t" if p.y < r.get_center().y else "b") + ("l" if p.x < r.get_center().x else "r")
	var o := p - _corner(a, r)
	if Touch.cfg.left_handed:
		a = _mirror(a)
		o.x = -o.x
	var lay: Dictionary = Touch.cfg.layout.duplicate()
	lay[id] = [a, roundf(o.x), roundf(o.y)]
	Touch.cfg.layout = lay
	Touch.save()


func _bar_rect(i: int) -> Rect2:
	return Rect2(hud.position + Vector2(BAR[i][1], 5), Vector2(26, 26))


# ------------------------------------------------------------------ state
## Gameplay controls are hidden while a panel is open (the top bar stays).
func _play() -> bool:
	return Touch.active() and not (hud.inv_open or hud.map_open or hud.fishapedia.visible or hud.paused \
			or hud.settings_open or hud.confirm_box.visible or hud.god_panel != null)


## Screen x just right of the controls in the bottom-left corner (the message log starts there).
func left_clear_x() -> float:
	var r := _scr()
	var x := r.position.x
	for id in pos:
		var p: Vector2 = pos[id]
		var rad := radius(id)
		if p.x < r.get_center().x and p.y + rad > r.end.y - 80.0:
			x = maxf(x, p.x + rad + 6.0)
	return x


func _release_all() -> void:
	for i in fingers.keys():
		_up(i)
	fingers.clear()
	Touch.clear()


func _on() -> bool:
	return Touch.active() or Touch.editing


func _process(_delta: float) -> void:
	if not _on():
		if not fingers.is_empty():
			_release_all()
		visible = false
		return
	visible = true
	if not _play() and not Touch.editing and not fingers.is_empty():
		var keep := {}
		for i in fingers:                          # only top-bar presses survive a panel opening
			if fingers[i].kind in ["world", "pinch"] and hud.map_open:
				keep[i] = fingers[i]
			elif fingers[i].kind == "bar":
				keep[i] = fingers[i]
			else:
				_up(i)
		fingers = keep
		Touch.clear()
	if Touch.tap:                                  # the camera moves: keep the finger's world point
		for i in fingers:
			if fingers[i].kind == "tap":
				Touch.tap_world = hud.ui_to_world(fingers[i].p)
	queue_redraw()


func _over_ui(p: Vector2) -> bool:
	return hud.ui_at(p) != null


# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if not _on():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			if _down(e.index, e.position):
				get_viewport().set_input_as_handled()
		else:
			_up(e.index)
			fingers.erase(e.index)
	elif e is InputEventScreenDrag and fingers.has(e.index):
		_moved(e.index, e.position)


func _down(i: int, p: Vector2) -> bool:
	if Touch.editing:
		for k in _edit_btns:
			if (_edit_btns[k] as Rect2).has_point(p):
				if k == "done":
					hud.end_edit_layout()
				else:
					Touch.cfg.layout = {}
					Touch.save()
					relayout()
				return true
		var best := ""
		var bd := 1e9
		for id in pos:
			var d: float = p.distance_to(pos[id])
			if d < radius(id) + 10.0 and d < bd:
				bd = d
				best = id
		if best != "":
			_drag = best
			fingers[i] = {"kind": "edit", "id": best, "off": pos[best] - p}
		return true
	if hud.paused or hud.settings_open:
		return false
	for b in (BAR.size() if not hud.map_open else 0):                                   # top bar
		if _bar_rect(b).has_point(p):
			fingers[i] = {"kind": "bar"}
			_bar(str(BAR[b][0]))
			Touch.buzz()
			return true
	if hud.map_open:                                       # world map: drag pans (mouse emulation), pinch zooms
		fingers[i] = {"kind": "world", "p": p}
		_try_pinch(i)
		return false
	if not _play():
		return false
	for id in DEFS:                                        # buttons
		if DEFS[id].kind == "btn" and p.distance_to(pos[id]) <= radius(id) * 1.2:
			fingers[i] = {"kind": "btn", "id": id}
			_press(id)
			return true
	var ru := radius("use")
	if p.distance_to(pos["use"]) <= ru * 1.35:             # use stick
		fingers[i] = {"kind": "use", "p": p}
		Touch.use_stick = true
		_moved(i, p)
		return true
	var rm := radius("move")
	var zone := p.distance_to(pos["move"]) <= rm * 1.35
	if Touch.cfg.floating and not zone:                    # floating: anywhere in the move stick's side
		var r := _scr()
		var left: bool = pos["move"].x < r.get_center().x
		zone = (p.x < r.position.x + r.size.x * 0.38 if left else p.x > r.end.x - r.size.x * 0.38) \
				and p.y > r.position.y + r.size.y * 0.4 and not _over_ui(p)
	if zone:
		stick_c["move"] = p if Touch.cfg.floating else pos["move"]
		fingers[i] = {"kind": "move", "p": p}
		_moved(i, p)
		return true
	if not _over_ui(p):                                     # the world
		fingers[i] = {"kind": "world", "p": p}
		if _try_pinch(i):                                  # a second finger on the world: pinch zoom
			return true
		if Touch.cfg.tap_to_use:
			fingers[i].kind = "tap"
			Touch.tap = true
			Touch.tap_world = hud.ui_to_world(p)
			Touch.tap_frame = Engine.get_process_frames()
		return false                                         # (let it reach the game as well)
	var c = hud.ui_at(p)                                   # second-finger taps on the hotbar
	if i > 0 and c != null and "ref" in c and c.ref.kind == "inv" and int(c.ref.key) < Game.HOTBAR:
		Game.select(int(c.ref.key))
		return true
	return false


## Two fingers on the world (or the world map) become a pinch. Returns true if it started.
func _try_pinch(i: int) -> bool:
	for j in fingers:
		if j != i and str(fingers[j].kind) in ["tap", "world"]:
			if fingers[j].kind == "tap":
				Touch.tap = false
			fingers[j].kind = "pinch"
			fingers[i].kind = "pinch"
			_pinch_d = maxf(1.0, (fingers[i].p as Vector2).distance_to(fingers[j].p))
			return true
	return false


func _pinch_moved() -> void:
	var ps: Array = []
	for j in fingers:
		if fingers[j].kind == "pinch":
			ps.append(fingers[j].p)
	if ps.size() < 2:
		return
	var d := maxf(1.0, (ps[0] as Vector2).distance_to(ps[1]))
	var k := d / _pinch_d
	if hud.map_open:
		hud.pinch_map(k)
		_pinch_d = d
	elif Game.world and (k > PINCH_STEP or k < 1.0 / PINCH_STEP):
		Game.world.step_zoom(1 if k > 1.0 else -1)
		_pinch_d = d


func _moved(i: int, p: Vector2) -> void:
	var f: Dictionary = fingers[i]
	f["p"] = p
	match str(f.kind):
		"edit":
			pos[f.id] = p + f.off
			stick_c[f.id] = pos[f.id]
		"move", "use":
			var id: String = f.kind
			var rad := radius(id)
			var v: Vector2 = (p - stick_c[id]) / rad
			v = v.limit_length(1.0)
			knob[id] = v
			var dz := float(Touch.cfg.deadzone)
			var out: Vector2 = Vector2.ZERO if v.length() < dz else v.normalized() * ((v.length() - dz) / (1.0 - dz))
			if id == "move":
				Touch.move = out
			else:
				Touch.use_vec = out
				if out != Vector2.ZERO:
					Touch.last_aim = out
		"tap":
			Touch.tap_world = hud.ui_to_world(p)
		"pinch":
			_pinch_moved()


func _up(i: int) -> void:
	if not fingers.has(i):
		return
	var f: Dictionary = fingers[i]
	match str(f.kind):
		"edit":
			_store(f.id, pos[f.id])
			_drag = ""
			relayout()
		"move":
			Touch.move = Vector2.ZERO
			knob["move"] = Vector2.ZERO
			stick_c["move"] = pos["move"]
		"use":
			Touch.use_vec = Vector2.ZERO
			Touch.use_stick = false
			knob["use"] = Vector2.ZERO
		"tap":
			Touch.tap = false
		"pinch":                                   # the other finger stays down but does nothing
			for j in fingers:
				if j != i and fingers[j].kind == "pinch":
					fingers[j].kind = "done"
		"btn":
			held.erase(f.id)
			var act: String = {"dash": "dash", "hook": "hook", "ride": "ride"}.get(f.id, "")
			if act != "":
				Input.action_release(act)


func _press(id: String) -> void:
	held[id] = true
	Touch.buzz()
	match id:
		"dash", "hook", "ride":
			Input.action_press(id)
		"potion":
			Game.quick_use()
		"alt":
			Touch.alt = not Touch.alt
			Game.popup.emit(Game.world.player.global_position + Vector2(0, -16),
					"Interact mode: dig walls, open chests" if Touch.alt else "Use mode", Color(0.8, 0.95, 1.0))


func _bar(id: String) -> void:
	match id:
		"inv":
			hud.toggle_inventory(not hud.inv_open)
		"armour":                                  # the bag with the Crafting Guide tucked away
			if hud.inv_open:
				hud.toggle_inventory(false)
			else:
				hud.toggle_inventory(true)
				hud.set_guide_hidden(true)


# ------------------------------------------------------------------ drawing
func _icon_for(id: String) -> Texture2D:
	match id:
		"hook":
			return Game.items[Game.equip.hook.id].tex if Game.equip.get("hook") != null else null
		"ride":
			return Game.items[Game.equip.mount.id].tex if Game.equip.get("mount") != null else null
		"potion":                                  # the potion it will drink
			var ref := Game.quick_ref()
			if not ref.is_empty():
				return Game.items[Game.get_slot(ref).id].tex
	return tex.get(str(DEFS[id].get("icon", "")))


func _usable(id: String) -> bool:
	match id:
		"hook": return Game.equip.get("hook") != null
		"ride": return Game.equip.get("mount") != null
		"potion":
			var ref := Game.quick_ref()
			if ref.is_empty():
				return false
			var d: Dictionary = Game.items[Game.get_slot(ref).id]
			return not (d.has("sick_time") and Game.buffs.has("seasick"))
	return true


func _draw() -> void:
	if not _on():
		return
	var op := float(Touch.cfg.opacity)
	var f := Game.font
	# top bar (shown whenever the HUD is: it opens and closes the panels)
	if not (hud.paused or hud.settings_open or hud.map_open) and Touch.active():
		for b in BAR.size():
			var r := _bar_rect(b)
			draw_rect(r, Color(0.03, 0.08, 0.16, 0.86))
			var on: bool = BAR[b][0] in ["inv", "armour"] and hud.inv_open
			draw_rect(r, Color(0.65, 0.97, 1.0) if on else Color(0.32, 0.64, 0.86, 0.75), false, 1.0)
			draw_texture(tex[BAR[b][2]], r.position + Vector2(5, 5))
	if not _play() and not Touch.editing:
		return
	if Touch.editing:
		draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0.02, 0.06, 0.55))
	for id in DEFS:
		var rad := radius(id)
		var a := op
		if DEFS[id].kind == "stick":
			var c: Vector2 = stick_c[id]
			var bt: Texture2D = tex.touch_stick
			draw_texture_rect(bt, Rect2(c - Vector2(rad, rad), Vector2(rad, rad) * 2.0), false, Color(1, 1, 1, a))
			var kr := rad * 0.375
			var kc: Vector2 = c + knob[id] * rad * 0.62
			draw_texture_rect(tex.touch_knob, Rect2(kc - Vector2(kr, kr), Vector2(kr, kr) * 2.0), false, Color(1, 1, 1, a))
			if id == "use":
				var def = Game.selected_def()
				if def != null:
					var it: Texture2D = def.tex
					var isz := it.get_size() * maxf(1.0, roundf(rad / 20.0))
					draw_texture_rect(it, Rect2(kc - isz / 2.0, isz), false, Color(1, 1, 1, a * 0.9))
				if Touch.alt:
					draw_texture(tex.touch_hand, c + Vector2(rad * 0.55, -rad) - Vector2(8, 8), Color(1, 1, 1, a))
		else:
			var lit: bool = held.has(id) or (id == "alt" and Touch.alt)
			var dim := 1.0 if _usable(id) else 0.4
			var p: Vector2 = pos[id]
			draw_texture_rect(tex.touch_btn_on if lit else tex.touch_btn, Rect2(p - Vector2(rad, rad), Vector2(rad, rad) * 2.0),
					false, Color(1, 1, 1, a * dim))
			var ic := _icon_for(id)
			if ic:
				var s := maxf(1.0, roundf(rad / 16.0 * (2.0 if ic.get_width() <= 12 else 1.0)))
				var isz := ic.get_size() * s
				draw_texture_rect(ic, Rect2((p - isz / 2.0).round(), isz), false, Color(1, 1, 1, a * dim))
			if id == "potion":
				var ref := Game.quick_ref()
				if not ref.is_empty():
					draw_string(f, p + Vector2(rad * 0.3, rad), str(Game.get_slot(ref).n), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, a))
		if Touch.editing:
			var nm: String = DEFS[id].get("name", "Move" if id == "move" else "Use / aim")
			var w := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var pp: Vector2 = pos[id]
			draw_arc(pp, rad + 3.0, 0, TAU, 32, Color(1.0, 0.85, 0.4, 0.9) if _drag == id else Color(0.65, 0.97, 1.0, 0.7), 1.0)
			draw_string(f, Vector2(roundf(pp.x - w / 2.0), pp.y + rad + 12), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1))
	if Touch.editing:
		var vs := get_viewport_rect().size
		var msg := "Drag the controls where they feel right"
		var w2 := f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		draw_string(f, Vector2(roundf(vs.x / 2.0 - w2 / 2.0), 120), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 0.97, 1.0))
		_edit_btns = {"done": Rect2(vs.x / 2.0 - 106, 132, 100, 24), "reset": Rect2(vs.x / 2.0 + 6, 132, 100, 24)}
		for k in _edit_btns:
			var r: Rect2 = _edit_btns[k]
			draw_rect(r, Color(0.05, 0.15, 0.28, 0.95))
			draw_rect(r, Color(0.65, 0.97, 1.0), false, 1.0)
			var t := "Done" if k == "done" else "Reset layout"
			var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			draw_string(f, Vector2(roundf(r.get_center().x - tw / 2.0), r.position.y + 15), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color.WHITE)
