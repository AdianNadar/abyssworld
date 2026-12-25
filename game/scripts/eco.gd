extends CanvasLayer
## The ecosystem watch world (`--start=eco`, eco_test.bat [biome]): a normal test world with the
## spawner running, but you can't be hurt (Game.tank). An overlay lists what lives round you.
## Keys: \ day / night, . clock speed x1 / x5, , niche table on / off (have / target per niche + threat budgets), G spawn a creature of this zone
## beside you (it fades in), F make the nearest creature leave (it fades out).
## `--ecoshot=<prefix> [--part=N]` photographs part N's check (default: the newest) and quits.

const RADIUS := 45.0          # tiles counted round you (= the spawner's cap_radius)

var w: Node2D
var label: Label
var _t := 0.0


func start(world: Node2D) -> void:
	w = world
	layer = 120
	Game.tank = true
	label = Label.new()
	label.position = Vector2(8, 70)
	label.add_theme_font_override("font", Game.font)
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color(0.85, 1.0, 0.95))
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	label.add_theme_constant_override("outline_size", 4)
	label.visible = false                    # the creature list starts hidden (, shows it)
	add_child(label)
	for a in OS.get_cmdline_user_args():
		if a == "--under":
			_go_under()
		if a == "--up":
			_go_up()
		if a == "--dark":
			_go_dark()
		if a.begins_with("--ecoshot="):
			_shot = a.substr(10)
		elif a.begins_with("--part="):
			_part = int(a.substr(7))
	Game.message("Ecosystem watch: \\ day / night, . clock x1 / x5, , niche table, G spawn, F make one leave", Color(0.6, 1.0, 0.9))


## --under: start down in this biome's caves (an open cave cell near the middle of the world).
func _go_under() -> void:
	var cells: Array = w._cells_all[w._chunk_of(w.player.global_position.x)].get("under_open", [])
	if cells.is_empty():
		return
	var mid: float = w.player.global_position.x / w.TILE
	cells = cells.duplicate()
	cells.sort_custom(func(a, b): return absf(a.x - mid) < absf(b.x - mid))
	var c: Vector2i = cells[mini(cells.size() - 1, 40)]
	w.player.global_position = Vector2(c) * w.TILE + Vector2(4, 4)
	w.player.velocity = Vector2.ZERO


## --dark: start in the Dark Caverns (an open cell near the middle of the world).
func _go_dark() -> void:
	var cells: Array = w._cells_all[w._chunk_of(w.player.global_position.x)].get("dark_open", [])
	if cells.is_empty():
		return
	var mid: float = w.player.global_position.x / w.TILE
	cells = cells.duplicate()
	cells.sort_custom(func(a, b): return absf(a.x - mid) < absf(b.x - mid))
	var c: Vector2i = cells[mini(cells.size() - 1, 40)]
	w.player.global_position = Vector2(c) * w.TILE + Vector2(4, 4)
	w.player.velocity = Vector2.ZERO


## --up: start high in the blue water over spawn (pelagic.gd: bait balls, rafts, ocean hunters).
func _go_up() -> void:
	var x: float = w.player.global_position.x
	var b: Vector2 = w.pelagic.band_at(x)
	w.player.global_position = Vector2(x, (b.x + b.y) * 0.5)
	w.player.velocity = Vector2.ZERO


var _shot := ""            # --ecoshot=<prefix>: photographs for checking a part, then quits
var _shot_f := 0
var _part := 4             # the newest part


func _shots() -> void:
	if _part == 20:
		_shots_blue()
		return
	if _part == 9 or _part == 10:
		_shots_regroup()
		return
	if _part == 15:
		_shots_dolphins()
		return
	if _part == 16:
		_shots_crowd()
		return
	if _part == 30:
		_shots_arctic()
		return
	if _part == 40:
		_shots_nav()
		return
	if _part == 12 or _part == 13 or _part == 14:
		_shots_ambush()
		return
	if _part == 8:
		_shots_escape()
		return
	if _part == 7:
		_shots_hunt()
		return
	if _part == 6:
		_shots_cycle()
		return
	if _part == 5:
		_shots_layers()
		return
	if _part == 4:
		_shots_niche()
		return
	if _part == 2:
		_shots_fade()
		return
	_shot_f += 1
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	label.visible = _shot_f % 2 == 0 and false
	var f := _shot_f
	if f == 2:
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
	# Part 1: urchin colonies. Visit the urchins nearest to a few spots, day then night.
	var i := (f - 240) / 90
	if f >= 240 and (f - 240) % 90 == 0:
		if i == 3:
			Game.world_minutes = 23.0 * 60.0
		if i >= 6:
			get_tree().quit()
			return
		var urch: Array = Game.live_creatures().filter(func(c): return is_instance_valid(c) and str(c.def.get("ai", "")) == "urchin")
		if not urch.is_empty():
			var c = urch[(i * 7) % urch.size()]
			_hold = c.global_position + Vector2(0, -30)
	if _hold != Vector2.ZERO:
		w.player.global_position = _hold
		w.player.velocity = Vector2.ZERO
	if f >= 240 and (f - 240) % 90 == 80:
		get_tree().root.get_texture().get_image().save_png("%s_%d.png" % [_shot, i])


var _hold := Vector2.ZERO
var _made: Array = []


## Part 2: three creatures spawn in view (fade in: 0.1 s / 0.4 s / 1 s), then leave (fade out).
## Part 8: escapes and moods. A sea turtle with a whitetip beside it (shells up, comes out once the shark
## has gone); hostile triggerfish chasing you (not calm) with crabs about (distracted / bored counts).
var _turtle: Node2D = null


func _shots_escape() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 2.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 60:
		_turtle = w.spawn_creature(Game.creatures["sea_turtle"], w.unstick(_hold + Vector2(-70, -40), Vector2(16, 8)))
		w.spawn_creature(Game.creatures["whitetip"], w.unstick(_hold + Vector2(-30, -40), Vector2(10, 4)))
		for i in 3:
			w.spawn_creature(Game.creatures["black_triggerfish"], w.unstick(_hold + Vector2(40 + i * 12, -12), Vector2(6, 4)))
		for i in 6:
			w.spawn_creature(Game.creatures["crab_red_s"], w.unstick(_hold + Vector2(60 + i * 10, 4), Vector2(3, 3)))
	if f > 60 and f % 60 == 0 and f < 1800:
		print("ECO turtle shell %s | %s" % [str(_turtle._shell_on) if is_instance_valid(_turtle) else "-", "hunts %d started, %d eaten, %d hid, %d distracted, %d bored" % [w.hunt.started, w.hunt.kills, w.hunt.escapes, w.hunt.distracts, w.hunt.bored]])
	if f == 200:
		get_viewport().get_texture().get_image().save_png(_shot + "_shell.png")
	if f > 2400:
		Engine.time_scale = 1.0
		get_tree().quit()


## Parts 9 + 10: schools scatter from a strike and regroup, regrow lost fish; jellies sting small fish.
## Calm water, 3x speed, ~4 game minutes: jellies dropped beside the nearest schools, a whitetip let
## loose among them; counters printed every 10 game s, photos of the first strikes.
func _shots_regroup() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 90 or f == 1500:
		var n := 0
		for sc in w.fish_root.get_children():
			if sc.has_method("is_away") and sc.get("pelagic") == null and not sc.is_away() and sc._fish.size() >= 3 \
					and w.view_rect().grow(200).has_point(sc._leader):
				for j in ["moon_jelly", "crystal_jelly"]:
					if Game.creatures.has(j):
						w.spawn_creature(Game.creatures[j], w.unstick(sc._leader + Vector2(randf_range(-20, 20), -6), Vector2(6, 6)))
				n += 1
				if n >= 3:
					break
		w.spawn_creature(Game.creatures["whitetip"], w.unstick(_hold + Vector2(-60, -30), Vector2(10, 4)))
	if f == 400 or f == 900:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, f])
	if f % 600 == 0:
		print("ECO t=%ds grazed %d stings %d kills %d grew %d left %d" % [int(w._eco_clock), w.hunt.grazed, w.hunt.stings, w.hunt.kills, int(w.eco_stats.get("school_grew", 0)), int(w.eco_stats.school_left)])
	if w._eco_clock > 260.0:
		Engine.time_scale = 1.0
		get_tree().quit()


var _feeders: Array = []


## Arctic (--part=30, --biome=arctic): text map of the ice (rows 0-24), cover %, photos just under the ice
## at a few spots, then the krill / top layer readout.
func _shots_arctic() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		var cover := 0
		for x in w.W:
			if w.solid.has(Vector2i(x, 0)):
				cover += 1
		print("ECO ice cover %d%%" % int(100.0 * cover / w.W))
		for y in 24:
			var row := ""
			for x in range(0, w.W, 2):
				row += "#" if w.solid.has(Vector2i(x, y)) else "."
			print("ECO ice %02d %s" % [y, row])
	var spots := [0.2, 0.45, 0.7]
	var k := int(f / 300)
	if k < spots.size():
		_hold = Vector2(w.W * w.TILE * spots[k], 9.0 * w.TILE)
		w.player.global_position = _hold
		w.player.velocity = Vector2.ZERO
		if f % 300 == 200:
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, k])
	elif f < 1000:
		pass
	elif f < 4600:                                    # the top layer: krill under the ice, day then night
		if f == 1000:
			w._eco_log = true
			Engine.time_scale = 3.0
			var x: float = w.W * w.TILE * 0.35
			var b: Vector2 = w.pelagic.band_at(x, 56.0, 84.0)
			_hold = Vector2(x, (b.x + b.y) * 0.5)
		if f == 2800:
			Game.world_minutes = 23.0 * 60.0
		w.player.global_position = _hold
		w.player.velocity = Vector2.ZERO
		if f % 300 == 0:
			var pel = w.pelagic
			var ls: Array = []
			for bb in pel.balls:
				if is_instance_valid(bb):
					ls.append("%s %d @%d,%d" % [bb.def.name, bb._fish.size(), int(bb._leader.x - _hold.x), int(bb._leader.y - _hold.y)])
			var hs: Array = []
			for hh in pel.hunters:
				if is_instance_valid(hh):
					hs.append(str(hh.def.name) + ("*" if w.hunt.hunting(hh) else ""))
			var night := 0
			for c in Game.live_creatures():
				if is_instance_valid(c) and c.get("def") != null and str(c.def.get("when", "")) == "night":
					night += 1
			print("ECO arctic f=%d %s on=%s krill [%s] hunters [%s] krill eaten by schools %d kills %d sips %d night creatures %d" % [f, "night" if Game.is_night() else "day", str(pel.active()), ", ".join(ls), ", ".join(hs), pel.krill_eaten, w.hunt.kills, w.hunt.sips, night])
		if f == 2200 or f == 4200:
			get_viewport().get_texture().get_image().save_png("%s_krill_%d.png" % [_shot, f])
	else:
		Engine.time_scale = 1.0
		get_tree().quit()


## Crowding (--part=16): the spawner alone, 3x speed, calm water; prints the most heads in any 6x6-tile
## square in view (spawn groups once) and how many were thinned (eco_stats crowd); photos.
## Pathing check (--part=40, with --under): hostile chasers spawned round you behind rock in the
## caves; every 30 s you move to another open cave spot. Every 2 s counts chasing creatures that
## barely moved (stuck), ones that reached you, and pairs closer than 6 px (clumps).
## Prints `ECO nav` lines (compare a run with --nonav).
var _nav_last := {}
var _nav_n := {"chase": 0, "stuck": 0, "near": 0, "clump": 0, "samples": 0}
var _nav_spots: Array = []
func _shots_nav() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		Game.tank_calm = false
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		for c in w._cells.get("under_open", []):
			_nav_spots.append(Vector2(c) * w.TILE + Vector2(4, 4))
		_nav_spots.shuffle()
	if f < 10:
		_hold = w.player.global_position
	if f > 2 and f % 1200 == 3 and not _nav_spots.is_empty():   # a new spot + fresh chasers
		_hold = _nav_spots[(f / 1200) % _nav_spots.size()]
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.has_meta("navtest"):
				c.queue_free()
		var kinds := ["pinktail_triggerfish", "black_triggerfish", "rough_triggerfish", "blacktip_reef_shark", "lionfish", "barracuda"]
		var made := 0
		for sp in _nav_spots:
			var d: float = (sp as Vector2).distance_to(_hold)
			if d > 70.0 and d < 170.0 and made < 9:
				var cr = w.spawn_creature(Game.creatures[kinds[made % kinds.size()]], sp)
				if cr:
					cr.set_meta("navtest", true)
					cr.anger = 30.0
					made += 1
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f > 60 and f % 120 == 0:
		var pp: Vector2 = w.player.global_position
		var list: Array = []
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.has_meta("navtest"):
				list.append(c)
				var chasing: bool = c.get("state") in [1, "hunt", "attack", 2, "bite", "pass"]
				var cp: Vector2 = c.global_position
				var id: int = c.get_instance_id()
				if chasing and _nav_last.has(id):
					_nav_n.chase += 1
					if cp.distance_to(pp) < 30.0:
						_nav_n.near += 1
					elif cp.distance_to(_nav_last[id]) < 6.0:
						_nav_n.stuck += 1
				_nav_last[id] = cp
		for i in list.size():
			for j in range(i + 1, list.size()):
				if list[i].global_position.distance_to(list[j].global_position) < 6.0:
					_nav_n.clump += 1
		_nav_n.samples += 1
	if f == 1100 or f == 3500:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, f])
	if f >= 1200 * 4:
		print("ECO nav ", "off" if w.nav.off else "on", " ", _nav_n, " fields ", w.nav.built, " routed ", w.nav.routed)
		get_tree().quit()


func _shots_crowd() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position + Vector2(120, 0)
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f % 300 == 0:
		var sq := {}
		var cell: float = w.CROWD_CELL * w.TILE
		var vr: Rect2 = w.view_rect()
		for c in Game.live_creatures():
			if is_instance_valid(c) and vr.has_point(c.global_position):
				var k = w._crowd_key(c)
				if k == null:
					continue
				var g := Vector2i(int(floor(c.global_position.x / cell)), int(floor(c.global_position.y / cell)))
				if not sq.has(g):
					sq[g] = {}
				sq[g][k] = true
		var most := 0
		for g in sq:
			most = maxi(most, sq[g].size())
		print("ECO crowd t=%ds most in a square %d squares %d thinned %d" % [int(w._eco_clock), most, sq.size(), int(w.eco_stats.get("crowd", 0))])
	if f == 900 or f == 2400:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, f])
	if w._eco_clock > 240.0:
		Engine.time_scale = 1.0
		get_tree().quit()


## Dolphins at play (--part=15): a bottlenose pod beside you, a sunfish and a sea turtle nearby, calm
## water off (so they notice you; you can't be hurt). Prints play starts / bats; photos.
func _shots_dolphins() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.tank_calm = false
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0 - 70.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position + Vector2(0, -60)
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f > 1300 and f < 1700:                        # swim fast to the right: do they ride alongside?
		_hold += Vector2(1.6, 0)
		w.player.velocity = Vector2(96, 0)
	if f == 60 or f == 1900:
		for i in 3:
			var c = w.spawn_creature(Game.creatures["bottlenose_dolphin"], w.unstick(_hold + Vector2(-90 - i * 20, -10 + i * 8), Vector2(10, 5)))
			c.travel_dir = 1.0
			c._play_cd = 0.5
			c.home = c.position
		if f == 60:
			w.spawn_creature(Game.creatures["sunfish"], w.unstick(_hold + Vector2(120, 10), Vector2(14, 14)))
			w.spawn_creature(Game.creatures["sea_turtle"], w.unstick(_hold + Vector2(60, 30), Vector2(10, 6)))
	if f in [200, 420, 700, 1000, 1500, 2100]:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, f])
	if f % 120 == 0:
		var modes := []
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.get("ai") == "traverse":
				modes.append("%s%s" % [c._play if c._play != "" else "travel", " (leaving)" if c._leaving else ""])
		print("ECO f=%d play %s bats %d dolphins %s" % [f, str(w.eco_stats.keys().filter(func(k): return k.begins_with("play_")).map(func(k): return "%s=%d" % [k, w.eco_stats[k]])), int(w.eco_stats.get("bats", 0)), str(modes)])
	if f > 2600:
		get_tree().quit()


## Ambushers (--part=12): calm water, 3x speed; stonefish, scorpionfish, lingcod, cuttlefish and a
## midshipman dropped under the reef schools in view. Prints ambushes started / kills by ambushers.
func _shots_ambush() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 90 or f == 1200:
		var kinds := ["stonefish", "scorpionfish", "lingcod", "cuttlefish", "midshipman"]
		if _part == 14:                          # rival triggerfish pairs (scuffles) + floor crabs (scavengers)
			kinds = ["pinktail_triggerfish", "pinktail_triggerfish", "sargassum_triggerfish", "port_jackson", "port_jackson"]
		if _part == 13 or _part == 14:           # floor feeders over crabs and snails
			if _part == 13:
				kinds = ["eagle_ray", "nurse_shark", "port_jackson", "sheephead"]
			var placed := 0
			for i in 10:
				var sx := _hold + Vector2(randf_range(-150, 150), 0)
				var hit = w.ray_first_solid(sx, sx + Vector2(0, 500))
				var fl := Vector2.INF
				if hit != null and not w.solid.has(Vector2i(hit) + Vector2i(0, -1)):
					fl = Vector2(hit.x * w.TILE + w.TILE * 0.5, hit.y * w.TILE - 2.0)
				if fl != Vector2.INF:
					var pk: String = ["crab_red_m", "crab_blue_m", "crab_sand_m", "reef_snail"][i % 4]
					if Game.creatures.has(pk):
						w.spawn_creature(Game.creatures[pk], w.unstick(fl + Vector2(0, -4), Vector2(4, 4)))
						placed += 1
			for i in kinds.size():
				_feeders.append(w.spawn_creature(Game.creatures[kinds[i]], w.unstick(_hold + Vector2(-60 + i * (30 if _part == 14 else 80), -20), Vector2(10, 6))))
			print("ECO floor feeders placed, floor prey %d, hold %s" % [placed, str(_hold)])
			return
		var n := 0
		for sc in w.fish_root.get_children():
			if sc.has_method("is_away") and sc.get("pelagic") == null and not sc.is_away() and sc._fish.size() >= 3 \
					and w.view_rect().grow(160).has_point(sc._leader):
				var k: String = kinds[n % kinds.size()]
				if Game.creatures.has(k):
					w.spawn_creature(Game.creatures[k], w.unstick(sc._leader + Vector2(randf_range(-16, 16), 10), Vector2(6, 6)))
				n += 1
				if n >= 6:
					break
		print("ECO ambushers placed %d" % n)
	if f == 300 or f == 800:
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, f])
	if f % 300 == 0:
		var amb := 0
		for p in w.hunt.hunts.keys():
			if is_instance_valid(p) and w.hunt.hunts[p].get("ambush", false):
				amb += 1
		print("ECO t=%ds crowd %d ambushes %d (now %d) kills %d started %d scuffles %d scavenged %d carrion %d startles %d" % [int(w._eco_clock), int(w.eco_stats.get("crowd", 0)), w.hunt.ambushes, amb, w.hunt.kills, w.hunt.started, w.hunt.scuffles, w.hunt.scavenged, w.hunt.carrion.size(), w.hunt.startles])
		for fd in _feeders:
			if is_instance_valid(fd):
				print("ECO why %s: %s" % [fd.def.name, w.hunt.why(fd)])
	if w._eco_clock > 200.0:
		Engine.time_scale = 1.0
		get_tree().quit()


## Blue water (--part=20): up in the open top layer over spawn, calm water. Prints the bait schools
## (species, fish left, shape), rafts and hunters every 2 s; photos of the nearest ball as it changes
## shape; a mako, then a blue marlin are brought in beside the biggest ball.
func _shots_blue() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 11.0 * 60.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		_go_up()
	if f < 10:
		_hold = w.player.global_position
	var pel = w.pelagic
	var big: Node2D = null
	for b in pel.balls:
		if is_instance_valid(b) and b.style != "raft" and (big == null or b._fish.size() > big._fish.size()):
			big = b
	if big != null and f > 200 and f < 2600:
		_hold = _hold.lerp(big._leader + Vector2(0, -10), 0.02)     # follow the biggest school
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f % 120 == 0:
		var ls: PackedStringArray = []
		for b in pel.balls:
			if is_instance_valid(b):
				ls.append("%s %d/%d %s%s" % [b.def.name, b._fish.size(), b._count0, b._shape, " (" + b._gone + ")" if b._gone != "" else ""])
		var hs: PackedStringArray = []
		for c in pel.hunters:
			if is_instance_valid(c):
				hs.append(str(c.def.name) + ("*" if w.hunt.hunting(c) else ""))
		if f % 600 == 0:
			for c in pel.hunters:
				if is_instance_valid(c) and c.get("def") != null and c.def.has("eats"):
					print("ECO why %s @%d: %s" % [c.def.name, int(c.global_position.distance_to(w.player.global_position)), w.hunt.why(c)])
		var bb = load("res://scripts/bait_ball.gd")
		print("ECO perf %.1f ms process, %d fps, bait schools %.2f ms/frame" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Engine.get_frames_per_second(), float(bb.cost_us) / 120000.0])
		bb.cost_us = 0
		var low := 0                                  # band-locked hunters found below their band
		for hh in pel.hunters:
			if is_instance_valid(hh) and hh.def.get("band_lock", false):
				var bd: Vector2 = w.layer_band(hh.def, hh.position.x)
				if bd != Vector2.INF and hh.position.y > bd.y + 24.0:
					low += 1
		var podn: int = pel.pods.filter(func(c): return is_instance_valid(c)).size()
		print("ECO blue f=%d on=%s balls [%s] rafts %d hunters [%s] called %d kills %d zips %d pod dolphins %d below band %d player up %d" % [f, str(pel.active()), ", ".join(ls), pel.rafts.size(), ", ".join(hs), pel.called, w.hunt.kills, pel.zips, podn, low, int((w.surface[int(w.player.position.x / w.TILE)] * w.TILE - w.player.position.y) / w.TILE)])
	if f == 700 and big != null:
		w.spawn_creature(Game.creatures["mako_shark"], w.unstick(big._leader + Vector2(-140, 0), Vector2(12, 5)))
	if f == 1000 and big != null:
		w.spawn_creature(Game.creatures["bottlenose_dolphin"], w.unstick(big._leader + Vector2(60, 110), Vector2(12, 5)))
		w.spawn_creature(Game.creatures["manta_ray"], w.unstick(big._leader + Vector2(-80, 120), Vector2(14, 5)))
	if f == 1600 and big != null:
		var m: Node2D = w.spawn_creature(Game.creatures["blue_marlin"], w.unstick(big._leader + Vector2(-200, 0), Vector2(14, 5)))
		m._atk_cd = 0.0
	for k in [400, 640, 760, 820, 1000, 1300, 1660, 1700, 1760, 2200]:
		if f == k:
			get_viewport().get_texture().get_image().save_png("%s_%d.png" % [_shot, k])
	if f > 2700:
		get_tree().quit()


## Part 7: hunting. Calm water (creatures ignore you), 3x speed, ~4 game minutes by day then night;
## kills are printed as they happen; photos while a hunt is on in view (up to 4).
var _hunt_shots := 0


func _shots_hunt() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.tank_calm = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	var t: float = w._eco_clock
	if f > 200 and f % 20 == 0 and _hunt_shots < 4:
		for p in w.hunt.hunts:
			if is_instance_valid(p) and w._in_view(p.global_position, -20.0) and w.hunt.hunts[p].t > 0.8:
				get_viewport().get_texture().get_image().save_png("%s_hunt%d.png" % [_shot, _hunt_shots])
				print("ECO photo %d: %s hunting" % [_hunt_shots, p.def.name])
				_hunt_shots += 1
				break
	if f % 600 == 300:
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.get("def") != null and c.def.has("eats") and w.view_rect().grow(120).has_point(c.global_position):
				print("ECO why %s: %s" % [c.def.name, w.hunt.why(c)])
	if f % 600 == 0:
		label.visible = true
		_t = 0.0
		_process(0.0)
		label.visible = false
		var ls: PackedStringArray = label.text.split("\n")
		print("ECO t=%ds %s | %s" % [int(t), ls[ls.size() - 3], ls[ls.size() - 2]])
	if t > 130.0 and not Game.is_night():
		Game.world_minutes = 23.0 * 60.0
	if t > 260.0:
		Engine.time_scale = 1.0
		get_tree().quit()


## Part 6: the cycle. 4x speed for ~4 game minutes by day; every 30 game s print the census and the
## leave counters; at 20 s shatter the nearest school in view (70% killed) and watch it scatter / be replaced.
var _victim: Node2D = null
var _pinned: Node2D = null
var _pin_at := Vector2.ZERO


func _shots_cycle() -> void:
	_shot_f += 1
	var f := _shot_f
	if f == 2:
		w._eco_log = true
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 4.0
		var hud = get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	var t: float = w._eco_clock
	if f == 100:                                   # a "wedged" shark: pinned in place, should leave after ~6 s
		_pinned = w._dir_spawn(Game.creatures["whitetip"], _hold + Vector2(50, -10), "reef:whitetip", {"pts": 3, "cls": "defensive", "when": "any"})
		w._note_made()
		_pin_at = _pinned.global_position
	if is_instance_valid(_pinned) and not _pinned.has_meta("leaving"):
		_pinned.global_position = _pin_at
	elif _pinned != null:
		print("ECO pinned whitetip left at t=%ds" % int(t))
		_pinned = null
	if f == 300:
		var bd := INF
		for sc in w.fish_root.get_children():
			if sc.has_method("is_away") and not sc.is_away() and sc._fish.size() >= 4:
				var d: float = sc._leader.distance_to(_hold)
				if d < bd:
					bd = d
					_victim = sc
		if _victim:
			var n: int = int(ceil(_victim._fish.size() * 0.7))
			print("ECO shatter %s: %d fish, killing %d" % [_victim.def.name, _victim._fish.size(), n])
			for i in n:
				_victim._hit_fish(_victim._fish[0], _victim._leader, 9999.0)
	if _victim and f % 60 == 0 and f < 1500:
		print("ECO   victim state '%s' fish %d alpha %.2f" % [_victim._gone, _victim._fish.size(), _victim.modulate.a])
	if f % 400 == 0:
		label.visible = true
		_t = 0.0
		_process(0.0)
		label.visible = false
		print("ECO t=%ds  %s  left: %s" % [int(t), label.text.replace("\n", " | "), str(w.eco_stats)])
	if t > 260.0:
		Engine.time_scale = 1.0
		get_tree().quit()


## Height layers: fill by day, then count how many creatures with a layer sit inside it (by name) and
## photograph the water column zoomed out.
func _shots_layers() -> void:
	_shot_f += 1
	var f := _shot_f
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if f == 2:
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 2000:
		var rows := {}
		for c in Game.live_creatures():
			if not is_instance_valid(c) or c.get("def") == null or not c.def.has("layer"):
				continue
			var band: Vector2 = w.layer_band(c.def, c.global_position.x, c.global_position.y)
			if band == Vector2.INF:
				continue
			var n := str(c.def.get("group", "")) if str(c.def.get("group", "")) != "" else str(c.def.name)
			var r: Array = rows.get(n, [0, 0, []])
			r[1] += 1
			var y: float = c.global_position.y
			if y >= band.x - 8.0 and y <= band.y + 8.0:
				r[0] += 1
			var sb: float = w.surface[clampi(int(c.global_position.x / w.TILE), 0, w.W - 1)] * w.TILE
			r[2].append(int((sb - y) / w.TILE))
			rows[n] = r
		for n in rows:
			print("LAYER %-22s in %d/%d  tiles up %s  want %s" % [n, rows[n][0], rows[n][1], str(rows[n][2]), str(Game.creatures.get(n, {}).get("layer", ""))])
		if hud:
			hud.visible = false
		var hz = get_node_or_null("/root/GameRoot/HUD")
		for i in 6:
			if hz and hz.has_method("step_zoom"):
				hz.step_zoom(-1)
	if f == 2060:
		get_viewport().get_texture().get_image().save_png(_shot + "_layers.png")
	if f > 2070:
		Engine.time_scale = 1.0
		get_tree().quit()


## Part 4: let the niche spawner fill the area by day, then by night; print the census + photograph.
func _shots_niche() -> void:
	_shot_f += 1
	var f := _shot_f
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	if f == 2:
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
		Engine.time_scale = 3.0
	if f < 10:
		_hold = w.player.global_position
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 1500 or f == 3100:
		label.visible = true
		_t = 0.0
		_process(0.0)
		print("ECO ", label.text.replace("\n", " | "))
		get_viewport().get_texture().get_image().save_png(_shot + ("_day" if f == 1500 else "_night") + ".png")
		label.visible = false
	if f == 1510:
		Game.world_minutes = 23.0 * 60.0
	if f > 3110:
		Engine.time_scale = 1.0
		get_tree().quit()


func _shots_fade() -> void:
	_shot_f += 1
	var f := _shot_f
	var hud = get_node_or_null("/root/GameRoot/HUD/Root")
	if hud:
		hud.visible = false
	label.visible = false
	if f == 2:
		Game.clock_frozen = true
		Game.world_minutes = 12.0 * 60.0
	if f < 200:
		_hold = w.player.global_position
		return
	w.player.global_position = _hold
	w.player.velocity = Vector2.ZERO
	if f == 200:
		var i := 0
		for n in ["parrotfish_queen", "rock_crab_red", "nurse_shark"]:
			if Game.creatures.has(n):
				_made.append(w.spawn_creature(Game.creatures[n], w.unstick(_hold + Vector2(-50 + i * 50, -14 + i * 6), Vector2(6, 4))))
			i += 1
	var snaps := {206: "in_0.1s", 224: "in_0.4s", 262: "in_1s", 420: "out_0.3s", 440: "out_0.7s", 470: "out_done"}
	if f == 400:
		for c in _made:
			w.leave(c)
	if snaps.has(f):
		get_tree().root.get_texture().get_image().save_png("%s_%s.png" % [_shot, snaps[f]])
	if f > 480:
		get_tree().quit()


func _process(delta: float) -> void:
	if _shot != "":
		_shots()
	Game.tank = true
	_t -= delta
	if _t > 0.0 or not label.visible:
		return
	_t = 0.5
	var pp: Vector2 = w.player.global_position
	var zone: String = w.zone_at(pp)
	var night := Game.is_night()
	var cen: Dictionary = w.eco_census(pp)
	var goal: Dictionary = w.niche_goal(zone, night)
	var m := int(Game.world_minutes) % 1440
	var txt := "%02d:%02d %s  x%d  %s\n" % [m / 60, m % 60, "night" if night else "day", int(Game.clock_speed), zone]
	for n in ["shark", "hunter", "fish", "small", "shoal", "jelly", "giant", "crust", "bottom"]:
		if goal.has(n) or cen.niche.has(n):
			txt += "%-7s %2d / %d\n" % [n, roundi(float(cen.niche.get(n, 0))), int(round(float(goal.get(n, 0))))]
	for k in ["school", "young", "critter", "plankton"]:
		if cen.niche.has(k):
			txt += "%-7s %2d\n" % [k, roundi(float(cen.niche[k]))]
	for k in w.ECO_CLASSES:
		txt += "%-9s %2d / %d pts\n" % [k, int(cen.used[k]), int(w.eco_cap(zone, k, night))]
	if is_instance_valid(w.hunt):
		var pv := []
		for c in Game.live_creatures():
			if is_instance_valid(c) and c.get("def") != null and c.def.has("eats") and w.view_rect().grow(120).has_point(c.global_position):
				pv.append("%s%s" % [c.def.name, "*" if float(c.get_meta("fed_until", 0.0)) > w._eco_clock else ""])
		txt += "predators near: %s\n" % ", ".join(pv)
		txt += "hunts %d now, %d started, %d eaten, %d hid, %d distracted, %d bored%s\n" % [w.hunt.hunts.size(), w.hunt.started, w.hunt.kills, w.hunt.escapes, w.hunt.distracts, w.hunt.bored, "  (calm)" if Game.tank_calm else ""]
	label.text = txt


func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed and not e.echo):
		return
	match e.keycode:
		KEY_BACKSLASH:
			Game.world_minutes = 12.0 * 60.0 if Game.is_night() else 23.0 * 60.0
		KEY_PERIOD:
			Game.clock_speed = 1.0 if Game.clock_speed > 1.0 else 5.0
		KEY_COMMA:
			label.visible = not label.visible
		KEY_T:
			Game.tank_calm = not Game.tank_calm
			Game.message("Calm water: creatures ignore you" if Game.tank_calm else "Creatures notice you again", Color(0.6, 1.0, 0.9))
		KEY_G:
			_spawn_here()
		KEY_F:
			_nearest_leaves()
		_:
			return
	get_viewport().set_input_as_handled()


## G: a random creature from this zone's spawn list, beside you (watch it fade in).
func _spawn_here() -> void:
	var lines: Array = w.spawn_lists.get(w.zone_at(w.player.global_position), [])
	for t in 20:
		if lines.is_empty():
			return
		var d: Dictionary = w._spawn_def(str(lines[randi() % lines.size()].name), w.player.global_position)
		if d.is_empty():
			continue
		var side := 1.0 if randf() < 0.5 else -1.0
		w.spawn_creature(d, w.unstick(w.player.global_position + Vector2(side * 40.0, -8.0), Vector2(6, 4)))
		return


## F: the nearest creature leaves (watch it fade out).
func _nearest_leaves() -> void:
	var best: Node2D = null
	var bd := INF
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or c.has_method("is_boss") or c.is_in_group("npcs"):
			continue
		var d: float = c.global_position.distance_to(w.player.global_position)
		if d < bd:
			bd = d
			best = c
	if best != null:
		w.leave(best)
