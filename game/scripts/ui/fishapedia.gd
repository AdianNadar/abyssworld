extends Control
const Slot = preload("res://scripts/ui/slot.gd")   # Slot.draw_fit: item icons
## Fishapedia: the bestiary. Every creature you have come within reach of (a quarter of a
## mermaid length, or it came that close to you) gets an entry. Colour / size variants share one
## (Game.bestiary_key). Top: % encountered. Left: the grid, grouped by biome, unseen ones as dark
## silhouettes. Right: the selected creature's details: biome, weight, life, damage, temper, drops.

const BIOME_ORDER := ["bosses", "npcs", "reef", "kelp", "rocky", "arctic", "wrecks", "dark", "night"]   # bosses first, in the order you meet them (`boss_n`)
const RARITY_COL := {"common": Color(0.85, 0.88, 0.9), "uncommon": Color(0.5, 0.95, 0.5), "rare": Color(0.45, 0.7, 1.0),
	"super_rare": Color(0.8, 0.5, 1.0), "hidden": Color(0.4, 0.9, 0.85), "unique": Color(1.0, 0.8, 0.3)}
const BIOME_NAME := {"bosses": "Bosses", "npcs": "NPCs", "reef": "Beginner Reef", "kelp": "Kelp Forest", "rocky": "Rocky Reef",
	"arctic": "Arctic Waters", "wrecks": "The Wrecks", "dark": "Dark Caverns", "night": "Night (every biome)"}
const PANEL := Rect2(36, 22, 568, 316)
const CELL := 30
const COLS := 10
const GRID := Vector2(46, 64)
const DETAIL_X := 368.0

var hud: Control
var entries: Array = []        # [{key, def, biome, name}]
var _when := {}                # creature name -> {"day": true, "night": true, "any": true} from spawns.txt / def when
var _zones := {}               # creature name -> {"<zone>|<when>": true} from spawns.txt (the Found row)
const ZONE_NAME := {"reef": "Reef", "kelp": "Kelp Forest", "rocky": "Rocky Reef", "arctic": "Arctic", "wrecks": "Wrecks", "dark": "Dark Caverns"}
const DAMAGE_KEYS := ["damage", "contact_damage", "lunge_damage", "grab_damage", "pincer_damage", "slam_damage",
	"volley_damage", "blob_damage", "shark_damage", "shark_contact", "gulp_damage", "chomp_damage", "rock_damage"]
var sel := -1
var _scroll := 0.0
var _rows_h := 0.0
var _cells: Array = []         # [Rect2, entry index]
var _close := Rect2()


func _init(h: Control) -> void:
	hud = h
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false


func _ready() -> void:
	_read_when()
	var by_key := {}
	for n in Game.creatures:
		var d: Dictionary = Game.creatures[n]
		var k: String = Game.bestiary_key(d)
		if not by_key.has(k):
			by_key[k] = d
	for k in by_key:
		var d: Dictionary = by_key[k]
		var b: String = str(d.get("biome", "reef"))
		var home: String = b if BIOME_NAME.has(b) else "reef"
		var grp := "bosses" if d.get("boss", false) else ("npcs" if d.get("npc", false) else home)
		entries.append({"key": k, "def": d, "biome": grp, "home": home,
				"name": str(d.get("title", display_name(k))) if grp != home else display_name(k)})
	entries.sort_custom(func(a, b):
		var ia := BIOME_ORDER.find(a.biome)
		var ib := BIOME_ORDER.find(b.biome)
		if ia != ib:
			return ia < ib
		if a.biome == "bosses":
			return int(a.def.get("boss_n", 99)) < int(b.def.get("boss_n", 99))
		return a.name < b.name)


## When each creature turns up: the `when` column of spawns.txt (plus a def's own `when`, for schools).
func _read_when() -> void:
	var f := FileAccess.open("res://data/spawns.txt", FileAccess.READ)
	if f == null:
		return
	var sec := ""
	while not f.eof_reached():
		var line := f.get_line()
		var h := line.find("#")
		if h >= 0:
			line = line.substr(0, h)
		line = line.replace("\t", " ").strip_edges()
		if line.begins_with("["):
			sec = line.trim_prefix("[").trim_suffix("]").strip_edges()
			continue
		var parts := line.split(" ", false)
		if sec == "settings" or parts.size() < 6:
			continue
		var w := parts[6].to_lower() if parts.size() >= 7 else "any"
		if sec == "night":
			w = "night"
		if not w in ["day", "night"]:
			w = "any"
		if not _when.has(parts[0]):
			_when[parts[0]] = {}
		_when[parts[0]][w] = true
		if not _zones.has(parts[0]):
			_zones[parts[0]] = {}
		_zones[parts[0]]["%s|%s" % [sec, w]] = true


## "Night only", "Day only", "Day & night" or "" when the spawn table doesn't say.
func active_text(d: Dictionary) -> String:
	var got := {}
	if d.has("when"):
		got[str(d.when)] = true
	for n in [str(d.get("name", "")), Game.bestiary_key(d)]:
		if _when.has(n):
			got.merge(_when[n])
	if got.is_empty():
		return ""
	if got.has("any") or (got.has("day") and got.has("night")):
		return "Day & night"
	return "Night only" if got.has("night") else "Day only"


## Where it lives, from spawns.txt: "Reef (night), Reef caves" ... ("" when the table doesn't list it).
func found_text(d: Dictionary) -> String:
	if d.has("found"):                                   # not from spawns.txt (e.g. the grouper nests)
		return str(d.found)
	var got := {}
	for n in [str(d.get("name", "")), Game.bestiary_key(d)]:
		if _zones.has(n):
			got.merge(_zones[n])
	var shifts := {}                                     # zone -> its shifts (day + night = always)
	for z in got:
		var bits: PackedStringArray = str(z).split("|")
		if not shifts.has(bits[0]):
			shifts[bits[0]] = {}
		shifts[bits[0]][bits[1]] = true
	var out: Array = []
	for zone in shifts:
		var sh: Dictionary = shifts[zone]
		var w := "any" if sh.has("any") or (sh.has("day") and sh.has("night")) else ("night" if sh.has("night") else "day")
		var t := "Every surface" if zone == "night" else str(ZONE_NAME.get(zone.get_slice(".", 0), zone.get_slice(".", 0).capitalize()))
		if zone.ends_with(".under"):
			t += " caves"
		if w != "any":
			t += " (%s)" % w
		if not t in out:
			out.append(t)
	if out.is_empty() and str(d.get("when", "")) == "night":
		out.append("%s (night)" % ZONE_NAME.get(str(d.get("biome", "reef")), "Reef"))
	return ", ".join(out)


## Its damage: every kind of hit it has ("12" or "8-40"); the true sunfish's noon wave.
func damage_text(d: Dictionary) -> String:
	var vals: Array = []
	for k in DAMAGE_KEYS:
		if d.has(k) and float(d[k]) > 0.0 and not int(d[k]) in vals:
			vals.append(int(d[k]))
	var t := ""
	if not vals.is_empty():
		vals.sort()
		t = str(vals[0]) if vals.size() == 1 else "%d-%d" % [vals[0], vals[-1]]
	if d.has("true_damage"):
		t = ("%s, " % t if t != "" else "") + "%d at noon (true form)" % int(d.true_damage)
	if t == "" and str(d.get("ai", "")) == "latch":
		t = "latches on"
	return t if t != "" else "-"


const EATS_WORD := {"fish": "fish", "crab": "crabs", "snail": "snails", "urchin": "urchins", "starfish": "starfish",
	"jelly": "jellies", "shrimp": "shrimp", "octopus": "octopus", "squid": "squid", "anemone": "anemones"}


## What it hunts (Living Ocean diets) and whether it grazes the seabed.
func eats_text(d: Dictionary) -> String:
	var out: Array = []
	var e = d.get("eats")
	if e is Dictionary:
		for k in e.get("kinds", []):
			out.append(str(EATS_WORD.get(str(k), str(k))))
		if int(e.get("fish_max", 9)) <= 1 and "fish" in out:
			out[out.find("fish")] = "small fish"
	if d.get("graze", false):
		out.append("algae on the seabed")
	if out.is_empty():
		return ""
	var t := ", ".join(out)
	return t.substr(0, 1).to_upper() + t.substr(1)


## Debuffs its hits leave on you.
func inflicts_text(d: Dictionary) -> String:
	var out: Array = []
	if d.has("venom"):
		out.append("Venom (%d s)" % int(d.venom))
	if d.has("sting"):
		var b: Dictionary = Game.BUFFS.get(str(d.sting), {})
		var t := "%s (%d s)" % [str(b.get("name", str(d.sting).capitalize())), int(d.get("sting_time", 1.0))]
		if d.has("sting_chance"):
			t += " %d%% of touches" % int(round(float(d.sting_chance) * 100.0))
		out.append(t)
	if str(d.get("ai", "")) == "latch":
		out.append("Sucked (%d s): -20%% damage" % int(d.get("latch_time", 10.0)))
	if d.has("inked_time"):
		out.append(("Inked (%d s): no glow" % int(d.inked_time)) + ("; ink %d/s" % int(d.ink_dps) if d.has("ink_dps") else ""))
	return ", ".join(out)


static func display_name(k: String) -> String:
	const NAMES := {"reef_fish": "Reef Fish", "urchin_float": "Floating Urchin", "crab": "Kelp Crab",
		"lions_mane": "Lion's Mane Jelly", "drowned_cutlass": "Drowned Cutlass", "drowned_musket": "Drowned Musketeer",
		"octopus": "Red Octopus", "lanternjaw": "Lanternfish"}
	return NAMES.get(k, k.replace("_", " ").capitalize())


func percent() -> int:
	return int(floor(100.0 * Game.seen.size() / maxf(1.0, entries.size())))


func open(on: bool) -> void:
	visible = on
	if on and sel < 0:
		for i in entries.size():
			if Game.seen.has(entries[i].key):
				sel = i
				break
	queue_redraw()


## First frame of a creature sheet (frames are laid out left to right).
static func frame_of(d: Dictionary) -> Rect2:
	var tex: Texture2D = d.tex
	var n := maxi(1, int(d.get("frames", 1)))
	return Rect2(0, 0, floorf(tex.get_width() / float(n)), tex.get_height())


func _sprite(d: Dictionary, box: Rect2, mod: Color) -> void:
	var src := frame_of(d)
	var k := minf(box.size.x / src.size.x, box.size.y / src.size.y)
	k = floorf(k) if k >= 1.0 else k
	var sz := (src.size * k).round()
	draw_texture_rect_region(d.tex, Rect2((box.position + (box.size - sz) / 2.0).round(), sz), src, mod)


func _text(s: String, p: Vector2, c := Color(0.86, 0.94, 1.0), sz := 8) -> void:
	draw_string(Game.font, p.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)


func _draw() -> void:
	_cells.clear()
	draw_rect(hud.screen_rect(), Color(0, 0.01, 0.03, 0.72))
	draw_rect(PANEL, Color(0.03, 0.08, 0.16, 0.95))
	draw_rect(PANEL, Color(0.32, 0.64, 0.86, 0.75), false, 1.0)
	var seen_n := Game.seen.size()
	_text("Fishapedia", PANEL.position + Vector2(10, 18), Color(0.55, 0.9, 1.0), 16)
	var pct := "%d%% encountered   (%d / %d)" % [percent(), seen_n, entries.size()]
	_text(pct, PANEL.position + Vector2(150, 14), Color(1.0, 0.84, 0.4))
	# progress bar
	var bar := Rect2(PANEL.position + Vector2(150, 18), Vector2(200, 4))
	draw_rect(bar, Color(0.06, 0.12, 0.22))
	draw_rect(Rect2(bar.position, Vector2(roundf(bar.size.x * seen_n / maxf(1.0, entries.size())), 4)), Color(1.0, 0.8, 0.35))
	_close = Rect2(PANEL.end.x - 18, PANEL.position.y + 4, 14, 12)
	draw_rect(_close, Color(0.3, 0.1, 0.12, 0.9))
	_text("x", _close.position + Vector2(4, 9), Color(1, 0.8, 0.8))
	_text(hud.touch_words("B / Esc to close"), PANEL.position + Vector2(400, 14), Color(0.6, 0.72, 0.84, 0.7))
	# grid, grouped by biome
	var clip := Rect2(PANEL.position.x + 4, GRID.y - 4, DETAIL_X - PANEL.position.x - 10, PANEL.end.y - GRID.y)
	var y := GRID.y - _scroll
	var last := ""
	var col := 0
	for i in entries.size():
		var e: Dictionary = entries[i]
		if e.biome != last:
			if col != 0:
				y += CELL
			col = 0
			last = e.biome
			if y > clip.position.y - 2 and y < clip.end.y:
				_text(BIOME_NAME[e.biome], Vector2(GRID.x, y + 8), Color(0.55, 0.85, 1.0, 0.9))
			y += 12
		var r := Rect2(GRID.x + col * CELL, y, CELL - 2, CELL - 2)
		if r.position.y >= clip.position.y - 1 and r.end.y <= clip.end.y + 1:
			var known: bool = Game.seen.has(e.key)
			draw_rect(r, Color(0.05, 0.11, 0.22, 0.85) if known else Color(0.03, 0.05, 0.1, 0.85))
			draw_rect(r, Color(1.0, 0.84, 0.4) if i == sel else Color(0.28, 0.52, 0.72, 0.7), false, 2.0 if i == sel else 1.0)
			_sprite(e.def, r.grow(-2), Color.WHITE if known else Color(0.0, 0.02, 0.05, 0.9))
			if not known:
				_text("?", r.position + Vector2(11, 18), Color(0.4, 0.55, 0.7, 0.8))
			if active_text(e.def) == "Night only":
				_moon(r.position + Vector2(r.size.x - 5, 5))
			_cells.append([r, i])
		col += 1
		if col >= COLS:
			col = 0
			y += CELL
	_rows_h = y + CELL + _scroll - GRID.y
	draw_line(Vector2(DETAIL_X - 4, GRID.y - 6), Vector2(DETAIL_X - 4, PANEL.end.y - 8), Color(0.32, 0.64, 0.86, 0.4))
	_draw_detail()


## A tiny crescent moon: marks night-only creatures in the grid.
func _moon(c: Vector2) -> void:
	draw_circle(c, 3.0, Color(0.95, 0.92, 0.7))
	draw_circle(c + Vector2(1.5, -1.0), 2.4, Color(0.03, 0.08, 0.16))


func _draw_detail() -> void:
	var x := DETAIL_X + 4
	var y := GRID.y
	if sel < 0:
		draw_multiline_string(Game.font, Vector2(x, y + 10), "Swim close to creatures (or let them come to you) to record them here.",
				HORIZONTAL_ALIGNMENT_LEFT, PANEL.end.x - x - 8, 8, -1, Color(0.6, 0.72, 0.84))
		return
	var e: Dictionary = entries[sel]
	var d: Dictionary = e.def
	var known: bool = Game.seen.has(e.key)
	var box := Rect2(x, y, PANEL.end.x - x - 10, 74)
	draw_rect(box, Color(0.02, 0.06, 0.13, 0.8))
	draw_rect(box, Color(0.28, 0.52, 0.72, 0.6), false, 1.0)
	if known and d.has("true_form"):
		var half := Rect2(box.position, Vector2(box.size.x / 2.0, box.size.y))
		_sprite(d, half.grow(-6), Color.WHITE)
		var tf := {"tex": Game.tex("res://" + str(d.true_form)), "frames": d.get("frames", 1)}
		var right := Rect2(half.position + Vector2(half.size.x, 0), half.size)
		_sprite(tf, right.grow(-6), Color.WHITE)
		_text("at noon", right.position + Vector2(4, right.size.y - 4), Color(1.0, 0.84, 0.4))
	else:
		_sprite(d, box.grow(-6), Color.WHITE if known else Color(0.0, 0.02, 0.05, 0.9))
	y += 84
	if not known:
		_text("???", Vector2(x, y + 10), Color(0.8, 0.9, 1.0), 16)
		draw_multiline_string(Game.font, Vector2(x, y + 30), ("Not fought yet. Sleeps somewhere in %s.\nFind it and wake it to record it." if e.biome == "bosses" else "Not encountered yet. Lives in %s.\nSwim within reach of it to record it.") % BIOME_NAME[e.home],
				HORIZONTAL_ALIGNMENT_LEFT, box.size.x, 8, -1, Color(0.6, 0.72, 0.84))
		return
	_text(e.name, Vector2(x, y + 10), Color(0.9, 0.97, 1.0), 16)
	y += 20
	var hostile: bool = str(d.get("disposition", "")) == "hostile"
	var temper := "Hostile" if hostile else ("Shy" if str(d.get("disposition", "")) == "friendly" else "Passive - bites back")
	if e.biome == "bosses":
		temper = "Boss #%d" % int(d.get("boss_n", 1))
	elif e.biome == "npcs":
		temper = "NPC - friendly"
	var rows := [["Biome", BIOME_NAME[e.home]], ["Weight", "%s kg" % _kg(float(d.get("kg", 1.0)))],
		["Life", str(int(d.get("hp", 1)))], ["Damage", damage_text(d)],
		["Temper", temper], ["Rarity", str(d.get("rarity_name", "Common"))]]
	var act := active_text(d)
	if act != "":
		rows.append(["Active", act])
	var inf := inflicts_text(d)
	if inf != "":
		rows.append(["Inflicts", inf])
	var eats := eats_text(d)
	if eats != "":
		rows.append(["Eats", eats])
	var found := found_text(d)
	if found != "":
		rows.append(["Found", found])
	for rr in rows:
		_text(rr[0], Vector2(x, y + 9), Color(0.55, 0.85, 1.0))
		var col := Color(1.0, 0.6, 0.55) if rr[0] == "Temper" and hostile else Color(0.9, 0.95, 1.0)
		if rr[0] == "Rarity":
			col = RARITY_COL.get(str(d.get("rarity", "common")), col)
		elif rr[0] == "Active" and rr[1] == "Night only":
			col = Color(0.75, 0.8, 1.0)
		elif rr[0] == "Inflicts":
			col = Color(1.0, 0.65, 0.5)
		var vw: float = box.size.x - 50.0                      # long values (Found, Inflicts) wrap
		var lines := maxi(1, int(ceil(Game.font.get_string_size(str(rr[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x / vw)))
		if lines == 1:
			_text(rr[1], Vector2(x + 50, y + 9), col)
		else:
			draw_multiline_string(Game.font, Vector2(x + 50, y + 9), str(rr[1]), HORIZONTAL_ALIGNMENT_LEFT, vw, 8, -1, col)
		y += 11 + (lines - 1) * 10
	var drops: Array = d.get("drops", []).duplicate()
	var one: Array = d.get("drop_one", [])                  # one of these, each as likely
	for id in one:
		drops.append([id, 1.0 / one.size(), 1, 1])
	if not drops.is_empty():
		_text("Drops", Vector2(x, y + 9), Color(0.55, 0.85, 1.0))
		var dx := x + 50.0
		for dr in drops:
			if not Game.items.has(dr[0]):
				continue
			var tex: Texture2D = Game.items[dr[0]].tex
			Slot.draw_fit(self, tex, Vector2(dx + 6, y + 6), 11.0)
			_text("%d%%" % int(round(float(dr[1]) * 100.0)), Vector2(dx + 13, y + 9), Color(0.75, 0.85, 0.95))
			dx += 38.0
			if dx > PANEL.end.x - 40:
				dx = x + 50.0
				y += 13
		y += 13
	draw_multiline_string(Game.font, Vector2(x, y + 12), hud.touch_words(str(d.get("desc", ""))), HORIZONTAL_ALIGNMENT_LEFT,
			box.size.x, 8, maxi(1, int((PANEL.end.y - y - 12) / 10.0)), Color(0.66, 0.78, 0.9))


static func _kg(v: float) -> String:
	return ("%.1f" % v) if v < 10.0 else str(int(round(v)))


func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	if e.button_index == MOUSE_BUTTON_WHEEL_DOWN or e.button_index == MOUSE_BUTTON_WHEEL_UP:
		var view_h := PANEL.end.y - GRID.y
		_scroll = clampf(_scroll + (CELL if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -CELL), 0.0, maxf(0.0, _rows_h - view_h))
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if _close.has_point(e.position) or not PANEL.has_point(e.position):
			hud.toggle_fishapedia(false)
		for c in _cells:
			if c[0].has_point(e.position):
				sel = c[1]
	accept_event()
	queue_redraw()
