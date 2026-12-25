extends RefCounted
## Preset worlds (main menu > Preset Worlds; Saves.start_preset). Nothing in them is ever saved,
## so every entry starts the world fresh from the current generator.
##   BOSSES  one per boss: its test world, you placed where it is summoned (the start in
##           world.gd `_start`), wearing armour suited to that fight, accessories, mount, hook,
##           a full hotbar and bag (weapons, potions, food, building blocks) plus torches (Glow
##           Patches), Glow Juice and a pickaxe. `night` freezes the clock at 10 PM.
##   TESTS   each biome's test world (and the full ocean) with nothing in your hands.
##   Ocean Paradise: the Beginner Reef rebuilt as a finished, polished base (paradise.gd).
## world.gd reads Saves.preset in _ready (biome / full / start) and calls apply() once built.

const COMMON := [["glow_patch", 99], ["glow_juice", 10], ["home_pearl", 1], ["kelp_rope", 99], ["coralstone", 99]]

const BOSSES := [
	{"id": "crab", "title": "King Crabnaut", "sub": "Rocky Reef arena - hit the crab statue",
		"biome": "rocky", "start": "arena", "kit": {
		"head": "iron_helmet", "body": "iron_chestplate", "legs": "iron_tail",
		"accs": ["iron_plate", "swiftfin_band", "current_anklet", "healing_necklace", "fleeting_charm", "fish_scanner"],
		"mount": "dolphin_mount", "hook": "octo_arm", "potion": ["fish_juice", 20],
		"bar": [["cutlass", 1], ["harpoon", 1], ["iron_spike", 1], ["coral_spear", 1], ["iron_spear", 99],
			["dynamite", 10], ["iron_pickaxe", 1], ["glow_patch", 99], ["glow_juice", 10], ["fish_juice", 20]],
		"bag": [["kelp_lash", 1], ["fish_skinner", 1], ["mini_trident", 1], ["sulphur_screen", 20], ["fin_potion", 5],
			["fish_snack", 10], ["cooked_urchin", 20], ["fish_guts", 300], ["iron_shovel", 1], ["iron_hammer", 1],
			["kelp_cushion", 10]]}},
	{"id": "swarm", "title": "The Dead Swarm", "sub": "The Wrecks at 10 PM - hold the Empty Ghost Pearl",
		"biome": "wrecks", "start": "", "night": true, "kit": {
		"head": "crabplate_helmet", "body": "crabplate_chestpiece", "legs": "crabplate_legs",
		"accs": ["crabulet", "iron_plate", "current_anklet", "fleeting_charm", "swiftfin_band", "pocket_watch", "fish_scanner"],
		"mount": "dolphin_mount", "hook": "octo_arm", "potion": ["fish_juice", 30], "ammo": [["sand_ball", 999]],
		"bar": [["empty_ghost_pearl", 3], ["crab_lance", 1], ["crabarang", 1], ["sand_launcher", 1], ["harpoon", 1],
			["book_of_souls", 1], ["icecaster", 1], ["iron_pickaxe", 1], ["glow_patch", 99], ["fish_juice", 30]],
		"bag": [["cutlass", 1], ["iron_spear", 99], ["dynamite", 10], ["sulphur_screen", 20], ["fin_potion", 10],
			["crab_delight", 10], ["fish_snack", 10], ["glow_juice", 10], ["ghost_charmer", 1], ["isopod_helmet", 1],
			["isopod_chestplate", 1], ["isopod_tail", 1], ["iron_hammer", 1]], "tide": 15}},
	{"id": "goliath", "title": "The Dark Goliath", "sub": "A grouper nest in the Dark Caverns - break the eggs",
		"biome": "reef", "start": "nest", "kit": {
		"head": "julium_helmet", "body": "julium_chestplate", "legs": "julium_tail",
		"accs": ["crabulet", "iron_plate", "current_anklet", "fleeting_charm", "swifterfin_band", "ghost_charmer", "fish_scanner"],
		"mount": "dolphin_mount", "hook": "octo_arm", "potion": ["fish_juice", 30],
		"bar": [["crystal_saber", 1], ["julium_spear", 1], ["julium_mace", 1], ["crystal_pulser", 1],
			["julium_throw_spear", 99], ["inkscreen", 20], ["icecaster", 1], ["julium_pickaxe", 1], ["glow_patch", 99],
			["fish_juice", 30]],
		"bag": [["crystal_cutter", 1], ["crabarang", 1], ["book_of_souls", 1], ["dynamite", 15], ["glow_juice", 15],
			["fin_potion", 10], ["crab_delight", 10], ["julium_hammer", 1], ["julium_shovel", 1], ["sulphur_screen", 20],
			["crabplate_helmet", 1], ["crabplate_chestpiece", 1], ["crabplate_legs", 1]], "tide": 30, "vital": 2}},
	{"id": "voltwing", "title": "Voltwing", "sub": "The Beginner Reef at noon - blow the Ray Whistle",
		"biome": "reef", "start": "voltwing", "kit": {
		"head": "julium_helmet", "body": "julium_chestplate", "legs": "julium_tail",
		"accs": ["iron_plate", "current_anklet", "fleeting_charm", "swifterfin_band", "grouper_egg", "goliath_goggles", "fish_scanner"],
		"mount": "dolphin_mount", "hook": "octo_arm", "potion": ["fish_juice", 30],
		"bar": [["ray_whistle", 3], ["soul_resonance", 1], ["julium_spear", 1], ["crystal_saber", 1], ["julium_mace", 1],
			["icecaster", 1], ["julium_throw_spear", 99], ["julium_pickaxe", 1], ["glow_patch", 99], ["fish_juice", 30]],
		"bag": [["crystal_pulser", 1], ["crabarang", 1], ["inkscreen", 20], ["glow_juice", 10], ["fin_potion", 10],
			["tasty_egg", 10], ["dynamite", 10], ["sea_leather_helmet", 1], ["sea_leather_chestplate", 1],
			["sea_leather_tail", 1], ["julium_hammer", 1]], "tide": 50, "vital": 5, "noon": true}},
	{"id": "narwhal", "title": "The Narwhal King", "sub": "Arctic Waters - kill the crowned calf",
		"biome": "arctic", "start": "narwhal", "kit": {
		"head": "julium_helmet", "body": "julium_chestplate", "legs": "julium_tail",
		"accs": ["ray_wings", "iron_plate", "current_anklet", "fleeting_charm", "grouper_egg", "goliath_goggles", "fish_scanner"],
		"mount": "ray_mount", "hook": "octo_arm", "potion": ["super_fish_juice", 20],
		"bar": [["ray_sweeper", 1], ["boltrain", 1], ["soul_resonance", 1], ["julium_spear", 1], ["julium_mace", 1],
			["julium_throw_spear", 99], ["anti_icing_juice", 5], ["julium_pickaxe", 1], ["glow_patch", 99],
			["super_fish_juice", 20]],
		"bag": [["crystal_saber", 1], ["icecaster", 1], ["inkscreen", 20], ["glow_juice", 10], ["fin_potion", 10],
			["tasty_egg", 10], ["fish_juice", 30], ["dynamite", 10], ["julium_hammer", 1], ["oceans_bolt", 1]],
		"tide": 50, "vital": 6}},
	{"id": "colossus", "title": "The Reef Colossus", "sub": "The Kelp Forest - eat the Primal Kelp Fruit",
		"biome": "kelp", "start": "colossus", "kit": {
		"head": "royal_helmet", "body": "royal_coat", "legs": "royal_tail",
		"accs": ["ray_wings", "baby_narwhal", "iron_plate", "fleeting_charm", "grouper_egg", "goliath_goggles", "fish_scanner"],
		"mount": "ray_mount", "hook": "octo_arm", "potion": ["super_fish_juice", 30],
		"bar": [["primal_kelp_fruit", 3], ["royal_lance", 1], ["icebreaker", 1], ["boltrain", 1], ["ray_sweeper", 1],
			["julium_mace", 1], ["dash_potion", 10], ["julium_pickaxe", 1], ["glow_patch", 99], ["super_fish_juice", 30]],
		"bag": [["soul_resonance", 1], ["julium_spear", 1], ["julium_throw_spear", 99], ["inkscreen", 20], ["glow_juice", 10],
			["fin_potion", 10], ["tasty_egg", 10], ["dynamite", 10], ["julium_hammer", 1], ["anti_icing_juice", 3]],
		"tide": 50, "vital": 7}},
	{"id": "seap", "title": "S.E.A.P.", "sub": "The titanium lab - power the beacon",
		"biome": "reef", "start": "seap", "kit": {
		"head": "verdant_helmet", "body": "verdant_plastron", "legs": "verdant_tail",
		"accs": ["colossus_helm", "ray_wings", "baby_narwhal", "iron_plate", "fleeting_charm", "goliath_goggles", "fish_scanner"],
		"mount": "ray_mount", "hook": "octo_arm", "pet": "sweet_leaves", "potion": ["super_fish_juice", 30],
		"bar": [["oceans_bolt", 3], ["shell_slam", 1], ["royal_lance", 1], ["icebreaker", 1], ["boltrain", 1],
			["ray_sweeper", 1], ["dash_potion", 10], ["julium_pickaxe", 1], ["glow_patch", 99], ["super_fish_juice", 30]],
		"bag": [["soul_resonance", 1], ["julium_mace", 1], ["julium_throw_spear", 99], ["inkscreen", 20], ["glow_juice", 10],
			["fin_potion", 10], ["tasty_egg", 10], ["dynamite", 10], ["julium_hammer", 1], ["royal_helmet", 1],
			["royal_coat", 1], ["royal_tail", 1]], "tide": 50, "vital": 8}},
]

const TESTS := [
	{"id": "t_reef", "title": "Beginner Reef", "biome": "reef"},
	{"id": "t_kelp", "title": "Kelp Forest", "biome": "kelp"},
	{"id": "t_rocky", "title": "Rocky Reef", "biome": "rocky"},
	{"id": "t_arctic", "title": "Arctic Waters", "biome": "arctic"},
	{"id": "t_wrecks", "title": "The Wrecks", "biome": "wrecks"},
	{"id": "t_dark", "title": "Dark Caverns", "biome": "reef", "start": "dark"},
	{"id": "t_full", "title": "Full Ocean", "biome": "reef", "full": true},
	{"id": "t_gallery", "title": "Creature Gallery", "biome": "reef", "start": "gallery"},   # every creature in a tank (gallery.gd)
]

const PARADISE := {"id": "paradise", "title": "Ocean Paradise", "biome": "reef", "start": "paradise",
		"kit": {"bar": [["titanium_pickaxe", 1], ["titanium_hammer", 1], ["excavator_drill", 1]]}}


## Once the world is built (end of world._build_world): the loadout - a boss kit, or nothing.
static func apply(world: Node2D, p: Dictionary) -> void:
	Game.reset_player()
	var k: Dictionary = p.get("kit", {})
	if k.is_empty():
		Game.inventory_changed.emit()
		Game.stats_changed.emit()
		Game.life_changed.emit()
		return
	for sl in ["head", "body", "legs", "mount", "hook", "pet"]:
		if k.has(sl) and Game.items.has(k[sl]):
			Game.equip[sl] = {"id": k[sl], "n": 1}
	var accs: Array = k.get("accs", [])
	for i in accs.size():
		if Game.items.has(accs[i]):
			Game.equip["acc%d" % (i + 1)] = {"id": accs[i], "n": 1}
	if k.has("potion") and Game.items.has(k.potion[0]):
		Game.equip["potion"] = {"id": k.potion[0], "n": int(k.potion[1])}
	var ammo: Array = k.get("ammo", [])
	for i in ammo.size():
		Game.equip["ammo%d" % (i + 1)] = {"id": ammo[i][0], "n": int(ammo[i][1])}
	var bar: Array = k.get("bar", [])
	for i in bar.size():
		if Game.items.has(bar[i][0]):
			Game.inv[i] = {"id": bar[i][0], "n": int(bar[i][1])}
	for pair in k.get("bag", []) + COMMON:
		if Game.items.has(pair[0]):
			Game.add_item(pair[0], int(pair[1]))
	Game.vital = int(k.get("vital", 0))
	Game._apply_curse()                              # max life from the Vital Pearls
	Game.life = Game.max_life
	Game.tide_max = clampi(int(k.get("tide", Game.TIDE_BASE)), Game.TIDE_BASE, Game.TIDE_CAP)
	Game.tide = float(Game.tide_top())
	if p.get("night", false):
		Game.world_minutes = 22.0 * 60.0
		Game.clock_frozen = true
		world.player.position.y -= 10.0 * world.TILE
	elif k.get("noon", false):
		Game.world_minutes = 12.0 * 60.0
	Game.select(0)
	Game.inventory_changed.emit()
	Game.stats_changed.emit()
	Game.life_changed.emit()
	Game.popup.emit(world.player.global_position + Vector2(0, -24), str(p.get("sub", p.get("title", ""))),
			Color(1.0, 0.9, 0.6))
