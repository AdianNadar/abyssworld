extends Node2D
## Living Ocean part 7: hunting (world.hunt, made per build). Predators (creature def `eats`: prey kinds,
## search radius r px, biggest prey size max) pick prey near the view on a slow staggered tick and hunt
## it with their OWN AI: the predator's `player` var is pointed at a Mark that follows the prey (a
## creature, or one fish of a school), so sharks lead and rush, morays strike from the burrow,
## triggerfish peck at the floor, mantis shrimp wind up... Their bite (world.hurt_player with src =
## the predator) lands here: the prey dies quietly (blood / ghost glow, no drops) and the predator is
## fed (no hunting for a while; often it swims off). Prey reacts: non-hostile prey creatures get the
## predator as their threat (their own flee code runs from it), schools scatter from it.
## You come first: a hostile predator that notices you (or one angry with you) never starts a hunt and
## drops the one it's on. Exempt prey: bosses, NPCs, tank residents, netted, leaving.

const TICK := 0.4
const MAX_HUNTS := 14            # hunts at once round the view
const START_CHANCE := 0.65       # per tick, per idle predator with prey in reach (hunger)
const HUNT_TIME := 12.0          # gives up after this long (the prey got away)
const LOSE_K := 2.4              # ... or once the prey is this x its search radius away
const FED := [30.0, 60.0]        # seconds of no hunting once full (def eats.meals meals eaten)
const FED_LEAVE := 0.2           # chance it swims off soon after eating
const VIEW_PAD := 140.0          # hunts only start this close to the view (where you can watch)
# Part 8: escapes and moods
const DISTRACT := 0.06           # per tick: something after YOU snaps at nearby prey instead (then comes back)
const BORED := 0.015             # per tick: something after you loses interest for BORED_TIME s
const BORED_TIME := [15.0, 35.0]
const COVER_R := 10              # tiles: hunted fish dart for cover this close (coral, grass, nooks) and hide
const CRAB_HIDE := 0.35          # a hunted crab digs in / slips into a crack (gone)
# Part 10: stings
const STING_K := 0.5             # per tick: a small fish touching a jelly's bell / tentacles dies
const ANEMONE_K := 0.3           # ... or brushing an anemone (clownfish are immune to anemones)
const ANEMONE_SAFE := ["clownfish", "clarks_anemonefish"]
var stings := 0
const AMBUSH_R := 44.0           # px: ambushers (lie still) only strike prey that passes this close
const AMBUSH_K := 0.9            # ... and nearly always take the chance
const AMBUSH_TIME := 3.0         # one strike: missed = settle back and wait
const AMBUSH_AI := ["ambush", "ambusher"]
var ambushes := 0
const SHELL_R := 56.0            # px: a sea turtle shells up when a shark or hunting predator comes this close

class Mark extends Node2D:
	var velocity := Vector2.ZERO  # the AIs lead their target with player.velocity

var world: Node2D
var hunts := {}                  # predator -> {prey, school, fish, mark, t, r, anger}
var _taken := {}                 # prey creature / school fish dict -> predator
var _t := 0.0
var _phase := 0
var kills := 0                   # eco watch world readout
var started := 0
var escapes := 0
var distracts := 0
var bored := 0
var sips := 0
const FLOOR_PREY := ["crab", "snail", "urchin", "starfish", "shrimp"]
var _biting = null               # the predator whose bite() is running (see forget)
var _shelled := {}               # sea turtle -> the predator it's hiding from


func setup(w: Node2D) -> void:
	world = w


func hunting(c: Node) -> bool:
	return hunts.has(c)


func tick(delta: float) -> void:
	_follow(delta)
	_t -= delta
	if _t > 0.0:
		return
	_t = TICK / 3.0                                   # the passes take turns: each still runs every TICK
	_phase = (_phase + 1) % 3
	if not Game.boss.is_empty():
		for p in hunts.keys():
			if hunts.has(p):
				_end(p, false)
		return
	match _phase:
		0:
			_start_hunts()
			_moods()
		1:
			_turtles()
			_stings()
			_grazes()
		2:
			_scavenge()
			_scuffles()
			_startle()


# ------------------------------------------------------------------ running hunts
func _follow(delta: float) -> void:
	for p in hunts.keys():
		if not hunts.has(p):
			continue                                   # ended meanwhile (its prey / it was freed)
		var h: Dictionary = hunts[p]
		if not is_instance_valid(p) or p.has_meta("leaving") or not p.is_in_group("creatures"):
			_end(p, false)
			continue
		var at := Vector2.INF
		var vel := Vector2.ZERO
		if h.get("graze", false):                     # grazing: the mark stays on its patch of seabed
			at = h.mark.global_position
		elif h.school != null:
			var sc = h.school
			if not is_instance_valid(sc) or sc.is_away() or sc._gone != "" or not sc._fish.has(h.fish) \
					or not sc.fish_ok(h.fish):
				_end(p, false)
				continue
			at = sc.fish_pos(h.fish)
			vel = sc.fish_vel(h.fish)
			if not h.get("ambush", false) or h.t > 0.4:    # an ambush: the school only sees it once it moves
				sc.danger(p.global_position)
		else:
			var q = h.prey
			if not is_instance_valid(q) or q.has_meta("leaving") or not q.is_in_group("creatures"):
				_end(p, false)
				continue
			at = q.global_position
			var v = q.get("vel")
			vel = v if v is Vector2 else Vector2.ZERO
			if float(h.get("hide_at", -1.0)) >= 0.0 and h.t > float(h.hide_at):
				escapes += 1                           # the crab slipped into a crack / dug in
				world.leave(q)
				_end(p, false)
				continue
		h.mark.global_position = at
		h.mark.velocity = vel
		if h.has("fmark") and is_instance_valid(h.fmark):  # the fighting prey's mark rides on the hunter
			h.fmark.global_position = (p as Node2D).global_position
			h.fmark.velocity = (p.heading * float(p.speed)) if "heading" in p else Vector2.ZERO
		h.t += delta
		var limit := AMBUSH_TIME if h.get("ambush", false) else (SCUFFLE_TIME if h.get("scuffle", false) else HUNT_TIME)
		if h.t > limit or p.global_position.distance_to(at) > float(h.r) * LOSE_K or (not h.get("distract", false) and _wants_player(p)):
			_end(p, false)


## A creature is about to be freed (eaten, killed, gone): whatever it was hunting, hiding from or
## being hunted by gets its `player` back now, before any script reads the freed node.
func forget(c) -> void:
	if hunts.has(c):
		_end(c, false)
	for p in hunts.keys():
		if not hunts.has(p):
			continue                                   # ended meanwhile (its prey / it was freed)
		var h: Dictionary = hunts[p]
		if h.prey == c and p != _biting:
			_end(p, false)
	for t in _shelled.keys():
		if _shelled[t] == c and is_instance_valid(t):
			_shelled.erase(t)
			t.remove_meta("eco_threat")
			t.player = world.player
	for q in Game.live_creatures():
		if is_instance_valid(q) and q != c and "player" in q and q.player == c:
			q.player = world.player
			q.remove_meta("eco_threat")


## The predator's bite reached the prey (world.hurt_player redirected it here).
func bite(p: Node) -> void:
	if not hunts.has(p):
		return
	var h: Dictionary = hunts[p]
	if h.get("graze", false):
		_peck(p, h)
		return
	if h.get("scuffle", false):
		_shove(p, h)
		return
	if h.school == null and bool(p.def.eats.get("sip", false)):   # sea spiders: suck at an anemone, it lives
		sips += 1
		if world._eco_log:
			print("ECO sip: %s fed on %s" % [p.def.name, h.prey.def.name if is_instance_valid(h.prey) else "?"])
		_end(p, true)
		return
	if h.school != null:
		if is_instance_valid(h.school) and h.school._fish.has(h.fish):
			var at: Vector2 = h.school.fish_pos(h.fish)
			h.school.eaten(h.fish, (p as Node2D).global_position)
			var sl: Array = p.def.get("slap", [])           # thresher: the tail whip stuns a few more
			if sl.size() == 2 and h.school.has_method("slap"):
				kills += h.school.slap(at, float(sl[1]), int(sl[0]))
	elif is_instance_valid(h.prey) and h.prey.has_meta("eco_fight"):
		if not fight_hit(h.prey, float(p.def.get("damage", 20)), (p as Node2D).global_position):
			return                                     # a fight: it took a bite and fights on (the hunt goes on)
		kills += 1
		if world._eco_log:
			print("ECO kill: %s killed %s in a fight" % [p.def.name, "?"])
		_end(p, true)
		return
	elif is_instance_valid(h.prey):
		if str(h.prey.def.get("prey_kind", "")) in FLOOR_PREY:   # dug out of the sand
			world.dust.puff(h.prey.global_position + Vector2(0, 2), Vector2(0, -10), Color(0.78, 0.72, 0.58), 6)
		_biting = p                                    # forget(prey) must not end this hunt under us
		world.eco_kill(h.prey)
		_biting = null
	kills += 1
	if world._eco_log:
		print("ECO kill: %s ate %s" % [p.def.name, (h.school.def.name + " (school)") if h.school != null else (h.prey.def.name if is_instance_valid(h.prey) else "?")])
	_end(p, true)


## Shark fights (tiger vs mako): bites between creatures wear down eco hp (meta eco_hp, from def hp);
## at 0 it dies (world.eco_kill: blood, no drops). True when the bitten one died.
const FIGHTERS := ["mako_shark"]
var fights := 0
func fight_hit(c, dmg: float, from: Vector2) -> bool:
	if not is_instance_valid(c):
		return true
	var hp: float = float(c.get_meta("eco_hp", float(c.def.get("hp", 100))))
	hp -= dmg
	c.set_meta("eco_hp", hp)
	world.bleed(c.global_position + (from - c.global_position).normalized() * 6.0, 1.0)
	if "_hurt_flash" in c:
		c._hurt_flash = 0.15
	if hp > 0.0:
		return false
	_biting = c
	world.eco_kill(c)
	_biting = null
	if world._eco_log:
		print("ECO fight: %s died (%d bites)" % [c.def.name, fights])
	return true


## pelagic.gd calls a predator up from below to a bait ball (bypassing its search radius).
func force(p, sc, r: float) -> bool:
	if hunts.has(p) or hunts.size() >= MAX_HUNTS or _wants_player(p) or not is_instance_valid(sc) or sc._fish.is_empty():
		return false
	_start(p, [sc, null, "fish", 1, sc._leader])
	if hunts.has(p):
		hunts[p].r = r
		return true
	return false


## Couldn't reach it (world._eco_cycle saw it pressed on rock): drop the hunt, look again in a bit.
func give_up(p) -> void:
	if hunts.has(p):
		_end(p, false)
		p.set_meta("fed_until", world._eco_clock + randf_range(6.0, 12.0))


func _end(p, fed: bool) -> void:
	if not hunts.has(p):
		return                                         # already ended this frame (e.g. its prey was freed first)
	var h: Dictionary = hunts[p]
	hunts.erase(p)
	if is_instance_valid(h.mark):
		h.mark.queue_free()
	if h.has("fmark") and is_instance_valid(h.fmark):
		h.fmark.queue_free()
	var q = h.fish if h.school != null else h.prey
	_taken.erase(q)
	if h.school == null and is_instance_valid(h.prey) and h.prey.has_meta("eco_fight"):
		h.prey.remove_meta("eco_fight")              # the fight is over: back to its own business
		h.prey.player = world.player
		if h.prey.has_method("hunt_end"):
			h.prey.hunt_end()
	if h.school == null and is_instance_valid(h.prey) and h.prey.has_meta("eco_threat"):
		h.prey.remove_meta("eco_threat")
		h.prey.player = world.player
	if not is_instance_valid(p):
		return
	p.remove_meta("hunting")
	p.player = world.player
	if "anger" in p:
		p.anger = float(h.anger)
	if p.has_method("hunt_end"):
		p.hunt_end()
	if fed:                                             # appetite (def eats.meals / rest): sharks take several
		var e: Dictionary = p.def.eats
		var mm: Array = e.get("meals", [1, 2])
		if not p.has_meta("appetite"):
			p.set_meta("appetite", randi_range(int(mm[0]), int(mm[1])))
		var meals := int(p.get_meta("meals", 0)) + 1
		if meals < int(p.get_meta("appetite")):
			p.set_meta("meals", meals)                  # still hungry: a short pause, then the next one
			var rs: Array = e.get("rest", [4, 10])
			p.set_meta("fed_until", world._eco_clock + randf_range(float(rs[0]), float(rs[1])))
		else:
			p.remove_meta("meals")                       # full
			p.remove_meta("appetite")
			var full: Array = e.get("full", FED)           # def eats.full: its own rest once full (blue water: short)
			p.set_meta("fed_until", world._eco_clock + randf_range(float(full[0]), float(full[1])))
			if randf() < FED_LEAVE and p.has_meta("born"):     # full: it swims off before long
				p.set_meta("stay", world._eco_clock - float(p.get_meta("born")) + randf_range(8.0, 20.0))


## Player first: a hostile predator that has noticed you, or anything angry with you, hunts you instead.
func _wants_player(p) -> bool:
	if float(p.get_meta("bored_until", 0.0)) > world._eco_clock:
		return false                                   # lost interest in you for now
	if "anger" in p and float(p.anger) > 0.0:
		return true                                    # you hit it: it's after you
	if str(p.def.get("disposition", "")) != "hostile":
		return false
	return p.global_position.distance_to(world.player.global_position) < world._notice_of(p) * Game.lure_k()


# ------------------------------------------------------------------ starting hunts
func _start_hunts() -> void:
	if hunts.size() >= MAX_HUNTS:
		return
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	var preds: Array = []
	var prey: Array = []                              # [node or school, fish dict or null, kind, size, pos]
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not vr.has_point(c.global_position):
			continue
		if not _can_be_prey(c):
			continue
		var d: Dictionary = c.def
		prey.append([c, null, str(d.get("prey_kind", "")), int(d.get("eco_size", 9)), c.global_position])
		if d.has("eats") and not hunts.has(c) and "player" in c and c.player == world.player \
				and float(c.get_meta("fed_until", 0.0)) < world._eco_clock and c.visible \
				and not c.has_meta("eco_threat"):
			if not _wants_player(c):
				preds.append(c)
			elif randf() < DISTRACT:                   # after you, but something tasty is right there
				c.set_meta("distract", true)
				preds.append(c)
	if preds.is_empty():
		return
	for sc in world.fish_root.get_children():
		if not sc.has_method("eaten") or sc.is_away() or sc._gone != "" or sc.modulate.a < 0.5 or sc._fish.is_empty():
			continue
		if not vr.has_point(sc._leader):
			continue
		prey.append([sc, null, str(sc.def.get("prey_kind", "fish")), int(sc.def.get("eco_size", 1)), sc._leader])
	preds.shuffle()
	for p in preds:
		if hunts.size() >= MAX_HUNTS:
			return
		var distract: bool = p.has_meta("distract")
		p.remove_meta("distract")
		if not distract and not _ambusher(p) and randf() > START_CHANCE:
			continue
		var e: Dictionary = p.def.eats
		var kinds: Array = e.kinds
		var most := mini(int(e.get("max", 1)), int(p.def.get("eco_size", 2)) - 1)
		var amb := _ambusher(p)
		if amb and not distract and randf() > AMBUSH_K:
			continue
		var r := _amb_r(p) if amb else float(e.r)
		var best = null
		var bd := r
		for q in prey:
			if q[0] == p or not (q[2] in kinds) or int(q[3]) > most:
				continue
			if e.has("skip") and str(q[0].def.get("name", "")) in e.skip:
				continue                               # (tiger sharks leave the bull sharks alone)
			if q[2] == "fish" and int(q[3]) > int(e.get("fish_max", 9)):
				continue
			var dd: float = p.global_position.distance_to(q[4])
			if dd >= bd or _taken.has(q[0]):
				continue
			if not _sees(p.global_position, q[4]):
				continue
			bd = dd
			best = q
		if best != null:
			_start(p, best)
			if distract and hunts.has(p):
				hunts[p].distract = true
				distracts += 1


## In sight: a clear line to just above it, or to a point higher over it (floor prey: a fish comes down
## on them from above, over the bumps of the seabed).
## Lies still and strikes what passes (scorpionfish, stonefish, lingcod, midshipman, loosejaw, angler).
func _ambusher(p) -> bool:
	return str(p.def.get("ai", "")) in AMBUSH_AI or bool(p.def.eats.get("ambush", false))


## Strike range: bottom lungers AMBUSH_R; dashers (predator.gd ambusher) most of their sight.
func _amb_r(p) -> float:
	var r := float(p.def.get("sight", 150.0)) * 0.6 if str(p.def.get("ai", "")) == "ambusher" else AMBUSH_R
	return minf(float(p.def.eats.r), r)


func _sees(a: Vector2, b: Vector2) -> bool:
	return world.ray_first_solid(a, b + Vector2(0, -5)) == null or world.ray_first_solid(a, b + Vector2(0, -16)) == null


func _can_be_prey(c) -> bool:
	if c.is_in_group("npcs") or c.has_method("is_boss") or c.def.get("boss", false) or c.has_meta("tank") \
			or c.has_meta("netted") or c.has_meta("leaving") or str(c.def.get("niche", "none")) == "none":
		return false
	return true


func _start(p, q: Array) -> void:
	var amb := _ambusher(p)
	var h := {"prey": null, "school": null, "fish": null, "t": 0.0, "anger": 0.0, "ambush": amb,
			"r": _amb_r(p) if amb else float(p.def.eats.r)}
	if amb:
		ambushes += 1
	if q[0].has_method("eaten"):                      # a school: the nearest fish of it
		var sc = q[0]
		var bf = null
		var bd := INF
		for f in sc._fish:
			var dd: float = sc.fish_pos(f).distance_to(p.global_position)
			if dd < bd and not _taken.has(f):
				bd = dd
				bf = f
		if bf == null:
			return
		h.school = sc
		h.fish = bf
		_taken[bf] = p
	else:
		h.prey = q[0]
		_taken[q[0]] = p
		var pr = q[0]                                 # it runs: its own flee code, from the predator
		if str(pr.def.get("name", "")) in FIGHTERS and "player" in pr and pr.player == world.player:
			var fm := Mark.new()                       # a shark that fights back: it turns on the hunter
			add_child(fm)                              # (chasing a mark on it: its AI reads player.velocity)
			fm.global_position = (p as Node2D).global_position
			h["fmark"] = fm
			pr.player = fm
			pr.set_meta("eco_fight", p)
			if pr.has_method("hunt_start"):
				pr.set_meta("hunting", true)
				pr.hunt_start()
				pr.remove_meta("hunting")
			fights += 1
		elif not amb and "player" in pr and pr.has_method("eco_flee") and (not "anger" in pr or float(pr.anger) <= 0.0) and pr.player == world.player:
			pr.player = p
			pr.set_meta("eco_threat", true)
			if pr.has_method("eco_flee"):
				pr.eco_flee()
		if str(pr.def.get("prey_kind", "")) == "crab" and randf() < CRAB_HIDE:
			h["hide_at"] = randf_range(0.5, 1.4)
	var m := Mark.new()
	add_child(m)
	m.global_position = q[4]
	h.mark = m
	if "anger" in p:
		h.anger = float(p.anger)
	hunts[p] = h
	p.set_meta("hunting", true)
	p.player = m
	if p.has_method("hunt_start"):
		p.hunt_start()
	started += 1


## Why isn't p hunting? (eco watch world readout)
func why(p) -> String:
	if hunts.has(p):
		return "hunting"
	if float(p.get_meta("fed_until", 0.0)) > world._eco_clock:
		return "fed"
	if not p.visible:
		return "frozen"
	if p.player != world.player:
		return "target elsewhere"
	if _wants_player(p):
		return "wants you"
	var e: Dictionary = p.def.eats
	var most := mini(int(e.get("max", 1)), int(p.def.get("eco_size", 2)) - 1)
	var near := ""
	var nd := INF
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c == p or c.get("def") == null or not _can_be_prey(c):
			continue
		if not (str(c.def.get("prey_kind", "")) in e.kinds) or int(c.def.get("eco_size", 9)) > most:
			continue
		var d: float = p.global_position.distance_to(c.global_position)
		if d < nd:
			nd = d
			near = "%s %dpx%s%s" % [c.def.name, int(d), " blocked" if not _sees(p.global_position, c.global_position) else "", " taken" if _taken.has(c) else ""]
	return "nearest prey " + (near if near != "" else "none") + " (r %d)" % int(e.r)


# ------------------------------------------------------------------ part 8: moods, hiding, shells
## Something chasing you may lose interest now and then (BORED): it turns away and won't notice you
## for a while (world.decoy_k is 0 while bored, so every script's notice range shrinks to nothing).
func _moods() -> void:
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or hunts.has(c) or not vr.has_point(c.global_position):
			continue
		if c.is_in_group("npcs") or c.has_method("is_boss") or c.def.get("boss", false):
			continue
		if not "player" in c or c.player != world.player:
			continue
		var st = c.get("state")
		var chasing: bool = (st is String and st == "hunt") or (c.has_method("eco_flee") and st is int and st == 1)
		if not chasing or randf() > BORED:
			continue
		c.set_meta("bored_until", world._eco_clock + randf_range(BORED_TIME[0], BORED_TIME[1]))
		bored += 1
		if "anger" in c:
			c.anger = 0.0
		if c.has_method("_give_up"):
			c._give_up()
		elif c.has_method("hunt_end"):
			c.hunt_end()


## Sea turtles shut themselves in when a shark or any hunting predator comes close, and stay shut
## until it has gone (their shell code watches their `player`: pointed at the threat).
func _turtles() -> void:
	for t in _shelled.keys():
		var p = _shelled[t]
		if not is_instance_valid(t):
			_shelled.erase(t)
			continue
		if not is_instance_valid(p) or not t._shell_on:
			_shelled.erase(t)
			t.remove_meta("eco_threat")
			t.player = world.player
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	for t in Game.live_creatures():
		if not is_instance_valid(t) or t.get("def") == null or not t.def.get("shell", false) or _shelled.has(t):
			continue
		if not vr.has_point(t.global_position) or hunts.has(t) or t._shell_on:
			continue
		for p in Game.live_creatures():
			if p == t or not is_instance_valid(p) or p.get("def") == null:
				continue
			if not (str(p.def.get("niche", "")) == "shark" or hunts.has(p)):
				continue
			if p.global_position.distance_to(t.global_position) < SHELL_R + float(t._half().x):
				t._shell_on = true
				t.player = p
				t.set_meta("eco_threat", true)
				_shelled[t] = p
				break


## A dolphin circling a turtle may send it into its shell (out again once the dolphin's gone).
func shell_from(t, p) -> void:
	if not is_instance_valid(t) or not t.def.get("shell", false) or _shelled.has(t) or hunts.has(t) or t._shell_on:
		return
	t._shell_on = true
	t.player = p
	t.set_meta("eco_threat", true)
	_shelled[t] = p


# ------------------------------------------------------------------ part 10: jellies and anemones sting
## Small fish (eco_size 1: school fish and little loners) that drift into a jelly's bell or tentacles,
## or brush an anemone, are stung and die (a puff of blood, no drops); the jelly drifts on.
func _stings() -> void:
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	var jellies: Array = []
	var anems: Array = []
	var small: Array = []
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not c.visible or not vr.has_point(c.global_position):
			continue
		if c.has_method("stings_at"):
			jellies.append([c, c.sting_box()])
		elif str(c.def.get("ai", "")) == "anchor":
			anems.append(c)
		elif int(c.def.get("eco_size", 9)) <= 2 and str(c.def.get("prey_kind", "")) == "fish" and _can_be_prey(c) and not _taken.has(c):
			small.append(c)
	if jellies.is_empty() and anems.is_empty():
		return
	for c in small:
		var p: Vector2 = c.global_position
		if _stung(p, jellies, anems, str(c.def.name), int(c.def.get("eco_size", 1))):
			world.eco_kill(c)
			_sting_log(str(c.def.name))
	for sc in world.fish_root.get_children():
		if not sc.has_method("eaten") or sc.is_away() or sc._gone != "" or sc._fish.is_empty() or sc.modulate.a < 0.5:
			continue
		if not (sc.area as Rect2).intersects(vr) or int(sc.def.get("eco_size", 1)) > 2:
			continue
		var near := false
		for j in jellies:
			if (j[1] as Rect2).intersects(sc.area):
				near = true
		for a in anems:
			if (sc.area as Rect2).grow(10.0).has_point(a.global_position):
				near = true
		if not near:
			continue
		for f in sc._fish.duplicate():
			if _taken.has(f) or not sc.fish_ok(f):
				continue
			var p: Vector2 = sc.fish_pos(f)
			if _stung(p, jellies, anems, str(sc.def.name), int(sc.def.get("eco_size", 1))):
				sc.eaten(f, p + Vector2(0, -4))
				_sting_log(str(sc.def.name) + " (school)")


## A fish of size sz at p: stung by a jelly at least its size, or an anemone (size 1-2 fish).
func _stung(p: Vector2, jellies: Array, anems: Array, name: String, sz: int) -> bool:
	for j in jellies:
		if sz <= int(j[0].def.get("eco_size", 2)) and (j[1] as Rect2).has_point(p) and j[0].stings_at(p) and randf() < STING_K:
			return true
	if name in ANEMONE_SAFE:
		return false
	for a in anems:
		if a.global_position.distance_to(p) < float(a.hit_radius() if a.has_method("hit_radius") else 6.0) + 3.0 and randf() < ANEMONE_K:
			return true
	return false


func _sting_log(what: String) -> void:
	stings += 1
	if world._eco_log:
		print("ECO sting: %s" % what)


# ------------------------------------------------------------------ part 11: grazers
## Grazers (def graze: parrotfish, goatfish, opaleye ...) drop to the seabed below them now and then
## and peck at it GRAZE_PECKS times, each peck a puff of sand, then swim on for a while. Run as a hunt
## with no prey (the mark sits on the floor), so each one does it with its own chase and bite.
const GRAZE_K := 0.07
const GRAZE_PECKS := [2, 4]
var grazed := 0


func _grazes() -> void:
	if hunts.size() >= MAX_HUNTS:
		return
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not c.def.get("graze", false) or not c.visible:
			continue
		if hunts.has(c) or not vr.has_point(c.global_position) or not ("player" in c) or c.player != world.player:
			continue
		if float(c.get_meta("fed_until", 0.0)) > world._eco_clock or c.has_meta("eco_threat") or randf() > GRAZE_K:
			continue
		if "anger" in c and float(c.anger) > 0.0:
			continue
		var spot := _floor_spot(c.global_position + Vector2(randf_range(-24, 24), 0))
		if spot == Vector2.INF or spot.distance_to(c.global_position) > 90.0:
			continue
		var m := Mark.new()
		add_child(m)
		m.global_position = spot
		hunts[c] = {"prey": null, "school": null, "fish": null, "graze": true, "pecks": randi_range(GRAZE_PECKS[0], GRAZE_PECKS[1]),
			"t": 0.0, "r": 140.0, "anger": float(c.anger) if "anger" in c else 0.0, "mark": m}
		c.set_meta("hunting", true)
		c.player = m
		if c.has_method("hunt_start"):
			c.hunt_start()
		grazed += 1
		if hunts.size() >= MAX_HUNTS:
			return


## The top of the first solid block under p (within 80 px), 2 px above it; INF if none.
func _floor_spot(p: Vector2) -> Vector2:
	var hit = world.ray_first_solid(p, p + Vector2(0, 80))
	if hit == null:
		return Vector2.INF
	var c: Vector2i = hit
	if world.solid.has(c + Vector2i(0, -1)):
		return Vector2.INF
	return Vector2(c.x * world.TILE + world.TILE * 0.5, c.y * world.TILE - 2.0)


func _peck(p, h: Dictionary) -> void:
	var at: Vector2 = h.mark.global_position
	world.dust.puff(at + Vector2(0, 1), Vector2(randf_range(-6, 6), -9), Color(0.86, 0.8, 0.64), 5)
	h.pecks -= 1
	if h.pecks <= 0:
		_end(p, false)
		p.set_meta("fed_until", world._eco_clock + randf_range(8.0, 18.0))
		return
	var nxt := _floor_spot(at + Vector2(randf_range(-10, 10), -6))   # a step along for the next peck
	if nxt != Vector2.INF:
		h.mark.global_position = nxt
	h.t = 0.0



# ------------------------------------------------------------------ part 14: scavengers, scuffles
const CARRION_TIME := 20.0       # s a kill draws scavengers
const CARRION_MAX := 12
const SCAV_R := 130.0            # px: crawlers this close may walk over to it
const SCAV_K := 0.35             # per tick, per crawler in reach
const SCAV_FEED := [3.0, 7.0]    # s picking at it once there
var carrion: Array = []          # [{p, until}]
var scavenged := 0


## A kill (eco or player): its remains / blood draw the crawlers round it for a while.
func add_carrion(at: Vector2) -> void:
	carrion.append({"p": at, "until": world._eco_clock + CARRION_TIME})
	if carrion.size() > CARRION_MAX:
		carrion.pop_front()


func _scavenger(c) -> bool:
	if str(c.def.get("ai", "")) != "crawler":
		return false
	var k := str(c.def.get("prey_kind", ""))
	return k in ["crab", "snail"] or str(c.def.get("temper", "")) in ["louse", "hermit"]


## Crabs, hermit crabs, snails and ghost lice wander over to fresh carrion (their own wander target,
## so they walk the floor there) and pick at it a few seconds.
func _scavenge() -> void:
	var now: float = world._eco_clock
	for i in range(carrion.size() - 1, -1, -1):
		if carrion[i].until < now:
			carrion.remove_at(i)
	if carrion.is_empty():
		return
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not vr.has_point(c.global_position):
			continue
		if hunts.has(c) or not _scavenger(c) or c.has_meta("leaving") or c.aggressive():
			continue
		if c.has_meta("scav_to"):
			var to: Vector2 = c.get_meta("scav_to")
			if float(c.get_meta("scav_until", 0.0)) < now:
				c.remove_meta("scav_to")
			elif absf(c.position.x - to.x) < 4.0 and not c.has_meta("scav_fed"):
				c.set_meta("scav_fed", true)          # there: picks at it
				c._pause = randf_range(SCAV_FEED[0], SCAV_FEED[1])
				scavenged += 1
			continue
		if randf() > SCAV_K:
			continue
		for cr in carrion:
			var d: float = c.global_position.distance_to(cr.p)
			if d < SCAV_R and absf(c.global_position.y - cr.p.y) < 40.0:
				c.set_meta("scav_to", cr.p)
				c.set_meta("scav_until", cr.until)
				c.remove_meta("scav_fed")
				c.home = Vector2(cr.p.x, c.home.y)
				c._wander_to = Vector2(cr.p.x, c.position.y)
				c._pause = 0.0
				break


const SCUFFLE_K := 0.05          # per tick: a territorial fish darts at a rival of its kind nearby
const SCUFFLE_R := 56.0
const SCUFFLE_TIME := 3.0
const SCUFFLE_SHOVE := 90.0      # px/s the nipped rival is knocked away
const SCUFFLERS := ["triggerfish", "rockfish", "port_jackson"]
var scuffles := 0


func _rival_key(d: Dictionary) -> String:
	var n := str(d.get("name", ""))
	for k in SCUFFLERS:
		if n.ends_with(k):
			return k
	return ""


## Territorial fish (triggerfish, rockfish, port jacksons) see off a rival of their own kind: a short
## dart and a nip (no damage); the rival bolts. Hunger doesn't matter, the player first does.
func _scuffles() -> void:
	if hunts.size() >= MAX_HUNTS:
		return
	var vr: Rect2 = world.view_rect().grow(VIEW_PAD)
	var by: Dictionary = {}
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not vr.has_point(c.global_position) or not c.visible:
			continue
		var k := _rival_key(c.def)
		if k != "" and not c.has_meta("leaving"):
			if not by.has(k):
				by[k] = []
			by[k].append(c)
	for k in by:
		var list: Array = by[k]
		if list.size() < 2:
			continue
		for p in list:
			if hunts.has(p) or _taken.has(p) or randf() > SCUFFLE_K or not "player" in p or p.player != world.player:
				continue
			if _wants_player(p):
				continue
			for q in list:
				if q == p or hunts.has(q) or _taken.has(q):
					continue
				if p.global_position.distance_to(q.global_position) < SCUFFLE_R and _sees(p.global_position, q.global_position):
					var h := {"prey": q, "school": null, "fish": null, "t": 0.0, "anger": 0.0, "r": SCUFFLE_R, "scuffle": true}
					if "anger" in p:
						h.anger = float(p.anger)
					h.mark = _make_mark(q.global_position)
					hunts[p] = h
					_taken[q] = p
					p.set_meta("hunting", true)
					p.player = h.mark
					if p.has_method("hunt_start"):
						p.hunt_start()
					scuffles += 1
					break


func _make_mark(at: Vector2) -> Node2D:
	var m := Mark.new()
	add_child(m)
	m.global_position = at
	return m


## The nip landed: the rival is shoved off and bolts; the biter goes back to its patch.
func _shove(p, h: Dictionary) -> void:
	var q = h.prey
	if is_instance_valid(q):
		var away: Vector2 = (q.global_position - (p as Node2D).global_position).normalized()
		if "vel" in q and q.vel is Vector2:
			q.vel = away * SCUFFLE_SHOVE
		elif "velocity" in q:
			q.velocity = away * SCUFFLE_SHOVE
		if q.has_method("eco_flee") and "player" in q and q.player == world.player:
			q.player = p
			q.set_meta("eco_threat", true)
			q.eco_flee()
		if world._eco_log:
			print("ECO scuffle: %s nipped %s" % [p.def.name, q.def.name])
	_end(p, false)


# ------------------------------------------------------------------ part 16: startles
const STARTLE_R := 36.0          # px: a small fish darts off when something big / fast passes this close
const STARTLE_FAST := 60.0       # px/s
const STARTLE_V := 70.0
var startles := 0


func _speed_of(c) -> float:
	var v = c.get("vel")
	if v is Vector2:
		return v.length()
	v = c.get("velocity")
	if v is Vector2:
		return v.length()
	var sp = c.get("speed")                           # swimmer.gd / predator.gd: speed along heading
	return absf(float(sp)) if sp is float else 0.0


func _startle() -> void:
	var vr: Rect2 = world.view_rect().grow(40.0)
	var movers: Array = []                            # [pos, vel dir]
	var pl: Node2D = world.player
	if pl.velocity.length() > 70.0:
		movers.append(pl.global_position)
	var small: Array = []
	for c in Game.live_creatures():
		if not is_instance_valid(c) or c.get("def") == null or not c.visible or not vr.has_point(c.global_position):
			continue
		var sz := int(c.def.get("eco_size", 9))
		if sz >= 3 and _speed_of(c) > STARTLE_FAST:
			movers.append(c.global_position)
		elif sz <= 2 and c.has_method("_small_fish") and c._small_fish() and not hunts.has(c) and not _taken.has(c) \
				and c.get("state") == 0 and str(c.def.get("ai", "")) != "hover":
			small.append(c)
	if movers.is_empty():
		return
	for sc in world.fish_root.get_children():          # schools part round anything fast going through
		if not sc.has_method("danger") or sc.get("pelagic") != null or sc.is_away() or sc._fish.is_empty():
			continue
		var ar: Rect2 = sc.area.grow(8.0) if sc.get("area") is Rect2 else Rect2(sc._leader - Vector2(30, 20), Vector2(60, 40))
		for m in movers:
			if ar.has_point(m) and sc._leader.distance_to(m) < 70.0:
				sc.danger(m)
				startles += 1
				break
	for c in small:
		for m in movers:
			var d: Vector2 = c.global_position - m
			if d.length() < STARTLE_R and d.length() > 0.5:
				c.vel = d.normalized() * STARTLE_V
				c._pause = 0.0
				startles += 1
				break
