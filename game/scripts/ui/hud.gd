extends Control
## HUD at 640x360 (UI pixels = 2x the world's 320x180 pixels).
## Hotbar (1-0 / wheel), life hearts, minimap, status effects, inventory + equipment + crafting
## + Crafting Guide (I/Tab/E), Fishapedia (book button / B), full map (M), pause (P), tooltips,
## floating damage/pickup text. Runs while the game is paused.

const Slot = preload("res://scripts/ui/slot.gd")
const Doll = preload("res://scripts/ui/doll.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const Fishapedia = preload("res://scripts/ui/fishapedia.gd")
const BUFF_TEX := {"juiced": "buff_juiced", "finned": "buff_finned", "seasick": "debuff_seasick", "dark_lure": "debuff_dark_lure",
	"snacked": "buff_snacked", "scalding": "debuff_scalding", "burned": "debuff_burned", "vaporising": "debuff_vaporising", "stung": "debuff_stung", "guarded": "buff_guarded", "angel_sting": "debuff_angel_sting"}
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
var chest_panel: Panel
var chest_title: Label
var chest_slots: Array = []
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
var _chill_tex: Texture2D
var scanner_ui: Control       # Fish Scanner readout (under the minimap)
var effects: Control          # status effects (buffs, debuffs, cold) with time left under each
var _fx_tex := {}
var _fx_list: Array = []      # [tex, under-text, name, desc, good, fill]
var guide: Control
var guide_panel: Panel
var guide_tab: Button
var guide_hidden := false
var book: Control             # Fishapedia button
var _book_flash := 0.0
var fishapedia: Control
var paused := false
var pause_overlay: Control
var confirm_box: Panel        # a yes / no question (confirm()), e.g. the broken relic's offering
var _confirm_label: Label
var _confirm_yes := Callable()
var _map_k := 1.0
var _map_c := Vector2.ZERO    # map centre, in tiles


func _ready() -> void:
	view = get_node("../../View")
	get_tree().root.size_changed.connect(_apply_zoom)        # fullscreen / resize: keep pixels whole
	_apply_zoom.call_deferred()
	process_mode = Node.PROCESS_MODE_ALWAYS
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
	_build_guide()
	_build_map()
	_build_tooltip()
	fx = Control.new()
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.draw.connect(_draw_popups)
	add_child(fx)
	boss_ui = Control.new()
	boss_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_ui.draw.connect(_draw_boss)
	add_child(boss_ui)
	Game.boss_started.connect(func(): _boss_t = 0.0)
	vignette = ColorRect.new()
	vignette.color = Color(0.8, 0.05, 0.1, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	move_child(vignette, 0)
	_build_effects()
	_build_scanner()
	_build_book()
	fishapedia = Fishapedia.new(self)
	add_child(fishapedia)
	_build_pause()
	_build_confirm()
	Game.encountered.connect(_on_encounter)
	Game.biome_loaded.connect(_show_biome)
	Game.biome_entered.connect(func(t: String): _show_biome(t, false))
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


## Status effects: one 20x20 icon per buff / debuff (gold rim = good, red = bad), the time left
## printed under it ("held" while a condition lasts, e.g. Dark Lure). Cold shows its stage.
## Under the hotbar normally, under the crafting panel while the inventory is open.
func _build_effects() -> void:
	_chill_tex = load("res://assets/ui/chilled_icon.png")
	for k in BUFF_TEX:
		_fx_tex[k] = load("res://assets/ui/%s.png" % BUFF_TEX[k])
	effects = Control.new()
	effects.size = Vector2(240, 34)
	effects.mouse_filter = Control.MOUSE_FILTER_PASS
	effects.draw.connect(_draw_effects)
	effects.gui_input.connect(_effects_input)
	effects.mouse_exited.connect(func(): tip_text(""))
	add_child(effects)


func _tick_effects() -> void:
	_fx_list.clear()
	for k in Game.buffs:
		var b: Dictionary = Game.buffs[k]
		var info: Dictionary = Game.BUFFS.get(k, {"name": k, "good": false, "desc": ""})
		var t := float(b.t)
		var txt := ("held" if k == "dark_lure" else ("%d/s" % int(b.get("dps", info.get("dps", 0))))) if is_inf(t) else (("%d:%02d" % [int(t) / 60, int(t) % 60]) if t >= 60.0 else "%ds" % ceili(t))
		var fill := 1.0 if is_inf(t) else clampf(t / maxf(0.01, float(b.max)), 0.0, 1.0)
		_fx_list.append([_fx_tex.get(k, _chill_tex), txt, info.name, info.desc, info.good, fill])
	var c := Game.cold
	if c > 0.05:
		var stage := "Freezing" if c > 0.75 else ("Cold" if c > 0.4 else "Chilly")
		_fx_list.append([_chill_tex, stage, "Chilled (%s)" % stage,
				"-%d%% swim speed. Warm up away from icy water." % int(round(Game.cold_slow() * 100.0)), false, c])
	effects.visible = not _fx_list.is_empty() and not fishapedia.visible and not map_open
	effects.position = Vector2(8, 304) if inv_open else Vector2(8, 48)
	effects.size.x = maxf(26.0, _fx_list.size() * 30.0)
	effects.queue_redraw()


func _draw_effects() -> void:
	var f := Game.font
	for i in _fx_list.size():
		var e: Array = _fx_list[i]
		var x := i * 30.0
		effects.draw_texture(e[0], Vector2(x + 3, 0))
		effects.draw_rect(Rect2(x + 3, 21, 20, 2), Color(0.04, 0.07, 0.14, 0.85))
		effects.draw_rect(Rect2(x + 4, 21, roundf(18.0 * float(e[5])), 1),
				Color(1.0, 0.8, 0.35) if e[4] else Color(1.0, 0.45, 0.4) if e[0] != _chill_tex else Color(0.55, 0.85, 1.0))
		var w := f.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		effects.draw_string(f, Vector2(roundf(x + 13 - w / 2.0), 32), e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.9, 0.96, 1.0))


func _effects_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var i := int(e.position.x / 30.0)
		if i >= 0 and i < _fx_list.size():
			var fx_: Array = _fx_list[i]
			tip_text("%s  (%s)\n%s" % [fx_[2], fx_[1], fx_[3]])
		else:
			tip_text("")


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


## Fish Scanner readout under the minimap: creatures within its radius, hostile vs passive.
func _build_scanner() -> void:
	scanner_ui = _panel(Rect2(494, 122, 140, 30))
	scanner_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = Vector2(140, 30)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var f := Game.font
		var sc: Dictionary = Game.scan
		c.draw_string(f, Vector2(5, 11), "Fish Scanner  %d tiles" % int(sc.get("radius", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.7, 0.9, 1.0))
		c.draw_string(f, Vector2(5, 24), "Hostile %d" % int(sc.get("hostile", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(1.0, 0.5, 0.45))
		c.draw_string(f, Vector2(72, 24), "Passive %d" % int(sc.get("passive", 0)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.55, 1.0, 0.6)))
	scanner_ui.add_child(c)
	scanner_ui.set_meta("view", c)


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


## Equipment: armour (left), the doll, mount + hook (right, with their quick keys) and seven
## accessory slots underneath, then stats.
func _build_equipment() -> void:
	equip_panel = _panel(Rect2(460, 36, 174, 262))
	_label("Equipment", Vector2(6, 2), 8, equip_panel)
	var ghosts := {"head": "shell_helm", "body": "scale_mail", "legs": "fin_greaves",
			"mount": "dolphin_mount", "hook": "octo_arm"}
	var pos := {"head": Vector2(6, 18), "body": Vector2(6, 50), "legs": Vector2(6, 82),
			"mount": Vector2(142, 18), "hook": Vector2(142, 66)}
	for i in 7:
		var row := 0 if i < 4 else 1
		var n := 4 if row == 0 else 3
		pos["acc%d" % (i + 1)] = Vector2((174 - (n * STEP - 2)) / 2 + (i - row * 4) * STEP, 140 + row * STEP)
		ghosts["acc%d" % (i + 1)] = "pearl_charm"
	for k in Game.EQUIP_SLOTS:
		var s := _slot({"kind": "equip", "key": k}, pos[k], equip_panel)
		s.ghost = Game.items[ghosts[k]].tex
	_label("R ride", Vector2(141, 45), 8, equip_panel).modulate = Color(1, 1, 1, 0.6)
	_label("Q hook", Vector2(140, 93), 8, equip_panel).modulate = Color(1, 1, 1, 0.6)
	var doll := Doll.new()
	doll.position = Vector2(37, 14)
	equip_panel.add_child(doll)
	_label("Accessories", Vector2(6, 126), 8, equip_panel).modulate = Color(0.55, 0.85, 1.0)
	_label("drag gear onto her", Vector2(44, 112), 8, equip_panel).modulate = Color(1, 1, 1, 0.45)
	stats_label = _label("", Vector2(8, 200), 8, equip_panel)


func _build_crafting() -> void:
	chest_panel = _panel(Rect2(6, 124, 292, 76))       # replaces the crafting panel while a chest is open
	chest_title = _label("Chest", Vector2(6, 2), 8, chest_panel)
	for i in 20:
		chest_slots.append(_slot({"kind": "chest", "key": i}, Vector2(6 + (i % 10) * STEP, 14 + (i / 10) * STEP), chest_panel))
	chest_panel.visible = false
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


func _build_guide() -> void:
	guide_panel = _panel(Rect2(292, 36, 164, 320))
	guide = Guide.new(self)
	guide.position = Vector2(2, 2)
	guide.size = guide_panel.size - Vector2(4, 4)
	guide_panel.add_child(guide)
	guide_tab = Button.new()                       # shown instead of the guide when it is hidden
	guide_tab.text = "Guide"
	guide_tab.add_theme_font_override("font", Game.font)
	guide_tab.add_theme_font_size_override("font_size", 8)
	guide_tab.position = Vector2(292, 36)
	guide_tab.size = Vector2(40, 14)
	guide_tab.focus_mode = Control.FOCUS_NONE
	guide_tab.visible = false
	guide_tab.pressed.connect(func(): set_guide_hidden(false))
	add_child(guide_tab)


func _build_book() -> void:
	var tex: Texture2D = load("res://assets/ui/fishapedia_icon.png")
	book = Control.new()
	book.position = Vector2(292, 5)
	book.size = Vector2(26, 26)
	book.mouse_filter = Control.MOUSE_FILTER_STOP
	book.draw.connect(func():
		var hov := book.get_global_rect().has_point(get_global_mouse_position())
		var bob := -1.0 if hov else 0.0
		book.draw_texture(tex, Vector2(1, 1 + bob), Color(1.25, 1.25, 1.25) if hov else Color.WHITE)
		if _book_flash > 0.0 and int(_book_flash * 4.0) % 2 == 0:
			book.draw_rect(Rect2(19, 0, 6, 6), Color(1.0, 0.84, 0.4))
			book.draw_string(Game.font, Vector2(20, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.2, 0.1, 0)))
	book.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			toggle_fishapedia(not fishapedia.visible)
			book.accept_event())
	book.mouse_entered.connect(func(): tip_text("Fishapedia  (B)\n%d%% of creatures encountered" % fishapedia.percent()))
	book.mouse_exited.connect(func(): tip_text(""))
	add_child(book)


func _build_pause() -> void:
	pause_overlay = Control.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	pause_overlay.z_index = 20
	pause_overlay.draw.connect(func():
		pause_overlay.draw_rect(Rect2(0, 0, 640, 360), Color(0.0, 0.02, 0.05, 0.6))
		var r := Rect2(220, 130, 200, 84)
		pause_overlay.draw_rect(r, PANEL_BG)
		pause_overlay.draw_rect(r, PANEL_BORDER, false, 1.0)
		var f := Game.font
		for ln in [["Paused", 16, 160.0, Color(0.6, 0.92, 1.0)], ["P  resume", 8, 182.0, Color(0.85, 0.94, 1.0)],
				["Esc  resume", 8, 194.0, Color(0.7, 0.8, 0.9, 0.8)]]:
			var w := f.get_string_size(ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1]).x
			pause_overlay.draw_string(f, Vector2(roundf(320 - w / 2.0), ln[2]), ln[0], HORIZONTAL_ALIGNMENT_LEFT, -1, ln[1], ln[3]))
	add_child(pause_overlay)


func _build_confirm() -> void:
	confirm_box = _panel(Rect2(190, 120, 260, 76))
	confirm_box.z_index = 15
	confirm_box.mouse_filter = Control.MOUSE_FILTER_STOP
	confirm_box.visible = false
	_confirm_label = _label("", Vector2(10, 8), 8, confirm_box)
	_confirm_label.size = Vector2(240, 36)
	_confirm_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for b in [["Yes  (Y)", 62.0, true], ["No  (N)", 146.0, false]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.add_theme_font_size_override("font_size", 8)
		btn.add_theme_font_override("font", Game.font)
		btn.position = Vector2(b[1], 48)
		btn.size = Vector2(52, 20)
		var yes: bool = b[2]
		btn.pressed.connect(func(): _answer(yes))
		confirm_box.add_child(btn)


## Ask a yes / no question; on_yes runs if the answer is yes (button, Y or Enter; N or Esc = no).
func confirm(text: String, on_yes: Callable) -> void:
	_confirm_label.text = text
	_confirm_yes = on_yes
	confirm_box.visible = true


func _answer(yes: bool) -> void:
	confirm_box.visible = false
	var f := _confirm_yes
	_confirm_yes = Callable()
	if yes and f.is_valid():
		f.call()


func set_paused(on: bool) -> void:
	paused = on
	get_tree().paused = on
	pause_overlay.visible = on
	pause_overlay.queue_redraw()
	if on:
		tip.visible = false


func toggle_fishapedia(on: bool) -> void:
	fishapedia.open(on)
	if on:
		_book_flash = 0.0
		tip.visible = false
		move_child(fishapedia, get_child_count() - 1)
		move_child(pause_overlay, get_child_count() - 1)


func _on_encounter(k: String) -> void:
	_book_flash = 4.0
	if Game.world and Game.world.player:
		Game.popup.emit(Game.world.player.global_position + Vector2(0, -22),
				"New: " + Fishapedia.display_name(k), Color(1.0, 0.84, 0.4))
	if fishapedia.visible:
		fishapedia.queue_redraw()


func _build_map() -> void:
	bigmap = Control.new()
	bigmap.set_anchors_preset(Control.PRESET_FULL_RECT)
	bigmap.mouse_filter = Control.MOUSE_FILTER_STOP
	bigmap.draw.connect(_draw_bigmap)
	bigmap.gui_input.connect(_bigmap_input)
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
	if not open and Game.chest != null:
		close_chest()
	var chest_on: bool = open and Game.chest != null
	chest_panel.visible = chest_on
	craft_panel.visible = open and not chest_on
	for i in chest_slots.size():
		chest_slots[i].visible = chest_on and i < Game.chest.size()
	guide_panel.visible = open and not guide_hidden
	guide_tab.visible = open and guide_hidden
	minimap.get_meta("panel").visible = not open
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
	station_label.text = "near Coral Shelf" if Game.has_station("coral_shelf") else "place a Coral Shelf for more"
	if inv_open:
		_layout_recipes()
	_update_craft_info()


func set_guide_hidden(h: bool) -> void:
	guide_hidden = h
	guide_panel.visible = inv_open and not h
	guide_tab.visible = inv_open and h
	tip.visible = false


func hover(s) -> void:
	_hovered = s
	if s == null:
		tip.visible = false
		return
	var st = s.stack()
	if st == null:
		tip.visible = false
		return
	var t := short(st.id)
	if s.ref.kind == "recipe":
		t += "\n" + _ingredients(Game.recipes[s.ref.key])
	tip_text(t)


func tip_text(t: String) -> void:
	if t == "":
		if _hovered == null:
			tip.visible = false
		return
	tip_label.text = t
	tip_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	tip_label.custom_minimum_size.x = 0
	if tip_label.get_minimum_size().x > TIP_W:          # long lines wrap instead of running off screen
		tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip_label.custom_minimum_size.x = TIP_W
	tip.visible = true
	tip.size = Vector2.ZERO
	tip.reset_size()


const TIP_W := 150.0


## Hover tooltip: name, class and one key line. The full text lives in the Crafting Guide.
func short(id: String) -> String:
	if id == "" or not Game.items.has(id):
		return ""
	var d: Dictionary = Game.items[id]
	var lines := ["%s  [%s]" % [d.display, d.get("class", "Material")]]
	var bits := []
	match d.type:
		"tool": bits.append("Power %.1f, tier %d" % [d.power, d.tier])
		"weapon":
			if d.has("range"):
				bits.append("%d dmg, reach %d" % [d.damage, int(d.range)])
			else:
				bits.append("%d dmg" % int(d.damage))
		"throwable": bits.append("%d dmg, thrown" % int(d.get("damage", 0)))
		"consumable":
			if d.has("heal"):
				bits.append("Heals %d" % int(d.heal))
		"mount": bits.append("R to ride")
		"hook": bits.append("Q to fire")
		"utility": bits.append("Teleports you home" if d.get("use") == "home" else "Lures creatures")
	for k in ["defense", "regen"]:
		if d.has(k):
			bits.append("+%s %s" % [str(d[k]), k])
	if d.has("speed"):
		bits.append("+%d%% speed" % int(d.speed))
	if d.has("dash_range"):
		bits.append("+%d%% dash" % int(d.dash_range))
	if d.has("dash_recharge"):
		bits.append("+%d%% dash recharge" % int(d.dash_recharge))
	if d.has("knockback_resist"):
		bits.append("-%d%% knockback" % int(d.knockback_resist))
	if d.has("mining_speed"):
		bits.append("+%d%% mining speed" % int(d.mining_speed))
	if d.has("mining_range"):
		bits.append("+%d%% mining range" % int(d.mining_range))
	if d.has("light_bonus"):
		bits.append("+%d%% light" % int(d.light_bonus))
	if d.has("scanner"):
		bits.append("shows creatures within %d tiles" % int(d.scanner))
	if d.get("curse", false):
		bits.append("half life, half aggro, glow")
	if d.has("ally"):
		bits.append("ghost fish ally")
	if d.has("chest"):
		bits.append("holds %d" % int(d.chest))
	if not bits.is_empty():
		lines.append(", ".join(bits))
	if Guide.recipe_for(id).is_empty() and d.has("source") and d.type in ["material", "block"]:
		lines.append("Found: " + str(d.source))
	return "\n".join(lines)


func describe(id: String) -> String:
	if id == "" or not Game.items.has(id):
		return ""
	var d: Dictionary = Game.items[id]
	var lines := [d.display, "[%s]" % d.get("class", "Material")]
	match d.type:
		"tool": lines.append("Mining power %.1f  (x%.1f in sand)  tier %d" % [d.power, d.soft_bonus, d.tier])
		"weapon":
			if d.has("range"):
				lines.append("%d damage   reach %d   %.2fs" % [d.damage, int(d.range), d.cooldown])
			else:
				lines.append("%d damage" % int(d.damage))
		"armor": lines.append("Armour (%s)" % d.slot)
		"accessory": lines.append("Accessory")
		"block": lines.append("Block - can be placed")
		"wall": lines.append("Wall - can be placed")
		"furniture": lines.append("Station - can be placed" if d.get("station", false) else "Furniture - can be placed")
		"rope": lines.append("Rope - can be placed and climbed")
		"material": lines.append("Crafting material")
		"consumable":
			if d.has("heal"):
				lines.append("Heals %d" % int(d.heal))
			if d.has("buff"):
				lines.append("%s for %ds" % [Game.BUFFS[d.buff].name, int(d.get("buff_time", 30))])
		"mount": lines.append("Mount - equip it, then R to ride")
		"hook": lines.append("Hook - %d tile reach, Q fires it toward the cursor" % int(d.get("range", 10)))
		"light": lines.append("Light - can be placed")
		"utility": lines.append("Use: teleports you home" if d.get("use") == "home" else "Hold it to lure creatures (Dark Lure)")
	for k in ["defense", "regen"]:
		if d.has(k):
			lines.append("+%s %s" % [str(d[k]), k])
	if d.has("speed"):
		lines.append("+%d%% swim speed" % int(d.speed))
	if d.has("dash_range"):
		lines.append("+%d%% dash distance" % int(d.dash_range))
	if d.has("dash_recharge"):
		lines.append("Dash recharges %d%% faster" % int(d.dash_recharge))
	if d.type == "consumable" and d.has("sick_time") and not d.has("buff"):
		lines.append("Seasick for %ds" % int(d.sick_time))
	lines.append(d.desc)
	if Guide.recipe_for(id).is_empty() and d.has("source"):
		lines.append("Found: " + str(d.source))
	if int(d.stack) > 1:
		lines.append("Max stack %d" % int(d.stack))
	return "\n".join(lines)


func _ingredients(r: Dictionary) -> String:
	var parts := []
	for ing in r.inputs:
		var have := Game.count_item(ing[0])
		parts.append("%s %d/%d" % [Game.items[ing[0]].display, have, int(ing[1])])
	var s := "Needs: " + ", ".join(parts)
	if r.get("station", "") != "":
		s += "\nAt " + Game.items[r.station].display + ("" if Game.has_station(r.station) else " (not near)")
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


func focus_item(id: String, show := true) -> void:
	focus_id = id
	if show and guide:
		guide.show_item(id)
	_layout_recipes()
	_refresh()


func select_recipe(i: int) -> void:
	recipe_sel = i
	guide.show_item(Game.recipes[i].output)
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


## Open a chest's storage (right-click it in the world): shows it in place of crafting.
func open_chest(storage: Array, cell: Vector2i, title: String) -> void:
	Game.chest = storage
	Game.chest_cell = cell
	chest_title.text = "%s  (%d slots)   shift-click moves items" % [title, storage.size()]
	_set_inv(true)


func close_chest() -> void:
	Game.chest = null
	Game.chest_cell = Vector2i(-1, -1)
	if inv_open:
		_set_inv(true)


func _move_into(ref: Dictionary, kind: String, keys: Array) -> void:
	var s = Game.get_slot(ref)
	for i in keys:                 # merge first, then the first empty slot
		var t = Game.get_slot({"kind": kind, "key": i})
		if t != null and t.id == s.id and t.n < int(Game.items[s.id].stack):
			Game.move(ref, {"kind": kind, "key": i})
			if Game.get_slot(ref) == null:
				return
	for i in keys:
		if Game.get_slot({"kind": kind, "key": i}) == null:
			Game.move(ref, {"kind": kind, "key": i})
			return


func quick_move(ref: Dictionary) -> void:
	if Game.get_slot(ref) == null:
		return
	if ref.kind == "chest":
		_move_into(ref, "inv", range(Game.INV_SIZE))
		return
	if ref.kind == "inv" and Game.chest != null:
		_move_into(ref, "chest", range(Game.chest.size()))
		return
	if ref.kind != "inv":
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
	if ref.kind == "chest" or (ref.kind == "inv" and Game.chest != null):
		quick_move(ref)
		return
	if ref.kind == "equip":
		for i in Game.INV_SIZE:
			if Game.inv[i] == null:
				Game.move(ref, {"kind": "inv", "key": i})
				return
		return
	equip_slot(ref)


## Double-click or E on a slot: wear it (equipped gear comes back off into the bag).
## A taken slot is swapped; with every accessory slot full a random one is swapped out.
func equip_slot(ref: Dictionary) -> bool:
	var s = Game.get_slot(ref)
	if s == null:
		return false
	if ref.kind == "equip":
		for i in Game.INV_SIZE:
			if Game.inv[i] == null:
				Game.move(ref, {"kind": "inv", "key": i})
				return true
		return false
	var key := equip_key(Game.items[s.id])
	if key == "":
		return false
	Game.move(ref, {"kind": "equip", "key": key})
	return true


## Where an item goes when quick-equipped: its armour slot, the first free accessory slot
## (else acc1), or the mount / hook slot. "" = not equippable.
static func equip_key(d: Dictionary) -> String:
	match d.type:
		"armor": return d.slot
		"mount": return "mount"
		"hook": return "hook"
		"accessory":
			for i in range(1, 8):
				if Game.equip["acc%d" % i] == null:
					return "acc%d" % i
			return "acc%d" % randi_range(1, 7)
	return ""


# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause") or (paused and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE):
		set_paused(not paused)
		get_viewport().set_input_as_handled()
		return
	if paused:
		return
	if confirm_box.visible and e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_Y, KEY_ENTER, KEY_KP_ENTER]:
			_answer(true)
			get_viewport().set_input_as_handled()
			return
		if e.keycode in [KEY_N, KEY_ESCAPE]:
			_answer(false)
			get_viewport().set_input_as_handled()
			return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B:
		toggle_fishapedia(not fishapedia.visible)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and fishapedia.visible:
		toggle_fishapedia(false)
		get_viewport().set_input_as_handled()
	elif inv_open and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_E \
			and _hovered != null and is_instance_valid(_hovered) and "ref" in _hovered \
			and str(_hovered.ref.kind) in ["inv", "chest", "equip"] and equip_slot(_hovered.ref):
		get_viewport().set_input_as_handled()       # E over gear equips it instead of closing the bag
	elif e.is_action_pressed("inventory"):
		_set_inv(not inv_open)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"):
		toggle_map(not map_open)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and (inv_open or map_open):
		_set_inv(false)
		map_open = false
		bigmap.visible = false
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and Game.world and e.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD, KEY_MINUS, KEY_KP_SUBTRACT]:
		Game.world.step_zoom(1 if e.keycode in [KEY_EQUAL, KEY_PLUS, KEY_KP_ADD] else -1)   # view zoom
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and e.ctrl_pressed and Game.world and not map_open and not fishapedia.visible \
			and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		Game.world.step_zoom(1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_0 and e.keycode <= KEY_9:
		Game.select((e.keycode - KEY_1 + 10) % 10)
	elif e is InputEventMouseButton and e.pressed and not map_open and not fishapedia.visible:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Game.select(Game.selected + 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			Game.select(Game.selected - 1)


func toggle_inventory(open: bool) -> void:
	_set_inv(open)


func toggle_map(open: bool) -> void:
	map_open = open
	bigmap.visible = open
	if open:
		tip.visible = false
		move_child(bigmap, get_child_count() - 1)
		move_child(pause_overlay, get_child_count() - 1)
	if open and Game.world:
		var w = Game.world
		_map_k = minf(1.75, 600.0 / w.W) if w.W <= 400 else 1.0
		_map_c = w.player.global_position / w.TILE


## Big map: drag to pan, wheel to zoom (the full world is wider than the screen).
func _bigmap_input(e: InputEvent) -> void:
	var w = Game.world
	if w == null:
		return
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_map_c -= e.relative / _map_k
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			_map_k = minf(_map_k * 1.25, 3.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_map_k = maxf(_map_k / 1.25, 600.0 / w.W)
	_map_c.x = clampf(_map_c.x, 0.0, w.W)
	_map_c.y = clampf(_map_c.y, 0.0, w.H)


## Biome title card when a test world is generated (F1 reef / F2 kelp forest).
var _banner: Label


func _show_biome(title: String, keys := true) -> void:
	if _banner:
		_banner.queue_free()
	_banner = Label.new()
	_banner.text = title + ("\nF6 full world  F1-F5 test biomes  F8 new seed" if keys else "")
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
	Game.ui_blocking = map_open or fishapedia.visible or paused or confirm_box.visible or get_viewport().gui_is_dragging() or (h != null and h != view)
	if tip.visible:
		var p := get_global_mouse_position() + Vector2(10, 10)
		p.x = minf(p.x, 640.0 - tip.size.x - 2.0)
		p.y = minf(p.y, 360.0 - tip.size.y - 2.0)
		tip.position = p
	vignette.color.a = maxf(0.0, vignette.color.a - delta * 0.8)
	_tick_effects()
	scanner_ui.visible = not Game.scan.is_empty() and not inv_open and not map_open and not fishapedia.visible
	if scanner_ui.visible:
		scanner_ui.get_meta("view").queue_redraw()
	if _book_flash > 0.0:
		_book_flash = maxf(0.0, _book_flash - delta)
	book.queue_redraw()
	_tick_hearts(delta)
	for p in _popups:
		p[3] += delta
	_popups = _popups.filter(func(p): return p[3] < 1.4)
	fx.queue_redraw()
	_boss_t += delta
	boss_ui.queue_redraw()
	minimap.queue_redraw()
	if map_open:
		bigmap.queue_redraw()
	if Game.chest != null and Game.world:          # swam away from the open chest
		var cp := Vector2(Game.chest_cell) * 8.0 + Vector2(8, 0)
		if Game.world.player.global_position.distance_to(cp) > 64.0 or not Game.world.objects.has(Game.chest_cell):
			close_chest()
	if inv_open and Engine.get_process_frames() % 20 == 0:
		_refresh()       # station proximity / craftable state


# ------------------------------------------------------------------ view zoom
## Pixel-perfect zoom. The HUD is 640x360, shown at a whole-number scale S on screen. The
## world's viewport is shown at `ppx` screen pixels per world pixel - always a whole number,
## so every world pixel stays an even square: ppx = 2S is 100%, S is 50%, 4S is 200%, one
## screen pixel per step. Zooming out makes the viewport bigger (more world, same pixels).
var _zoom := 1.0                   # the chosen zoom (1 = 100%)


func _screen_scale() -> int:
	var ws := Vector2(DisplayServer.window_get_size())
	return maxi(1, int(minf(ws.x / 640.0, ws.y / 360.0)))


func step_zoom(dir: int) -> void:
	var sc := _screen_scale()
	var ppx := clampi(int(round(_zoom * 2 * sc)) + dir, sc, 4 * sc)
	_zoom = ppx / (2.0 * sc)
	_apply_zoom()
	var w = Game.world
	if w:
		Game.popup.emit(w.player.global_position + Vector2(0, -18), "Zoom %d%%" % int(round(_zoom * 100)), Color(0.8, 0.95, 1.0))


func _apply_zoom() -> void:
	if view == null:
		return
	var sc := _screen_scale()
	var ppx := clampi(int(round(_zoom * 2 * sc)), sc, 4 * sc)
	var k := float(ppx) / sc                                  # HUD pixels per world pixel
	var vp: SubViewport = view.get_child(0)
	view.stretch = false
	view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	vp.size = Vector2i(ceili(640.0 / k), ceili(360.0 / k))
	view.size = Vector2(vp.size)
	view.scale = Vector2(k, k)
	view.position = (((Vector2(640, 360) - Vector2(vp.size) * k) / 2.0) * sc).floor() / sc
	if Game.world:
		Game.world.view_k = k
		Game.world._paint_near()


# ------------------------------------------------------------------ boss
## A boss fight: its name pulses in large red letters across the screen for a few seconds,
## and a thin health bar with the name stays at the top until the fight ends.
var boss_ui: Control
var _boss_t := 99.0
const BOSS_TITLE := 4.5            # seconds the big title stays (then fades over 1 s)


func _draw_boss() -> void:
	if Game.boss.is_empty():
		return
	var f := Game.font
	var title: String = Game.boss.name
	if _boss_t < BOSS_TITLE + 1.0:
		var a := clampf(_boss_t * 3.0, 0.0, 1.0) * clampf(BOSS_TITLE + 1.0 - _boss_t, 0.0, 1.0)
		var pulse := 0.5 + 0.5 * sin(_boss_t * TAU * 1.4)
		var col := Color(0.75, 0.04, 0.06).lerp(Color(1.0, 0.25, 0.2), pulse)
		var w := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		boss_ui.draw_set_transform(Vector2(320 - w, 112), 0.0, Vector2(2, 2))   # 16 px font at 2x: stays crisp
		for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
			boss_ui.draw_string(f, o * 0.5, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.12, 0, 0, a))
		boss_ui.draw_string(f, Vector2.ZERO, title, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(col, a))
		boss_ui.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var bw := 240.0                                          # the thin health bar
	var r := Rect2(320 - bw / 2, 48, bw, 3)
	var k: float = Game.boss.hp / maxf(1.0, Game.boss.max)
	boss_ui.draw_rect(r.grow(1), Color(0.05, 0.02, 0.04, 0.85))
	boss_ui.draw_rect(Rect2(r.position, Vector2(r.size.x * k, r.size.y)), Color(0.85, 0.1, 0.12))
	boss_ui.draw_rect(Rect2(r.position, Vector2(r.size.x * k, 1)), Color(1.0, 0.45, 0.4))
	var nw := f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	boss_ui.draw_string(f, Vector2(320 - nw / 2, 45), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.55, 0.5))


# ------------------------------------------------------------------ drawing
func _world_to_ui(p: Vector2) -> Vector2:
	var w = Game.world
	return (p - w.cam.get_screen_center_position()) * w.view_k * w.cam.zoom + Vector2(320, 180)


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
	bigmap.draw_rect(Rect2(Vector2.ZERO, Vector2(640, 360)), Color(0, 0.01, 0.03, 1.0))
	if w == null:
		return
	var K := _map_k
	var sz: Vector2 = Vector2(w.W, w.H) * K
	var origin := (Vector2(320, 190) - _map_c * K).round()
	if sz.x <= 620.0:
		origin.x = roundf((640.0 - sz.x) / 2.0)
	if sz.y <= 300.0:
		origin.y = roundf((380.0 - sz.y) / 2.0)
	bigmap.draw_texture_rect(w.explore.texture, Rect2(origin, sz), false)
	bigmap.draw_rect(Rect2(origin - Vector2(1, 1), sz + Vector2(2, 2)), PANEL_BORDER, false, 1.0)
	_draw_markers(bigmap, origin, K, true)
	var f := Game.font
	bigmap.draw_rect(Rect2(0, 0, 640, 34), Color(0, 0.01, 0.03))
	bigmap.draw_rect(Rect2(0, 342, 640, 18), Color(0, 0.01, 0.03))
	bigmap.draw_string(f, Vector2(8, 12), "World map", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.8, 0.95, 1))
	var help := "M close   drag pan   wheel zoom"
	bigmap.draw_string(f, Vector2(632 - f.get_string_size(help, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x, 12), help,
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.75, 0.85))
	if w.full:                               # biome names in a strip, kept fully on screen
		for i in w.LAYOUT.size():
			var b: String = w.LAYOUT[i]
			var nm: String = Fishapedia.BIOME_NAME.get(b, b)
			var x0: float = origin.x + i * w.CHUNK * K
			var x1: float = x0 + w.CHUNK * K
			if x1 < 4.0 or x0 > 636.0:
				continue
			var tw := f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
			var cx := clampf((maxf(x0, 0.0) + minf(x1, 640.0)) / 2.0, 6.0 + tw / 2.0, 634.0 - tw / 2.0)
			bigmap.draw_string(f, Vector2(roundf(cx - tw / 2.0), 28), nm, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
					Color(0.85, 0.95, 1.0, 0.9))
	bigmap.draw_string(f, Vector2(10, 353), "@ you      # Tide Beacon (home)",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.85, 0.95, 0.8))
