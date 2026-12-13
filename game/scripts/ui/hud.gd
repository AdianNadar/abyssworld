extends Control
## HUD at 640x360 (UI pixels = 2x the world's 320x180 pixels).
## Hotbar (1-0 / wheel), life hearts, minimap, inventory + equipment + crafting (I/Tab/E),
## full map (M), tooltips, floating damage/pickup text.

const Slot = preload("res://scripts/ui/slot.gd")
const Doll = preload("res://scripts/ui/doll.gd")
const STEP := 28
const PANEL_BG := Color(0.03, 0.08, 0.16, 0.86)
const PANEL_BORDER := Color(0.32, 0.64, 0.86, 0.75)

var inv_open := false
var map_open := false
var recipe_sel := -1
var recipe_slots: Array = []
var focus_id := ""           # item last clicked in the inventory: its recipes sort first
var slots: Array = []        # every Slot, for redraws
var bag_slots: Array = []    # inventory rows 1..3
var item_name: Label
var life_label: Label
var hearts: Control
var minimap: Control
var bigmap: Control
var equip_panel: Panel
var stats_label: Label
var craft_panel: Panel
var craft_info: Label
var craft_btn: Button
var station_label: Label
var tip: PanelContainer
var tip_label: Label
var fx: Control
var vignette: ColorRect
var _hovered = null
var _popups: Array = []      # [world_pos, text, colour, age]
var _heart_tex := {}
var _shown_life := 100.0     # eased toward Game.life: hearts drain / refill smoothly
var _heart_pop: Array = []   # per-heart pop timer when it becomes full again
var _full_prev := 10
var view: SubViewportContainer
var chill: Control            # "Chilled" debuff icon under the hotbar (Arctic Waters cold)
var chill_label: Label
var _chill_tex: Texture2D


func _ready() -> void:
	view = get_node("../../View")
	theme = Theme.new()
	theme.default_font = Game.font
	theme.default_font_size = 8
	for k in ["full", "empty"]:
		_heart_tex[k] = load("res://assets/ui/heart_%s.png" % k)
	_build_hotbar_and_bag()
	_build_life()
	_build_minimap()
	_build_equipment()
	_build_crafting()
	_build_map()
	_build_tooltip()
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(_draw_popups)
	add_child(fx)
	vignette = ColorRect.new()
	vignette.color = Color(0.8, 0.05, 0.1, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	move_child(vignette, 0)
	_build_cold()
	Game.biome_loaded.connect(_show_biome)
	Game.inventory_changed.connect(_refresh)
	Game.selected_changed.connect(_refresh)
	Game.stats_changed.connect(_refresh)
	Game.life_changed.connect(func(): hearts.queue_redraw(); _update_life())
	Game.popup.connect(func(p, t, c): _popups.append([p, t, c, 0.0]))
	Game.hurt.connect(func(): vignette.color.a = 0.28)
	_set_inv(false)
	_refresh()


# ------------------------------------------------------------------ building
func _label(text: String, pos: Vector2, sz := 8, parent: Node = self) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", sz)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _panel(rect: Rect2) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL_BG
	sb.border_color = PANEL_BORDER
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.position = rect.position
	p.size = rect.size
	add_child(p)
	return p


func _slot(ref: Dictionary, pos: Vector2, parent: Node) -> Control:
	var s := Slot.new(ref, self)
	s.position = pos
	parent.add_child(s)
	slots.append(s)
	return s


func _build_hotbar_and_bag() -> void:
	for i in Game.INV_SIZE:
		var s := _slot({"kind": "inv", "key": i}, Vector2(6 + (i % 10) * STEP, 6 + (i / 10) * STEP), self)
		if i >= Game.HOTBAR:
			bag_slots.append(s)
	item_name = _label("", Vector2(8, 35), 8)


const HEART_STEP := 16      # hearts are 15x14 art drawn 1:1 in UI pixels


func _build_life() -> void:
	var w := HEART_STEP * 10
	life_label = _label("", Vector2(634 - w, 3), 8)
	life_label.size = Vector2(w, 10)
	life_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hearts = Control.new()
	hearts.position = Vector2(634 - w, 15)
	hearts.size = Vector2(w, 16)
	hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hearts.draw.connect(_draw_hearts)
	add_child(hearts)
	_shown_life = Game.life
	_heart_pop.resize(10)
	_heart_pop.fill(0.0)
	_update_life()


## Cold UI: just a debuff icon under the hotbar while chilled, with the stage and the speed
## penalty beside it and a thin bar showing how cold you are. No screen effects.
func _build_cold() -> void:
	_chill_tex = load("res://assets/ui/chilled_icon.png")
	chill = Control.new()
	chill.position = Vector2(8, 48)
	chill.size = Vector2(20, 24)
	chill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chill.draw.connect(_draw_chill)
	add_child(chill)
	chill_label = _label("", Vector2(32, 50), 8)
	chill_label.add_theme_color_override("font_color", Color(0.72, 0.9, 1.0))


func _tick_cold() -> void:
	var c := Game.cold
	var show := c > 0.05 and not inv_open
	chill.visible = show
	chill_label.visible = show
	if show:
		var stage := "Freezing" if c > 0.75 else ("Cold" if c > 0.4 else "Chilly")
		chill_label.text = "%s\n-%d%% speed" % [stage, int(round(Game.cold_slow() * 100.0))]
		chill.queue_redraw()


func _draw_chill() -> void:
	var c := Game.cold
	chill.draw_texture(_chill_tex, Vector2.ZERO)
	chill.draw_rect(Rect2(0, 21, 20, 3), Color(0.04, 0.07, 0.14, 0.85))
	chill.draw_rect(Rect2(1, 22, roundf(18.0 * c), 1), Color(0.55, 0.85, 1.0))


func _update_life() -> void:
	life_label.text = "Life %d/%d" % [ceili(Game.life), int(Game.max_life)]


func _tick_hearts(delta: float) -> void:
	_shown_life = lerpf(_shown_life, Game.life, 1.0 - exp(-6.0 * delta))
	if absf(_shown_life - Game.life) < 0.05:
		_shown_life = Game.life
	var full := int(floor(_shown_life / 10.0 + 0.001))
	if full > _full_prev:
		for i in range(_full_prev, mini(full, 10)):
			_heart_pop[i] = 1.0
	_full_prev = full
	for i in 10:
		_heart_pop[i] = maxf(0.0, _heart_pop[i] - delta * 3.0)
	hearts.queue_redraw()


## Each heart = 10 life. A partly filled heart fills from the bottom up and fades in,
## glowing softly while it refills; it pops when it becomes whole. Low life = heartbeat.
func _draw_hearts() -> void:
	var full_t: Texture2D = _heart_tex.full
	var sz := full_t.get_size()
	var t := Time.get_ticks_msec() / 1000.0
	var beat := 0.0
	if Game.life < 30.0:
		var ph := fmod(t * 1.6, 1.0)
		beat = maxf(0.0, sin(ph * PI * 4.0)) * (1.0 if ph < 0.5 else 0.0)
	for i in 10:
		var f := clampf((_shown_life - i * 10.0) / 10.0, 0.0, 1.0)
		var pos := Vector2(i * HEART_STEP, 0)
		var centre := pos + sz / 2.0
		var k: float = 1.0 + _heart_pop[i] * 0.3 + (beat * 0.12 if f >= 1.0 else 0.0)
		hearts.draw_set_transform(centre, 0.0, Vector2(k, k))
		var r := Rect2(-sz / 2.0, sz)
		hearts.draw_texture_rect(_heart_tex.empty, r, false)
		if f > 0.0:
			if f >= 1.0:
				hearts.draw_texture_rect(full_t, r, false)
			else:
				var top := floorf(sz.y * (1.0 - f))           # fill line, whole pixels
				var a := 0.45 + 0.55 * f
				var glow := 1.0 + 0.35 * (0.5 + 0.5 * sin(t * 5.0))
				hearts.draw_texture_rect_region(full_t, Rect2(r.position + Vector2(0, top), Vector2(sz.x, sz.y - top)),
						Rect2(0, top, sz.x, sz.y - top), Color(glow, glow, glow, a))
		if float(_heart_pop[i]) > 0.0:
			hearts.draw_texture_rect(full_t, r, false, Color(2, 2, 2, _heart_pop[i] * 0.6))
	hearts.draw_set_transform(Vector2.ZERO)


func _build_minimap() -> void:
	var p := _panel(Rect2(494, 36, 140, 84))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap = Control.new()
	minimap.position = Vector2(2, 2)
	minimap.size = Vector2(136, 80)
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_minimap)
	p.add_child(minimap)
	minimap.set_meta("panel", p)


func _build_equipment() -> void:
	equip_panel = _panel(Rect2(458, 126, 176, 176))
	_label("Equipment", Vector2(6, 2), 8, equip_panel)
	var names := {"head": "shell_helm", "body": "scale_mail", "legs": "fin_greaves",
			"acc1": "pearl_charm", "acc2": "current_anklet"}
	var pos := {"head": Vector2(6, 18), "body": Vector2(6, 52), "legs": Vector2(6, 86),
			"acc1": Vector2(144, 18), "acc2": Vector2(144, 52)}
	for k in Game.EQUIP_SLOTS:
		var s := _slot({"kind": "equip", "key": k}, pos[k], equip_panel)
		s.ghost = Game.items[names[k]].tex
	var doll := Doll.new()
	doll.position = Vector2(38, 16)
	equip_panel.add_child(doll)
	_label("drag gear onto her", Vector2(46, 112), 8, equip_panel).modulate = Color(1, 1, 1, 0.55)
	stats_label = _label("", Vector2(8, 126), 8, equip_panel)


func _build_crafting() -> void:
	craft_panel = _panel(Rect2(6, 124, 292, 176))
	_label("Crafting", Vector2(6, 2), 8, craft_panel)
	station_label = _label("", Vector2(70, 2), 8, craft_panel)
	for i in Game.recipes.size():
		recipe_slots.append(_slot({"kind": "recipe", "key": i}, Vector2.ZERO, craft_panel))
	_layout_recipes()
	craft_info = _label("", Vector2(8, 16 + ceili(Game.recipes.size() / 10.0) * STEP + 2), 8, craft_panel)
	craft_btn = Button.new()
	craft_btn.text = "Craft"
	craft_btn.add_theme_font_size_override("font_size", 8)
	craft_btn.add_theme_font_override("font", Game.font)
	craft_btn.position = Vector2(232, 148)
	craft_btn.size = Vector2(52, 20)
	craft_btn.pressed.connect(craft_selected)
	craft_panel.add_child(craft_btn)


func _build_map() -> void:
	bigmap = Control.new()
	bigmap.set_anchors_preset(Control.PRESET_FULL_RECT)
	bigmap.mouse_filter = Control.MOUSE_FILTER_STOP
	bigmap.draw.connect(_draw_bigmap)
	bigmap.visible = false
	add_child(bigmap)


func _build_tooltip() -> void:
	tip = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.02, 0.05, 0.1, 0.92)
	sb.border_color = PANEL_BORDER
	sb.set_border_width_all(1)
	sb.set_content_margin_all(4)
	tip.add_theme_stylebox_override("panel", sb)
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tip_label = Label.new()
	tip_label.add_theme_font_size_override("font_size", 8)
	tip.add_child(tip_label)
	tip.visible = false
	tip.z_index = 10
	add_child(tip)


# ------------------------------------------------------------------ state
func _set_inv(open: bool) -> void:
	inv_open = open
	for s in bag_slots:
		s.visible = open
	equip_panel.visible = open
	craft_panel.visible = open
	item_name.visible = not open
	if not open:
		tip.visible = false
	_refresh()


func _refresh() -> void:
	for s in slots:
		s.queue_redraw()
	var d = Game.selected_def()
	item_name.text = "" if d == null else d.display
	var st := Game.stats()
	stats_label.text = "Defense   %d\nRegen     %.1f /s\nSpeed     %d%%\nWarmth    %d%%" % [st.defense, st.regen, st.speed, st.warmth]
	station_label.text = "near Tide Workbench" if Game.has_station("tide_workbench") else "place a Tide Workbench for more"
	if inv_open:
		_layout_recipes()
	_update_craft_info()


func hover(s) -> void:
	_hovered = s
	if s == null:
		tip.visible = false
		return
	var st = s.stack()
	if st == null:
		tip.visible = false
		return
	tip_label.text = describe(st.id)
	if s.ref.kind == "recipe":
		tip_label.text += "\n" + _ingredients(Game.recipes[s.ref.key])
	tip.visible = true
	tip.reset_size()


func describe(id: String) -> String:
	var d: Dictionary = Game.items[id]
	var lines := [d.display]
	match d.type:
		"tool": lines.append("Mining power %.1f  (x%.1f in sand)  tier %d" % [d.power, d.soft_bonus, d.tier])
		"weapon": lines.append("%d damage   reach %d   %.2fs" % [d.damage, int(d.range), d.cooldown])
		"armor": lines.append("Armour (%s)" % d.slot)
		"accessory": lines.append("Accessory")
		"block": lines.append("Block - can be placed")
		"wall": lines.append("Wall - can be placed")
		"furniture": lines.append("Furniture - can be placed")
		"material": lines.append("Crafting material")
	for k in ["defense", "regen", "speed"]:
		if d.has(k):
			lines.append("+%s %s" % [str(d[k]), k])
	lines.append(d.desc)
	lines.append("Max stack %d" % int(d.stack))
	return "\n".join(lines)


func _ingredients(r: Dictionary) -> String:
	var parts := []
	for ing in r.inputs:
		var have := Game.count_item(ing[0])
		parts.append("%s %d/%d" % [Game.items[ing[0]].display, have, int(ing[1])])
	var s := "Needs: " + ", ".join(parts)
	if r.get("station", "") != "":
		s += "\nAt: " + Game.items[r.station].display + ("" if Game.has_station(r.station) else "  (not nearby)")
	return s


## Recipes that use (or make) the focused item come first, then craftable ones, then the rest.
func _layout_recipes() -> void:
	var order := range(Game.recipes.size())
	var score := func(i: int) -> int:
		var r: Dictionary = Game.recipes[i]
		var sc := 0
		if focus_id != "" and (r.output == focus_id or r.inputs.any(func(g): return g[0] == focus_id)):
			sc -= 100
		if Game.can_craft(r):
			sc -= 10
		return sc
	order.sort_custom(func(a, b): return score.call(a) * 100 + a < score.call(b) * 100 + b)
	for n in order.size():
		recipe_slots[order[n]].position = Vector2(6 + (n % 10) * STEP, 16 + (n / 10) * STEP)


func related(i: int) -> bool:
	var r: Dictionary = Game.recipes[i]
	return focus_id != "" and (r.output == focus_id or r.inputs.any(func(g): return g[0] == focus_id))


func focus_item(id: String) -> void:
	focus_id = id
	_layout_recipes()
	_refresh()


func select_recipe(i: int) -> void:
	recipe_sel = i
	_refresh()


func _update_craft_info() -> void:
	if recipe_sel < 0:
		craft_info.text = "Click a recipe to see what it needs.\nClick again (or Craft) to make it."
		craft_btn.disabled = true
		return
	var r: Dictionary = Game.recipes[recipe_sel]
	craft_info.text = "%s x%d\n%s" % [Game.items[r.output].display, int(r.count), _ingredients(r)]
	craft_btn.disabled = not Game.can_craft(r)


func craft_selected() -> void:
	if recipe_sel >= 0 and Game.craft(Game.recipes[recipe_sel]):
		var r: Dictionary = Game.recipes[recipe_sel]
		if Game.world:
			Game.popup.emit(Game.world.player.global_position + Vector2(0, -14),
					"Crafted %s" % Game.items[r.output].display, Color(0.7, 1, 0.8))
	_refresh()


func quick_move(ref: Dictionary) -> void:
	if ref.kind != "inv" or Game.get_slot(ref) == null:
		return
	var rng_ := range(Game.HOTBAR, Game.INV_SIZE) if ref.key < Game.HOTBAR else range(0, Game.HOTBAR)
	var s = Game.get_slot(ref)
	for i in rng_:           # merge first, then first empty
		var t = Game.inv[i]
		if t != null and t.id == s.id and t.n < int(Game.items[s.id].stack):
			Game.move(ref, {"kind": "inv", "key": i})
			if Game.get_slot(ref) == null:
				return
	for i in rng_:
		if Game.inv[i] == null:
			Game.move(ref, {"kind": "inv", "key": i})
			return


func quick_equip(ref: Dictionary) -> void:
	var s = Game.get_slot(ref)
	if s == null:
		return
	if ref.kind == "equip":
		for i in Game.INV_SIZE:
			if Game.inv[i] == null:
				Game.move(ref, {"kind": "inv", "key": i})
				return
		return
	var d: Dictionary = Game.items[s.id]
	if d.type == "armor":
		Game.move(ref, {"kind": "equip", "key": d.slot})
	elif d.type == "accessory":
		Game.move(ref, {"kind": "equip", "key": "acc1" if Game.equip.acc1 == null else "acc2"})


# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if e.is_action_pressed("inventory"):
		_set_inv(not inv_open)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"):
		map_open = not map_open
		bigmap.visible = map_open
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and (inv_open or map_open):
		_set_inv(false)
		map_open = false
		bigmap.visible = false
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_0 and e.keycode <= KEY_9:
		Game.select((e.keycode - KEY_1 + 10) % 10)
	elif e is InputEventMouseButton and e.pressed and not map_open:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Game.select(Game.selected + 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			Game.select(Game.selected - 1)


func toggle_inventory(open: bool) -> void:
	_set_inv(open)


func toggle_map(open: bool) -> void:
	map_open = open
	bigmap.visible = open


## Biome title card when a test world is generated (F1 reef / F2 kelp forest).
var _banner: Label


func _show_biome(title: String) -> void:
	if _banner:
		_banner.queue_free()
	_banner = Label.new()
	_banner.text = title + "\nF1 Reef  F2 Kelp  F3 Rocky  F4 Arctic  R new seed"
	_banner.add_theme_font_size_override("font_size", 16)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(0, 70)
	_banner.size = Vector2(640, 40)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.5)


func _process(delta: float) -> void:
	var h := get_viewport().gui_get_hovered_control()
	Game.ui_blocking = map_open or get_viewport().gui_is_dragging() or (h != null and h != view)
	if tip.visible:
		var p := get_global_mouse_position() + Vector2(10, 10)
		p.x = minf(p.x, 640.0 - tip.size.x - 2.0)
		p.y = minf(p.y, 360.0 - tip.size.y - 2.0)
		tip.position = p
	vignette.color.a = maxf(0.0, vignette.color.a - delta * 0.8)
	_tick_cold()
	_tick_hearts(delta)
	for p in _popups:
		p[3] += delta
	_popups = _popups.filter(func(p): return p[3] < 1.4)
	fx.queue_redraw()
	minimap.queue_redraw()
	if map_open:
		bigmap.queue_redraw()
	if inv_open and Engine.get_process_frames() % 20 == 0:
		_refresh()       # station proximity / craftable state


# ------------------------------------------------------------------ drawing
func _world_to_ui(p: Vector2) -> Vector2:
	var w = Game.world
	return (p - w.cam.get_screen_center_position()) * 2.0 * w.cam.zoom + Vector2(320, 180)


func _draw_popups() -> void:
	if Game.world == null:
		return
	var f := Game.font
	for p in _popups:
		var t: float = p[3]
		var pos := _world_to_ui(p[0]) + Vector2(0, -t * 22.0)
		var c: Color = p[2]
		c.a = clampf(1.6 - t * 1.4, 0.0, 1.0)
		var w := f.get_string_size(p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		fx.draw_string(f, (pos - Vector2(w / 2, 0)).round(), p[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)


func _draw_markers(ci: CanvasItem, origin: Vector2, k: float, blink: bool) -> void:
	var w = Game.world
	var sp: Vector2 = origin + w.spawn_point / w.TILE * k
	ci.draw_rect(Rect2(sp - Vector2(2, 2), Vector2(5, 5)), Color(0.4, 1.0, 0.9))
	ci.draw_rect(Rect2(sp - Vector2(1, 6), Vector2(3, 4)), Color(0.4, 1.0, 0.9, 0.6))
	var pp: Vector2 = origin + w.player.global_position / w.TILE * k
	var col := Color(1, 0.45, 0.7) if not blink or int(Time.get_ticks_msec() / 300) % 2 == 0 else Color(1, 1, 1)
	ci.draw_rect(Rect2(pp - Vector2(2, 2), Vector2(4, 4)), Color(0, 0, 0))
	ci.draw_rect(Rect2(pp - Vector2(1, 1), Vector2(2, 2)), col)


func _draw_minimap() -> void:
	var w = Game.world
	if w == null or w.explore.texture == null:
		return
	const K := 2.0
	var c: Vector2 = w.player.global_position / w.TILE
	var origin := (minimap.size / 2.0 - c * K).round()
	minimap.draw_rect(Rect2(Vector2.ZERO, minimap.size), Color(0.02, 0.03, 0.06))
	minimap.draw_texture_rect(w.explore.texture, Rect2(origin, Vector2(w.W, w.H) * K), false)
	_draw_markers(minimap, origin, K, false)


func _draw_bigmap() -> void:
	var w = Game.world
	bigmap.draw_rect(Rect2(Vector2.ZERO, Vector2(640, 360)), Color(0, 0.01, 0.03, 0.88))
	if w == null:
		return
	const K := 1.75
	var sz: Vector2 = Vector2(w.W, w.H) * K
	var origin := ((Vector2(640, 360) - sz) / 2.0).round()
	bigmap.draw_texture_rect(w.explore.texture, Rect2(origin, sz), false)
	bigmap.draw_rect(Rect2(origin - Vector2(1, 1), sz + Vector2(2, 2)), PANEL_BORDER, false, 1.0)
	_draw_markers(bigmap, origin, K, true)
	var f := Game.font
	bigmap.draw_string(f, origin + Vector2(0, -6), "Sunken Gardens - Arrival Reef      (M to close)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.95, 1))
	bigmap.draw_string(f, origin + Vector2(0, sz.y + 12), "@ you      # Tide Beacon (spawn)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.85, 0.95, 0.8))
