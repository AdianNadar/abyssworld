extends Node
## Global game state (autoload "Game"): item database, inventory, equipment,
## stats (defense / regen / speed), life, and input bindings.

signal inventory_changed
signal selected_changed
signal stats_changed
signal life_changed
signal popup(world_pos: Vector2, text: String, color: Color)
signal hurt
signal biome_loaded(title: String)
signal biome_entered(title: String)   # crossed into another biome of the full world

const INV_SIZE := 40
const HOTBAR := 10
const EQUIP_SLOTS := ["head", "body", "legs", "acc1", "acc2", "acc3", "acc4", "acc5", "acc6", "acc7", "mount", "hook"]
const PLAYER_KG := 30.0
## Timed effects on the player (shown with their time left under the hotbar).
const BUFFS := {
	"juiced": {"name": "Juiced", "good": true, "desc": "+15% speed, double regeneration, +5% damage, +10% mining speed"},
	"seasick": {"name": "Seasick", "good": false, "desc": "Can't drink more fish juice yet"},
	"dark_lure": {"name": "Dark Lure", "good": false, "desc": "Holding the Evil Pearl: creatures notice you from twice as far; passive ones attack"},
	"finned": {"name": "Finned", "good": true, "desc": "+20% swim speed; creatures notice you from 10% further away"},
	"snacked": {"name": "Snacked", "good": true, "desc": "+10% attack speed, damage and regen; +5% speed and everything else"},
	"scalding": {"name": "Scalding", "good": false, "desc": "Superheated vent water: hurts more the closer you get"},
	"burned": {"name": "Burned", "good": false, "desc": "Touched magma: 4 damage per second", "dps": 4.0},
	"vaporising": {"name": "Vaporising", "good": false, "desc": "Inside a vent opening: 25 damage per second", "dps": 25.0},
	"guarded": {"name": "Guarded", "good": true, "desc": "Isopod armour set: take 50% less damage"},
	"angel_sting": {"name": "Stung Cold", "good": false, "desc": "A sea angel's sting: 50% slower"},
	"stung": {"name": "Stung", "good": false, "desc": "A ghost eel's sting: 3 damage per second", "dps": 3.0},
}
## Creature weights (kg), for Octo's Arm pulls and the Fishapedia. Name first, then group.
const CREATURE_KG := {
	"fish_yellow": 0.3, "fish_orange": 0.3, "fish_blue": 0.3, "fish_pink": 0.3, "spikefin": 2.0, "puffer": 1.2,
	"lanternjaw": 6.0, "dolphin": 150.0, "sunfish": 250.0, "lumpsucker": 2.5, "wrasse": 0.5, "damselfish": 0.1,
	"kelp_perch": 0.8, "dogfish": 4.0, "rockfish": 3.0, "seabass": 6.0, "lionfish": 1.0, "clownfish": 0.1,
	"stonefish": 2.0, "blenny": 0.1, "crab": 0.8, "rock_crab": 1.0, "rock_crab_large": 3.0, "seastar": 0.4,
	"urchin": 0.3, "urchin_float": 0.3, "penguin": 25.0, "greenland_shark": 700.0, "walrus": 1200.0,
	"walrus_calf": 150.0, "narwhal": 1000.0, "lions_mane": 50.0, "sea_spider": 40.0, "sea_spider_young": 8.0,
	"arctic_char": 2.0, "cod": 5.0, "bull_shark": 230.0, "barracuda": 20.0, "ghostfish": 4.0, "red_snapper": 5.0,
	"octopus": 15.0, "drowned_cutlass": 60.0, "drowned_musket": 60.0,
	"whitetip": 20.0, "moray": 12.0, "tang": 0.6, "cardinalfish": 0.05, "chromis": 0.05, "fairy_basslet": 0.05,
	"seahorse": 0.02, "reef_snail": 0.1, "ghost_eel": 6.0, "bonefish": 0.5, "grouper": 90.0, "grouper_young": 12.0, "king_crabnaut": 4000.0, "crab_knight": 35.0,
	"ghost_louse": 1.5, "ghost_louse_large": 6.0, "plankton": 0.001, "krill": 0.002,
	"kelp_bass": 3.0, "greenling": 0.3, "sea_cucumber": 0.5, "moss_monster": 8.0, "wolffish": 15.0,
	"arctic_anemone": 0.5, "blobfish": 2.0, "greenland_shark_young": 120.0, "sea_angel": 0.001,
}
## Not fish (no fish guts): mammals, birds, crustaceans, echinoderms, cnidarians, ghosts.
const NOT_FISH := ["dolphin", "penguin", "walrus", "walrus_calf", "narwhal", "lions_mane", "sea_spider",
	"sea_spider_young", "octopus", "drowned_cutlass", "drowned_musket", "bonefish"]
const BASE_STATS := {"defense": 0.0, "regen": 1.0, "speed": 100.0, "warmth": 0.0, "dash_range": 100.0, "dash_recharge": 100.0,
	"knockback_resist": 0.0, "mining_speed": 0.0, "mining_range": 0.0, "light_bonus": 0.0, "scanner": 0.0, "crab_resist": 0.0}   # last three: % bonuses   # regen = life/second, speed = %, warmth = % cold resistance

## Cold (Arctic Waters). `cold` 0 = warm .. 1 = frozen. The world sets `cold_exposure` from
## the biome (0 elsewhere) and `cold_warmth` (0..1) near heat sources (the Tide Beacon).
## Gear with a "warmth" stat (%) slows chilling and lowers the ceiling; future warming items
## can set cold_warmth or call warm_up(). Cold only slows you: it never touches life.
const COLD := {
	"rise": 1.0 / 80.0,        # cold gained per second at full exposure (80 s to freeze)
	"recover": 1.0 / 14.0,     # cold lost per second out of the cold
	"warm_recover": 1.0 / 4.0, # cold lost per second at a heat source
	"max_slow": 0.45,          # movement penalty at full cold (45 % slower)
	"anim_slow": 0.35,         # swim animation slows a little too
}

var items := {}            # id -> item definition (assets/items/items.json)
var recipes: Array = []    # assets/items/recipes.json
var creatures := {}        # name -> creature definition (assets/creatures/creatures.json)
var inv: Array = []        # null or {"id": String, "n": int}
var equip := {}            # slot -> stack or null
var selected := 0
var max_life := 100.0
var life := 100.0
var font: Font            # Abyssal Pixel (assets/ui/pixel_font.fnt), size 8 = 1x
var regen_delay := 0.0     # regeneration pauses briefly after taking damage
var ui_blocking := false   # true while the mouse is over UI (world ignores clicks)
var world: Node = null
var cold := 0.0
var cold_exposure := 0.0
var cold_warmth := 0.0
var buffs := {}            # id -> {"t": seconds left (INF = while a condition holds), "max": seconds}
var seen := {}             # Fishapedia: bestiary key -> true once encountered
var riding := false        # on the dolphin mount
signal buffs_changed
signal encountered(key: String)
signal boss_started                 # a boss fight began: the HUD shows its title + health bar


func _ready() -> void:
	# The project opens windowed (so test runs never flash fullscreen); real play goes
	# fullscreen here. Tests: --shot=..., --windowed, or a test autoload.
	var args: Array = Array(OS.get_cmdline_args()) + Array(OS.get_cmdline_user_args())
	var testing: bool = args.has("--windowed") or args.has("--headless") or args.any(func(a): return str(a).begins_with("--shot")) \
			or ProjectSettings.has_setting("autoload/T")
	if not testing:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_setup_input()
	font = load("res://assets/ui/pixel_font.fnt")
	var f := FileAccess.open("res://assets/items/items.json", FileAccess.READ)
	for d in JSON.parse_string(f.get_as_text()):
		d["tex"] = load("res://" + d.icon)
		if d.has("held"):                                  # a bigger sprite for when it is in your hand
			d["held_tex"] = load("res://" + d.held)
		items[d.name] = d
	recipes = _json("res://assets/items/recipes.json")
	for d in _json("res://assets/creatures/creatures.json") + _json("res://assets/creatures/fauna.json") \
			+ _json("res://assets/creatures/arctic.json") + _json("res://assets/creatures/wrecks.json") \
			+ _json("res://assets/creatures/reef_under.json") + _json("res://assets/creatures/wrecks_under.json") \
			+ _json("res://assets/creatures/plankton.json") + _json("res://assets/creatures/kelp_under.json") \
			+ _json("res://assets/creatures/arctic_under.json") + _json("res://assets/creatures/crab_boss.json"):
		d["tex"] = load("res://" + d.file)
		if d.category != "creature":
			continue
		var gp: String = "res://" + d.file.replace(".png", "_glow.png")
		if ResourceLoader.exists(gp):
			d["glow_tex"] = load(gp)
		creatures[d.name] = d
		d["kg"] = float(CREATURE_KG.get(d.name, CREATURE_KG.get(str(d.get("group", "")), 1.0)))
		d["fish"] = _is_fish(d)
		if d.fish and not d.get("only_drops", false):  # every fish: 1 guts (unless its table is all it drops)
			var drops: Array = d.get("drops", []).duplicate()
			drops.append(["fish_guts", 1.0, 1, 1])
			d["drops"] = drops
		if d.has("glow_tex") and not d.get("only_drops", false):   # anything that glows: biog
			var dr: Array = d.get("drops", []).duplicate()
			dr.append(["biog", 1.0, 1, 2])
			d["drops"] = dr
	inv.resize(INV_SIZE)
	for s in EQUIP_SLOTS:
		equip[s] = null
	for pair in [["mini_trident", 1], ["reef_excavator", 1], ["shell_shovel", 1], ["octo_arm", 1],
			["fish_juice", 5], ["home_pearl", 1], ["evil_pearl", 1], ["glow_lantern", 12], ["sand", 80],
			["coralstone", 60], ["hardsand", 40], ["sand_wall", 60], ["kelp_fiber", 6], ["dolphin_mount", 1], ["loom", 1], ["deadmans_mining_kit", 1], ["fish_scanner", 1],
			["fish_juice", 10]]:
		add_item(pair[0], pair[1])
	equip["hook"] = {"id": "octo_arm", "n": 1}       # ready on Q / R from the start
	equip["mount"] = {"id": "dolphin_mount", "n": 1}
	var i := 20
	for id in ["shell_helm", "scale_mail", "fin_greaves", "pearl_charm", "current_anklet", "fleeting_charm", "neptune_wings",
			"ghostly_curse", "book_of_souls"]:
		inv[i] = {"id": id, "n": 1}
		i += 1
	equip["head"] = {"id": "iron_helmet", "n": 1}   # test kit: full iron, cutlass + harpoon on the hotbar
	equip["body"] = {"id": "iron_chestplate", "n": 1}
	equip["legs"] = {"id": "iron_tail", "n": 1}
	for pair in [["cutlass", 8], ["harpoon", 9]]:
		var moved = inv[pair[1]]
		inv[pair[1]] = {"id": pair[0], "n": 1}
		if moved != null:
			add_item(moved.id, moved.n)
	for id in ["crab_lance", "sand_launcher", "crabulet"]:    # test kit: King Crabnaut's special drops
		add_item(id, 1)


func _json(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else []


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"swim_up": [KEY_W, KEY_UP], "swim_down": [KEY_S, KEY_DOWN],
		"dash": [KEY_SPACE, KEY_SHIFT], "regen": [KEY_F8], "ride": [KEY_R], "hook": [KEY_Q], "pause": [KEY_P],
		"inventory": [KEY_I, KEY_TAB, KEY_E], "map": [KEY_M], "debug_hurt": [KEY_K],
		"craft": [KEY_C],
	}
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in binds[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


# ------------------------------------------------------------------ inventory
func add_item(id: String, n: int) -> int:
	var stack: int = int(items[id].stack)
	for i in INV_SIZE:
		var s = inv[i]
		if n > 0 and s != null and s.id == id and s.n < stack:
			var k := mini(n, stack - s.n)
			s.n += k
			n -= k
	for i in INV_SIZE:
		if n > 0 and inv[i] == null:
			var k := mini(n, stack)
			inv[i] = {"id": id, "n": k}
			n -= k
	inventory_changed.emit()
	return n


func count_item(id: String) -> int:
	var c := 0
	for s in inv:
		if s != null and s.id == id:
			c += s.n
	return c


func remove_item(id: String, n: int) -> void:
	for i in range(INV_SIZE - 1, -1, -1):
		var s = inv[i]
		if n > 0 and s != null and s.id == id:
			var k := mini(n, s.n)
			s.n -= k
			n -= k
			if s.n <= 0:
				inv[i] = null
	inventory_changed.emit()


func can_add(id: String, n: int) -> bool:
	var stack: int = int(items[id].stack)
	for s in inv:
		if s == null:
			n -= stack
		elif s.id == id:
			n -= stack - s.n
	return n <= 0


# ------------------------------------------------------------------ crafting
func has_station(station: String) -> bool:
	return station == "" or (world != null and world.near_station(station))


func can_craft(r: Dictionary) -> bool:
	if not has_station(r.get("station", "")):
		return false
	for ing in r.inputs:
		if count_item(ing[0]) < int(ing[1]):
			return false
	return can_add(r.output, int(r.count))


func craft(r: Dictionary) -> bool:
	if not can_craft(r):
		return false
	for ing in r.inputs:
		remove_item(ing[0], int(ing[1]))
	add_item(r.output, int(r.count))
	return true


func selected_def():
	var s = inv[selected]
	return null if s == null else items[s.id]


func consume_selected(n := 1) -> void:
	var s = inv[selected]
	if s == null:
		return
	s.n -= n
	if s.n <= 0:
		inv[selected] = null
	inventory_changed.emit()


## Hotbar keys / wheel.
func select(i: int) -> void:
	selected = posmod(i, HOTBAR)
	selected_changed.emit()


## Clicking any inventory slot makes it the item in use (place/use it without moving it
## to the hotbar).
func select_any(i: int) -> void:
	selected = clampi(i, 0, INV_SIZE - 1)
	selected_changed.emit()


## Slot refs: {"kind": "inv", "key": int}, {"kind": "equip", "key": "head"|..|"acc7"|"mount"|"hook"}
## or {"kind": "chest", "key": int} (the chest that is open right now, `chest`).
var chest = null                  # Array storage of the open chest, or null
var chest_cell := Vector2i(-1, -1)


func get_slot(ref: Dictionary):
	if ref.kind == "chest":
		return chest[ref.key] if chest != null and ref.key < chest.size() else null
	return inv[ref.key] if ref.kind == "inv" else equip[ref.key]


func set_slot(ref: Dictionary, v) -> void:
	if ref.kind == "inv":
		inv[ref.key] = v
	elif ref.kind == "chest":
		if chest != null:
			chest[ref.key] = v
	else:
		equip[ref.key] = v


func accepts(ref: Dictionary, stack) -> bool:
	if stack == null or ref.kind == "inv" or ref.kind == "chest":
		return true
	var d: Dictionary = items[stack.id]
	var key: String = ref.key
	if key.begins_with("acc"):
		return d.type == "accessory"
	if key == "mount":
		return d.type == "mount"
	if key == "hook":
		return d.type == "hook"
	return d.type == "armor" and d.slot == key


## Moves `n` items (default: the whole stack) from one slot to another: merges equal
## stacks up to the stack limit, splits into an empty slot, otherwise swaps.
func move(from: Dictionary, to: Dictionary, n := -1) -> void:
	var a = get_slot(from)
	var b = get_slot(to)
	if a == null or from == to:
		return
	if n < 0 or n > a.n:
		n = a.n
	if b == null and n < a.n and to.kind != "equip":
		set_slot(to, {"id": a.id, "n": n})
		a.n -= n
	elif b != null and b.id == a.id and to.kind != "equip":
		var k := mini(int(items[a.id].stack) - b.n, n)
		b.n += k
		a.n -= k
		if a.n <= 0:
			set_slot(from, null)
	else:
		if not accepts(to, a) or not accepts(from, b):
			return
		set_slot(to, a)
		set_slot(from, b)
	inventory_changed.emit()
	stats_changed.emit()
	_apply_curse()


# ------------------------------------------------------------------ stats & life
var scan := {}                    # Fish Scanner readout (world._scan_tick): hostile / passive / radius


func stats() -> Dictionary:
	var s := BASE_STATS.duplicate()
	for k in EQUIP_SLOTS:
		var st = equip[k]
		if st == null:
			continue
		var d: Dictionary = items[st.id]
		if d.type in ["mount", "hook"]:
			continue
		for stat in ["defense", "regen", "speed", "warmth", "dash_range", "dash_recharge", "knockback_resist", "mining_speed", "mining_range", "light_bonus", "scanner", "crab_resist"]:
			if d.has(stat):
				s[stat] += float(d[stat])
	if wearing_set("crabplate"):                       # Crabplate set: +5 defense, 5% slower
		s.defense += 5.0
		s.speed -= 5.0
	if buffs.has("juiced"):
		s.speed += 15.0
		s.regen *= 2.0
	if buffs.has("finned"):
		s.speed += 20.0
	if buffs.has("snacked"):
		s.speed += 5.0
		s.regen *= 1.1
		s.defense *= 1.05
		s.warmth += 5.0
		s.dash_range += 5.0
		s.dash_recharge += 5.0
	return s


## Attack speed multiplier (Snacked: +10%): weapon cooldowns and tool swings are divided by it.
## Mining speed multiplier: 10% faster than the base for everyone, +10% while Juiced,
## +5% while Snacked (its "everything else").
func mining_speed() -> float:
	var k := 1.1
	if buffs.has("juiced"):
		k *= 1.1
	if buffs.has("snacked"):
		k *= 1.05
	return k * (1.0 + float(stats().mining_speed) / 100.0)    # Deadman's Mining Kit: +400%


func attack_speed() -> float:
	return 1.1 if buffs.has("snacked") else 1.0


## Zone effects (vent heat): shown while `on`, gone the moment you leave. dps 0 = keep the table's.
func zone(id: String, on: bool, dps := 0.0) -> void:
	if on:
		if not buffs.has(id):
			add_buff(id, INF)
		if dps > 0.0:
			buffs[id]["dps"] = dps
	elif buffs.has(id):
		clear_buff(id)


## Evil Pearl held: creatures notice from this many times as far, passive ones turn hostile.
func lure_k() -> float:
	return (2.0 if buffs.has("dark_lure") else 1.0) * (0.5 if cursed() else 1.0) * (1.1 if buffs.has("finned") else 1.0) \
		* (0.1 if not boss.is_empty() else 1.0)      # in a boss fight other creatures barely notice you


## The boss fight in progress: {name, hp, max} (empty when there is none).
var boss := {}


func start_boss(title: String, hp: int) -> void:
	boss = {"name": title, "hp": float(hp), "max": float(hp)}
	boss_started.emit()


func boss_hp(hp: float) -> void:
	if not boss.is_empty():
		boss.hp = clampf(hp, 0.0, boss.max)


func end_boss() -> void:
	boss = {}


## Ghostly Curse equipped: half max life, creatures notice you from half as far, you glow.
func cursed() -> bool:
	for k in EQUIP_SLOTS:
		var st = equip[k]
		if st != null and items[st.id].get("curse", false):
			return true
	return false


func _apply_curse() -> void:
	var m := 50.0 if cursed() else 100.0
	if m != max_life:
		max_life = m
		life = minf(life, max_life)
		life_changed.emit()


func lured() -> bool:
	return buffs.has("dark_lure")


## Damage multiplier from effects (Juiced: +5%).
func damage_mult() -> float:
	return (1.05 if buffs.has("juiced") else 1.0) * (1.1 if buffs.has("snacked") else 1.0)


func add_buff(id: String, t: float) -> void:
	buffs[id] = {"t": t, "max": t}
	buffs_changed.emit()
	stats_changed.emit()


func clear_buff(id: String) -> void:
	if buffs.erase(id):
		buffs_changed.emit()
		stats_changed.emit()


## Use the selected consumable / utility item (left click). Returns true if it was used.
func use_item(d: Dictionary) -> bool:
	if d.type == "consumable":
		if d.has("buff") and d.has("sick_time") and buffs.has("seasick"):     # juice: not while seasick
			popup.emit(world.player.global_position + Vector2(0, -14), "Too seasick!", Color(0.6, 0.95, 0.5))
			return false
		life = minf(max_life, life + float(d.get("heal", 0)))
		life_changed.emit()
		if world and float(d.get("heal", 0)) > 0.0:
			popup.emit(world.player.global_position + Vector2(0, -14), "+%d" % int(d.get("heal", 0)), Color(0.4, 1, 0.5))
		if d.has("buff"):
			add_buff(str(d.buff), float(d.buff_time))
		if d.has("sick_time"):
			add_buff("seasick", maxf(float(d.sick_time), float(buffs.get("seasick", {"t": 0.0}).t)))
		consume_selected()
		return true
	return false


## Fishapedia entry a creature belongs to (colour/size variants share one).
func bestiary_key(d: Dictionary) -> String:
	var n: String = d.name
	if n.begins_with("rock_crab"):
		return "rock_crab"
	if n.begins_with("fish_"):
		return "reef_fish"
	if d.has("group") and str(d.group) != "":
		return str(d.group)
	return n


func encounter(d: Dictionary) -> void:
	var k := bestiary_key(d)
	if not seen.has(k):
		seen[k] = true
		encountered.emit(k)


func _is_fish(d: Dictionary) -> bool:
	if d.name in NOT_FISH:
		return false
	return not (str(d.get("ai", "")) in ["crawler", "drift", "urchin", "traverse"])


## Defense absorbs half its value from each hit (minimum 1 damage). Returns damage taken.
func damage(amount: float) -> float:
	var d := maxf(1.0, amount - stats().defense * 0.5)
	if buffs.has("guarded"):
		d = maxf(1.0, d * 0.5)
	if wearing_set("isopod"):                         # the shell closes up: Guarded for 2 s after a hit
		add_buff("guarded", 2.0)
	life = maxf(0.0, life - d)
	regen_delay = 4.0
	life_changed.emit()
	hurt.emit()
	return d


## True while the head, body and legs pieces of armour set `id` (item `set`) are all worn.
func wearing_set(id: String) -> bool:
	for sl in ["head", "body", "legs"]:
		var st = equip.get(sl)
		if st == null or str(items.get(st.id, {}).get("set", "")) != id:
			return false
	return true


var _dot_acc := 0.0
var _dot_t := 0.0


## Damage over time from burning / scalding / vaporising (armour doesn't help against heat).
func _tick_dots(delta: float) -> void:
	var dps := 0.0
	for k in buffs:
		dps += float(buffs[k].get("dps", BUFFS.get(k, {}).get("dps", 0.0)))
	if dps <= 0.0 or world == null:
		_dot_acc = 0.0
		return
	_dot_acc += dps * delta
	_dot_t += delta
	if _dot_acc >= 1.0 and (_dot_t >= 0.4 or _dot_acc >= 5.0):
		var n := floorf(_dot_acc)
		_dot_acc -= n
		_dot_t = 0.0
		life = maxf(0.0, life - n)
		regen_delay = 4.0
		life_changed.emit()
		popup.emit(world.player.global_position + Vector2(randf_range(-4, 4), -12), str(int(n)), Color(1, 0.55, 0.2))


## Fraction of movement speed lost to the cold right now.
func cold_slow() -> float:
	return cold * float(COLD.max_slow)


func warm_up(amount: float) -> void:
	cold = maxf(0.0, cold - amount)


func _tick_cold(delta: float) -> void:
	var resist := clampf(float(stats().warmth) / 100.0, 0.0, 1.0)
	var target := cold_exposure * (1.0 - resist) * (1.0 - cold_warmth)
	if cold < target:
		cold = minf(target, cold + float(COLD.rise) * cold_exposure * (1.0 - resist) * delta)
	else:
		var rate := lerpf(float(COLD.recover), float(COLD.warm_recover), cold_warmth)
		cold = maxf(target, cold - rate * delta)


func _process(delta: float) -> void:
	_tick_cold(delta)
	var held = selected_def()
	var lure: bool = held != null and held.get("use", "") == "lure"
	if lure and not buffs.has("dark_lure"):
		add_buff("dark_lure", INF)
	elif not lure and buffs.has("dark_lure"):
		clear_buff("dark_lure")
	for k in buffs.keys():
		if is_inf(float(buffs[k].t)):
			continue
		buffs[k].t -= delta
		if buffs[k].t <= 0.0:
			clear_buff(k)
	_tick_dots(delta)
	regen_delay -= delta
	if life < max_life and regen_delay <= 0.0:
		life = minf(max_life, life + stats().regen * delta)
		life_changed.emit()
	if Input.is_action_just_pressed("debug_hurt") and world:
		world.hurt_player(15.0, world.player.global_position + Vector2(10, 0))
