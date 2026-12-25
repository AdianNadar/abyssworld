extends Node2D
## Blue water (Living Ocean): the open top layer of the ocean, high above the reef life, run on its
## own (world.pelagic, made per build; never through spawns.txt). While you're up near it, it keeps
## huge bait schools (bait_ball.gd), floating seaweed rafts with young mahi round them, and the open
## ocean hunters (yellowfin packs, mahi-mahi, rare makos / threshers / marlin) round you, sends them off
## when you leave, and stirs the food chain: bait schools hear about every big fish near them (they
## ball up, part and flash away), and now and then a dolphin, manta or shark below is called up to a
## bait ball (eco_hunt.force). Bait schools are the usual hunting prey for eco_hunt.gd too.

const ACTIVE_UP := 34             # tiles over the seabed you must be for the layer to run (it sits 50-74 up)
const FAR := 640.0                # px from you: schools / rafts / hunters past this (and out of view) are dropped
const COUNT_K := 4                 # bait schools are this x their manifest count (one draw each: bait_ball.gd)
const BAND := [50, 72]            # tiles above the seabed the bait schools keep to (flyers / rafts higher)
const TICK := 0.25
const CALL_EVERY := [5.0, 9.0]    # s between calls to the predators below
const CALL_R := 460.0
const HUNTER_STAY := [90.0, 200.0]

# per biome: bait schools kept near you, their species (weight), rafts, hunters kept, hunter lines
# [name, weight, pack min, pack max]. The Arctic has its ice: no blue water there.
const TABLE := {
	"reef": {"balls": 3, "bait": {"sardine": 3, "mackerel": 3, "anchovy": 2, "skipjack_tuna": 2, "flying_fish": 2},
		"rafts": 0, "hunters": 5, "lines": [["yellowfin_tuna", 4, 2, 4], ["mahi_mahi", 4, 1, 2], ["mako_shark", 0.8, 1, 1],
		["thresher_shark", 0.8, 1, 1]], "zip": {"sailfish": 3, "blue_marlin": 1.2, "black_marlin": 0.8}},
	"kelp": {"balls": 3, "bait": {"sardine": 5, "anchovy": 3, "mackerel": 2, "flying_fish": 1},
		"rafts": 0, "hunters": 4, "lines": [["yellowfin_tuna", 3, 2, 3], ["mahi_mahi", 5, 1, 2], ["thresher_shark", 1, 1, 1],
		["mako_shark", 0.6, 1, 1]], "zip": {"sailfish": 3, "blue_marlin": 1}},
	"rocky": {"balls": 3, "bait": {"mackerel": 4, "sardine": 2, "skipjack_tuna": 3, "flying_fish": 2},
		"rafts": 0, "hunters": 4, "lines": [["yellowfin_tuna", 4, 2, 4], ["mahi_mahi", 3, 1, 2], ["mako_shark", 1, 1, 1],
		["thresher_shark", 0.7, 1, 1]], "zip": {"sailfish": 2, "black_marlin": 1.2, "blue_marlin": 1}},
	"arctic": {"balls": 4, "bait": {"krill_school": 1}, "rafts": 0, "hunters": 4, "active_up": 44,
		"lines": [["penguin", 3, 3, 6], ["beluga", 1, 1, 1], ["armhook_squid", 2, 2, 4], ["flying_squid", 2, 3, 5, "night"]]},
	# The Wrecks: a grim, empty top layer - small grey schools (count_k: 1/5 size), tiger sharks eating
	# constantly, makos (that the tigers hunt; they fight back), the odd dolphin pod passing through
	"wrecks": {"balls": 5, "bait": {"sardine": 3, "anchovy": 3, "herring": 2}, "count_k": 0.2,
		"rafts": 0, "hunters": 3, "lines": [["tiger_shark", 3, 1, 2], ["mako_shark", 1.5, 1, 1]], "pods_k": 0.35},
}

var world: Node2D
var balls: Array = []
var rafts: Array = []             # Sprite2D, meta vx
var hunters: Array = []
var _t := 0.0
var _call_t := 4.0
var _rng := RandomNumberGenerator.new()
var _raft_tex: Array = []
const ZIP_EVERY := [18.0, 40.0]   # s between billfish streaking across (sailfish, marlin)
const POD_EVERY := [20.0, 45.0]   # s between dolphin pods passing through the blue water (day only)
const PODS_MAX := 2
var _zip_t := 12.0
var _pod_t := 8.0
var pods: Array = []              # dolphins up here (each pod member)
var zips := 0
var called := 0                   # eco watch world readout
var made := 0


func setup(w: Node2D) -> void:
	world = w
	_rng.seed = hash([w._seed0, "pelagic"])
	for i in 3:
		var p := "res://assets/decor/pelagic/raft_%d.png" % i
		if ResourceLoader.exists(p):
			_raft_tex.append(load(p))


func _sb(x: float) -> float:
	var cx := clampi(int(x / world.TILE), 0, world.W - 1)
	return float(world.surface[cx]) * world.TILE


func band_at(x: float, lo := float(BAND[0]), hi := float(BAND[1])) -> Vector2:
	var sb := _sb(x)
	var roof: float = 7.0 * world.TILE
	return Vector2(maxf(roof, sb - hi * world.TILE), maxf(roof + 16.0, sb - lo * world.TILE))


func biome_at(x: float) -> String:
	var b: String = world._biome_at(int(x / world.TILE))
	return b if TABLE.has(b) else ""


func active() -> bool:
	if world.surface.is_empty() or not Game.boss.is_empty():
		return false
	var pp: Vector2 = world.player.global_position
	var b := biome_at(pp.x)
	return b != "" and pp.y < _sb(pp.x) - float(TABLE[b].get("active_up", ACTIVE_UP)) * world.TILE


func tick(delta: float) -> void:
	_drift_rafts(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK
	_prune()
	_stir()
	if not active():
		return
	var pp: Vector2 = world.player.global_position
	var tb: Dictionary = TABLE[biome_at(pp.x)]
	if rafts.size() < int(tb.rafts):
		_make_raft(pp)
	elif balls.size() < int(tb.balls) + rafts.size():
		_make_ball(pp, tb)
	elif hunters.size() < int(tb.hunters):
		_make_hunters(pp, tb)
	if biome_at(pp.x) == "arctic":
		_school_feed()
	_zip_t -= TICK
	if _zip_t <= 0.0 and tb.has("zip"):
		_zip_t = _rng.randf_range(ZIP_EVERY[0], ZIP_EVERY[1])
		_make_zip(pp, tb)
	_pod_t -= TICK
	if _pod_t <= 0.0:
		_pod_t = _rng.randf_range(POD_EVERY[0], POD_EVERY[1])
		_make_pod(pp)
	_call_t -= TICK
	if _call_t <= 0.0:
		_call_t = _rng.randf_range(CALL_EVERY[0], CALL_EVERY[1])
		_call_up()


## Off-screen spot at the side you're not looking back at, in the band, out of view.
func _spot(pp: Vector2, lo: float, hi: float, near := 40.0, far := 220.0) -> Vector2:
	var vr: Rect2 = world.view_rect()
	for i in 10:
		var side := 1.0 if _rng.randf() < 0.5 else -1.0
		var x := pp.x + side * (vr.size.x * 0.5 + _rng.randf_range(near, far))
		x = clampf(x, 64.0, world.W * world.TILE - 64.0)
		if biome_at(x) == "":
			continue
		var b := band_at(x, lo, hi)
		var p := Vector2(x, _rng.randf_range(b.x, b.y))
		if not vr.grow(30.0).has_point(p) and world.box_free(p, Vector2(8, 6)):
			return p
	return Vector2.INF


func _pick(w: Dictionary) -> String:
	var tot := 0.0
	for k in w:
		if Game.creatures.has(k):
			tot += float(w[k])
	var r := _rng.randf() * tot
	for k in w:
		if not Game.creatures.has(k):
			continue
		r -= float(w[k])
		if r <= 0.0:
			return k
	return ""


func _make_ball(pp: Vector2, tb: Dictionary) -> void:
	var raft_free: Node2D = null
	for r in rafts:
		if not r.has_meta("ball") or not is_instance_valid(r.get_meta("ball")):
			raft_free = r
			break
	var name := "mahi_juvenile" if raft_free != null else _pick(tb.bait)
	if name == "" or not Game.creatures.has(name):
		return
	var d: Dictionary = Game.creatures[name]
	var sp: Dictionary = d.get("school", {})
	var lo := float(BAND[0])
	var hi := float(BAND[1])
	if d.has("layer") and str(d.get("niche", "")) == "pelagic":
		lo = float(d.layer[0])
		hi = float(d.layer[1])
	var at := (_spot(pp, lo, hi, 10.0, 70.0) if name == "krill_school" else _spot(pp, lo, hi)) if raft_free == null \
			else raft_free.position + Vector2(0, 16)
	if at == Vector2.INF:
		return
	var cnt: Array = sp.get("count", [44, 58])
	if name in ["sardine", "anchovy"]:
		cnt = [44, 60]                                # the existing sheets, as giant blue-water schools
	var n := maxi(6, int(_rng.randi_range(int(cnt[0]), int(cnt[1])) * COUNT_K * float(tb.get("count_k", 1.0))))
	var bb := Node2D.new()
	bb.set_script(load("res://scripts/bait_ball.gd"))
	world.fish_root.add_child(bb)
	bb.setup_ball(d, n, at, band_at(at.x, lo, hi), world.player, _rng.randi(), world)
	if raft_free != null:
		bb.raft = raft_free
		bb.style = "raft"
		bb.band = Vector2(raft_free.position.y + 4.0, raft_free.position.y + 40.0)
		raft_free.set_meta("ball", bb)
	balls.append(bb)
	made += 1


func _make_raft(pp: Vector2) -> void:
	if _raft_tex.is_empty():
		return
	var at := _spot(pp, 60.0, 66.0)
	if at == Vector2.INF:
		return
	var b := band_at(at.x, 60.0, 66.0)
	var s := Sprite2D.new()
	s.texture = _raft_tex[_rng.randi() % _raft_tex.size()]
	s.hframes = 2
	s.position = Vector2(at.x, b.x + 4.0)
	s.set_meta("vx", _rng.randf_range(-3.0, 3.0))
	s.set_meta("ph", _rng.randf() * TAU)
	s.modulate.a = 0.0
	add_child(s)
	rafts.append(s)


func _drift_rafts(delta: float) -> void:
	for s in rafts:
		if not is_instance_valid(s):
			continue
		s.position.x += float(s.get_meta("vx")) * delta
		var ph := float(s.get_meta("ph")) + delta * 0.8
		s.set_meta("ph", ph)
		s.position.y += sin(ph) * 1.5 * delta
		s.frame = 1 if sin(ph * 1.3) > 0.0 else 0
		s.modulate.a = move_toward(s.modulate.a, 1.0, delta * 0.5)


func _make_hunters(pp: Vector2, tb: Dictionary) -> void:
	var w := {}
	var info := {}
	for ln in tb.lines:
		if ln.size() > 4 and (str(ln[4]) == "night") != Game.is_night():
			continue                                   # a night (or day) only line
		w[ln[0]] = ln[1]
		info[ln[0]] = ln
	var name := _pick(w)
	if name == "":
		return
	var d: Dictionary = Game.creatures[name]
	var lo := float(d.layer[0]) if d.has("layer") else 36.0
	var hi := float(d.layer[1]) if d.has("layer") else 60.0
	lo = maxf(lo, hi - 26.0)                           # up in the blue water, even for wide-ranging swimmers
	var at := _spot(pp, lo, hi, 10.0, 90.0)            # just past the edge, so they swim into view (fade in)
	if at == Vector2.INF:
		return
	var ln: Array = info[name]
	var n := _rng.randi_range(int(ln[2]), int(ln[3]))
	var stay: float = world._eco_clock + _rng.randf_range(HUNTER_STAY[0], HUNTER_STAY[1])
	for i in n:
		var p := at + Vector2(_rng.randf_range(-24, 24), _rng.randf_range(-12, 12))
		if not world.box_free(p, Vector2(10, 6)):
			p = at
		var c: Node2D = world.spawn_creature(d, p)
		c.set_meta("pelagic", true)
		c.set_meta("p_stay", stay)
		hunters.append(c)


func _prune() -> void:
	var pp: Vector2 = world.player.global_position
	var on := active()
	for b in balls.duplicate():
		if not is_instance_valid(b):
			balls.erase(b)
		elif b._fish.is_empty():                      # eaten to the last one
			b.queue_free()
			balls.erase(b)
		elif (b._leader.distance_to(pp) > FAR or not on) and not world._in_view(b._leader, 40.0):
			b.queue_free()
			balls.erase(b)
	for r in rafts.duplicate():
		if not is_instance_valid(r):
			rafts.erase(r)
		elif (r.position.distance_to(pp) > FAR or not on) and not world._in_view(r.position, 60.0):
			if r.has_meta("ball") and is_instance_valid(r.get_meta("ball")):
				r.get_meta("ball").raft = null
			r.queue_free()
			rafts.erase(r)
	for c in hunters.duplicate():
		if not is_instance_valid(c) or c.has_meta("leaving"):
			hunters.erase(c)
			continue
		var gone: bool = world._eco_clock > float(c.get_meta("p_stay", 0.0)) or c.global_position.distance_to(pp) > FAR
		if not gone and not world._in_view(c.global_position, 40.0):   # left far under its water (you went up): fetch a new one
			var bd: Vector2 = world.layer_band(c.def, c.global_position.x, c.global_position.y)
			gone = bd != Vector2.INF and c.global_position.y > bd.y + 160.0
		if gone and float(c.get("anger") if c.get("anger") != null else 0.0) <= 0.0 and not world.hunt.hunting(c):
			world.leave(c)
			hunters.erase(c)


## Bait schools feel every big fish near them, hunting or not (they ball up, part, flash away).
func _stir() -> void:
	if balls.is_empty():
		return
	var big: Array = []
	for c in Game.live_creatures():
		if is_instance_valid(c) and c.get("def") != null and int(c.def.get("eco_size", 0)) >= 3 and c.visible:
			big.append(c)
	for c in hunters:                               # ocean hunters roam between the bait schools
		if not is_instance_valid(c) or world.hunt.hunting(c) or not ("home" in c):
			continue
		var nb: Node2D = null
		var nd := INF
		for b in balls:
			if is_instance_valid(b) and b._gone == "" and b._fish.size() >= 6:
				var d: float = c.global_position.distance_to(b._leader)
				if d < nd:
					nd = d
					nb = b
		if nb != null:
			c.home = nb._leader
	for b in balls:
		if not is_instance_valid(b) or b._gone != "":
			continue
		var reach: float = b._ball_r + 70.0
		for c in big:
			if c.global_position.distance_to(b._leader) < reach:
				b.danger(c.global_position)


## A dolphin, manta or shark below spots a bait ball and comes up for it.
func _call_up() -> void:
	var vr: Rect2 = world.view_rect().grow(200.0)
	for b in balls:
		if not is_instance_valid(b) or b._gone != "" or b._fish.size() < 8 or not vr.has_point(b._leader):
			continue
		var best: Node2D = null
		var bd := CALL_R
		for c in Game.live_creatures():
			if not is_instance_valid(c) or c.get("def") == null or c.has_meta("pelagic") or not c.def.has("eats"):
				continue
			var nm := str(c.def.get("niche", ""))
			var name := str(c.def.name)
			if not (nm == "shark" or "dolphin" in name or name in ["manta_ray", "beluga", "penguin"] or "squid" in name):
				continue
			var pk := str(b.def.get("prey_kind", "fish"))
			if "calf" in name or not (pk in c.def.eats.kinds) or world.hunt.hunting(c) or c.has_meta("leaving"):
				continue
			if float(c.get_meta("fed_until", 0.0)) > world._eco_clock or c.player != world.player:
				continue
			var d: float = c.global_position.distance_to(b._leader)
			if d < bd:
				bd = d
				best = c
		if best != null and world.hunt.force(best, b, CALL_R * 1.4):
			called += 1
			return


## A billfish streaks across: off one side, at about your height (inside the band), straight over.
func _make_zip(pp: Vector2, tb: Dictionary) -> void:
	var name := _pick(tb.zip)
	if name == "" or not Game.creatures.has(name):
		return
	var d: Dictionary = Game.creatures[name]
	var vr: Rect2 = world.view_rect()
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := clampf(pp.x + side * (vr.size.x * 0.5 + _rng.randf_range(60.0, 140.0)), 64.0, world.W * world.TILE - 64.0)
	var band := band_at(x, float(d.layer[0]) if d.has("layer") else 46.0, float(d.layer[1]) if d.has("layer") else 74.0)
	var y := clampf(pp.y + _rng.randf_range(-40.0, 40.0), band.x, band.y)
	var at := Vector2(x, y)
	if not world.box_free(at, Vector2(14, 6)):
		return
	var c: Node2D = world.spawn_creature(d, at)
	c.set_meta("pelagic", true)
	zips += 1


## Dolphins come up into the blue water by day in bigger pods (3-5): they cross over, feed on the bait
## and play round you like any pod.
func _make_pod(pp: Vector2) -> void:
	pods = pods.filter(func(c): return is_instance_valid(c))
	var n_pods := 0
	for c in pods:
		if c.mother == null:
			n_pods += 1
	if Game.is_night() or n_pods >= PODS_MAX * 4 or biome_at(pp.x) == "arctic":
		return
	if _rng.randf() > float(TABLE.get(biome_at(pp.x), {}).get("pods_k", 1.0)):
		return                                         # (the Wrecks: only now and then)
	var sp := "spinner_dolphin" if _rng.randf() < 0.5 else "bottlenose_dolphin"
	if not Game.creatures.has(sp):
		return
	var n := 3 if _rng.randf() < 0.55 else 5
	var vr: Rect2 = world.view_rect()
	var side := 1.0 if _rng.randf() < 0.5 else -1.0
	var x := clampf(pp.x + side * (vr.size.x * 0.5 + _rng.randf_range(50.0, 120.0)), 96.0, world.W * world.TILE - 96.0)
	var band := band_at(x, 46.0, 66.0)
	var y := clampf(pp.y + _rng.randf_range(-30.0, 30.0), band.x, band.y)
	var dir := -side
	for i in n:
		var p := Vector2(x - dir * i * 20.0, y + (i % 2) * 9.0 - 4.0)
		if not world.box_free(p, Vector2(10, 5)):
			continue
		var c := Node2D.new()
		c.set_script(load("res://scripts/creature.gd"))
		world.creature_root.add_child(c)
		c.setup(world, Game.creatures[sp], p, _rng.randi())
		c.travel_dir = dir
		c.set_meta("pelagic", true)
		pods.append(c)
	var calf := sp + "_calf"
	if Game.creatures.has(calf) and _rng.randf() < 0.4 and not pods.is_empty():
		var m: Node2D = pods[pods.size() - 1]
		var b := Node2D.new()
		b.set_script(load("res://scripts/creature.gd"))
		world.creature_root.add_child(b)
		b.setup(world, Game.creatures[calf], m.position + Vector2(-dir * 8.0, 7.0), _rng.randi())
		b.travel_dir = dir
		b.mother = m
		b.set_meta("pelagic", true)
		pods.append(b)


## Arctic: the little schools (capelin, herring, anchovy, cod, char) graze the krill clouds they swim
## through: a krill goes now and then while they overlap.
const SCHOOL_FEED_K := 0.06    # per school per tick while it overlaps a krill swarm
const RISE_R := 340.0       # px: Arctic schools this near a krill swarm drift up to it
const RISE_SPEED := 14.0    # px/s the school's roaming box moves toward the krill
var krill_eaten := 0


func _school_feed() -> void:
	for b in balls:
		if not is_instance_valid(b) or b._gone != "" or b._fish.is_empty() or str(b.def.get("prey_kind", "")) != "krill":
			continue
		var ar: Rect2 = b.area.grow(6.0)
		for sc in world.fish_root.get_children():
			if sc == b or not sc.has_method("eaten") or sc.get("pelagic") != null or sc.is_away() or sc._fish.is_empty():
				continue
			if not ar.intersects(sc.area):
				var gap: Vector2 = b.area.get_center() - sc.area.get_center()
				if gap.length() < RISE_R:                 # close enough to smell them: the school rises to feed
					sc.area.position += gap.limit_length(RISE_SPEED * TICK)
				continue
			if _rng.randf() > SCHOOL_FEED_K:
				continue
			if b._fish.is_empty():
				break
			var f = b._fish[_rng.randi() % b._fish.size()]
			if b.fish_ok(f):
				b.eaten(f, sc._leader)
				krill_eaten += 1
