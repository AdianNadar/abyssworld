extends Control
## One item slot (inventory / hotbar / equipment) or one recipe button.
## Drag & drop moves stacks (Ctrl-drag takes half), Shift-click moves between hotbar and
## backpack, right-click equips/unequips armour, accessories, mounts and hooks. Left-click also
## opens the item in the Crafting Guide. Tapping / clicking an item in an open chest takes it
## into the inventory (merging with stacks already there).

const SIZE := 26
const BG := Color(0.05, 0.11, 0.22, 0.82)
const BORDER := Color(0.28, 0.52, 0.72, 0.9)
const SEL := Color(1.0, 0.84, 0.4)

var ref := {}           # {"kind": "inv"|"equip"|"recipe", "key": ...}
var hud: Control
var ghost: Texture2D    # faint placeholder for empty equipment slots


func _init(r: Dictionary, h: Control) -> void:
	ref = r
	hud = h
	custom_minimum_size = Vector2(SIZE, SIZE)
	size = Vector2(SIZE, SIZE)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): hud.hover(self))
	mouse_exited.connect(func(): hud.hover(null))


func stack():
	if ref.kind == "recipe":
		var r: Dictionary = Game.recipes[ref.key]
		return {"id": r.output, "n": int(r.count)}
	return Game.get_slot(ref)


func _draw() -> void:
	var selected: bool = ref.kind == "inv" and ref.key == Game.selected
	var craftable := true
	if ref.kind == "recipe":
		craftable = Game.can_craft(Game.recipes[ref.key])
		selected = hud.recipe_sel == ref.key
	var bin: bool = ref.kind == "trash"
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.16, 0.06, 0.08, 0.85) if bin else (BG if craftable else Color(0.04, 0.06, 0.1, 0.8)))
	var bc := SEL if selected else (Color(0.75, 0.32, 0.32, 0.9) if bin else BORDER)
	if ref.kind == "recipe" and not selected:
		bc = Color(1, 1, 1, 0.95) if craftable else Color(0.2, 0.3, 0.42, 0.8)    # white = can craft now
	draw_rect(Rect2(Vector2.ZERO, size), bc, false, 2.0 if selected or (ref.kind == "recipe" and craftable) else 1.0)
	if ref.kind == "recipe" and hud.related(ref.key):
		draw_rect(Rect2(Vector2(SIZE - 6, 2), Vector2(4, 4)), SEL)                    # uses the clicked item
	var s = stack()
	if s == null:
		if bin:
			_draw_bin(Color(1.0, 0.6, 0.6, 0.6))
		if ghost:
			draw_texture_rect(ghost, Rect2(Vector2(1, 1), Vector2(24, 24)), false, Color(1, 1, 1, 0.18))
		return
	var tex: Texture2D = Game.items[s.id].tex
	var mod := Color(1, 1, 1, 1.0 if craftable else 0.35)
	if bin:
		mod = Color(0.5, 0.45, 0.45, 0.55)              # binned: greyed out, the bin drawn over it
	draw_icon(self, tex, Rect2(Vector2(1, 1), Vector2(24, 24)), mod)
	if bin:
		_draw_bin(Color(1.0, 0.55, 0.55, 0.85))
	if s.n > 1:
		draw_string(Game.font, Vector2(3, SIZE - 3), str(s.n), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1, 1, 1, 0.6 if bin else 1.0))
	if ref.kind == "inv" and ref.key < Game.HOTBAR and not hud.inv_open and not Touch.active():   # number keys: keyboard only
		draw_string(Game.font, Vector2(3, 9), str((ref.key + 1) % 10), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.9, 1, 0.85))


## The trash slot's bin: lid with a handle, a can with three ribs (over the binned item, if any).
func _draw_bin(c: Color) -> void:
	draw_rect(Rect2(7, 6, 12, 2), c)
	draw_rect(Rect2(11, 4, 4, 2), c)
	draw_rect(Rect2(8, 9, 10, 12), c, false, 1.0)
	for x in [11, 13, 15]:
		draw_line(Vector2(x, 11), Vector2(x, 19), c)


## Icons up to 12px draw at 2x, bigger ones (furniture) fit at 1x.
## Item icons fill ICON_FILL of the slot: the icon's visible pixels (empty margins ignored) are scaled
## so their longer side is ICON_FILL x the slot (box + its 1 px frame), whatever the canvas size.
const ICON_FILL := 0.75
static var _used := {}          # texture -> its opaque rect in 1x pixels


static func used_rect(tex: Texture2D) -> Rect2:
	if _used.has(tex):
		return _used[tex]
	var r := Rect2(Vector2.ZERO, tex.get_size())
	var hd := tex is HDTexture
	var src: Texture2D = tex.inner if hd else tex
	var img := src.get_image()
	if img:
		if img.is_compressed():
			img.decompress()
		var u := img.get_used_rect()
		if u.size.x > 0 and u.size.y > 0:
			var kk: float = tex.k if hd else 1.0
			r = Rect2(Vector2(u.position) / kk, Vector2(u.size) / kk)
	_used[tex] = r
	return r


static func draw_icon(ci: CanvasItem, tex: Texture2D, box: Rect2, mod := Color.WHITE) -> void:
	draw_fit(ci, tex, box.get_center(), ICON_FILL * (maxf(box.size.x, box.size.y) + 2.0), mod)


## An item icon centred on `at`, its visible pixels scaled so the longer side is `side` px.
static func draw_fit(ci: CanvasItem, tex: Texture2D, at: Vector2, side: float, mod := Color.WHITE) -> void:
	var u := used_rect(tex)
	var sz := (u.size * (side / maxf(u.size.x, u.size.y))).round()
	ci.draw_texture_rect_region(tex, Rect2((at - sz / 2.0).round(), sz), u, mod)


var _press_at = null    # where a plain left press landed (a chest item is taken on release, if not dragged)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var tapped: bool = _press_at != null and (e.position as Vector2).distance_to(_press_at) < 8.0 \
				and not get_viewport().gui_is_dragging() and not hud.swiped
		if tapped and ref.kind == "chest":
			hud.take_from_chest(ref)              # tap / click a chest item: into the inventory (stacks merge)
			accept_event()
		elif tapped and ref.kind == "recipe":     # on release, so a swipe over the rows only scrolls
			if hud.recipe_sel == ref.key:
				hud.craft_selected()              # tap the selected recipe again to craft it
			else:
				hud.select_recipe(ref.key)
			accept_event()
		_press_at = null
		return
	if not (e is InputEventMouseButton and e.pressed):
		return
	_press_at = e.position if e.button_index == MOUSE_BUTTON_LEFT and not e.shift_pressed \
			and (not e.double_click or ref.kind == "recipe") else null
	if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		hud.pin_tip(self)                     # its tooltip stays up until you press somewhere else
	if ref.kind == "recipe":
		return                                    # picked / crafted on release (above)
	if e.button_index == MOUSE_BUTTON_LEFT:
		if e.shift_pressed:
			hud.quick_move(ref)
			accept_event()
		elif e.double_click and ref.kind in ["inv", "chest", "equip"] and hud.equip_slot(ref):
			accept_event()                    # double-click gear to wear it (or take it off)
		elif ref.kind == "inv":
			Game.select_any(ref.key)          # use it straight from the inventory
			var st = Game.get_slot(ref)
			if st != null:
				hud.focus_item(st.id)
		elif ref.kind == "equip" and Game.get_slot(ref) != null:
			hud.focus_item(Game.get_slot(ref).id)     # show it in the Crafting Guide
	elif e.button_index == MOUSE_BUTTON_RIGHT:
		hud.quick_equip(ref)
		accept_event()


func _get_drag_data(_p: Vector2):
	if ref.kind == "recipe":
		return null
	var s = Game.get_slot(ref)
	if s == null or not hud.inv_open:
		return null
	var n: int = s.n
	if Input.is_key_pressed(KEY_CTRL) and s.n > 1:
		n = s.n / 2
	var c := Control.new()
	var tr := TextureRect.new()
	tr.texture = Game.items[s.id].tex
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = Vector2(24, 24)
	tr.position = Vector2(-12, -12)
	c.add_child(tr)
	set_drag_preview(c)
	return {"ref": ref, "n": n}


func _can_drop_data(_p: Vector2, data) -> bool:
	if ref.kind == "recipe" or not (data is Dictionary and data.has("ref")):
		return false
	if ref.kind == "trash":
		return data.ref.kind != "trash"                 # anything can be thrown away
	return Game.accepts(ref, Game.get_slot(data.ref)) and Game.accepts(data.ref, Game.get_slot(ref))


func _drop_data(_p: Vector2, data) -> void:
	Game.move(data.ref, ref, int(data.n))
