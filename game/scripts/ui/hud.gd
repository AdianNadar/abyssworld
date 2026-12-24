extends Control
## HUD at 640x360 (UI pixels = 2x the world's 320x180 pixels).
## Hotbar (1-0 / wheel), life hearts, minimap, status effects, inventory + equipment + crafting
## + Crafting Guide (I/Tab/E), Fishapedia (book button / B), full map (M), pause (P), tooltips,
## floating damage/pickup text. Runs while the game is paused.

const Slot = preload("res://scripts/ui/slot.gd")
const Doll = preload("res://scripts/ui/doll.gd")
const Guide = preload("res://scripts/ui/guide.gd")
const Fishapedia = preload("res://scripts/ui/fishapedia.gd")
const GodPanel = preload("res://scripts/ui/god_panel.gd")
const TouchControls = preload("res://scripts/ui/touch_controls.gd")
const ControlsPanel = preload("res://scripts/ui/controls_panel.gd")
const BUFF_TEX := {"toxic": "buff_toxic", "regenerating": "buff_regenerating", "dashy": "buff_dashy", "tide_flow": "buff_tide_flow", "sucked": "debuff_sucked", "anti_icing": "buff_anti_icing", "juiced": "buff_juiced", "finned": "buff_finned", "seasick": "debuff_seasick", "dark_lure": "debuff_dark_lure",
	"snacked": "buff_snacked", "scalding": "debuff_scalding", "burned": "debuff_burned", "vaporising": "debuff_vaporising", "stung": "debuff_stung", "guarded": "buff_guarded", "angel_sting": "debuff_angel_sting",
	"venom": "debuff_venom", "glowing": "buff_glowing", "evil_bind": "debuff_evil_bind", "inked": "debuff_inked",
	"frenzy": "debuff_frenzy", "burst": "debuff_burst", "jetting": "debuff_burst"}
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
var tide_ui: Control          # Tidal Charge orbs under the hearts
var _tide_tex: Array = []     # tide_0 .. tide_5
var minimap: Control
var bigmap: Control
var equip_panel: Panel
var stats_label: Label
var craft_panel: Panel
var chest_panel: Panel
var chest_title: Label
var chest_slots: Array = []
var craft_btn: Control         # drawn "Craft" button under the recipe rows
var _craft_ok := false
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
var _deep_prev := 0          # whole purple (Vital) hearts last frame
var view: SubViewportContainer
var _chill_tex: Texture2D
var scanner_ui: Control       # Fish Scanner readout (under the minimap)
var dps_ui: Control           # DPS Meter readout (under the scanner)
var depth_ui: Control         # Depth Gauge readout (under the DPS meter)
var swim_ui: Control          # Swimometer readout (under the Depth Gauge)
var _swim_last := Vector2.INF
var _swim_v := 0.0            # smoothed speed, px/s
const ZONE_NAMES := {"reef": "Beginner Reef", "kelp": "Kelp Forest", "rocky": "Rocky Reef", "arctic": "Arctic Waters",
	"wrecks": "The Wrecks", "dark": "Dark Caverns"}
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
var settings_btn: Control      # gear button beside the Fishapedia
var god_btn: Control           # god mode star (left of the Fishapedia), opens god_panel
var god_panel: Control = null
var _god_row: Button
var _potion_hint: Label        # "H use" under the Potion slot (keyboard only)
var _key_hints: Array = []     # "R ride" / "Q hook" in the equipment (keyboard only)
var settings: Panel            # the settings menu (pauses the game)
var settings_open := false
var clock_ui: Panel            # Pocket Watch readout under the minimap
var touch_ui: Control          # on-screen touch controls (ui/touch_controls.gd), when Touch.active()
var left_box: Control         # hotbar, bag, chest and crafting (scaled up by ui_k on touch)
var ui_k := 1.0               # touch: the bag / crafting / equipment / guide are drawn this much bigger
var swiped := false           # the current press dragged over the recipe rows (so it doesn't pick one)
var _swipe = null             # y where the recipe swipe last stepped, while it lasts
var map_view: Control
var dialogue: Panel           # NPC talk box (open_dialogue), bottom centre
var _dlg_name: Label
var _dlg_text: Label
var _dlg_npc: Node2D = null
var chat_log: Control         # game messages (Game.message), bottom left, fading
var _chat: Array = []         # [text, colour, age]
var _map_k := 1.0
var _map_c := Vector2.ZERO    # map centre, in tiles


func _ready() -> void:
	view = get_node("../../View")
	# Any screen shape (phones 16:9 .. 20:9, tablets 4:3): the stretch mode "expand" makes the UI
	# wider or taller than 640x360. The HUD keeps its 640x360 design in a box centred across the
	# top (clear of notches on wide phones); the world view and touch controls use the whole screen.
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	size = Vector2(640, 360)
	get_tree().root.size_changed.connect(_apply_zoom)        # fullscreen / resize: keep pixels whole
	_apply_zoom.call_deferred()
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Theme.new()
	theme.default_font = Game.font
	theme.default_font_size = 8
	for k in ["full", "empty", "deep"]:
		_heart_tex[k] = load("res://assets/ui/heart_%s.png" % k)
	for k in 6:
		_tide_tex.append(load("res://assets/ui/tide_%d.png" % k))
	left_box = Control.new()
	left_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_box.size = Vector2(320, 250)
	add_child(left_box)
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
	new_ui = Control.new()                         # "New! X": first time an item is picked up
	new_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	new_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	new_ui.draw.connect(_draw_new)
	add_child(new_ui)
	Game.new_item.connect(_on_new_item)
	Game.boss_started.connect(func(): _boss_t = 0.0)
	vignette = ColorRect.new()
	vignette.color = Color(0.8, 0.05, 0.1, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(vignette)
	move_child(vignette, 0)
	_build_effects()
	_build_scanner()
	_build_dps()
	_build_depth()
	_build_swim()
	_build_book()
	fishapedia = Fishapedia.new(self)
	add_child(fishapedia)
	_build_pause()
	touch_ui = TouchControls.new(self)          # full screen, outside the 640x360 HUD box
	get_parent().add_child.call_deferred(touch_ui)
	_build_settings()
	_build_clock()
	_build_confirm()
	_build_dialogue()
	_build_chat()
	Game.encountered.connect(_on_encounter)
	Game.biome_loaded.connect(_show_biome)
	Game.biome_entered.connect(func(t: String): _show_biome(t, false))
	Game.inventory_changed.connect(_refresh)
	Game.selected_changed.connect(_refresh)
	Game.stats_changed.connect(_refresh)
	Game.stats_changed.connect(_apply_zoom)          # Rusty Goggles on/off: re-clamp the zoom
	Game.life_changed.connect(func(): hearts.queue_redraw(); _update_life())
	Game.popup.connect(func(p, t, c): _popups.append([p, t, c, 0.0]))
	Game.hurt.connect(func(): vignette.color.a = 0.28)
	Touch.changed.connect(_apply_zoom)               # touch on / off: the mobile layout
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
		var s := _slot({"kind": "inv", "key": i}, Vector2(6 + (i % 10) * STEP, 6 + (i / 10) * STEP), left_box)
		if i >= Game.HOTBAR:
			bag_slots.append(s)
	for i in 3:                                   # ammo slots (sand for the Sand Launcher), used first
		var a := _slot({"kind": "equip", "key": "ammo%d" % (i + 1)}, Vector2(6 + 10 * STEP + 4, 6 + i * STEP), left_box)
		a.ghost = Game.items["sand"].tex
		bag_slots.append(a)
	bag_slots.append(_slot({"kind": "trash", "key": 0}, Vector2(6 + 10 * STEP + 4, 6 + 3 * STEP), left_box))
	item_name = _label("", Vector2(8, 35), 8, left_box)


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
	hearts.z_index = 6                              # life is never covered by panels
	life_label.z_index = 6
	add_child(hearts)
	_shown_life = Game.life
	_heart_pop.resize(10)
	_heart_pop.fill(0.0)
	tide_ui = Control.new()
	tide_ui.position = Vector2(634 - w + 1, 31)
	tide_ui.size = Vector2(w, 13)
	tide_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tide_ui.draw.connect(_draw_tide)
	tide_ui.z_index = 6
	add_child(tide_ui)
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
		var txt := ("held" if k in ["dark_lure", "evil_bind"] else ("%d/s" % int(b.get("dps", info.get("dps", 0))))) if is_inf(t) else (("%d:%02d" % [int(t) / 60, int(t) % 60]) if t >= 60.0 else "%ds" % ceili(t))
		var fill := 1.0 if is_inf(t) else clampf(t / maxf(0.01, float(b.max)), 0.0, 1.0)
		_fx_list.append([_fx_tex.get(k, _chill_tex), txt, info.name, info.desc, info.good, fill])
	var c := Game.cold
	if c > 0.05:
		var stage := "Freezing" if c > 0.75 else ("Cold" if c > 0.4 else "Chilly")
		_fx_list.append([_chill_tex, stage, "Chilled (%s)" % stage,
				"-%d%% swim speed. Warm up away from icy water." % int(round(Game.cold_slow() * 100.0)), false, c])
	effects.visible = not _fx_list.is_empty() and not fishapedia.visible and not map_open and god_panel == null
	var ep := Vector2(8, craft_panel.position.y + craft_panel.size.y + 4) if inv_open \
			else (Vector2(40, 48) if Touch.active() else Vector2(8, 48))       # touch: beside the bag button
	effects.position = left_box.position + ep * ui_k
	effects.size.x = maxf(26.0, _fx_list.size() * 30.0)
	var sig := ""
	for e in _fx_list:
		sig += "%s|%d;" % [e[1], roundi(float(e[5]) * 18.0)]
	if sig != _fx_sig:                                # only when a time or a bar moves
		_fx_sig = sig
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


## Tidal Charge: one orb per 5 points (Game.TIDE_STEP) under the hearts. An orb holding k of its 5
## points uses shade tide_k (white = empty .. deep blue = full). While the tide refills the orbs
## pulse blue; a tidal weapon refused for want of tide makes them flash.
func _tick_tide() -> void:
	tide_ui.visible = hearts.visible and not inv_open
	var filling := Game.tide_filling()
	var sig := "%d/%d/%s/%s" % [floori(Game.tide + 0.001), Game.tide_top(), filling, Game.tide_short > 0.0]
	if tide_ui.visible and (filling or Game.tide_short > 0.0 or sig != tide_ui.get_meta("sig", "")):
		tide_ui.set_meta("sig", sig)
		tide_ui.queue_redraw()


func _draw_tide() -> void:
	var n := int(Game.tide_top() / Game.TIDE_STEP)
	var t := Time.get_ticks_msec() / 1000.0
	var pulse := 0.5 + 0.5 * sin(t * 5.0) if Game.tide_filling() else 0.0
	var flash := clampf(Game.tide_short / 0.5, 0.0, 1.0) * (0.5 + 0.5 * sin(t * 30.0))
	for i in n:
		var pts := clampf(Game.tide - i * Game.TIDE_STEP, 0.0, float(Game.TIDE_STEP))
		var k := clampi(floori(pts + 0.001), 0, 5)
		var pos := Vector2((i % 10) * HEART_STEP, (i / 10) * 10)   # past 10 orbs (titanium set) a second row
		tide_ui.draw_texture(_tide_tex[k], pos)
		if pulse > 0.0:
			if k < 5:                                  # refilling: the orbs pulse blue
				tide_ui.draw_texture(_tide_tex[5], pos, Color(1, 1, 1, 0.12 + 0.3 * pulse * (0.4 + 0.6 * pts / 5.0)))
			else:
				tide_ui.draw_texture(_tide_tex[5], pos, Color(1.6, 1.8, 2.0, 0.18 * pulse))
		if flash > 0.0:
			tide_ui.draw_texture(_tide_tex[0], pos, Color(1.4, 1.2, 1.2, 0.6 * flash))


func _tick_hearts(delta: float) -> void:
	_shown_life = lerpf(_shown_life, Game.life, 1.0 - exp(-6.0 * delta))
	if absf(_shown_life - Game.life) < 0.05:
		_shown_life = Game.life
	var full := int(floor(_shown_life / 10.0 + 0.001))
	if full > _full_prev:
		for i in range(_full_prev, mini(full, 10)):
			_heart_pop[i] = 1.0
	_full_prev = full
	var hb := int(Game.base_life() / 10.0)
	var deep := int(floor(maxf(0.0, _shown_life - Game.base_life()) / 10.0 + 0.001))
	if deep > _deep_prev:                             # a Vital heart filled up again: it pops too
		for j in range(_deep_prev, deep):
			if hb - 1 - j >= 0:
				_heart_pop[hb - 1 - j] = 1.0
	_deep_prev = deep
	var popping := false
	for i in 10:
		_heart_pop[i] = maxf(0.0, _heart_pop[i] - delta * 3.0)
		popping = popping or _heart_pop[i] > 0.0
	var partial := fmod(Game.life, 10.0) > 0.01 and Game.life < Game.max_life      # a refilling heart glows
	var moving := popping or partial or _shown_life != Game.life or Game.life < 30.0   # (< 30: the heartbeat)
	if moving or _heart_was:
		hearts.queue_redraw()
	_heart_was = moving


## Each heart = 10 life. A partly filled heart fills from the bottom up and fades in,
## glowing softly while it refills; it pops when it becomes whole. Low life = heartbeat.
## Vital Pearls: life above Game.base_life() is a second, purple layer over the base hearts,
## from the right end of the bar leftward (heart hb-1 first): 2 pearls = the last 2 hearts purple.
## Damage takes it first (the leftmost deep heart turns back to red first), then the normal hearts.
func _draw_hearts() -> void:
	var full_t: Texture2D = _heart_tex.full
	var deep_t: Texture2D = _heart_tex.deep
	var hb := int(Game.base_life() / 10.0)
	var bonus := maxf(0.0, _shown_life - Game.base_life())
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
		var j := hb - 1 - i                              # its place in the Vital layer (0 = rightmost)
		var fd := clampf((bonus - j * 10.0) / 10.0, 0.0, 1.0) if j >= 0 else 0.0
		if fd >= 1.0:
			hearts.draw_texture_rect(deep_t, r, false)
		elif fd > 0.0:                                   # part deep: the purple sinks as it drains
			var top := floorf(sz.y * (1.0 - fd))
			hearts.draw_texture_rect_region(deep_t, Rect2(r.position + Vector2(0, top), Vector2(sz.x, sz.y - top)),
					Rect2(0, top, sz.x, sz.y - top))
		if float(_heart_pop[i]) > 0.0:
			hearts.draw_texture_rect(deep_t if fd >= 1.0 else full_t, r, false, Color(2, 2, 2, _heart_pop[i] * 0.6))
	hearts.draw_set_transform(Vector2.ZERO)


## Fish Scanner readout under the minimap: creatures within its radius, hostile vs passive.
func _build_scanner() -> void:
	scanner_ui = _panel(Rect2(494, 134, 140, 30))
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


func _build_dps() -> void:
	dps_ui = _panel(Rect2(494, 134, 140, 16))
	dps_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = Vector2(140, 16)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_string(Game.font, Vector2(5, 11), "DPS Meter", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.9, 1.0))
		c.draw_string(Game.font, Vector2(72, 11), "%d dps" % int(round(Game.dps())), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(1.0, 0.85, 0.3)))
	dps_ui.add_child(c)
	dps_ui.set_meta("view", c)


func _build_depth() -> void:
	depth_ui = _panel(Rect2(494, 150, 140, 16))
	depth_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = Vector2(140, 16)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var w = Game.world
		if w == null or not is_instance_valid(w):
			return
		var p: Vector2 = w.player.global_position
		var z := str(w.zone_at(p))
		var under := z.ends_with(".under")
		var nm := str(ZONE_NAMES.get(z.get_slice(".", 0), z.capitalize()))
		c.draw_string(Game.font, Vector2(5, 11), "%d m" % int(maxf(0.0, p.y / w.TILE * 0.5)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.7, 0.9, 1.0))
		c.draw_string(Game.font, Vector2(42, 11), nm + (" (deep)" if under else ""), HORIZONTAL_ALIGNMENT_LEFT, 94, 8,
				Color(1.0, 0.85, 0.3)))
	depth_ui.add_child(c)
	depth_ui.set_meta("view", c)


## Swimometer: your speed in km/h (a block is half a metre), smoothed over about half a second.
func _build_swim() -> void:
	swim_ui = _panel(Rect2(494, 166, 140, 16))
	swim_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = Vector2(140, 16)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		c.draw_string(Game.font, Vector2(5, 11), "Swimometer", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.7, 0.9, 1.0))
		c.draw_string(Game.font, Vector2(76, 11), "%d km/h" % int(round(_swim_v / 16.0 * 3.6)), HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(1.0, 0.85, 0.3)))
	swim_ui.add_child(c)
	swim_ui.set_meta("view", c)


func _tick_swim(delta: float, slow: bool) -> void:
	var w = Game.world
	if w != null and is_instance_valid(w) and delta > 0.0:
		var p: Vector2 = w.player.global_position
		if _swim_last != Vector2.INF:
			var v := p.distance_to(_swim_last) / delta
			if v < 2000.0:                                 # (a warp is not a speed)
				_swim_v = lerpf(_swim_v, v, clampf(delta * 4.0, 0.0, 1.0))
		_swim_last = p
	swim_ui.visible = float(Game.stats().get("swimometer", 0.0)) > 0.0 and not inv_open and not map_open and not fishapedia.visible
	if swim_ui.visible:
		swim_ui.position.y = scanner_ui.position.y + (34.0 if scanner_ui.visible else 0.0) + (18.0 if dps_ui.visible else 0.0) \
				+ (18.0 if depth_ui.visible else 0.0)
		if slow:
			swim_ui.get_meta("view").queue_redraw()


## Minimap: a scroll under the hearts. Click / tap the map to open the world map; click the
## rod to roll it up out of the way (and again to unroll it). Remembered between sessions.
const MAP_H := 72.0          # (84 before the Tidal Charge row moved it 12 px down)
const MAP_Y := 52.0
var map_rod: Control
var _roll := 1.0                     # 1 = unrolled, 0 = rolled up


func _build_minimap() -> void:
	var p := _panel(Rect2(494, MAP_Y, 140, MAP_H))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.clip_contents = true
	minimap = Control.new()
	minimap.position = Vector2(2, 2)
	minimap.size = Vector2(136, MAP_H - 4)
	minimap.clip_contents = true
	minimap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	minimap.draw.connect(_draw_minimap)
	p.add_child(minimap)
	minimap.set_meta("panel", p)
	_roll = 0.0 if Touch.cfg.get("map_rolled", false) else 1.0
	map_rod = Control.new()                        # the whole scroll: rods roll / unroll, the map opens the world map
	map_rod.mouse_filter = Control.MOUSE_FILTER_STOP
	map_rod.draw.connect(_draw_rods)
	map_rod.gui_input.connect(_rod_input)
	map_rod.mouse_exited.connect(func(): tip_text(""))
	add_child(map_rod)
	_layout_minimap()


func _on_rod(y: float) -> bool:
	var rolled: bool = Touch.cfg.get("map_rolled", false)
	return rolled or y < 9.0 or y > map_rod.size.y - 10.0


func _rod_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		tip_text(("Unroll the minimap" if Touch.cfg.get("map_rolled", false) else "Roll up the minimap") \
				if _on_rod(e.position.y) else "Open the world map  (M)")
		map_rod.queue_redraw()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if _on_rod(e.position.y):
			roll_map(not Touch.cfg.get("map_rolled", false))
		else:
			toggle_map(true)
		map_rod.accept_event()


func roll_map(up: bool) -> void:
	Touch.cfg.map_rolled = up
	Touch.save()
	tip_text("")


## Minimap panel height and rods follow the roll (eased in _process).
func _layout_minimap() -> void:
	var p: Panel = minimap.get_meta("panel")
	var h := roundf(MAP_H * _roll)
	p.size.y = h
	p.visible = h >= 3.0 and not inv_open
	map_rod.position = Vector2(490, MAP_Y - 6.0)
	map_rod.size = Vector2(148, h + 10.0)
	map_rod.mouse_filter = Control.MOUSE_FILTER_STOP
	map_rod.visible = not inv_open
	map_rod.queue_redraw()


## Two wooden rods with brass caps: the top one stays put, the bottom one rolls up to it.
func _draw_rods() -> void:
	var mp := map_rod.get_local_mouse_position()
	var hov := Rect2(Vector2.ZERO, map_rod.size).has_point(mp) and _on_rod(mp.y) and not Touch.active()
	var hi := Color(1.0, 0.86, 0.5) if hov else Color(0.86, 0.68, 0.36)
	var by := map_rod.size.y - 7.0
	for y in ([0.0, by] if by > 4.0 else [0.0, 3.0]):
		map_rod.draw_rect(Rect2(3, y, 142, 6), Color(0.16, 0.08, 0.04))          # outline
		map_rod.draw_rect(Rect2(4, y + 1, 140, 4), Color(0.48, 0.28, 0.13))      # wood
		map_rod.draw_rect(Rect2(4, y + 1, 140, 1), Color(0.66, 0.42, 0.2))       # top light
		map_rod.draw_rect(Rect2(4, y + 4, 140, 1), Color(0.32, 0.17, 0.08))      # under shade
		for x in [0.0, 143.0]:                                                    # brass caps
			map_rod.draw_rect(Rect2(x, y - 1, 5, 8), Color(0.16, 0.08, 0.04))
			map_rod.draw_rect(Rect2(x + 1, y, 3, 6), hi)
			map_rod.draw_rect(Rect2(x + 1, y, 3, 1), Color(1.0, 0.95, 0.75))
	if by <= 4.0:                                                                  # rolled: a hint to unroll
		map_rod.draw_rect(Rect2(66, 8, 16, 2), hi)
		map_rod.draw_rect(Rect2(70, 10, 8, 2), hi)


## Equipment: armour (left), the doll, mount + hook (right, with their quick keys) and seven
## accessory slots underneath, then stats.
func _build_equipment() -> void:
	equip_panel = _panel(Rect2(460, 36, 174, 262))
	_label("Equipment", Vector2(6, 2), 8, equip_panel)
	var ghosts := {"head": "coral_helmet", "body": "coral_chestplate", "legs": "coral_tail",
			"mount": "dolphin_mount", "hook": "octo_arm", "pet": "tiny_glow", "potion": "fish_juice"}
	var pos := {"head": Vector2(6, 18), "body": Vector2(6, 50), "legs": Vector2(6, 82),
			"mount": Vector2(142, 18), "hook": Vector2(142, 66), "pet": Vector2(142, 104), "potion": Vector2(142, 210)}
	for i in 7:
		var row := 0 if i < 4 else 1
		var n := 4 if row == 0 else 3
		pos["acc%d" % (i + 1)] = Vector2((174 - (n * STEP - 2)) / 2 + (i - row * 4) * STEP, 140 + row * STEP)
		ghosts["acc%d" % (i + 1)] = "healing_necklace"
	for k in Game.EQUIP_SLOTS:
		if str(k).begins_with("ammo"):
			continue                              # (beside the bag: _build_hotbar_and_bag)
		var s := _slot({"kind": "equip", "key": k}, pos[k], equip_panel)
		s.ghost = Game.items[ghosts[k]].tex
	_key_hints = [_label("R ride", Vector2(141, 45), 8, equip_panel), _label("Q hook", Vector2(140, 93), 8, equip_panel)]
	for kl in _key_hints:
		kl.modulate = Color(1, 1, 1, 0.6)
	_label("Pet", Vector2(124, 113), 8, equip_panel).modulate = Color(1.0, 0.75, 0.85, 0.8)
	var doll := Doll.new()
	doll.position = Vector2(37, 14)
	equip_panel.add_child(doll)
	_label("Accessories", Vector2(6, 126), 8, equip_panel).modulate = Color(0.55, 0.85, 1.0)
	stats_label = _label("", Vector2(8, 200), 8, equip_panel)
	_label("Potion", Vector2(136, 198), 8, equip_panel).modulate = Color(1.0, 0.6, 0.6)
	_potion_hint = _label("H use", Vector2(140, 237), 8, equip_panel)
	_potion_hint.modulate = Color(1, 1, 1, 0.6)


func _build_crafting() -> void:
	chest_panel = _panel(Rect2(6, 124, 292, 76))       # replaces the crafting panel while a chest is open
	chest_panel.reparent(left_box, false)
	chest_title = _label("Chest", Vector2(6, 2), 8, chest_panel)
	var btn_r := [Rect2(168, 1, 38, 11), Rect2(211, 1, 36, 11), Rect2(252, 1, 36, 11)]   # 5 px apart
	_chest_btns = [_menu_button("Stack", btn_r[0], chest_panel), _menu_button("Dump", btn_r[1], chest_panel),
			_menu_button("Name", btn_r[2], chest_panel)]
	_chest_btns[0].pressed.connect(quick_stack)
	_chest_btns[1].pressed.connect(dump_to_chest)
	_chest_btns[2].pressed.connect(_name_chest)
	for b in _chest_btns:                         # no padding: a Button's minimum size would push it onto the slots
		for st in ["normal", "hover", "pressed"]:
			(b.get_theme_stylebox(st) as StyleBoxFlat).set_content_margin_all(0)
		b.custom_minimum_size = Vector2.ZERO
		b.clip_text = true
	for i in _chest_btns.size():                  # set again once the padding is gone: the first size
		_chest_btns[i].position = btn_r[i].position   # grew to fit the padded text, so they overlapped
		_chest_btns[i].size = Vector2(btn_r[i].size.x, 12)
	_chest_btns[0].tooltip_text = "Stack: items you carry that this chest already holds go into it (not the hotbar)"
	_chest_btns[1].tooltip_text = "Dump: everything in your bag goes into the chest (not the hotbar)"
	_chest_btns[2].tooltip_text = "Name this chest: the name shows when you swim by it"
	_build_namer()
	for i in 30:                                  # up to 30: the Iron Vault
		chest_slots.append(_slot({"kind": "chest", "key": i}, Vector2(6 + (i % 10) * STEP, CHEST_TOP + (i / 10) * STEP), chest_panel))
	chest_panel.visible = false
	craft_panel = _panel(Rect2(6, 124, 292 + CRAFT_BAR, 16 + CRAFT_ROWS * STEP + 18))
	craft_panel.reparent(left_box, false)
	_label("Crafting", Vector2(6, 2), 8, craft_panel)
	station_label = _label("", Vector2(70, 2), 8, craft_panel)
	for i in Game.recipes.size():
		recipe_slots.append(_slot({"kind": "recipe", "key": i}, Vector2.ZERO, craft_panel))
	_craft_empty = _label("Nothing to craft yet: gather materials\n(the Crafting Guide shows every recipe)", Vector2(8, 30), 8, craft_panel)
	_craft_empty.modulate = Color(0.7, 0.85, 1.0, 0.75)
	_craft_scroll = Control.new()                 # scroll strip: up / down arrows and a thumb
	_craft_scroll.position = Vector2(290, 16)
	_craft_scroll.size = Vector2(CRAFT_BAR - 2, CRAFT_ROWS * STEP - 2)
	_craft_scroll.mouse_filter = Control.MOUSE_FILTER_STOP
	_craft_scroll.draw.connect(_draw_craft_scroll)
	_craft_scroll.gui_input.connect(_craft_scroll_input)
	craft_panel.add_child(_craft_scroll)
	_layout_recipes()
	craft_btn = Control.new()                     # under the rows: the selected recipe's name + Craft
	craft_btn.position = Vector2(6, 16 + CRAFT_ROWS * STEP)
	craft_btn.size = Vector2(296, 14)
	craft_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	craft_btn.draw.connect(_draw_craft_btn)
	craft_btn.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion:
			craft_btn.queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT \
				and _craft_btn_rect().has_point(e.position):
			craft_selected()
			craft_btn.accept_event())
	craft_btn.mouse_exited.connect(func(): craft_btn.queue_redraw())
	craft_panel.add_child(craft_btn)


func _build_guide() -> void:
	guide_panel = _panel(Rect2(318, 36, 140, 320))
	guide = Guide.new(self)
	guide.position = Vector2(2, 2)
	guide.size = guide_panel.size - Vector2(4, 4)
	guide_panel.add_child(guide)
	guide_tab = Button.new()                       # shown instead of the guide when it is hidden
	guide_tab.text = "Crafting Guide  G"
	guide_tab.add_theme_font_override("font", Game.font)
	guide_tab.add_theme_font_size_override("font_size", 8)
	guide_tab.position = Vector2(322, 36)
	guide_tab.size = Vector2(112, 20)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.2, 0.36, 0.95)
	sb.border_color = Color(0.55, 0.85, 1.0)
	sb.set_border_width_all(1)
	guide_tab.add_theme_stylebox_override("normal", sb)
	var sbh := sb.duplicate()
	sbh.bg_color = Color(0.12, 0.32, 0.52, 1.0)
	sbh.border_color = Color(1.0, 0.84, 0.4)
	guide_tab.add_theme_stylebox_override("hover", sbh)
	guide_tab.add_theme_stylebox_override("pressed", sbh)
	guide_tab.add_theme_color_override("font_color", Color(0.9, 0.97, 1.0))
	guide_tab.add_theme_color_override("font_hover_color", Color(1.0, 0.9, 0.6))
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
	book.mouse_exited.connect(func(): tip_text(""); book.queue_redraw())
	book.mouse_entered.connect(book.queue_redraw)
	add_child(book)


## Gear button (top bar): pauses the game and opens the settings menu.
func _build_settings() -> void:
	var tex: Texture2D = load("res://assets/ui/settings_icon.png")
	settings_btn = Control.new()
	settings_btn.position = Vector2(320, 5)
	settings_btn.size = Vector2(26, 26)
	settings_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_btn.draw.connect(func():
		var hov := settings_btn.get_global_rect().has_point(get_global_mouse_position())
		settings_btn.draw_texture(tex, Vector2(1, 0 if hov else 1), Color(1.25, 1.25, 1.25) if hov else Color.WHITE))
	settings_btn.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			open_settings(not settings_open)
			settings_btn.accept_event())
	settings_btn.mouse_entered.connect(func(): tip_text("Settings  (Esc)\nPause, save and leave"))
	settings_btn.mouse_exited.connect(func(): tip_text(""); settings_btn.queue_redraw())
	settings_btn.mouse_entered.connect(settings_btn.queue_redraw)
	add_child(settings_btn)
	_build_god_btn()
	settings = _panel(Rect2(220, 2, 200, 356))
	settings.visible = false
	settings.z_index = 25
	settings.mouse_filter = Control.MOUSE_FILTER_STOP
	var t := _label("Settings", Vector2(0, 8), 16, settings)
	t.size = Vector2(200, 20)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label("Game paused", Vector2(0, 28), 8, settings)
	sub.size = Vector2(200, 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.7, 0.85, 1.0, 0.8)
	var y := 46.0
	var rows := [["Resume", open_settings.bind(false)], ["Controls", _open_controls]]
	if not OS.has_feature("mobile"):
		rows.append(["Fullscreen", _toggle_fullscreen])
	if Saves.active():
		rows.append(["Save & Leave", _leave])
	else:
		rows.append(["Main Menu", _to_menu])
	rows.append(["Frame Rate", _cycle_gfx.bind("fps", ["auto", "max", "60", "30"])])
	rows.append(["Effects", _cycle_gfx.bind("effects", ["high", "low"])])
	rows.append(["Glow Lights", _cycle_gfx.bind("lights", ["all", "fewer"])])
	rows.append(["Blood", _toggle_blood])
	rows.append(["HD Art", _toggle_hd])
	rows.append(["God Mode", _toggle_god_mode])
	rows.append(["Save & Quit" if Saves.active() else "Quit Game", Saves.quit_game])
	for r in rows:
		var b := _menu_button(str(r[0]), Rect2(30, y, 140, 22), settings)
		b.pressed.connect(r[1])
		if r[0] == "God Mode":
			_god_row = b
		if r[0] == "HD Art":
			_hd_row = b
		if r[0] == "Blood":
			_blood_row = b
		if r[0] in ["Frame Rate", "Effects", "Glow Lights"]:
			_gfx_rows[r[0]] = b
		y += 26.0
	_sync_gfx()
	_sync_god()
	_sync_hd()
	_sync_blood()
	pause_overlay.move_to_front()


## Graphics settings (Settings menu, saved with the controls): Frame Rate max / 60 / 30
## (Touch.apply_gfx), Effects high / low (low: no light rays or parallax; world.gd) and Glow
## Lights all / fewer (fewer: creatures don't glow; world.gd). HD Art off also helps phones.
var _gfx_rows := {}
const GFX_NAMES := {"auto": "Auto", "max": "Max", "60": "60", "30": "30", "high": "High", "low": "Low", "all": "All", "fewer": "Fewer"}


func _cycle_gfx(key: String, opts: Array) -> void:
	var i := opts.find(str(Touch.cfg.get(key, opts[0])))
	Touch.set_cfg(key, opts[(i + 1) % opts.size()])
	_sync_gfx()


func _sync_gfx() -> void:
	for nm in _gfx_rows:
		var key: String = {"Frame Rate": "fps", "Effects": "effects", "Glow Lights": "lights"}[nm]
		(_gfx_rows[nm] as Button).text = "%s: %s" % [nm, GFX_NAMES.get(str(Touch.cfg.get(key, "")), str(Touch.cfg.get(key, "")))]


## Settings > Blood (on by default): kills leave blood in the water, or a faint glow from ghosts and
## glowing creatures (world blood.gd); off turns both off.
var _blood_row: Button


func _toggle_blood() -> void:
	Touch.set_cfg("blood", not bool(Touch.cfg.get("blood", true)))
	_sync_blood()


func _sync_blood() -> void:
	if _blood_row:
		_blood_row.text = "Blood: " + ("On" if bool(Touch.cfg.get("blood", true)) else "Off")


## HD art (test): Settings > HD Art switches between the 2x art (res://assets_hd) and the
## classic art. Takes effect the next time the game starts.
var _hd_row: Button


func _hd_wanted() -> bool:
	return bool(Touch.cfg.get("hd_art", not OS.has_feature("mobile")))


func _toggle_hd() -> void:
	Touch.set_cfg("hd_art", not _hd_wanted())
	_sync_hd()


func _sync_hd() -> void:
	if _hd_row:
		var pending := _hd_wanted() != Game.hd()
		_hd_row.text = "HD Art: " + ("On" if _hd_wanted() else "Off") + (" (restart)" if pending else "")


## God mode (testing): no damage, and a star button beside the Fishapedia opens a searchable
## browser of every item (click one = take 1). Off again = normal play.
func _toggle_god_mode() -> void:
	Touch.set_cfg("god_mode", not Game.god())
	_sync_god()


func _sync_god() -> void:
	if _god_row:
		_god_row.text = "God Mode: " + ("On" if Game.god() else "Off")
		_god_row.add_theme_color_override("font_color", Color(1.0, 0.86, 0.4) if Game.god() else Color(0.85, 0.9, 1.0))
	god_btn.visible = Game.god()
	if not Game.god():
		toggle_god(false)
		Game.clock_speed = 1.0
		Game.spawn_rate = 1.0
		if _god_froze:
			Game.clock_frozen = false
			_god_froze = false
	_sync_time_btns()


## God mode time buttons (beside the star): the clock speed (x1 -> x2 -> x5 -> x20 -> x1) and
## stop / start the clock.
const CLOCK_SPEEDS := [1.0, 2.0, 5.0, 20.0]
var _time_btns: Array = []
var _god_froze := false


func _build_time_btns() -> void:
	_time_btns = [_menu_button("x1", Rect2(0, 0, 26, 12), self), _menu_button("Stop", Rect2(0, 0, 26, 12), self)]
	_time_btns[0].pressed.connect(func():
		var i := CLOCK_SPEEDS.find(Game.clock_speed)
		Game.clock_speed = CLOCK_SPEEDS[(i + 1) % CLOCK_SPEEDS.size()]
		_sync_time_btns())
	_time_btns[1].pressed.connect(func():
		Game.clock_frozen = not Game.clock_frozen
		_god_froze = Game.clock_frozen
		_sync_time_btns())
	_time_btns[0].tooltip_text = "God mode: clock speed"
	_time_btns[1].tooltip_text = "God mode: stop / start the clock"
	_sync_time_btns()


func _sync_time_btns() -> void:
	if _time_btns.is_empty():
		return
	_time_btns[0].text = "x%d" % int(Game.clock_speed)
	_time_btns[1].text = "Go" if Game.clock_frozen else "Stop"
	for b in _time_btns:
		b.visible = god_btn.visible


func _build_god_btn() -> void:
	god_btn = Control.new()
	god_btn.position = Vector2(264, 5)
	god_btn.size = Vector2(26, 26)
	god_btn.mouse_filter = Control.MOUSE_FILTER_STOP
	god_btn.draw.connect(func():
		var hov := god_panel != null or (not Touch.active() and god_btn.get_global_rect().has_point(get_global_mouse_position()))
		if Touch.active():                            # touch: a top-bar button like the bag / armour
			var r := Rect2(Vector2.ZERO, god_btn.size)
			god_btn.draw_rect(r, PANEL_BG)
			god_btn.draw_rect(r, Color(1.0, 0.84, 0.4) if god_panel != null else PANEL_BORDER, false, 1.0)
		var pts := PackedVector2Array()
		var ctr := Vector2(13, 13 if hov else 14)
		for i in 10:
			var a := -PI / 2.0 + i * PI / 5.0
			pts.append((ctr + Vector2(cos(a), sin(a)) * (11.0 if i % 2 == 0 else 4.6)).round())
		god_btn.draw_colored_polygon(pts, Color(1.0, 0.92, 0.5) if hov else Color(1.0, 0.8, 0.3))
		pts.append(pts[0])
		god_btn.draw_polyline(pts, Color(0.55, 0.32, 0.08), 1.0))
	god_btn.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			toggle_god(god_panel == null)
			god_btn.accept_event())
	god_btn.mouse_entered.connect(func():
		god_btn.queue_redraw()
		tip_text("God Mode items\nSearch and take any item"))
	god_btn.mouse_exited.connect(func():
		god_btn.queue_redraw()
		tip_text(""))
	add_child(god_btn)


## The god star sits in the bottom-left corner (desktop only; touch puts it in the top bar).
func _god_corner() -> bool:
	return god_btn.visible and not Touch.active()


func toggle_god(on: bool) -> void:
	if on and god_panel == null and Game.god():
		if inv_open:                               # one big panel at a time: everything else closes first
			_set_inv(false)
		if map_open:
			toggle_map(false)
		if fishapedia.visible:
			toggle_fishapedia(false)
		close_dialogue()
		god_panel = GodPanel.new(self)
		add_child(god_panel)
		if Touch.active():                         # phones: much bigger, centred on the screen
			var gk := minf(4.0 / 3.0, 352.0 / god_panel.size.y)
			god_panel.scale = Vector2(gk, gk)
			var sr := screen_rect()
			god_panel.position = (sr.get_center() - god_panel.size * gk / 2.0).round()
		god_btn.queue_redraw()
	elif not on and god_panel:
		if god_panel.search.has_focus():
			Game.input_locked = false
		god_panel.queue_free()
		god_panel = null
		tip_text("")
		god_btn.queue_redraw()


func _menu_button(text: String, r: Rect2, parent: Node) -> Button:
	var b := Button.new()
	b.text = text
	b.position = r.position
	b.size = r.size
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Game.font)
	b.add_theme_font_size_override("font_size", 8)
	for st in [["normal", Color(0.05, 0.14, 0.26)], ["hover", Color(0.1, 0.28, 0.42)], ["pressed", Color(0.03, 0.08, 0.16)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = st[1]
		sb.border_color = PANEL_BORDER if st[0] != "hover" else Color(0.6, 0.95, 1.0)
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(2)
		b.add_theme_stylebox_override(st[0], sb)
	b.add_theme_color_override("font_hover_color", Color(0.85, 1.0, 1.0))
	parent.add_child(b)
	return b


var controls: Panel = null


func _open_controls() -> void:
	settings.visible = false
	controls = ControlsPanel.new(_close_controls, start_edit_layout)
	controls.position = Vector2(170, 7)
	controls.z_index = 26
	add_child(controls)


func _close_controls() -> void:
	if controls:
		controls.queue_free()
		controls = null
	settings.visible = settings_open


## Edit Layout: the settings stay paused; the touch controls show over the game to be dragged.
func start_edit_layout() -> void:
	if controls:
		controls.visible = false
	Touch.editing = true
	if touch_ui:
		touch_ui.relayout()


func end_edit_layout() -> void:
	Touch.editing = false
	if controls:
		controls.visible = true


## A screen point (UI coordinates) in the world (the world view is scaled and centred).
func ui_to_world(p: Vector2) -> Vector2:
	var vp: SubViewport = view.get_child(0)
	return vp.canvas_transform.affine_inverse() * ((p - view.position) / view.scale.x)


## The HUD control that would take a touch at screen point p (null: the world is there).
func ui_at(p: Vector2) -> Control:
	return _ui_at(self, p)


func _ui_at(n: Node, p: Vector2) -> Control:
	for i in range(n.get_child_count() - 1, -1, -1):
		var c := n.get_child(i)
		if c is Control and (c as Control).visible:
			var hit := _ui_at(c, p)
			if hit:
				return hit
			if (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP and (c as Control).get_global_rect().has_point(p):
				return c
	return null


func _toggle_fullscreen() -> void:
	var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _leave() -> void:
	settings.visible = false
	Saves.leave()


func _to_menu() -> void:
	get_tree().paused = false
	Game.world = null
	get_tree().change_scene_to_file(Saves.MENU)


func open_settings(on: bool) -> void:
	if not on and Touch.editing:
		end_edit_layout()
		return
	if not on and controls:
		_close_controls()
		return
	if on and _busy():
		return                                     # the Fishapedia / god browser first (Esc / tap off closes them)
	if on:                                         # settings take the whole screen: every other panel closes
		close_dialogue()
		if inv_open:
			_set_inv(false)                        # (also closes an open chest)
		if map_open:
			toggle_map(false)
		toggle_god(false)
		if fishapedia.visible:
			toggle_fishapedia(false)
		if confirm_box.visible:
			_answer(false)                         # a yes / no question counts as no (it is asked again next time)
	settings_open = on
	settings.visible = on
	get_tree().paused = on or paused
	if on:
		tip.visible = false
		settings.move_to_front()


## Pocket Watch: the world's time of day, shown while you carry it.
func _build_clock() -> void:
	clock_ui = _panel(Rect2(6, 338, 76, 16))
	clock_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := Control.new()
	c.size = Vector2(76, 16)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = Game.items["pocket_watch"].tex
	c.draw.connect(func():
		c.draw_texture(tex, Vector2(3, 2))
		c.draw_string(Game.font, Vector2(20, 11), Game.clock_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.88, 0.55)))
	clock_ui.add_child(c)
	clock_ui.set_meta("view", c)


func _build_pause() -> void:
	pause_overlay = Control.new()
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.visible = false
	pause_overlay.z_index = 20
	pause_overlay.draw.connect(func():
		pause_overlay.draw_rect(screen_rect(), Color(0.0, 0.02, 0.05, 0.6))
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


# ------------------------------------------------------------------ NPC dialogue + message log
func _build_dialogue() -> void:
	dialogue = _panel(Rect2(170, 262, 300, 66))
	dialogue.z_index = 14
	dialogue.mouse_filter = Control.MOUSE_FILTER_STOP
	dialogue.visible = false
	_dlg_name = _label("", Vector2(8, 4), 8, dialogue)
	_dlg_name.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_dlg_text = _label("", Vector2(8, 16), 8, dialogue)
	_dlg_text.size = Vector2(DLG_W - 16, 10)
	_dlg_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dlg_bar = Control.new()                       # two small drawn buttons, bottom right inside the box
	_dlg_bar.size = Vector2(DLG_BTN * 2 + 4, 13)
	_dlg_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_dlg_bar.draw.connect(_draw_dlg_buttons)
	_dlg_bar.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseMotion:
			_dlg_bar.queue_redraw()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			if e.position.x < DLG_BTN:
				_talk()
			elif e.position.x >= DLG_BTN + 4:
				close_dialogue()
			_dlg_bar.accept_event())
	_dlg_bar.mouse_exited.connect(func(): _dlg_bar.queue_redraw())
	dialogue.add_child(_dlg_bar)
	_layout_dialogue()


const DLG_W := 300.0
const DLG_TOUCH_K := 1.5
const DLG_BTN := 40.0
const DLG_BOTTOM := 328.0                          # the box grows upwards from here
var _dlg_bar: Control


func _draw_dlg_buttons() -> void:
	var mp := _dlg_bar.get_local_mouse_position()
	var f := Game.font
	for i in 2:
		var r := Rect2(i * (DLG_BTN + 4), 0, DLG_BTN, 13)
		var hov := r.has_point(mp) and not Touch.active()
		_dlg_bar.draw_rect(r, Color(0.1, 0.28, 0.42) if hov else Color(0.05, 0.14, 0.26))
		_dlg_bar.draw_rect(r, Color(0.6, 0.95, 1.0) if hov else PANEL_BORDER, false, 1.0)
		var t := "Chat" if i == 0 else "Close"
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
		_dlg_bar.draw_string(f, Vector2(roundf(r.get_center().x - w / 2.0), 10), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
				Color(0.85, 1.0, 1.0) if hov else Color(0.85, 0.9, 1.0))


## Size the talk box to its text (wrapped lines), the button strip always inside at the bottom.
func _layout_dialogue() -> void:
	var lines := maxi(1, _dlg_text.get_line_count())
	var th := lines * float(_dlg_text.get_line_height())
	_dlg_text.size = Vector2(DLG_W - 16, th)
	var bar_y := roundf(16.0 + th + 3.0)
	_dlg_bar.position = Vector2(DLG_W - 6.0 - _dlg_bar.size.x, bar_y)
	dialogue.size = Vector2(DLG_W, bar_y + 13.0 + 5.0)
	var k := DLG_TOUCH_K if Touch.active() else 1.0  # touch: 50% bigger so it reads on a phone
	dialogue.scale = Vector2(k, k)
	dialogue.position = Vector2(roundf(320.0 - DLG_W * k / 2.0), roundf(DLG_BOTTOM - dialogue.size.y * k))


## Talk to an NPC (merfolk_boy.gd): his name and a random line; Chat = another line.
func open_dialogue(n: Node2D) -> void:
	if _busy():
		return
	_dlg_npc = n
	n.talking = true
	_dlg_name.text = "%s  (%s)" % [n.npc_name, str(n.def.get("title", "NPC"))]
	_talk()
	dialogue.visible = true


func _talk() -> void:
	if _dlg_npc and is_instance_valid(_dlg_npc):
		_dlg_text.text = _dlg_npc.next_line()
		_layout_dialogue()


func close_dialogue() -> void:
	dialogue.visible = false
	if _dlg_npc and is_instance_valid(_dlg_npc):
		_dlg_npc.talking = false
	_dlg_npc = null


func _build_chat() -> void:
	chat_log = Control.new()
	chat_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chat_log.set_anchors_preset(Control.PRESET_FULL_RECT)
	chat_log.draw.connect(_draw_chat)
	add_child(chat_log)
	Game.chat.connect(func(t: String, c: Color):
		_chat.append([t, c, 0.0])
		if _chat.size() > 6:
			_chat.pop_front())


const CHAT_LIFE := 10.0


func _draw_chat() -> void:
	var sr := screen_rect()
	var y := sr.end.y - (34.0 if clock_ui.visible or _god_corner() else 12.0)
	var x := sr.position.x + 6.0
	if Touch.active() and touch_ui:                   # touch: beside the stick / buttons in the bottom-left
		x = maxf(x, touch_ui.left_clear_x() - position.x)
		y = sr.end.y - 26.0                          # (clear of the zoom slider along the bottom)
	var f := Game.font
	for i in range(_chat.size() - 1, -1, -1):          # newest at the bottom
		var m: Array = _chat[i]
		var c: Color = m[1]
		c.a = clampf((CHAT_LIFE - float(m[2])) / 1.5, 0.0, 1.0)
		var p := Vector2(x, y).round()
		chat_log.draw_string(f, p + Vector2(1, 1), touch_words(m[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, c.a * 0.8))
		chat_log.draw_string(f, p, touch_words(m[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, c)
		y -= 11.0


## Ask a yes / no question; on_yes runs if the answer is yes (button, Y or Enter; N or Esc = no).
func confirm(text: String, on_yes: Callable) -> void:
	_confirm_label.text = text
	_confirm_yes = on_yes
	for b in confirm_box.get_children():            # touch: no keyboard hints on the buttons
		if b is Button:
			var yes_btn: bool = b.position.x < 100.0
			b.text = ("Yes" if yes_btn else "No") if Touch.active() else ("Yes  (Y)" if yes_btn else "No  (N)")
	confirm_box.visible = true


func _answer(yes: bool) -> void:
	confirm_box.visible = false
	var f := _confirm_yes
	_confirm_yes = Callable()
	if yes and f.is_valid():
		f.call()


func set_paused(on: bool) -> void:
	paused = on
	get_tree().paused = on or settings_open
	pause_overlay.visible = on
	pause_overlay.queue_redraw()
	if on:
		tip.visible = false


func toggle_fishapedia(on: bool) -> void:
	if on and god_panel != null:
		return
	if on:                                         # it stands alone: the bag, map and talk box close
		if inv_open:
			_set_inv(false)
		if map_open:
			toggle_map(false)
		close_dialogue()
	fishapedia.open(on)
	hearts.visible = not on                        # no life bar over the book
	life_label.visible = not on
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
	map_view = Control.new()                       # the map itself, clipped to its frame
	map_view.clip_contents = true
	map_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_view.draw.connect(_draw_map_view)
	bigmap.add_child(map_view)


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
	tip.z_index = 30                              # above every panel (god mode browser, settings)
	add_child(tip)


# ------------------------------------------------------------------ state
func _set_inv(open: bool) -> void:
	if open and not inv_open and _busy():
		return
	if open:                                    # the bag, the world map and the god browser never share the screen
		toggle_god(false)
		if map_open:
			toggle_map(false)
	if open and not inv_open:
		guide_hidden = true                         # the Crafting Guide starts tucked away (G / the button opens it)
	inv_open = open
	if _potion_hint:
		_potion_hint.visible = not Touch.active()
	for kl in _key_hints:
		kl.visible = not Touch.active()
	for s in bag_slots:
		s.visible = open
	if not open and Game.chest != null:
		close_chest()
	var chest_on: bool = open and Game.chest != null
	chest_panel.visible = chest_on
	craft_panel.visible = open and not chest_on
	for i in chest_slots.size():
		chest_slots[i].visible = chest_on and i < Game.chest.size()
	if chest_on:
		chest_panel.size.y = CHEST_TOP + ceili(Game.chest.size() / 10.0) * STEP + 4
	_sync_side()
	_layout_minimap()
	item_name.visible = not open
	if not open:
		tip.visible = false
		_pin = null
	_refresh()


func _refresh() -> void:
	for s in slots:
		s.queue_redraw()
	var d = Game.selected_def()
	item_name.text = "" if d == null else d.display
	var st := Game.stats()
	stats_label.text = "Defense   %d\nRegen     %.1f /s\nSpeed     %d%%\nWarmth    %d%%" % [st.defense, st.regen, st.speed, st.warmth]
	station_label.text = "near a Coral Shelf / Workshop" if Game.has_station("coral_shelf") else "place a Coral Shelf for more"
	if inv_open:
		_layout_recipes()
	_update_craft_info()


## The Crafting Guide panel grows / shrinks to its content (guide.gd measures it each draw),
## up to the full height under the top bar; anything longer scrolls.
const GUIDE_MAX := 320.0


func fit_guide(content_h: float) -> void:
	var mx := floorf((360.0 - 37.0 - 2.0) / ui_k) if Touch.active() else GUIDE_MAX
	var h := clampf(ceilf(content_h) + 4.0, 40.0, mx)
	if guide_panel.size.y != h:
		guide_panel.size.y = h
		guide.size.y = h - 4.0


func set_guide_hidden(h: bool) -> void:
	guide_hidden = h
	guide_tab.text = "Guide" if Touch.active() else "Crafting Guide  G"
	_sync_side()
	tip.visible = false


func hover(s) -> void:
	_hovered = s
	if s == null:
		if _pinned():
			_slot_tip(_pin)                          # a clicked / tapped slot keeps its tooltip up
		else:
			tip.visible = false
		return
	_slot_tip(s)


func _slot_tip(s) -> void:
	var st = s.stack()
	if st == null:
		tip.visible = false
		return
	var t := short(st.id)
	if s.ref.kind == "recipe":
		t += "\n" + _ingredients(Game.recipes[s.ref.key])
	tip_text(t)


## Pinned tooltip: pressing a slot (bag, gear, recipe; a tap on touch) keeps its tooltip up
## until the next press somewhere else (hud _input), even after the cursor leaves it.
var _pin = null


func pin_tip(s) -> void:
	_pin = s
	_slot_tip(s)


func _pinned() -> bool:
	return _pin != null and is_instance_valid(_pin) and _pin.is_visible_in_tree() and _pin.stack() != null


func unpin_tip() -> void:
	_pin = null
	if _hovered == null:
		tip.visible = false


## Touch: text for a phone - no keyboard hints such as "(B)" or "(Esc)", and mouse words
## become taps ("Right-click: dig walls." -> "Tap a wall: dig it."). Desktop text is unchanged.
const TOUCH_WORDS := [["Right-click: dig walls.", "Tap a wall: dig it."], ["Right-click holding", "Tap holding"],
		["right-click it", "tap it"], ["Right-click", "Tap"], ["right-click", "tap"], ["Double-click", "Double-tap"],
		["double-click", "double-tap"], ["Shift-click", "Tap"], ["shift-click", "tap"], ["Click", "Tap"], ["click", "tap"],
		["B / Esc to close", "tap outside to close"], ["Esc  resume", ""]]
var _key_re: RegEx


func touch_words(t: String) -> String:
	if t == "" or not Touch.active():
		return t
	if _key_re == null:
		_key_re = RegEx.create_from_string("\\s*\\((?:[A-Z0-9]|Esc|Tab|F\\d+)\\)")
	t = _key_re.sub(t, "", true)
	for w in TOUCH_WORDS:
		t = t.replace(w[0], w[1])
	return t


func tip_text(t: String) -> void:
	t = touch_words(t)
	if t == "":
		if _hovered == null:
			if _pinned():
				_slot_tip(_pin)
			else:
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


## "Tidal Weapon", "Melee Weapon"... for weapons (items.json `wclass`), else the item class.
func _class_name(d: Dictionary) -> String:
	var c: String = d.get("class", "Material")
	return "%s %s" % [d.wclass, c] if d.has("wclass") else c


## Hover tooltip: name, class and one key line. The full text lives in the Crafting Guide.
func short(id: String) -> String:
	if id == "" or not Game.items.has(id):
		return ""
	var d: Dictionary = Game.items[id]
	var lines := ["%s  [%s]" % [d.display, _class_name(d)]]
	var bits := []
	match d.type:
		"tool": bits.append("Power %d, use %.2fs, tier %d" % [int(d.power), float(d.get("use_time", d.get("cooldown", 0.25))), d.tier])
		"weapon":
			if d.has("range"):
				bits.append("%d dmg, reach %d" % [d.damage, int(d.range)])
			else:
				bits.append("%d dmg" % int(d.damage))
		"throwable": bits.append("%d dmg, thrown" % int(d.get("damage", 0)))
		"consumable":
			if float(d.get("heal", 0)) > 0.0:
				bits.append("Heals %d" % int(d.heal))
			if d.has("tide_max"):
				bits.append("+%d max tide" % int(d.tide_max))
		"mount": bits.append("R to ride")
		"hook": bits.append("Q to fire")
		"utility": bits.append("Teleports you home" if d.get("use") == "home" else "Lures creatures")
	if d.has("tide_cost"):
		bits.append("%d tide" % int(d.tide_cost))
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
	if d.has("ally"):
		bits.append("minion %d dmg" % int(d.get("ally_damage", 10)))
	if d.has("minion_damage"):
		bits.append("+%d minion dmg" % int(d.minion_damage))
	if d.has("mining_speed"):
		bits.append("+%d%% mining speed" % int(d.mining_speed))
	if d.has("mining_range"):
		bits.append("+%d%% mining range" % int(d.mining_range))
	if d.has("light_bonus"):
		bits.append("+%d%% light" % int(d.light_bonus))
	if d.has("dps_meter"):
		bits.append("shows your damage per second")
	if d.has("depth_gauge"):
		bits.append("shows your depth and zone")
	if d.has("cold_immune"):
		bits.append("immune to the cold")
	if d.has("block"):
		bits.append("%d%% chance to block a hit" % int(d.block))
	if d.has("storm_zap"):
		bits.append("lightning strikes attackers (%d dmg)" % int(d.storm_zap))
	if d.has("frostbite"):
		bits.append("hits chill enemies (%d s)" % int(d.frostbite))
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
	var lines := [d.display, "[%s]" % _class_name(d)]
	match d.type:
		"tool": lines.append("Mining power %d  (x%.1f in sand)  use time %.2fs  tier %d" % [int(d.power), d.soft_bonus,
				float(d.get("use_time", d.get("cooldown", 0.25))), d.tier])
		"weapon":
			if d.has("range"):
				lines.append("%d damage   reach %d   %.2fs" % [d.damage, int(d.range), d.cooldown])
			else:
				lines.append("%d damage" % int(d.damage))
			if d.has("tide_cost"):
				lines.append("Costs %d Tidal Charge per use" % int(d.tide_cost))
		"armor": lines.append("Armour (%s)" % d.slot)
		"accessory": lines.append("Accessory")
		"block": lines.append("Block - can be placed")
		"material" when d.has("tile"): lines.append("Material - can be placed as a block")
		"wall": lines.append("Wall - can be placed")
		"furniture": lines.append("Monument - can be placed" if d.get("monument", false) else ("Station - can be placed" if d.get("station", false) else "Furniture - can be placed"))
		"rope": lines.append("Rope - can be placed and climbed")
		"material": lines.append("Crafting material")
		"consumable":
			if float(d.get("heal", 0)) > 0.0:
				lines.append("Heals %d" % int(d.heal))
			if d.has("tide_max"):
				lines.append("+%d max Tidal Charge for good (up to %d)" % [int(d.tide_max), Game.TIDE_CAP])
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
	if d.has("ally"):
		lines.append("Minion: %d damage a hit" % int(d.get("ally_damage", 10)))
	if d.has("minion_damage"):
		lines.append("+%d minion damage" % int(d.minion_damage))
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
		s += "\nAt " + Game.items[r.station].display + (" or Workshop" if r.station == "coral_shelf" else "") + ("" if Game.has_station(r.station) else " (not near)")
	return s


## Recipes that use (or make) the focused item come first, then craftable ones, then the rest.
## The crafting panel is a fixed window (CRAFT_ROWS rows) onto the recipes you hold at least one
## ingredient for (plus every recipe for the item clicked in the bag): the clicked item's first,
## then what you can craft now, then by how much of the recipe you already have. Scrolled with the
## wheel or the strip on the right; the Crafting Guide still lists every recipe.
const CRAFT_ROWS := 3
const CRAFT_BAR := 20      # the recipe scroll strip (arrows CRAFT_ARROW square)
const CRAFT_ARROW := 18.0
var _craft_row := 0
var _craft_list: Array = []
var _craft_scroll: Control
var _craft_empty: Label


func _recipe_score(i: int) -> float:
	var r: Dictionary = Game.recipes[i]
	var have := 0.0
	for ing in r.inputs:
		have += minf(1.0, Game.count_item(ing[0]) / maxf(1.0, float(ing[1])))
	var sc := have / maxf(1.0, r.inputs.size()) * 10.0
	if Game.can_craft(r):
		sc += 100.0
	if related(i):
		sc += 1000.0
	if have <= 0.0 and not related(i):
		return -1.0                                 # nothing for it in the bag: not listed
	return sc


func _layout_recipes() -> void:
	var sc := {}
	for i in Game.recipes.size():
		sc[i] = _recipe_score(i)
	_craft_list = range(Game.recipes.size()).filter(func(i): return sc[i] >= 0.0)
	_craft_list.sort_custom(func(a, b): return sc[a] > sc[b] or (sc[a] == sc[b] and a < b))
	_craft_row = clampi(_craft_row, 0, _craft_max_row())
	var spot := {}                                   # recipe -> where it shows (only the visible window)
	for n in _craft_list.size():
		var row: int = n / 10 - _craft_row
		if row >= 0 and row < CRAFT_ROWS:
			spot[_craft_list[n]] = Vector2(6 + (n % 10) * STEP, 16 + row * STEP)
	for i in recipe_slots.size():                    # only touch what changed, so a hovered recipe's
		var s: Control = recipe_slots[i]            # tooltip never blinks out on the periodic refresh
		var on := spot.has(i)
		if s.visible != on:
			s.visible = on
		if on and s.position != spot[i]:
			s.position = spot[i]
	_craft_empty.visible = _craft_list.is_empty()
	_craft_scroll.visible = _craft_max_row() > 0
	_craft_scroll.queue_redraw()


func _craft_max_row() -> int:
	return maxi(0, ceili(_craft_list.size() / 10.0) - CRAFT_ROWS)


func scroll_recipes(d: int) -> void:
	var r := clampi(_craft_row + d, 0, _craft_max_row())
	if r != _craft_row:
		_craft_row = r
		_layout_recipes()
		tip.visible = false


func _draw_craft_scroll() -> void:
	var c := _craft_scroll
	var h := c.size.y
	var w := c.size.x
	var A := CRAFT_ARROW
	var mx := _craft_max_row()
	for up in [true, false]:                         # arrow buttons
		var r := Rect2(0, 0 if up else h - A, w, A)
		var live := (_craft_row > 0) if up else (_craft_row < mx)
		c.draw_rect(r, Color(0.05, 0.14, 0.26))
		c.draw_rect(r, PANEL_BORDER if live else Color(0.2, 0.3, 0.42, 0.6), false, 1.0)
		var col := Color(0.75, 0.95, 1.0) if live else Color(0.4, 0.5, 0.6, 0.5)
		var cx := floorf(w / 2.0)
		var cy := r.position.y + (6.0 if up else A - 7.0)
		var dy := 1.0 if up else -1.0
		for k in 6:                                  # a pixel triangle
			c.draw_rect(Rect2(cx - 1 - k, cy + k * dy, k * 2 + 2, 1), col)
	var track := Rect2(3, A + 2, w - 6, h - 2 * A - 4)
	c.draw_rect(track, Color(0.02, 0.05, 0.11))
	var rows := float(mx + CRAFT_ROWS)
	var th := maxf(8.0, roundf(track.size.y * CRAFT_ROWS / rows))
	var ty := track.position.y + roundf((track.size.y - th) * (_craft_row / float(maxi(1, mx))))
	c.draw_rect(Rect2(3, ty, w - 6, th), Color(0.32, 0.64, 0.86))


func _craft_scroll_input(e: InputEvent) -> void:
	var A := CRAFT_ARROW
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or (e.button_index == MOUSE_BUTTON_LEFT and e.position.y < A + 1.0):
			scroll_recipes(-1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN or (e.button_index == MOUSE_BUTTON_LEFT and e.position.y > _craft_scroll.size.y - A - 1.0):
			scroll_recipes(1)
		elif e.button_index == MOUSE_BUTTON_LEFT:        # the track: jump there
			var k := clampf((e.position.y - A - 2.0) / maxf(1.0, _craft_scroll.size.y - 2.0 * A - 4.0), 0.0, 1.0)
			scroll_recipes(roundi(k * _craft_max_row()) - _craft_row)
		_craft_scroll.accept_event()


## Swipe over the recipe rows (finger or held mouse) to scroll them, a row per ~2/3 slot.
## Runs from _input, before the slots see the events; `swiped` stops the release picking one.
func _swipe_recipes(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			swiped = false
			_swipe = e.position.y if inv_open and craft_panel.is_visible_in_tree() \
					and craft_panel.get_global_rect().has_point(e.position) else null
		else:
			_swipe = null
	elif e is InputEventMouseMotion and _swipe != null:
		var d: float = e.position.y - float(_swipe)
		if absf(d) >= STEP * ui_k * 0.66:
			scroll_recipes(-1 if d > 0.0 else 1)         # finger down = back up the list
			_swipe = e.position.y
			swiped = true


func related(i: int) -> bool:
	var r: Dictionary = Game.recipes[i]
	return focus_id != "" and (r.output == focus_id or r.inputs.any(func(g): return g[0] == focus_id))


func focus_item(id: String, show := true) -> void:
	focus_id = id
	_craft_row = 0                                   # its recipes come first: show the top
	if show and guide:
		guide.show_item(id)
	_layout_recipes()
	_refresh()


func select_recipe(i: int) -> void:
	recipe_sel = i
	guide.show_item(Game.recipes[i].output)
	if guide_hidden:
		set_guide_hidden(false)                     # a recipe's needs live in the guide
	_refresh()


func _update_craft_info() -> void:
	_craft_ok = recipe_sel >= 0 and Game.can_craft(Game.recipes[recipe_sel])
	craft_btn.queue_redraw()


func _craft_btn_rect() -> Rect2:
	return Rect2(craft_btn.size.x - 60, 0, 60, 14)


func _draw_craft_btn() -> void:
	var f := Game.font
	if recipe_sel >= 0:                              # what Craft will make
		var r: Dictionary = Game.recipes[recipe_sel]
		var nm: String = Game.items[r.output].display + ("  x%d" % int(r.count) if int(r.count) > 1 else "")
		craft_btn.draw_string(f, Vector2(0, 10), nm, HORIZONTAL_ALIGNMENT_LEFT, craft_btn.size.x - 66, 8,
				Color(0.85, 0.92, 1.0) if _craft_ok else Color(0.6, 0.7, 0.8, 0.7))
	else:
		craft_btn.draw_string(f, Vector2(0, 10), "Pick a recipe", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.6, 0.7, 0.8, 0.6))
	var br := _craft_btn_rect()
	var hov := _craft_ok and br.has_point(craft_btn.get_local_mouse_position()) and not Touch.active()
	craft_btn.draw_rect(br, Color(0.1, 0.28, 0.42) if hov else (Color(0.05, 0.14, 0.26) if _craft_ok else Color(0.04, 0.07, 0.12)))
	craft_btn.draw_rect(br, Color(1.0, 0.84, 0.4) if _craft_ok else Color(0.2, 0.3, 0.42, 0.8), false, 1.0)
	var w := f.get_string_size("Craft", HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x
	craft_btn.draw_string(f, Vector2(roundf(br.get_center().x - w / 2.0), 10), "Craft", HORIZONTAL_ALIGNMENT_LEFT, -1, 8,
			Color(1.0, 0.95, 0.75) if _craft_ok else Color(0.45, 0.5, 0.6))


func craft_selected() -> void:
	if recipe_sel >= 0 and Game.craft(Game.recipes[recipe_sel]):
		var r: Dictionary = Game.recipes[recipe_sel]
		if Game.world:
			Game.popup.emit(Game.world.player.global_position + Vector2(0, -14),
					"Crafted %s" % Game.items[r.output].display, Color(0.7, 1, 0.8))
	_refresh()


## Open a chest's storage (click / tap it in the world): shows it in place of crafting.
func open_chest(storage: Array, cell: Vector2i, title: String) -> void:
	Game.chest = storage
	Game.chest_cell = cell
	var nm: String = Game.world.chest_name(cell) if Game.world else ""
	chest_title.text = "%s  (%d slots)" % [nm if nm != "" else title, storage.size()]
	chest_title.clip_text = storage.size() > 1            # a long name never runs under the buttons
	chest_title.size = Vector2(158 if storage.size() > 1 else 280, chest_title.size.y)
	for b in _chest_btns:
		b.visible = storage.size() > 1
	if storage.size() == 1:                        # the Crumpler
		chest_title.text = "%s: put anything in, close to crush it into Reef Rock (coral: Coral Blocks)" % title
	_set_inv(true)


func close_chest() -> void:
	_namer.visible = false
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


## Tap / click an item in an open chest: it tops up matching stacks you already carry (the
## inventory, then matching ammo / potion slots), and whatever is left goes into a free slot.
func take_from_chest(ref: Dictionary) -> void:
	var s = Game.get_slot(ref)
	if s == null:
		return
	var before: int = s.n
	var spots: Array = []
	for i in Game.INV_SIZE:
		spots.append({"kind": "inv", "key": i})
	for k in ["ammo1", "ammo2", "ammo3", "potion"]:
		spots.append({"kind": "equip", "key": k})
	for t in spots:                                   # merge into stacks of the same item first
		var b = Game.get_slot(t)
		if b != null and b.id == s.id and b.n < int(Game.items[s.id].stack):
			Game.move(ref, t)
			if Game.get_slot(ref) == null:
				break
	if Game.get_slot(ref) != null:
		for i in Game.INV_SIZE:                       # the rest: the first empty slot
			if Game.inv[i] == null:
				Game.move(ref, {"kind": "inv", "key": i})
				break
	var after = Game.get_slot(ref)
	if after != null and after.n == before and Game.world:
		Game.popup.emit(Game.world.player.global_position + Vector2(0, -16), "Inventory full", Color(1.0, 0.6, 0.5))
	unpin_tip()
	_refresh()


## Chest Stack: every bag item (never the hotbar) that the open chest already holds goes into it,
## topping up its stacks first. Weapons, tools and anything else that doesn't stack stay put.
func quick_stack() -> void:
	if Game.chest == null:
		return
	var held := {}
	for s in Game.chest:
		if s != null:
			held[s.id] = true
	var moved := 0
	for i in range(Game.HOTBAR, Game.INV_SIZE):
		var s = Game.inv[i]
		if s == null or not held.has(s.id) or int(Game.items[s.id].stack) <= 1:
			continue
		var before: int = s.n
		_move_into({"kind": "inv", "key": i}, "chest", range(Game.chest.size()))
		var after = Game.inv[i]
		moved += before - (0 if after == null else int(after.n))
	_chest_done(moved)


## Autostack: a button over the diver while chests you placed are within world.AUTOSTACK_R blocks.
## Pressing it puts every bag item (never the hotbar) that a nearby chest already holds into
## those chests, nearest chest first (topping up its stacks, then its free slots).
var autostack_btn: Button
var _as_t := 0.0
var _as_chests: Array = []


func _tick_autostack(delta: float) -> void:
	var w = Game.world
	if w == null or not is_instance_valid(w):
		return
	if autostack_btn == null:
		autostack_btn = Button.new()
		autostack_btn.text = "Autostack"
		autostack_btn.add_theme_font_size_override("font_size", 8)
		autostack_btn.focus_mode = Control.FOCUS_NONE
		autostack_btn.size = Vector2(52, 14)
		for st in ["normal", "hover", "pressed", "focus"]:          # the talk box's look: dark blue, white edge
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.1, 0.28, 0.42) if st in ["hover", "pressed"] else Color(0.05, 0.14, 0.26)
			sb.border_color = Color(1, 1, 1)
			sb.set_border_width_all(1)
			sb.set_content_margin_all(2)
			autostack_btn.add_theme_stylebox_override(st, sb)
		autostack_btn.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
		autostack_btn.add_theme_color_override("font_hover_color", Color(0.85, 1.0, 1.0))
		autostack_btn.add_theme_color_override("font_pressed_color", Color(1, 1, 1))
		autostack_btn.visible = false
		autostack_btn.pressed.connect(autostack)
		add_child(autostack_btn)
	_as_t -= delta
	if _as_t <= 0.0:
		_as_t = 0.25
		_as_chests = w.autostack_chests()
	var show := not _as_chests.is_empty() and not map_open and not paused and not settings_open \
			and not _busy() and not Game.input_locked and Game.boss.is_empty() and not inv_open \
			and not (chest_panel != null and chest_panel.visible) and not (dialogue != null and dialogue.visible) \
			and not (confirm_box != null and confirm_box.visible) and not (guide != null and guide.visible)
	autostack_btn.visible = show
	if show:
		var bp := _world_to_ui(w.player.global_position + Vector2(0, -20))
		autostack_btn.position = (bp - Vector2(autostack_btn.size.x / 2.0, autostack_btn.size.y)).round()


func autostack() -> void:
	var w = Game.world
	if w == null:
		return
	var was = Game.chest
	var moved := 0
	for o in w.autostack_chests():
		Game.chest = o.storage                      # _move_into works on the open chest
		var held := {}
		for st in o.storage:
			if st != null:
				held[st.id] = true
		for i in range(Game.HOTBAR, Game.INV_SIZE):
			var st = Game.inv[i]
			if st == null or not held.has(st.id) or int(Game.items[st.id].stack) <= 1:
				continue                            # like Stack: weapons, tools and gear stay with you
			var before: int = st.n
			_move_into({"kind": "inv", "key": i}, "chest", range(o.storage.size()))
			var after = Game.inv[i]
			moved += before - (0 if after == null else int(after.n))
	Game.chest = was
	_chest_done(moved)


## Chest Dump: everything in the bag (never the hotbar) goes into the chest, as far as it fits.
func dump_to_chest() -> void:
	if Game.chest == null:
		return
	var moved := 0
	for i in range(Game.HOTBAR, Game.INV_SIZE):
		var s = Game.inv[i]
		if s == null:
			continue
		var before: int = s.n
		_move_into({"kind": "inv", "key": i}, "chest", range(Game.chest.size()))
		var after = Game.inv[i]
		moved += before - (0 if after == null else int(after.n))
	_chest_done(moved)


func _chest_done(moved: int) -> void:
	if Game.world:
		var t := "Stored %d" % moved if moved > 0 else "Nothing to store"
		Game.popup.emit(Game.world.player.global_position + Vector2(0, -16), t, Color(0.7, 1, 0.8) if moved > 0 else Color(1.0, 0.8, 0.6))
	unpin_tip()
	_refresh()


# ------------------------------------------------------------------ naming chests
var _chest_btns: Array = []
const CHEST_TOP := 16                    # chest slots start under the title / Stack Dump Name strip
var _namer: Panel
var _namer_edit: LineEdit


func _build_namer() -> void:
	_namer = _panel(Rect2(190, 120, 260, 54))
	_namer.z_index = 15
	_namer.mouse_filter = Control.MOUSE_FILTER_STOP
	_namer.visible = false
	_label("Name this chest", Vector2(10, 6), 8, _namer)
	_namer_edit = LineEdit.new()
	_namer_edit.max_length = 20
	_namer_edit.position = Vector2(10, 18)
	_namer_edit.size = Vector2(176, 16)
	_namer_edit.add_theme_font_override("font", Game.font)
	_namer_edit.add_theme_font_size_override("font_size", 8)
	_namer_edit.placeholder_text = "e.g. Ores"
	_namer_edit.text_submitted.connect(func(_t): _namer_ok())
	_namer_edit.focus_entered.connect(func(): Game.input_locked = true)
	_namer_edit.focus_exited.connect(func(): Game.input_locked = false)
	_namer.add_child(_namer_edit)
	var ok := _menu_button("OK", Rect2(192, 19, 28, 14), _namer)
	ok.pressed.connect(_namer_ok)
	var no := _menu_button("X", Rect2(224, 19, 24, 14), _namer)
	no.pressed.connect(func():
		_namer_edit.release_focus()
		_namer.visible = false)


func _name_chest() -> void:
	if Game.chest == null or not Game.world:
		return
	_namer.visible = true
	_namer_edit.text = Game.world.chest_name(Game.chest_cell)
	_namer_edit.grab_focus()
	_namer_edit.select_all()


func _namer_ok() -> void:
	if Game.world and Game.chest != null:
		Game.world.set_chest_name(Game.chest_cell, _namer_edit.text.strip_edges())
		var o: Dictionary = Game.world.objects.get(Game.chest_cell, {})
		open_chest(Game.chest, Game.chest_cell, Game.items[o.id].display if o.has("id") else "Chest")
	_namer_edit.release_focus()
	_namer.visible = false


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
	if ref.kind == "equip" or ref.kind == "trash":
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
	if d.get("is_ammo", false):
		for i in range(1, 4):
			if Game.equip["ammo%d" % i] == null:
				return "ammo%d" % i
		return "ammo1"
	match d.type:
		"armor": return d.slot
		"mount": return "mount"
		"hook": return "hook"
		"consumable": return "potion"
		"accessory":
			if d.has("pet"):
				return "pet"
			for i in range(1, 8):
				if Game.equip["acc%d" % i] == null:
					return "acc%d" % i
			return "acc%d" % randi_range(1, 7)
	return ""


# ------------------------------------------------------------------ input
func _input(e: InputEvent) -> void:
	_swipe_recipes(e)
	if fishapedia.visible and not paused and not settings_open and e is InputEventMouseButton and e.pressed \
			and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		var pr := Rect2(fishapedia.global_position + Fishapedia.PANEL.position, Fishapedia.PANEL.size)
		if not pr.has_point(e.position) and not book.get_global_rect().has_point(e.position):
			toggle_fishapedia(false)                 # pressed off the book (the world behind): it closes
			get_viewport().set_input_as_handled()
			return
	if _pin != null and e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if not (_pinned() and _pin.get_global_rect().has_point(get_global_mouse_position())):
			unpin_tip()                              # pressed somewhere else: the pinned tooltip goes
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_F11 or (e.keycode == KEY_ENTER and e.alt_pressed)):
		var fs := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if fs else DisplayServer.WINDOW_MODE_FULLSCREEN)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and get_viewport().gui_get_focus_owner() is LineEdit:
		return                                       # typing (a chest name, a search): no hotkeys
	if settings_open:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
			open_settings(false)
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
	if dialogue.visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		close_dialogue()                             # Esc closes the NPC talk box first
		get_viewport().set_input_as_handled()
		return
	if god_panel and e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE:
		toggle_god(false)                            # Esc closes the god mode item browser
		get_viewport().set_input_as_handled()
		return
	if god_panel and god_panel.search.has_focus() and e is InputEventKey:
		return                                       # typing in the search box: no hotkeys
	if map_open and e is InputEventKey and not e.is_action_pressed("map") and e.keycode != KEY_ESCAPE:
		return                                       # world map open: only M / Esc (mouse goes to the map)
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
	elif inv_open and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G:
		set_guide_hidden(not guide_hidden)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_H and Game.world:
		Game.quick_use()
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("inventory"):
		_set_inv(not inv_open)
		get_viewport().set_input_as_handled()
	elif e.is_action_pressed("map"):
		toggle_map(not map_open)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and e.keycode == KEY_ESCAPE and (inv_open or map_open):
		_set_inv(false)
		if map_open:
			toggle_map(false)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		open_settings(true)                          # nothing open: the settings menu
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
	elif e is InputEventMouseButton and e.pressed and inv_open and craft_panel.visible \
			and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and craft_panel.get_global_rect().has_point(get_global_mouse_position()):
		scroll_recipes(1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)   # the recipe list
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed and inv_open and guide_panel.is_visible_in_tree() \
			and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] \
			and guide_panel.get_global_rect().has_point(get_global_mouse_position()):
		pass                                       # the Crafting Guide scrolls itself (no hotbar change)
	elif e is InputEventMouseButton and e.pressed and not map_open and not fishapedia.visible:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			Game.select(Game.selected + 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			Game.select(Game.selected - 1)


func toggle_inventory(open: bool) -> void:
	_set_inv(open)


## Something already owns the screen: the Fishapedia or the god mode item browser stay alone
## (nothing else opens over them; close them first).
func _busy() -> bool:
	return fishapedia.visible or god_panel != null


func toggle_map(open: bool) -> void:
	if open and _busy():
		return
	_map_over = 0
	_map_pinch = 1.0
	if open:                                       # one big panel at a time (bag / map / god browser)
		if inv_open:
			_set_inv(false)
		toggle_god(false)
	map_open = open
	bigmap.visible = open
	Game.input_locked = open                       # no swimming or using items behind the map
	for c in get_children():                       # just the map: hearts, hotbar and icons step aside
		if c in [bigmap, pause_overlay, tip, confirm_box, settings, controls] or c == _banner:
			continue
		(c as CanvasItem).modulate.a = 0.0 if open else 1.0
	if open:
		tip.visible = false
		move_child(bigmap, get_child_count() - 1)
		move_child(pause_overlay, get_child_count() - 1)
		_layout_bigmap()
	if open and Game.world:
		var w = Game.world
		_map_k = clampf(1.75 if w.W <= 400 else 1.0, _map_min(), 3.0)
		_map_c = w.player.global_position / w.TILE


## Big map: drag to pan, wheel to zoom (the full world is wider than the screen).
var _map_close := Rect2()


## The map window: 80% of the screen, centred (the dimmed world shows around it).
func _map_frame() -> Rect2:
	var sr := screen_rect()
	return Rect2((sr.position + sr.size * 0.1).round(), (sr.size * 0.8).round())


func _layout_bigmap() -> void:
	var fr := _map_frame()
	map_view.position = fr.position
	map_view.size = fr.size
	_map_close = Rect2(fr.end.x - 40, fr.position.y - 18, 40, 14)


func _map_min() -> float:
	var w = Game.world
	return 1.0 if w == null else minf(1.0, _map_frame().size.x / float(w.W))


func _bigmap_input(e: InputEvent) -> void:
	var w = Game.world
	if w == null:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT \
			and (_map_close.has_point(e.position) or not _map_frame().has_point(e.position)):
		toggle_map(false)                          # Close, or a click on the world around the map
		return
	if e is InputEventMouseMotion and e.button_mask & (MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT):
		_map_c -= e.relative / _map_k
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			if _map_k >= 3.0:
				_map_over += 1                     # zoomed right in and still zooming: close the map
				if _map_over >= MAP_OVER:
					toggle_map(false)
					return
			_map_k = minf(_map_k * 1.25, 3.0)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_map_over = 0
			_map_k = maxf(_map_k / 1.25, _map_min())
	_clamp_map()


## Pinch on the world map (touch): scale the map zoom by k.
const MAP_OVER := 3                    # wheel notches past full zoom that close the map
var _map_over := 0
var _map_pinch := 1.0


func pinch_map(k: float) -> void:
	var w = Game.world
	if w:
		if _map_k >= 3.0 and k > 1.0:
			_map_pinch *= k                        # pinching on past full zoom closes the map
			if _map_pinch > 1.6:
				toggle_map(false)
				return
		else:
			_map_pinch = 1.0
		_map_k = clampf(_map_k * k, _map_min(), 3.0)
		_clamp_map()


func _clamp_map() -> void:
	var w = Game.world
	_map_c.x = clampf(_map_c.x, 0.0, w.W)
	_map_c.y = clampf(_map_c.y, 0.0, w.H)


## Biome title card when a test world is generated (F1 reef / F2 kelp forest).
var _banner: Label


func _show_biome(title: String, keys := true) -> void:
	if _banner:
		_banner.queue_free()
	_banner = Label.new()
	_banner.text = title + ("\nF6 full world  F1-F5 test biomes  F8 new seed" if keys and not Saves.active() else "")
	_banner.add_theme_font_size_override("font_size", 16)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.position = Vector2(0, 70)
	_banner.size = Vector2(640, 40)
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_banner)
	var tw := create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(_banner, "modulate:a", 0.0, 1.5)


var _slow_t := 0.0
var _clock_txt := ""
var _book_was := true
var _fx_was := true
var _chat_was := true
var _boss_was := true
var _mini_key := Vector2i(-99999, 0)
var _fx_sig := ""
var _heart_was := true


func _process(delta: float) -> void:
	if Game.world and not Game.world._built:
		return                                       # the world is still being built behind the curtain
	var h := get_viewport().gui_get_hovered_control()
	Game.ui_blocking = map_open or fishapedia.visible or paused or settings_open or confirm_box.visible or get_viewport().gui_is_dragging() or (h != null and h != view)
	if tip.visible and Touch.active() and not inv_open:
		tip.visible = false                          # touch: no hover, so no stray tooltips in play
	if tip.visible:
		var p := get_global_mouse_position() - position + Vector2(10, 10)    # (HUD-local: the box is centred on wide screens)
		if _pinned() and (_hovered == null or _hovered == _pin) and not _pin.get_global_rect().has_point(get_global_mouse_position()):
			p = _pin.get_global_rect().end + Vector2(2, 2) - position    # stays by the pinned slot
		p.x = minf(p.x, screen_rect().end.x - tip.size.x * tip.scale.x - 2.0)
		p.y = minf(p.y, screen_rect().end.y - tip.size.y * tip.scale.y - 2.0)
		tip.position = p
	vignette.color.a = maxf(0.0, vignette.color.a - delta * 0.8)
	_tick_autostack(delta)
	_tick_effects()
	scanner_ui.visible = not Game.scan.is_empty() and not inv_open and not map_open and not fishapedia.visible
	# redraw only what changed (phones): readouts 4x a second, the rest when it moves or changes
	_slow_t -= delta
	var slow := _slow_t <= 0.0
	if slow:
		_slow_t = 0.25
	if scanner_ui.visible and slow:
		scanner_ui.get_meta("view").queue_redraw()
	if god_btn.visible:                                # god mode star: the bottom-left corner (touch: the top bar,
		var gr := screen_rect()                        # clear of the move stick, after Bag / Armour)
		var gp := _col(1) if Touch.active() else Vector2(gr.position.x + 4.0, gr.end.y - 29.0).round()
		if god_btn.position != gp:
			god_btn.position = gp
			god_btn.queue_redraw()
	clock_ui.visible = (Game.has_clock() or Game.near_sundial) and not inv_open and not map_open and not fishapedia.visible
	if clock_ui.visible:
		var sr := screen_rect()                        # bottom-left corner, out of the way
		clock_ui.position = Vector2(sr.position.x + (36.0 if _god_corner() else 6.0), sr.end.y - 6.0 - 16.0 * clock_ui.scale.y).round()
		var ct := Game.clock_text()
		if ct != _clock_txt:
			_clock_txt = ct
			clock_ui.get_meta("view").queue_redraw()
	if god_btn.visible and not _time_btns.is_empty():  # the time buttons: on the bottom row after the star
		var tp: Vector2                                 # and the clock, side by side (touch: beside the star)
		if Touch.active():
			tp = god_btn.position + Vector2(28, 0)
			_time_btns[1].position = tp + Vector2(0, 14)
		else:
			var gr := screen_rect()
			var x0 := (clock_ui.position.x + clock_ui.size.x * clock_ui.scale.x + 4.0) if clock_ui.visible \
					else god_btn.position.x + god_btn.size.x + 4.0
			tp = Vector2(x0, gr.end.y - 6.0 - 14.0).round()
			_time_btns[1].position = tp + Vector2(_time_btns[0].size.x + 2.0, 0)
		_time_btns[0].position = tp
	var goal := 0.0 if Touch.cfg.get("map_rolled", false) else 1.0
	if _roll != goal or (map_rod.visible == inv_open):
		_roll = move_toward(_roll, goal, delta * 5.0)
		_layout_minimap()
	scanner_ui.position.y = MAP_Y + roundf(MAP_H * _roll) + (6.0 if _roll < 0.05 else 10.0)
	dps_ui.visible = float(Game.stats().get("dps_meter", 0.0)) > 0.0 and not inv_open and not map_open and not fishapedia.visible
	if dps_ui.visible:
		dps_ui.position.y = scanner_ui.position.y + (34.0 if scanner_ui.visible else 0.0)
		if slow:
			dps_ui.get_meta("view").queue_redraw()
	depth_ui.visible = float(Game.stats().get("depth_gauge", 0.0)) > 0.0 and not inv_open and not map_open and not fishapedia.visible
	if depth_ui.visible:
		depth_ui.position.y = scanner_ui.position.y + (34.0 if scanner_ui.visible else 0.0) + (18.0 if dps_ui.visible else 0.0)
		if slow:
			depth_ui.get_meta("view").queue_redraw()
	_tick_swim(delta, slow)
	if _book_flash > 0.0 or _book_was:                 # the "!" blinks; one more redraw once it stops
		_book_flash = maxf(0.0, _book_flash - delta)
		book.queue_redraw()
	_book_was = _book_flash > 0.0
	_tick_hearts(delta)
	_tick_tide()
	for p in _popups:
		p[3] += delta
	_popups = _popups.filter(func(p): return p[3] < 1.4)
	if not _popups.is_empty() or _fx_was:             # popups follow the world: redraw while any show
		fx.queue_redraw()
	_fx_was = not _popups.is_empty()
	for m in _chat:
		m[2] += delta
	_chat = _chat.filter(func(m): return m[2] < CHAT_LIFE)
	if not _chat.is_empty() or _chat_was:
		chat_log.queue_redraw()
	_chat_was = not _chat.is_empty()
	if dialogue.visible and (_dlg_npc == null or not is_instance_valid(_dlg_npc) or _dlg_npc.dead or Game.world == null \
			or _dlg_npc.global_position.distance_to(Game.world.player.global_position) > 14.0 * 8.0):
		close_dialogue()                             # swam off, or he died
	if not _new_q.is_empty():
		_new_t += delta
		if _new_t >= NEW_TIME:
			_new_q.pop_front()
			_new_t = 0.0
		new_ui.queue_redraw()
	_boss_t += delta
	if not Game.boss.is_empty() or _boss_was:
		boss_ui.queue_redraw()
	_boss_was = not Game.boss.is_empty()
	if minimap.is_visible_in_tree() and Game.world:     # when the player moves a map pixel, else 4x a second
		var mk := Vector2i((Game.world.player.global_position / Game.world.TILE * 2.0).round())
		if mk != _mini_key or slow:
			_mini_key = mk
			minimap.queue_redraw()
	if map_open:
		bigmap.queue_redraw()
	if Game.chest != null and Game.world:          # swam away from the open chest
		if not Game.world.objects.has(Game.chest_cell) \
				or not Game.world.chest_in_reach(Game.chest_cell, Game.world.player.global_position, Game.world.CHEST_REACH + 1.0):
			close_chest()                            # out of reach (a block of slack) or walled off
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
	var vs := get_viewport_rect().size
	return maxi(1, int(minf(ws.x / vs.x, ws.y / vs.y) + 0.01))


## Touch zoom slider: the zoom as steps of whole screen pixels (min, max, now).
func zoom_steps() -> Vector3i:
	var sc := _screen_scale()
	return Vector3i(_min_ppx(sc), 4 * sc, clampi(int(round(_zoom * 2 * sc)), _min_ppx(sc), 4 * sc))


func set_zoom_step(ppx: int) -> void:
	var z := zoom_steps()
	ppx = clampi(ppx, z.x, z.y)
	if ppx != z.z:
		_zoom = ppx / (2.0 * _screen_scale())
		_apply_zoom()


## Touch: is p (screen) on the open inventory - its slots, panels or buttons? (else a tap closes it)
func on_inventory(p: Vector2) -> bool:
	if ui_at(p) != null:
		return true
	var bag := Rect2(position + left_box.position, Vector2(320, 124) * ui_k)   # hotbar + bag rows (gaps too)
	return bag.has_point(p) or bag_rect().has_point(p)


func step_zoom(dir: int) -> void:
	var sc := _screen_scale()
	var ppx := clampi(int(round(_zoom * 2 * sc)) + dir * (2 if Game.hd() and sc == 1 else 1), _min_ppx(sc), 4 * sc)
	_zoom = ppx / (2.0 * sc)
	_apply_zoom()
	var w = Game.world
	if w:
		Game.popup.emit(w.player.global_position + Vector2(0, -18), "Zoom %d%%" % int(round(_zoom * 100)), Color(0.8, 0.95, 1.0))


## Fewest screen pixels per world pixel (the furthest zoom-out): one HUD pixel per world pixel
## (50%), or with Rusty Goggles (stat zoom_out) half that, down to one screen pixel. Always whole
## screen pixels, so the view stays pixel-perfect.
func _min_ppx(sc: int) -> int:
	if float(Game.stats().zoom_out) > 0.0:
		return maxi(1, int(ceil(sc * 0.5)))
	return sc


## The whole screen in HUD-local coordinates (wider / taller than 640x360 on some screens).
func screen_rect() -> Rect2:
	return Rect2(-position, get_viewport_rect().size)


func _apply_zoom() -> void:
	if view == null:
		return
	var vs := get_viewport_rect().size
	position = Vector2(floorf((vs.x - 640.0) / 2.0), 0.0)
	if touch_ui:
		touch_ui.relayout()
	var sc := _screen_scale()
	var ppx := clampi(int(round(_zoom * 2 * sc)), _min_ppx(sc), 4 * sc)
	_zoom = ppx / (2.0 * sc)
	var k := float(ppx) / sc                                  # HUD pixels per world pixel
	var hk := 2.0 if Game.hd() else 1.0                       # HD player / boy: 2 viewport pixels per world pixel
	var vp: SubViewport = view.get_child(0)
	view.stretch = false
	view.set_anchors_preset(Control.PRESET_TOP_LEFT)
	vp.size = Vector2i(ceili(vs.x / k * hk), ceili(vs.y / k * hk))
	view.size = Vector2(vp.size)
	view.scale = Vector2(k / hk, k / hk)
	view.position = (((vs - Vector2(vp.size) * k / hk) / 2.0) * sc).floor() / sc
	if Game.world:
		Game.world.view_k = k / hk                            # x cam.zoom (= hk) = HUD px per world px
		Game.world._paint_near()
	_layout_touch()


## Touch (phones): the bag, crafting, chest, equipment and guide are ui_k (~4/3) bigger and
## spread over the whole screen width: hotbar + bag + crafting on the left edge, a column of
## buttons beside it (Fishapedia, God star, Bag while open, Guide tab), then the equipment at
## the right edge, or the Crafting Guide in its place while it is open. The gear sits right of
## the hearts. Desktop keeps the 640x360 design at 1x.
const COL_X := 322.0          # the button column, in left-box units (right of the ammo slots)


func _ui_scale() -> float:
	var sr := screen_rect()
	var want := clampf((sr.size.x - 8.0) / (COL_X + 34.0 + 174.0), 1.0, 4.0 / 3.0)
	var sc := float(_screen_scale())
	var snap := floorf(want * sc + 0.001) / sc            # whole screen pixels per UI pixel if it costs little
	return snap if snap >= want * 0.92 and snap >= 1.0 else want


func _col(row: int) -> Vector2:
	return left_box.position + Vector2(COL_X * ui_k, 5.0 + row * 30.0 * ui_k)


## The touch Bag button (screen coordinates): under the hotbar, or in the button column while open.
func bag_rect() -> Rect2:
	var p := left_box.position + Vector2(6, 48) * ui_k if not inv_open else _col(2)
	return Rect2(position + p, Vector2(26, 26) * ui_k)


func _layout_touch() -> void:
	if left_box == null:
		return
	var t := Touch.active()
	var sr := screen_rect()
	ui_k = _ui_scale() if t else 1.0
	var kv := Vector2(ui_k, ui_k)
	left_box.scale = kv
	left_box.position = Vector2(sr.position.x + 2.0, 0.0) if t else Vector2.ZERO
	book.scale = kv
	book.position = _col(0) if t else Vector2(292, 5)
	god_btn.scale = kv
	settings_btn.scale = kv
	var gx := 320.0
	if t:                                                  # the gear: right of the hearts (else left of them)
		gx = sr.end.x - 26.0 * ui_k - 3.0
		if gx < 636.0:
			gx = 474.0 - 26.0 * ui_k - 4.0
	settings_btn.position = Vector2(gx, 5 if not t else 1)
	var ek := minf(ui_k, (360.0 - 37.0 - 2.0) / 262.0)        # the equipment fits whole, stats included
	equip_panel.scale = Vector2(ek, ek)
	equip_panel.size.y = 262.0
	equip_panel.position = Vector2(sr.end.x - 174.0 * ek - 2.0, 37.0) if t else Vector2(460, 36)
	guide_panel.scale = kv
	guide_tab.scale = kv
	if t:
		var x0 := _col(0).x + 34.0 * ui_k + 4.0
		guide_panel.position = Vector2(x0, 37.0)
		guide_panel.size.x = floorf((sr.end.x - 2.0 - x0) / ui_k)
		guide_tab.position = _col(3)
		guide_tab.size = Vector2(32, 26)
		guide_tab.text = "Guide"
	else:
		guide_panel.position = Vector2(318, 36)
		guide_panel.size.x = 140.0
		guide_tab.position = Vector2(322, 36)
		guide_tab.size = Vector2(112, 20)
		guide_tab.text = "Crafting Guide  G"
	guide.size.x = guide_panel.size.x - 4.0
	guide.queue_redraw()                                   # (it re-fits the panel height as it draws)
	tip.scale = kv
	var cs := roundf(1.5 * _screen_scale()) / float(_screen_scale()) if t else 1.0   # touch: the clock ~50% bigger
	clock_ui.scale = Vector2(cs, cs)
	_sync_side()


## Which side panel shows: on touch the equipment and the Crafting Guide share the right side.
func _sync_side() -> void:
	guide_panel.visible = inv_open and not guide_hidden
	guide_tab.visible = inv_open and guide_hidden
	equip_panel.visible = inv_open and not (Touch.active() and not guide_hidden)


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


# ------------------------------------------------------------------ new items
## The first time a character gets an item: "New! <name>" in small outlined white letters
## above the middle of the screen. Several queue up (at most NEW_MAX) and show one by one.
var new_ui: Control
var _new_q: Array = []
var _new_t := 0.0
const NEW_TIME := 2.0
const NEW_MAX := 10


func _on_new_item(id: String) -> void:
	if _new_q.size() < NEW_MAX and Game.items.has(id):
		_new_q.append(str(Game.items[id].display))
		new_ui.queue_redraw()


func _draw_new() -> void:
	if _new_q.is_empty():
		return
	var f := Game.font
	var text := "New! " + str(_new_q[0])
	var a := clampf(_new_t * 6.0, 0.0, 1.0) * clampf((NEW_TIME - _new_t) * 4.0, 0.0, 1.0)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	var p := Vector2(320 - w / 2, 96 - 4.0 * (1.0 - clampf(_new_t * 6.0, 0.0, 1.0)))
	for o in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1)]:
		new_ui.draw_string(f, p + o, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.02, 0.04, 0.1, a))
	new_ui.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, a))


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
		fx.draw_string(f, (pos - Vector2(w / 2, 0)).round(), touch_words(p[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, c)
	var n = Game.world.get("npc")
	if n != null and is_instance_valid(n) and not Touch.active() and n.hovered():   # hover: his name and life
		var t := "%s  %d/%d" % [n.npc_name, int(ceil(n.hp)), int(n.def.hp)]
		var mp := get_global_mouse_position() + Vector2(10, -4)
		fx.draw_string(f, mp + Vector2(1, 1), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0, 0, 0, 0.8))
		fx.draw_string(f, mp, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(1.0, 0.9, 0.6))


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
	var sr := screen_rect()
	bigmap.draw_rect(sr, Color(0, 0, 0, 0.5))                       # the world behind, darkened
	var fr := _map_frame()
	if map_view.position != fr.position or map_view.size != fr.size:
		_layout_bigmap()
	bigmap.draw_rect(fr.grow(3), PANEL_BG)
	bigmap.draw_rect(fr.grow(3), PANEL_BORDER, false, 1.0)
	bigmap.draw_rect(fr, Color(0.0, 0.01, 0.03))
	bigmap.draw_rect(_map_close, Color(0.12, 0.28, 0.46, 0.95))
	bigmap.draw_rect(_map_close, Color(0.55, 0.85, 1.0, 0.8), false, 1.0)
	bigmap.draw_string(Game.font, _map_close.position + Vector2(6, 10), "Close", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(0.9, 0.97, 1.0))
	map_view.queue_redraw()


func _draw_map_view() -> void:
	var w = Game.world
	if w == null or w.explore.texture == null:
		return
	var K := _map_k
	var vs := map_view.size
	var sz: Vector2 = Vector2(w.W, w.H) * K
	var origin := (vs / 2.0 - _map_c * K).round()
	if sz.x <= vs.x:
		origin.x = roundf((vs.x - sz.x) / 2.0)
	if sz.y <= vs.y:
		origin.y = roundf((vs.y - sz.y) / 2.0)
	map_view.draw_texture_rect(w.explore.texture, Rect2(origin, sz), false)
	_draw_markers(map_view, origin, K, true)
