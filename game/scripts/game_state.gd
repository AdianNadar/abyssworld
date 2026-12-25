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
const EQUIP_SLOTS := ["head", "body", "legs", "acc1", "acc2", "acc3", "acc4", "acc5", "acc6", "acc7", "mount", "hook", "pet", "potion",
	"ammo1", "ammo2", "ammo3"]   # ammo slots: stacks of ammo items (is_ammo), used before the bag
const PLAYER_KG := 30.0
## Timed effects on the player (shown with their time left under the hotbar).
const BUFFS := {
	"dashy": {"name": "Dashing", "good": true, "desc": "Dashes recharge 20% sooner, go 25% further and 30% faster"},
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
	"venom": {"name": "Venom", "good": false, "desc": "A stonefish's sting: 3 damage per second", "dps": 3.0},
	"toxic": {"name": "Toxic", "good": true, "desc": "Poison Potion: anything that touches you is poisoned (5 damage a second for 10 s)"},
	"regenerating": {"name": "Regenerating", "good": true, "desc": "Regeneration Potion: +0.7 life per second"},
	"tide_flow": {"name": "Tide Flow", "good": true, "desc": "Tide Regen Potion: your tide refills 20% faster"},
	"glowing": {"name": "Glowing", "good": true, "desc": "Glow Juice: your light shines twice as far"},
	"sucked": {"name": "Sucked", "good": false, "desc": "A cookie cutter shark is stuck to you: you deal 20% less damage"},
	"anti_icing": {"name": "Anti-Icing", "good": true, "desc": "Anti-Icing Juice: immune to the Arctic's cold"},
	"inked": {"name": "Inked", "good": false, "desc": "Strawberry squid ink: your glow is snuffed out"},
	"evil_bind": {"name": "Evil Bind", "good": false, "desc": "A boss is fighting you: you can't place, mine or break blocks"},
	"frenzy": {"name": "Frenzy", "good": false, "desc": "Frenzying Potion: creatures spawn about 50% more"},
	"jetting": {"name": "Jetting", "good": false, "desc": "Blasted by your Pressure Jet: you can steer, but can't use items"},
	"burst": {"name": "Burst!", "good": false, "desc": "Launched by a Burst Statue: you can't swim, attack or use items"},
}
## Creature weights (kg), for Octo's Arm pulls and the Fishapedia. Name first, then group.
const CREATURE_KG := {
	"fish_yellow": 0.3, "fish_orange": 0.3, "fish_blue": 0.3, "fish_pink": 0.3, "spikefin": 2.0, "puffer": 1.2,
	"lanternjaw": 6.0, "bottlenose_dolphin": 200.0, "bottlenose_dolphin_calf": 40.0, "spinner_dolphin": 80.0, "spinner_dolphin_calf": 20.0, "beluga": 1300.0, "beluga_calf": 150.0, "sunfish": 250.0, "bumphead_sunfish": 250.0, "sea_turtle": 160.0, "sea_turtle_baby": 1.0, "leatherback_turtle": 500.0, "leatherback_baby": 1.5, "nurse_shark": 110.0, "lumpsucker": 2.5, "wrasse": 0.5, "damselfish": 0.1,
	"kelp_perch": 0.8, "dogfish": 4.0, "rockfish": 3.0, "seabass": 6.0, "lionfish": 1.0, "clownfish": 0.1, "clarks_anemonefish": 0.1,
	"stonefish": 2.0, "blenny": 0.1, "crab": 0.8, "rock_crab": 1.0, "rock_crab_large": 3.0, "granulosa_star": 0.3, "reticulated_star": 0.5, "mosaic_star": 0.3, "blue_star": 0.4,
	"urchin": 0.3, "urchin_float": 0.3, "penguin": 25.0, "greenland_shark": 700.0, 
	"narwhal": 1000.0, "lions_mane": 50.0, "sea_spider": 40.0, "sea_spider_young": 8.0,
	"arctic_char": 2.0, "cod": 5.0, "bull_shark": 230.0, "barracuda": 20.0, "swordfish": 60.0, "ghostfish": 4.0, "red_snapper": 5.0,
	"octopus": 15.0, "gulper_eel": 8.0, "lanternshark": 3.0, "loosejaw": 2.0, "strawberry_squid": 1.5,
	"deep_angler": 12.0, "alfonsino": 1.5, "drowned_cutlass": 60.0, "drowned_musket": 60.0,
	"whitetip": 20.0, "lead_grey_shark": 20.0, "mantis_shrimp": 4.0, "moray": 12.0, "honeycomb_moray": 10.0, "sand_worm": 0.1, "tang": 0.6, "cardinalfish": 0.05, "chromis": 0.05, "fairy_basslet": 0.05,
	"blue_ringed_octopus": 0.1, "hatchetfish": 0.01, "flying_squid": 2.0, "flying_squid_baby": 0.3, "armhook_squid": 1.5, "armhook_squid_baby": 0.2, "bobtail_squid": 0.1, "bobtail_squid_baby": 0.02, "toothfish": 40.0, "pinktail_triggerfish": 1.5, "sargassum_triggerfish": 1.5, "dwarf_lionfish": 0.4, "black_triggerfish": 1.8, "rough_triggerfish": 1.8, "orangelined_triggerfish": 1.2, "midshipman": 1.5, "mangrove_snapper": 6.0, "fangtooth": 1.0, "pacific_seahorse": 0.03, "bigbelly_seahorse": 0.05, "knysna_seahorse": 0.02, "bartholomews_seahorse": 0.02, "reef_snail": 0.1, "ghost_eel": 6.0, "bonefish": 0.5, "grouper": 90.0, "grouper_young": 12.0, "king_crabnaut": 4000.0, "crab_knight": 35.0,
	"dead_swarm": 3000.0, "damned_fish": 1.0, "wrecked_mini": 0.1, "vengeful_snapper": 4.0,
	"ghost_louse": 1.5, "ghost_louse_large": 6.0, "plankton": 0.001, "krill": 0.002, "krill_school": 0.002,
	"kelp_bass": 3.0, "greenling": 0.3, "sea_cucumber": 0.5, "moss_monster": 8.0, "wolffish": 15.0,
	"arctic_anemone": 0.5, "blobfish": 2.0, "greenland_shark_young": 120.0, "sea_angel": 0.001,
	"flashlight_fish": 0.05, "glassy_sweeper": 0.05, "soldierfish": 0.2, "sculpin": 1.5, "woolly_sculpin": 1.0,
	"icefish": 1.2, "leafy_seadragon": 0.1, "lemon_shark": 160.0, "urchin_glow": 0.3, "granulosa_star_glow": 0.3, "reticulated_star_glow": 0.5, "mosaic_star_glow": 0.3, "blue_star_glow": 0.4,
	"port_jackson": 25.0, "scorpionfish": 1.8, "hammerhead": 450.0, "cookie_cutter": 0.6, "bat_ray": 90.0,
	"midnight_snapper": 4.0, "highhat": 0.3, "frilled_shark": 60.0, "moon_jelly": 0.6,
	"crystal_jelly": 0.5, "comb_jelly": 0.1, "flower_hat_jelly": 0.2, "box_jellyfish": 1.0, "crown_jellyfish": 1.5,
	"lions_mane_medium": 12.0, "lions_mane_small": 2.0,
}
## Not fish (no fish guts): mammals, birds, crustaceans, echinoderms, cnidarians, ghosts.
const NOT_FISH := ["bottlenose_dolphin", "bottlenose_dolphin_calf", "spinner_dolphin", "spinner_dolphin_calf", "beluga", "beluga_calf", "penguin", "narwhal", "lions_mane", "sea_spider",
	"sea_spider_young", "octopus", "drowned_cutlass", "drowned_musket", "bonefish", "moon_jelly",
	"crystal_jelly", "comb_jelly", "flower_hat_jelly", "box_jellyfish", "crown_jellyfish", "lions_mane_medium", "lions_mane_small"]
const BASE_STATS := {"defense": 0.0, "ink_resist": 0.0, "regen": 1.0, "speed": 100.0, "warmth": 0.0, "dash_range": 100.0, "dash_recharge": 100.0, "dash_speed": 100.0, "absorb": 0.0, "dash_guard": 0.0, "heat_immune": 0.0, "jetpack": 0.0,
	"knockback_resist": 0.0, "mining_speed": 0.0, "mining_range": 0.0, "light_bonus": 0.0, "scanner": 0.0, "dps_meter": 0.0, "hover": 0.0, "crab_resist": 0.0,
	"knockback": 0.0, "zoom_out": 0.0, "minion_damage": 0.0, "cold_immune": 0.0, "block": 0.0, "storm_zap": 0.0, "frostbite": 0.0,
	"depth_gauge": 0.0, "tide_bonus": 0.0, "tide_regen": 0.0, "pickup_range": 0.0, "attack_speed": 0.0, "swimometer": 0.0,
	"metal_detector": 0.0}   # % bonuses from light_bonus on: % bonuses   # regen = life/second, speed = %, warmth = % cold resistance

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
# Vital Pearls (art/items/vital.py, from giant clams): each one eaten adds VITAL_HP max life for good,
# up to VITAL_MAX. The extra life sits on top of the base 100 and shows as deep red hearts from the
# right end of the bar (hud _draw_hearts); it is lost first. Saved with the character.
const VITAL_HP := 10.0
const VITAL_MAX := 10
var vital := 0
# Tidal Charge (the "mana" of tidal weapons, e.g. the Icecaster): starts at TIDE_BASE, each Tidal Charm
# adds TIDE_STEP for good (up to TIDE_CAP). It refills all the time at tide_rate() points/s, which grows
# with the max but slower than it (bigger pools take a little longer to fill); TIDE_LOCK s after a
# tidal weapon use it neither refills nor restores. HUD: one orb per 5 points under the hearts.
const TIDE_BASE := 5
const TIDE_STEP := 5
const TIDE_CAP := 50
const TIDE_LOCK := 1.0
var tide_max := TIDE_BASE
var tide := float(TIDE_BASE)
var tide_lock := 0.0       # > 0: just used a tidal weapon, no refill yet
var tide_short := 0.0      # > 0: a tidal weapon was refused for want of tide (the HUD orbs flash)
var font: Font            # Abyssal Pixel (assets/ui/pixel_font.fnt), size 8 = 1x
var regen_delay := 0.0     # regeneration pauses briefly after taking damage
var input_locked := false  # true while the world map is open: the player can't move or act
var full_msg_ms := 0                    # last "Inventory full" popup (shown at most every 20 s)
var ui_blocking := false   # true while the mouse is over UI (world ignores clicks)
var world: Node = null
var cold := 0.0
var cold_exposure := 0.0
var cold_warmth := 0.0
var buffs := {}            # id -> {"t": seconds left (INF = while a condition holds), "max": seconds}
var got := {}              # item id -> true once the character has ever held it ("New! X" notice)
var seen := {}             # Fishapedia: bestiary key -> true once encountered
var riding := false        # on the dolphin mount
signal buffs_changed
signal new_item(id: String)   # first time this character gets an item (HUD "New! X")
signal encountered(key: String)
signal boss_started                 # a boss fight began: the HUD shows its title + health bar
signal chat(text: String, color: Color)   # a game message for the HUD message log (bottom left), e.g. "Finn was slain..."


func _ready() -> void:
	# The project opens windowed (so test runs never flash fullscreen); real play goes
	# fullscreen here. Tests (TEST_FLAGS, --windowed, or a test autoload) stay windowed.
	var args: Array = Array(OS.get_cmdline_args()) + Array(OS.get_cmdline_user_args())
	const TEST_FLAGS := ["--shot", "--structs", "--survey", "--biome", "--start", "--pearls", "--bosstest", "--tank", "--zoo", "--gallery", "--perf", "--furniture",
			"--props", "--swarm", "--visitor", "--touch"]          # every test world / photo mode stays windowed
	var testing: bool = args.has("--windowed") or args.has("--headless") \
			or args.any(func(a): return TEST_FLAGS.any(func(f): return str(a).begins_with(f))) \
			or ProjectSettings.has_setting("autoload/T")
	if not testing:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_setup_input()
	font = load("res://assets/ui/pixel_font.fnt")
	var f := FileAccess.open("res://assets/items/items.json", FileAccess.READ)
	for d in JSON.parse_string(f.get_as_text()):
		d["world_tex"] = load("res://" + d.icon)      # classic art in the world (dropped, held, placed)
		d["tex"] = tex("res://" + d.icon)              # inventory / UI icon: HD when assets_hd has one
		if d.has("held"):                                  # a bigger sprite for when it is in your hand
			d["held_tex"] = load("res://" + d.held)
		items[d.name] = d
	recipes = _json("res://assets/items/recipes.json")
	for d in _json("res://assets/creatures/creatures.json") + _json("res://assets/creatures/fauna.json") \
			+ _json("res://assets/creatures/arctic.json") + _json("res://assets/creatures/dolphins.json") + _json("res://assets/creatures/seahorses.json") + _json("res://assets/creatures/hunters.json") + _json("res://assets/creatures/triggerfish.json") + _json("res://assets/creatures/arctic_life.json") + _json("res://assets/creatures/rocky_life.json") + _json("res://assets/creatures/jellies.json") + _json("res://assets/creatures/sunfish.json") + _json("res://assets/creatures/turtles.json") + _json("res://assets/creatures/pelagic.json") + _json("res://assets/creatures/wrecks.json") \
			+ _json("res://assets/creatures/reef_under.json") + _json("res://assets/creatures/wrecks_under.json") \
			+ _json("res://assets/creatures/plankton.json") + _json("res://assets/creatures/kelp_under.json") \
			+ _json("res://assets/creatures/arctic_under.json") + _json("res://assets/creatures/crab_boss.json") \
			+ _json("res://assets/creatures/critters.json") + _json("res://assets/creatures/dead_swarm.json") + _json("res://assets/creatures/rare_visitors.json") \
			+ _json("res://assets/creatures/npcs.json") + _json("res://assets/creatures/night.json") + _json("res://assets/creatures/dark.json") + _json("res://assets/creatures/voltwing.json") + _json("res://assets/creatures/narwhal_king.json") + _json("res://assets/creatures/reef_colossus.json") + _json("res://assets/creatures/seap.json") + _json("res://assets/creatures/surface_fish.json") + _json("res://assets/creatures/starfish.json") + _json("res://assets/creatures/kelp_life.json"):
		d["tex"] = tex("res://" + d.file)
		if d.category != "creature":
			continue
		var gp: String = "res://" + d.file.replace(".png", "_glow.png")
		if ResourceLoader.exists(gp):
			d["glow_tex"] = tex(gp)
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
	for sl in EQUIP_SLOTS:
		equip[sl] = null
	var lf := FileAccess.open("res://data/looks.json", FileAccess.READ)
	if lf:
		looks = JSON.parse_string(lf.get_as_text())


## Per-session switches from god mode and the test worlds (clock speed / stop, spawn rate,
## the creature tank, input lock): cleared before every world so none leak into the next game.
func reset_session() -> void:
	clock_frozen = false
	clock_speed = 1.0
	spawn_rate = 1.0
	tank = false
	tank_calm = false
	input_locked = false
	zone_aggro = 1.0
	boss = {}


## Empty bag, no gear, full life, no effects: the state before a character is loaded.
func reset_player() -> void:
	inv.clear()
	inv.resize(INV_SIZE)
	for sl in EQUIP_SLOTS:
		equip[sl] = null
	trash = null
	reset_session()
	near_sundial = false
	buffs.clear()
	seen.clear()
	got.clear()
	selected = 0
	max_life = 100.0
	life = 100.0
	vital = 0
	tide_max = TIDE_BASE
	tide = float(TIDE_BASE)
	tide_lock = 0.0
	tide_short = 0.0
	cold = 0.0
	cold_exposure = 0.0
	cold_warmth = 0.0
	regen_delay = 0.0
	riding = false
	chest = null
	boss = {}
	scan = {}
	look = {"hair": 0, "skin": 0, "tail": 0, "top": 0}
	char_name = ""
	inventory_changed.emit()
	buffs_changed.emit()
	stats_changed.emit()
	life_changed.emit()


## A brand-new character: the starting gear only (the trident, juice and building bits wait
## in the starting chest beside the Tide Beacon of every new world).
func starter_kit() -> void:
	for pair in [["coral_pickaxe", 1], ["coral_shovel", 1], ["home_pearl", 1], ["sundial", 1]]:
		add_item(pair[0], pair[1])


## The developer test kit (test worlds, smoke tests, running game.tscn directly).
# ------------------------------------------------------------------ HD art (test)
## HD art: 2x textures in res://assets_hd/ (art scripts rendered with `py draw.py --hd`) are
## used in place of res://assets/ ones, wrapped so they keep their 1x size (HDTexture). Only
## assets that have an HD version change. Off: `--nohd` on the command line, or "hd_art": false
## in user://settings.json (Settings > HD art).
var _hd = null


func hd() -> bool:
	if _hd == null:
		_hd = not OS.has_feature("mobile")       # phones: classic art by default (HD = 4x the pixels)
		var f := FileAccess.open("user://settings.json", FileAccess.READ)
		if f:
			var cfg = JSON.parse_string(f.get_as_text())
			if cfg is Dictionary and cfg.get("touch") is Dictionary and cfg.touch.has("hd_art"):
				_hd = bool(cfg.touch.hd_art)             # (Touch saves every setting under "touch")
			elif cfg is Dictionary and cfg.has("hd_art"):
				_hd = bool(cfg.hd_art)
		if "--nohd" in OS.get_cmdline_user_args():
			_hd = false
		elif "--hd" in OS.get_cmdline_user_args():
			_hd = true
	return _hd


## load() for art: the HD version when HD art is on and one exists.
## Every creature (group "creatures"), gathered at most once per frame and shared: about 20
## systems (allies, pets, the boy, AI, attacks, the world) loop over it, often every frame.
## Read-only: never change the returned array.
var _cr_frame := -1
var _cr: Array = []
var _tg_frame := -1
var _tg: Array = []


## Cached per frame: keyed on the process AND physics frame, since freed creatures leave the
## tree between frames and a physics tick can run before the process counter moves on.
## A creature freed earlier in the same frame (free(), or freed by the engine) must never be
## handed out: a freed object passed to typed code crashed the Android build. So every cached
## hit is checked, and the list is rebuilt the moment any entry has gone.
func live_creatures() -> Array:
	var f := Engine.get_process_frames() * 100003 + Engine.get_physics_frames()
	if f != _cr_frame or not _all_valid(_cr):
		_cr_frame = f
		_cr = get_tree().get_nodes_in_group("creatures").filter(func(n): return not n.is_queued_for_deletion())
	return _cr


func _all_valid(a: Array) -> bool:
	for n in a:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			return false
	return true


## Creatures + props (training dummies, cushions): what player attacks can hit. Shared per frame.
func targets() -> Array:
	var f := Engine.get_process_frames() * 100003 + Engine.get_physics_frames()
	if f != _tg_frame or not _all_valid(_tg):
		_tg_frame = f
		_tg = live_creatures() + get_tree().get_nodes_in_group("props").filter(func(n): return not n.is_queued_for_deletion())
	return _tg


func tex(path: String) -> Texture2D:
	if hd() and path.begins_with("res://assets/"):
		var hp := path.replace("res://assets/", "res://assets_hd/")
		if ResourceLoader.exists(hp):
			var t := HDTexture.new()
			t.inner = load(hp)
			return t
	return load(path)


func give_test_kit() -> void:
	for pair in [["mini_trident", 1], ["coral_pickaxe", 1], ["coral_shovel", 1], ["octo_arm", 1],
			["fish_juice", 5], ["home_pearl", 1], ["evil_pearl", 1], ["glow_lantern", 12], ["sand", 80],
			["coralstone", 60], ["hardsand", 40], ["sand_wall", 60], ["kelp_fiber", 6], ["dolphin_mount", 1], ["loom", 1], ["deadmans_mining_kit", 1], ["fish_scanner", 1], ["dps_meter", 1],
			["fish_juice", 10], ["pocket_watch", 1], ["iron_hammer", 1], ["sundial", 1], ["spiky_mace", 1],
			["dragon_kelp", 1], ["anti_icing_juice", 3], ["sponge", 110], ["dummy", 1], ["large_dummy", 1], ["kelp_cushion", 10]]:
		add_item(pair[0], pair[1])
	equip["hook"] = {"id": "octo_arm", "n": 1}       # ready on Q / R from the start
	equip["mount"] = {"id": "dolphin_mount", "n": 1}
	var i := 20
	for id in ["coral_helmet", "coral_chestplate", "coral_tail", "healing_necklace", "current_anklet", "fleeting_charm", "neptune_wings",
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
	inventory_changed.emit()
	stats_changed.emit()


## Boss test loadout (world.gd `_boss_test`, --bosstest / F7): full Crabplate, accessories,
## potions, 3 Empty Ghost Pearls and a spread of weapons to try against The Dead Swarm.
func give_boss_kit() -> void:
	reset_player()
	var bar := [["crab_lance", 1], ["cutlass", 1], ["harpoon", 1], ["iron_spike", 1], ["sand_launcher", 1],
			["book_of_souls", 1], ["icecaster", 1], ["empty_ghost_pearl", 3], ["fish_juice", 10], ["iron_spear", 40]]
	for i in bar.size():
		inv[i] = {"id": bar[i][0], "n": bar[i][1]}
	for pair in [["kelp_lash", 1], ["fish_skinner", 1], ["coral_spear", 1], ["mini_trident", 1], ["fin_potion", 5],
			["crab_delight", 5], ["fish_snack", 5], ["cooked_urchin", 10], ["dynamite", 10], ["sulphur_screen", 10],
			["neptune_wings", 1], ["ghost_charmer", 1], ["fish_scanner", 1], ["burrowing_claws", 1],
			["isopod_helmet", 1], ["isopod_chestplate", 1], ["isopod_tail", 1],
			["iron_helmet", 1], ["iron_chestplate", 1], ["iron_tail", 1], ["home_pearl", 1]]:
		add_item(pair[0], pair[1])
	equip["head"] = {"id": "crabplate_helmet", "n": 1}
	equip["body"] = {"id": "crabplate_chestpiece", "n": 1}
	equip["legs"] = {"id": "crabplate_legs", "n": 1}
	var accs := ["crabulet", "current_anklet", "iron_plate", "fleeting_charm", "pocket_watch"]
	for i in accs.size():
		equip["acc%d" % (i + 1)] = {"id": accs[i], "n": 1}
	equip["potion"] = {"id": "fish_juice", "n": 10}
	equip["ammo1"] = {"id": "sand", "n": 999}
	equip["hook"] = {"id": "octo_arm", "n": 1}
	equip["mount"] = {"id": "dolphin_mount", "n": 1}
	selected = 0
	inventory_changed.emit()
	stats_changed.emit()
	life_changed.emit()


# ------------------------------------------------------------------ character (save files)
var char_name := ""
var look := {"hair": 0, "skin": 0, "tail": 0, "top": 0}   # option index per slot (data/looks.json)
var looks := {}
signal look_changed


const RENAMED := {"pearl_charm": "healing_necklace", "soul_resonation": "soul_resonance", "eld_fragment": "verdant_shell", "shell_shovel": "coral_shovel"}   # old item id -> new, for saves made before a rename


func _stack_ok(st) -> bool:
	if st is Dictionary and RENAMED.has(str(st.get("id", ""))):
		st.id = RENAMED[str(st.id)]
	return st is Dictionary and items.has(str(st.get("id", ""))) and int(st.get("n", 0)) > 0


func char_data() -> Dictionary:
	var eq := {}
	for sl in EQUIP_SLOTS:
		eq[sl] = equip[sl]
	return {"name": char_name, "look": look.duplicate(), "inv": inv.duplicate(true), "equip": eq.duplicate(true),
		"life": life, "seen": seen.keys(), "got": got.keys(), "selected": selected, "trash": trash, "tide_max": tide_max, "vital": vital}


func apply_char(d: Dictionary) -> void:
	reset_player()
	char_name = str(d.get("name", "Diver"))
	var lk: Dictionary = d.get("look", {})
	for k in look:
		look[k] = int(lk.get(k, 0))
	var src: Array = d.get("inv", [])
	for i in mini(src.size(), INV_SIZE):
		inv[i] = {"id": str(src[i].id), "n": int(src[i].n)} if _stack_ok(src[i]) else null
	var eq: Dictionary = d.get("equip", {})
	var stray: Array = []
	for sl in EQUIP_SLOTS:
		equip[sl] = null                             # so the one-of-each check never sees the last character's gear
	for sl in EQUIP_SLOTS:
		var st = eq.get(sl)
		var ok := _stack_ok(st)
		equip[sl] = {"id": str(st.id), "n": int(st.n)} if ok and accepts({"kind": "equip", "key": sl}, st) else null
		if ok and equip[sl] == null:
			stray.append({"id": str(st.id), "n": int(st.n)})
	for st in stray:                                 # older saves: a pet worn as an accessory moves to the Pet
		if equip.pet == null and accepts({"kind": "equip", "key": "pet"}, st):    # slot, anything else to the bag
			equip.pet = st
		else:
			add_item(st.id, st.n)
	for k in d.get("seen", []):
		seen[str(k)] = true
	for k in d.get("got", []):
		got[str(k)] = true
	mark_got()                                       # older saves: what you carry is not new
	selected = clampi(int(d.get("selected", 0)), 0, INV_SIZE - 1)
	var tr = d.get("trash")
	trash = {"id": str(tr.id), "n": int(tr.n)} if _stack_ok(tr) else null
	vital = clampi(int(d.get("vital", 0)), 0, VITAL_MAX)
	_apply_curse()
	life = clampf(float(d.get("life", max_life)), 1.0, max_life)
	tide_max = clampi(int(d.get("tide_max", TIDE_BASE)), TIDE_BASE, TIDE_CAP)
	tide = float(tide_max)
	inventory_changed.emit()
	stats_changed.emit()
	life_changed.emit()
	look_changed.emit()


## Palette-swap colours for a look: [src, dst] arrays (data/looks.json; fin follows the tail).
func look_colors(lk: Dictionary) -> Array:
	var src := PackedVector3Array()
	var dst := PackedVector3Array()
	if looks.is_empty():
		return [src, dst]
	var slots: Dictionary = looks.slots
	var pairs := []
	for slot in ["hair", "skin", "tail", "top"]:
		var opts: Array = looks.options[slot]
		var o: Dictionary = opts[clampi(int(lk.get(slot, 0)), 0, opts.size() - 1)]
		pairs.append([slots[slot], o.ramp])
		if slot == "tail":
			pairs.append([slots["fin"], o.fin])
	for pr in pairs:
		for i in mini(pr[0].size(), pr[1].size()):
			var a: Array = pr[0][i]
			var b: Array = pr[1][i]
			src.append(Vector3(a[0], a[1], a[2]) / 255.0)
			dst.append(Vector3(b[0], b[1], b[2]) / 255.0)
	return [src, dst]


const PALETTE_SHADER := preload("res://shaders/palette_swap.gdshader")


## A material that recolours the mermaid sheets to look `lk` (default: this character's).
func look_material(lk = null) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = PALETTE_SHADER
	set_look(m, look if lk == null else lk)
	return m


func set_look(m: ShaderMaterial, lk: Dictionary) -> void:
	var cs := look_colors(lk)
	var src: PackedVector3Array = cs[0]
	var dst: PackedVector3Array = cs[1]
	src.resize(32)
	dst.resize(32)
	m.set_shader_parameter("count", cs[0].size())
	m.set_shader_parameter("src", src)
	m.set_shader_parameter("dst", dst)


# ------------------------------------------------------------------ world clock (Pocket Watch)
## Minutes since midnight in the world; one in-game minute per real second (a 24-minute day).
var world_minutes := 480.0
var clock_speed := 1.0       # god mode: the HUD time button runs the clock x1 / x2 / x5 / x20
var spawn_rate := 1.0              # god mode (World tab): spawn caps, crowding and checks x1 / x2 / x5
var clock_frozen := false          # boss test world: time stands still (set at night)


func clock_text() -> String:
	var m := int(world_minutes) % 1440
	var h := m / 60
	return "%d:%02d %s" % [12 if h % 12 == 0 else h % 12, m % 60, "AM" if h < 12 else "PM"]


## Night: 8 PM to 6 AM on the world clock (10 real minutes): night spawns, night schools,
## the Dead Swarm can only be summoned then.
func is_night() -> bool:
	var m := int(world_minutes) % 1440
	return m >= 20 * 60 or m < 6 * 60


## How dark the sea is from the night: 0 by day, 1 from 8 PM to 6 AM; it fades in over
## 6-8 PM and back out over 6-8 AM (two in-game hours each).
func night_k() -> float:
	var m := fmod(world_minutes, 1440.0)
	if m >= 21 * 60 or m < 5 * 60:                   # darkness: fades in 7-9 PM, lifts 5-7 AM (dusk / dawn glow first)
		return 1.0
	if m >= 19 * 60:
		return smoothstep(0.0, 1.0, (m - 19 * 60) / 120.0)
	if m < 7 * 60:
		return 1.0 - smoothstep(0.0, 1.0, (m - 5 * 60) / 120.0)
	return 0.0


## Noon: 12 PM to 1 PM (60 real seconds). The Sundial's sun pulses; sunfish turn into true sunfish.
func is_noon() -> bool:
	var m := int(world_minutes) % 1440
	return m >= 12 * 60 and m < 13 * 60


var near_sundial := false          # within 10 tiles of a placed Sundial: the HUD shows the time


## Carrying a clock item (Pocket Watch) anywhere in the bag or an accessory slot.
func has_clock() -> bool:
	for st in inv:
		if st != null and items[st.id].get("clock", false):
			return true
	for sl in EQUIP_SLOTS:
		var st = equip[sl]
		if st != null and items[st.id].get("clock", false):
			return true
	return false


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
## Puts up to n of id in: the matching ammo / potion slot stacks first, then bag stacks, then
## empty bag slots. Returns how many did NOT fit.
func add_item(id: String, n: int) -> int:
	var stack: int = int(items[id].stack)
	var asked := n
	for k in ["ammo1", "ammo2", "ammo3", "potion"]:
		var e = equip.get(k)
		if n > 0 and e != null and e.id == id and int(e.n) < stack:
			var k2 := mini(n, stack - int(e.n))
			e.n = int(e.n) + k2
			n -= k2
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
	if n == asked:
		return n                                    # nothing fitted: no "New!", no inventory redraw
	if not got.has(id):
		got[id] = true
		if world != null and is_instance_valid(world) and world._built \
				and Engine.get_process_frames() > world.built_frame + 30:   # kits given at build time: quiet
			new_item.emit(id)
	inventory_changed.emit()
	return n


## Everything carried, worn or trashed counts as already had (no "New!" for it).
func mark_got() -> void:
	for st in inv + equip.values() + [trash]:
		if st is Dictionary and st.has("id"):
			got[str(st.id)] = true


## Group ingredients (item type "group", e.g. any_sand): any of `group` counts.
func _members(id: String) -> Array:
	return items[id].group if items.has(id) and items[id].type == "group" else [id]


func count_item(id: String) -> int:
	var ids := _members(id)
	var c := 0
	for s in inv:
		if s != null and s.id in ids:
			c += s.n
	return c


func remove_item(id: String, n: int) -> void:
	var ids := _members(id)
	for i in range(INV_SIZE - 1, -1, -1):
		var s = inv[i]
		if n > 0 and s != null and s.id in ids:
			var k := mini(n, s.n)
			s.n -= k
			n -= k
			if s.n <= 0:
				inv[i] = null
	inventory_changed.emit()


## Ammo: the ammo slots are used first, then the bag.
## Ball-style ammo: a weapon's `ammo` is an item id or an ammo type (items with that `ammo_type`, e.g.
## "ball": Sand Balls, Snowballs, Crystal Shots). find_ammo picks what to fire: the ammo slots in
## order, then the bag in order. "" = none carried.
func ammo_fits(id: String, spec: String) -> bool:
	return id == spec or str(items.get(id, {}).get("ammo_type", "")) == spec


func find_ammo(spec: String) -> String:
	for k in ["ammo1", "ammo2", "ammo3"]:
		var st = equip[k]
		if st != null and int(st.n) > 0 and ammo_fits(str(st.id), spec):
			return str(st.id)
	for st in inv:
		if st != null and int(st.n) > 0 and ammo_fits(str(st.id), spec):
			return str(st.id)
	return ""


## A weapon def as fired with `ammo_id`: + the ammo's damage, and its look (launcher blob / gun pellet).
func with_ammo(def: Dictionary, ammo_id: String) -> Dictionary:
	var a: Dictionary = items.get(ammo_id, {})
	if not a.has("ammo_damage"):
		return def
	var d := def.duplicate()
	d.damage = float(def.damage) + float(a.ammo_damage)
	if a.has("blob"):
		d["blob"] = a.blob
		d["blob_col"] = a.get("blob_col", "d9bc80")
	if a.has("shot"):
		d["shots"] = [a.shot]
		d["trail"] = [a.get("shot_trail", "ffffff")]
	return d


func ammo_name(spec: String) -> String:
	return str(items[spec].display) if items.has(spec) else spec.capitalize() + " ammo"


func ammo_count(id: String) -> int:
	var c := count_item(id)
	for k in ["ammo1", "ammo2", "ammo3"]:
		if equip[k] != null and equip[k].id == id:
			c += int(equip[k].n)
	return c


func use_ammo(id: String, n := 1) -> void:
	for k in ["ammo1", "ammo2", "ammo3"]:
		var st = equip[k]
		if n > 0 and st != null and st.id == id:
			var t := mini(n, int(st.n))
			st.n -= t
			n -= t
			if st.n <= 0:
				equip[k] = null
	if n > 0:
		remove_item(id, n)
	else:
		inventory_changed.emit()


## Is there room for at least one more `id` (a stack to top up, an ammo / potion stack, a free slot)?
func has_room(id: String) -> bool:
	var stack: int = int(items[id].stack)
	for k in ["ammo1", "ammo2", "ammo3", "potion"]:
		var e = equip.get(k)
		if e != null and e.id == id and int(e.n) < stack:
			return true
	for s in inv:
		if s == null or (s.id == id and int(s.n) < stack):
			return true
	return false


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


var trash = null                  # the trash slot: the last stack thrown away (replaced by the next)


func get_slot(ref: Dictionary):
	if ref.kind == "trash":
		return trash
	if ref.kind == "chest":
		return chest[ref.key] if chest != null and ref.key < chest.size() else null
	return inv[ref.key] if ref.kind == "inv" else equip[ref.key]


func set_slot(ref: Dictionary, v) -> void:
	if ref.kind == "trash":
		trash = v
	elif ref.kind == "inv":
		inv[ref.key] = v
	elif ref.kind == "chest":
		if chest != null:
			chest[ref.key] = v
	else:
		equip[ref.key] = v


func accepts(ref: Dictionary, stack) -> bool:
	if stack == null or ref.kind in ["inv", "chest", "trash"]:
		return true
	var d: Dictionary = items[stack.id]
	var key: String = ref.key
	if key.begins_with("ammo"):
		return d.get("is_ammo", false)
	if key == "pet":
		return d.has("pet")                          # pets (Tiny Glow) only go in the Pet slot
	if key.begins_with("acc"):
		if d.type != "accessory" or d.has("pet"):
			return false
		for k in equip:                              # one of each accessory at a time
			var o = equip[k]
			if k != key and str(k).begins_with("acc") and o != null and not is_same(o, stack) and o.id == stack.id:
				return false
		return true
	if key == "mount":
		return d.type == "mount"
	if key == "hook":
		return d.type == "hook"
	if key == "potion":
		return d.type == "consumable"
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
	if to.kind == "trash" and from.kind != "trash":       # thrown away: replaces whatever was in the trash
		trash = {"id": a.id, "n": n}
		a.n -= n
		if a.n <= 0:
			set_slot(from, null)
		inventory_changed.emit()
		stats_changed.emit()
		_apply_curse()
		return
	var stacks: bool = to.kind != "equip" or str(to.key) == "potion" or str(to.key).begins_with("ammo")   # these hold stacks
	if b == null and n < a.n and stacks:
		set_slot(to, {"id": a.id, "n": n})
		a.n -= n
	elif b != null and b.id == a.id and stacks:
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
		for stat in ["defense", "regen", "speed", "warmth", "dash_range", "dash_recharge", "knockback_resist", "mining_speed", "mining_range", "light_bonus", "scanner", "dps_meter", "crab_resist", "knockback", "zoom_out", "ink_resist", "minion_damage", "hover", "absorb", "dash_guard", "heat_immune", "jetpack", "cold_immune", "block", "storm_zap", "frostbite", "depth_gauge", "tide_bonus", "tide_regen", "pickup_range", "attack_speed", "swimometer", "metal_detector"]:
			if d.has(stat):
				s[stat] += float(d[stat])
	if wearing_set("crabplate"):                       # Crabplate set: +5 defense, 5% slower
		s.defense += 5.0
		s.speed -= 5.0
	if wearing_set("verdant"):                         # Verdant set: heavy shell, 30% slower (+ the Turtle Guardian)
		s.speed -= 30.0
	if wearing_set("titanium"):                        # Titanium set: 5% less damage taken (and +30 tide, tide_top)
		s.absorb += 5.0
	if wearing_set("julium"):                          # Julium set: +10% mining speed (and +10% damage)
		s.mining_speed += 10.0
	if wearing_set("sea_leather"):                     # Sea Leather set: +5 minion damage, +0.5 life/s
		s.minion_damage += 5.0                         # (and +10% damage, +5% attack speed)
		s.regen += 0.5
	var held = selected_def()                          # Royal Lance in hand: +50% dash distance
	if held != null and held.has("held_dash_range"):
		s.dash_range += float(held.held_dash_range)
	if buffs.has("dashy"):                             # Dash Potion
		s.dash_recharge += 25.0                        # -20% recharge time
		s.dash_range += 25.0
		s.dash_speed += 30.0
	if buffs.has("regenerating"):                      # Regeneration Potion
		s.regen += 0.7
	if buffs.has("juiced"):
		s.speed += 15.0
		s.regen *= 2.0
	if buffs.has("finned"):
		s.speed += 20.0
	if buffs.has("glowing"):                           # Glow Juice: light reaches twice as far
		s.light_bonus += 100.0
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
## Every bonus adds percentage points (no multipliers stacking on multipliers):
## 110% base + 10 Juiced + 5 Snacked + item % (Deadman's Mining Kit +400).
func mining_speed() -> float:
	var pct := 110.0 + float(stats().mining_speed)
	if buffs.has("juiced"):
		pct += 10.0
	if buffs.has("snacked"):
		pct += 5.0
	return pct / 100.0


func attack_speed() -> float:
	return 1.0 + (0.1 if buffs.has("snacked") else 0.0) + (0.05 if wearing_set("sea_leather") else 0.0) \
			+ float(stats().attack_speed) / 100.0           # Snapper Glove: +10%


## Zone effects (vent heat): shown while `on`, gone the moment you leave. dps 0 = keep the table's.
func zone(id: String, on: bool, dps := 0.0) -> void:
	if on and id in HEAT and float(stats().get("heat_immune", 0.0)) > 0.0:
		on = false                                     # Thermal Diving Gear: vent heat can't touch you
	if on:
		if not buffs.has(id):
			add_buff(id, INF)
		if dps > 0.0:
			buffs[id]["dps"] = dps
	elif buffs.has(id):
		clear_buff(id)


## Evil Pearl held: creatures notice from this many times as far, passive ones turn hostile.
var zone_aggro := 1.0                 # set by world._director_tick: the Wrecks by night (night_wrecks_notice)


func lure_k() -> float:
	return (0.0 if tank_calm else zone_aggro) * (2.0 if buffs.has("dark_lure") else 1.0) * (0.5 if cursed() else 1.0) * (1.1 if buffs.has("finned") else 1.0) \
		* (0.1 if not boss.is_empty() else 1.0)      # in a boss fight other creatures barely notice you


## Post a line to the HUD message log (Terraria-style chat: NPC deaths in red, etc.).
func message(text: String, color := Color(1, 1, 1)) -> void:
	chat.emit(text, color)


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


## Evil Bind: while a boss fight is on (King Crabnaut, the Dead Swarm) no block can be placed,
## mined or broken. world._process keeps the HUD debuff in step with it.
func bound() -> bool:
	return not boss.is_empty()


## Ghostly Curse equipped: half max life, creatures notice you from half as far, you glow.
func cursed() -> bool:
	for k in EQUIP_SLOTS:
		var st = equip[k]
		if st != null and items[st.id].get("curse", false):
			return true
	return false


## The best mining tier among the tools you carry (hammers don't mine): explosions break nothing harder.
func mine_tier() -> int:
	var best := 0
	for it in inv:
		if it == null or not items.has(str(it.id)):
			continue
		var d: Dictionary = items[str(it.id)]
		if d.get("type", "") == "tool" and not d.get("hammer", false):
			best = maxi(best, int(d.get("tier", 0)))
	return best


## Life without the Vital Pearls' layer: 100, or 50 under the Ghostly Curse.
func base_life() -> float:
	return 50.0 if cursed() else 100.0


func _apply_curse() -> void:
	var m := base_life() * (1.0 + vital * VITAL_HP / 100.0)      # the curse halves the Vital layer too
	if m != max_life:
		max_life = m
		life = minf(life, max_life)
		life_changed.emit()


## Your tide ceiling right now: the Tidal Charms' tide_max plus TITANIUM_TIDE while you wear the
## titanium set (the orbs show it; it can go past TIDE_CAP).
const TITANIUM_TIDE := 30


func tide_top() -> int:
	return tide_max + (TITANIUM_TIDE if wearing_set("titanium") else 0) + int(stats().tide_bonus)   # Tidal Necklace


## Tidal Charge refill rate (points/s): 0.8 * max^0.65. Full refill takes 2.2 s at 5 max, 4.9 s at 50.
func tide_rate() -> float:
	return 0.8 * pow(float(tide_top()), 0.65) * ((1.2 if buffs.has("tide_flow") else 1.0) + float(stats().tide_regen) / 100.0)   # Tide Regen Potion, Tidal Necklace


## Spend `cost` tide on a tidal weapon use. False (nothing spent, the orbs flash) if there isn't
## enough. God mode never runs dry.
func spend_tide(cost: float) -> bool:
	if cost <= 0.0 or god():
		return true
	if tide + 0.001 < cost:
		tide_short = 0.5
		return false
	tide -= cost
	tide_lock = TIDE_LOCK
	return true


func _tick_tide(delta: float) -> void:
	tide_lock = maxf(0.0, tide_lock - delta)
	tide_short = maxf(0.0, tide_short - delta)
	tide = minf(tide, float(tide_top()))              # the titanium set came off: its extra tide goes
	if tide < tide_top() and tide_lock <= 0.0:
		tide = minf(float(tide_top()), tide + tide_rate() * delta)


## Is the tide refilling right now (the HUD orbs pulse)?
func tide_filling() -> bool:
	return tide < tide_top() and tide_lock <= 0.0


func lured() -> bool:
	return buffs.has("dark_lure")


## Damage multiplier from effects (Juiced: +5%).
## DPS Meter: every hit on a creature (yours or your allies') is logged here by its hurt().
const DPS_WINDOW := 3.0
var _dealt: Array = []                  # [time s, amount]


func dealt(amount: float) -> void:
	_dealt.append([Time.get_ticks_msec() / 1000.0, amount])


## Damage per second: everything dealt in the last DPS_WINDOW (3) seconds, divided by the whole
## seconds since the first of those hits (1, 2 or 3). So a single hit reads its full damage for the
## first second, half of it the next, a third the one after, then 0; steady hitting averages out.
func dps() -> float:
	var now := Time.get_ticks_msec() / 1000.0
	while not _dealt.is_empty() and now - float(_dealt[0][0]) > DPS_WINDOW:
		_dealt.pop_front()
	if _dealt.is_empty():
		return 0.0
	var s := 0.0
	for e in _dealt:
		s += float(e[1])
	return s / clampf(ceilf(now - float(_dealt[0][0])), 1.0, DPS_WINDOW)


var dashing := false                                   # player.gd: a dash is under way (Royal set)


func damage_mult() -> float:
	return (1.05 if buffs.has("juiced") else 1.0) * (1.1 if buffs.has("snacked") else 1.0) * (0.8 if buffs.has("sucked") else 1.0) \
			* (1.1 if wearing_set("julium") else 1.0) * (1.1 if wearing_set("sea_leather") else 1.0) \
			* (2.0 if dashing and wearing_set("royal") else 1.0)


const HEAT := ["scalding", "burned", "vaporising"]


func add_buff(id: String, t: float) -> void:
	if id in HEAT and float(stats().get("heat_immune", 0.0)) > 0.0:
		return
	if id == "inked":                                  # Goliath Goggles: Inked wears off faster
		t *= 1.0 - clampf(float(stats().get("ink_resist", 0.0)) / 100.0, 0.0, 1.0)
		if t <= 0.0:
			return
	buffs[id] = {"t": t, "max": t}
	buffs_changed.emit()
	stats_changed.emit()


func clear_buff(id: String) -> void:
	if buffs.erase(id):
		buffs_changed.emit()
		stats_changed.emit()


## Use the selected consumable / utility item (left click), or the one in slot `from`.
## Returns true if it was used.
func use_item(d: Dictionary, from := {}) -> bool:
	if d.type == "consumable" and d.has("tide_max") and tide_max >= TIDE_CAP:     # Tidal Charm: at the cap
		popup.emit(world.player.global_position + Vector2(0, -14), "Tide is at its fullest", Color(0.55, 0.8, 1.0))
		return false
	if d.type == "consumable" and d.has("vital") and vital >= VITAL_MAX:          # Vital Pearl: at the cap
		popup.emit(world.player.global_position + Vector2(0, -14), "Your heart can hold no more", Color(1.0, 0.45, 0.5))
		return false
	if d.type == "consumable":
		if d.has("vital"):                         # Vital Pearl: +10 max life for good, and that 10 now
			var was := max_life
			vital = mini(VITAL_MAX, vital + int(d.vital))
			_apply_curse()
			life = minf(max_life, life + max_life - was)     # the new deep red heart comes full
			popup.emit(world.player.global_position + Vector2(0, -14), "+%d max life" % int(VITAL_HP * int(d.vital)), Color(1.0, 0.3, 0.4))
		if d.has("tide_max"):                      # Tidal Charm: +5 max Tidal Charge for good (not food)
			tide_max = mini(TIDE_CAP, tide_max + int(d.tide_max))
			tide = minf(float(tide_max), tide + float(d.tide_max))
			popup.emit(world.player.global_position + Vector2(0, -14), "+%d max tide" % int(d.tide_max), Color(0.45, 0.75, 1.0))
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
		if from.is_empty():
			consume_selected()
		else:
			var st = get_slot(from)
			st.n -= 1
			if st.n <= 0:
				set_slot(from, null)
			inventory_changed.emit()
		return true
	return false


## The bag slot with the healing consumable that heals the most (-1 = none).
func best_heal_slot() -> int:
	var best := -1
	var bh := 0.0
	for i in INV_SIZE:
		var st = inv[i]
		if st != null and items[st.id].type == "consumable" and float(items[st.id].get("heal", 0)) > bh:
			bh = float(items[st.id].heal)
			best = i
	return best


## The slot quick-use drinks from: the Potion equipment slot, else the best healer in the bag.
func quick_ref() -> Dictionary:
	if equip.get("potion") != null:
		return {"kind": "equip", "key": "potion"}
	var i := best_heal_slot()
	return {} if i < 0 else {"kind": "inv", "key": i}


## Quick-use (H / the touch potion button): drink the primary potion.
func quick_use() -> bool:
	var ref := quick_ref()
	if ref.is_empty() or world == null:
		if world:
			popup.emit(world.player.global_position + Vector2(0, -16), "No potion", Color(1, 0.6, 0.55))
		return false
	if use_item(items[get_slot(ref).id], ref):
		world.player.drink()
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
	return not (str(d.get("ai", "")) in ["crawler", "drift", "urchin", "traverse", "sand_worm"])


## God mode (Settings): immune to all damage; the HUD star opens the item browser.
var tank := false                     # world._tank_start: the creature tank (you can't be hurt; not saved)
var tank_calm := false                # tank: T = creatures ignore you


func god() -> bool:
	return tank or bool(Touch.cfg.get("god_mode", false))


## Defense absorbs half its value from each hit (minimum 1 damage). Returns damage taken.
func damage(amount: float) -> float:
	if god():
		return 0.0
	# armour takes defense/2 off each hit, down to a floor of 1% of the hit (at least 1)
	var d := maxf(maxf(1.0, amount * 0.01), amount - stats().defense * 0.5)
	if buffs.has("guarded"):
		d = maxf(1.0, d * 0.5)
	var st := stats()
	d *= 1.0 - clampf(float(st.absorb) / 100.0, 0.0, 0.9)          # Verdant armour soaks a share of every hit
	if dashing:
		d *= 1.0 - clampf(float(st.dash_guard) / 100.0, 0.0, 0.9)  # Colossus's Helm: the shell wraps you mid-dash
	d = maxf(1.0, d)
	if wearing_set("isopod"):                         # the shell closes up: Guarded for 2 s after a hit
		add_buff("guarded", 2.0)
	life = maxf(0.0, life - d)
	regen_delay = 4.0
	life_changed.emit()
	hurt.emit()
	return d


## True while the head, body and legs pieces of armour set `id` (item `set`) are all worn.
## Bone armour set: +30% damage to the undead (UNDEAD by creature name; the Dead Swarm and its
## blob count via is_swarm). Each undead hurt() multiplies what it takes by undead_k(self).
const UNDEAD := ["ghostfish", "ghost_eel", "bonefish", "drowned_cutlass", "drowned_musket", "dead_swarm", "damned_fish", "wrecked_mini", "vengeful_snapper"]
const BONE_UNDEAD_K := 1.3


func undead_k(c) -> float:
	if not wearing_set("bone") or not is_instance_valid(c):
		return 1.0
	if c.has_method("is_swarm"):
		return BONE_UNDEAD_K
	var d = c.get("def")
	return BONE_UNDEAD_K if d is Dictionary and str(d.get("name", "")) in UNDEAD else 1.0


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
	if god():
		_dot_acc = 0.0
		return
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
	if buffs.has("anti_icing") or float(stats().cold_immune) > 0.0:   # Anti-Icing Juice / Royal Fur Scarf
		resist = 1.0
	var target := cold_exposure * (1.0 - resist) * (1.0 - cold_warmth)
	if cold < target:
		cold = minf(target, cold + float(COLD.rise) * cold_exposure * (1.0 - resist) * delta)
	else:
		var rate := lerpf(float(COLD.recover), float(COLD.warm_recover), cold_warmth)
		cold = maxf(target, cold - rate * delta)


func _process(delta: float) -> void:
	if world == null or not is_instance_valid(world):
		return
	if not clock_frozen:
		var was_night := is_night()
		world_minutes = fmod(world_minutes + delta * (clock_speed if god() else 1.0), 1440.0)
		if is_night() and not was_night and world._built:
			message("The waters darken...", Color(0.55, 0.65, 1.0))   # nightfall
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
	_tick_tide(delta)
	regen_delay -= delta
	if life < max_life and regen_delay <= 0.0:
		life = minf(max_life, life + stats().regen * delta)
		life_changed.emit()
	if Input.is_action_just_pressed("debug_hurt") and world:
		world.hurt_player(15.0, world.player.global_position + Vector2(10, 0))
