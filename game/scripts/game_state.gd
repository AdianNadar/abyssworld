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

const INV_SIZE := 40
const HOTBAR := 10
const EQUIP_SLOTS := ["head", "body", "legs", "acc1", "acc2"]
const BASE_STATS := {"defense": 0.0, "regen": 1.0, "speed": 100.0, "warmth": 0.0}   # regen = life/second, speed = %, warmth = % cold resistance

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


func _ready() -> void:
	_setup_input()
	font = load("res://assets/ui/pixel_font.fnt")
	var f := FileAccess.open("res://assets/items/items.json", FileAccess.READ)
	for d in JSON.parse_string(f.get_as_text()):
		d["tex"] = load("res://" + d.icon)
		items[d.name] = d
	recipes = _json("res://assets/items/recipes.json")
	for d in _json("res://assets/creatures/creatures.json") + _json("res://assets/creatures/fauna.json") \
			+ _json("res://assets/creatures/arctic.json"):
		d["tex"] = load("res://" + d.file)
		if d.category != "creature":
			continue
		var gp: String = "res://" + d.file.replace(".png", "_glow.png")
		if ResourceLoader.exists(gp):
			d["glow_tex"] = load(gp)
		creatures[d.name] = d
	inv.resize(INV_SIZE)
	for s in EQUIP_SLOTS:
		equip[s] = null
	for pair in [["gold_trident", 1], ["shell_shovel", 1], ["reef_excavator", 1], ["glow_lantern", 12],
			["sand", 80], ["hardsand", 40], ["coralstone", 60], ["sand_wall", 60], ["kelp_fiber", 6]]:
		add_item(pair[0], pair[1])
	var i := 20
	for id in ["shell_helm", "scale_mail", "fin_greaves", "pearl_charm", "current_anklet"]:
		inv[i] = {"id": id, "n": 1}
		i += 1


func _json(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	return JSON.parse_string(f.get_as_text()) if f else []


func _setup_input() -> void:
	var binds := {
		"move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"swim_up": [KEY_W, KEY_UP], "swim_down": [KEY_S, KEY_DOWN],
		"dash": [KEY_SPACE, KEY_SHIFT], "regen": [KEY_R],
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


## Slot refs: {"kind": "inv", "key": int} or {"kind": "equip", "key": "head"|"body"|"legs"|"acc1"|"acc2"}
func get_slot(ref: Dictionary):
	return inv[ref.key] if ref.kind == "inv" else equip[ref.key]


func set_slot(ref: Dictionary, v) -> void:
	if ref.kind == "inv":
		inv[ref.key] = v
	else:
		equip[ref.key] = v


func accepts(ref: Dictionary, stack) -> bool:
	if stack == null or ref.kind == "inv":
		return true
	var d: Dictionary = items[stack.id]
	var key: String = ref.key
	if key.begins_with("acc"):
		return d.type == "accessory"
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
	if b == null and n < a.n and to.kind == "inv":
		set_slot(to, {"id": a.id, "n": n})
		a.n -= n
	elif b != null and b.id == a.id and to.kind == "inv":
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


# ------------------------------------------------------------------ stats & life
func stats() -> Dictionary:
	var s := BASE_STATS.duplicate()
	for k in EQUIP_SLOTS:
		var st = equip[k]
		if st == null:
			continue
		var d: Dictionary = items[st.id]
		for stat in ["defense", "regen", "speed", "warmth"]:
			if d.has(stat):
				s[stat] += float(d[stat])
	return s


## Defense absorbs half its value from each hit (minimum 1 damage). Returns damage taken.
func damage(amount: float) -> float:
	var d := maxf(1.0, amount - stats().defense * 0.5)
	life = maxf(0.0, life - d)
	regen_delay = 4.0
	life_changed.emit()
	hurt.emit()
	return d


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
	regen_delay -= delta
	if life < max_life and regen_delay <= 0.0:
		life = minf(max_life, life + stats().regen * delta)
		life_changed.emit()
	if Input.is_action_just_pressed("debug_hurt") and world:
		world.hurt_player(15.0, world.player.global_position + Vector2(10, 0))
