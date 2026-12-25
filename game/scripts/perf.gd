extends Node
## Performance benchmark (`--perf`, test only, nothing saved): visits busy spots of the full
## world (and a Voltwing fight), waits for the director to fill each one, measures the average
## frame time, then switches each system off in turn (process + drawing) and measures again.
## The time a system's absence saves = its cost. Prints "PERF" lines and quits.
## Run uncapped (vsync off) so frame time is real work, not waiting.
## `--perf=voltwing` runs only the fight; `--perf=night` only the night spots.

const SETTLE := 6.0        # s at a spot before measuring (director fills it)
const MEASURE := 3.0      # s per measurement
const SKIP := 0.3          # s ignored after each switch

var w: Node2D
var only := ""
var _hold := Vector2.ZERO
var _holding := false


func start(world: Node2D, which: String) -> void:
	w = world
	only = which
	process_priority = 1000
	Touch.cfg.fps = "max"                # no auto frame-rate stepping, no cap (not saved)
	Touch.apply_gfx()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	run()


## Where the nodes are: descendants per child of the world (and of the decor layers' kinds).
func _node_report() -> void:
	var rows: Array = []
	for ch in w.get_children():
		rows.append([ch.name, _count(ch)])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	var txt := ""
	for r in rows.slice(0, 10):
		txt += "%s %d, " % [r[0], r[1]]
	print("PERF nodes by world child: " + txt)
	for layer in [w.decor_back, w.decor_front]:
		var kinds := {}
		for ch in layer.get_children():
			var k: String = ch.get_class()
			if ch.get_script():
				k = (ch.get_script() as Script).resource_path.get_file()
			kinds[k] = int(kinds.get(k, 0)) + 1
		print("PERF   %s direct children %d: %s" % [layer.name, layer.get_child_count(), str(kinds)])


func _count(n: Node) -> int:
	var c := 1
	for ch in n.get_children():
		c += _count(ch)
	return c


func _process(_d: float) -> void:
	_profile_tick(_d)
	if _holding and is_instance_valid(w.player):
		w.player.global_position = _hold
		w.player.velocity = Vector2.ZERO
	Game.life = Game.max_life           # take the hits (their effects count) but never die
	Game.input_locked = true


func _physics_process(d: float) -> void:
	if _holding and is_instance_valid(w.player):
		w.player.global_position = _hold
		w.player.velocity = Vector2.ZERO
	if _profiling:
		_run_list(_phys, d)


func _wait(s: float) -> void:
	var end := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame


## Average frame time (ms) over `s` seconds, plus engine monitors.
func _measure(s: float) -> Dictionary:
	await _wait(SKIP)
	var frames := 0
	var dc := 0.0
	var proc := 0.0
	var phys := 0.0
	var t0 := Time.get_ticks_usec()
	var end := t0 + int(s * 1000000.0)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame
		frames += 1
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
		phys += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / maxi(1, frames)
	return {"ms": ms, "dc": dc / maxi(1, frames), "proc": proc * 1000.0 / maxi(1, frames), "phys": phys * 1000.0 / maxi(1, frames)}


# ------------------------------------------------------------------ switching systems off
var _saved := {}

func _off_node(n: Node) -> void:
	if n == null or not is_instance_valid(n):
		return
	_saved[n] = [n.process_mode, n.get("visible")]
	n.set_meta("perf_off", true)        # world._cull leaves it alone
	w._slow.erase(n)
	n.process_mode = Node.PROCESS_MODE_DISABLED
	if n.get("visible") != null:
		n.visible = false


func _restore() -> void:
	for n in _saved:
		if is_instance_valid(n):
			n.remove_meta("perf_off")
			n.process_mode = _saved[n][0]
			if _saved[n][1] != null:
				n.visible = _saved[n][1]
	_saved.clear()


func _creatures(kind: String) -> Array:
	var out: Array = []
	for root in [w.creature_root, w.fish_root]:
		for n in root.get_children():
			if n == w.voltwing or n.has_meta("perf_off"):
				continue
			var sc: Script = n.get_script()
			var path: String = sc.resource_path if sc else ""
			var k := "other"
			if path.ends_with("jellyfish.gd"):
				k = "jellies"
			elif path.ends_with("fish_school.gd") or path.ends_with("plankton.gd"):
				k = "schools"
			if k == kind:
				out.append(n)
	return out


func _systems() -> Array:
	var hud := get_node_or_null("/root/GameRoot/HUD/Root")
	var lm_vp = w.lightmap.get("_vp") if w.lightmap else null
	var s := [
		["jellies", func(): for n in _creatures("jellies"): _off_node(n)],
		["fish schools", func(): for n in _creatures("schools"): _off_node(n)],
		["other creatures", func(): for n in _creatures("other"): _off_node(n)],
		["coral", func(): _off_node(w.coral)],
		["lights (lightmap)", func():
			_off_node(w.lightmap)
			if lm_vp: lm_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED],
		["effects low setting", func(): Touch.cfg.effects = "low"],
		["ambience (bubbles, trails)", func(): _off_node(w.amb)],
		["caustics", func(): _off_node(w.caustics)],
		["cave backdrop", func(): _off_node(w.cave_bg)],
		["decor (kelp, plants, props)", func():
			_off_node(w.decor_back)
			_off_node(w.decor_front)],
		["tiles + walls drawing", func():
			_off_node(w.tiles)
			_off_node(w.walls)],
		["blood / dust / sparkle", func():
			_off_node(w.blood)
			_off_node(w.dust)
			_off_node(w.sparkle)],
		["HUD", func(): _off_node(hud)],
	]
	if w.voltwing != null and is_instance_valid(w.voltwing):
		s.push_front(["VOLTWING (boss + its fx)", func(): _off_node(w.voltwing)])
	return s


func _restore_all() -> void:
	_restore()
	Touch.cfg.effects = "high"
	var lm_vp = w.lightmap.get("_vp") if w.lightmap else null
	if lm_vp:
		lm_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## Decor groups hidden one at a time (sprites' visible flag): draw calls + world render CPU + frame.
func _decor_split(vps: Array) -> void:
	var groups := {
		"sea grass": w.grass.values(),
		"rubble": w.rubble.values(),
		"floor decor (deco)": [],
		"giant kelp": w.kelps,
		"coral layer": [w.coral],
	}
	var seen := {}
	for arr in w.deco.values():
		for n in arr:
			if not seen.has(n):
				seen[n] = true
				groups["floor decor (deco)"].append(n)
	var base: Dictionary = await _render_sample(vps)
	print("PERF   decor split: base draw calls %.0f, world render %.2f ms, frame %.2f ms" % [base.dc, base.rw, base.ms])
	for g in groups:
		var hid: Array = []
		for n in groups[g]:
			if is_instance_valid(n) and n is CanvasItem and n.visible:
				n.visible = false
				hid.append(n)
		var m: Dictionary = await _render_sample(vps)
		for n in hid:
			if is_instance_valid(n):
				n.visible = true
		print("PERF     %-22s (%5d nodes) draw calls -%.0f, world render -%.2f ms, frame -%.2f ms" % [g, groups[g].size(),
			base.dc - m.dc, base.rw - m.rw, base.ms - m.ms])


func _render_sample(vps: Array) -> Dictionary:
	await _wait(0.3)
	var frames := 0
	var dc := 0.0
	var rw := 0.0
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < 1500000:
		await get_tree().process_frame
		frames += 1
		dc += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		rw += RenderingServer.viewport_get_measured_render_time_cpu(vps[1][1])
	return {"dc": dc / frames, "rw": rw / frames, "ms": float(Time.get_ticks_usec() - t0) / 1000.0 / frames}


# ------------------------------------------------------------------ the run
func _spot(biome: String) -> Vector2:
	if biome == "rocky_under":                        # a big open spot in the Rocky tunnels
		var ci: int = w.LAYOUT.find("rocky")
		var cells: Array = w._cells_all[ci].get("under_open", [])
		var mid := Vector2(ci * w.CHUNK + w.CHUNK / 2, w.S0 + 4 + w.CAVE_TOP + 40)
		var best := Vector2i.ZERO
		for c in cells:
			if best == Vector2i.ZERO or Vector2(c).distance_to(mid) < Vector2(best).distance_to(mid):
				best = c
		return Vector2(best.x * w.TILE + 4, best.y * w.TILE + 4)
	var i: int = w.LAYOUT.find(biome)
	var x: int = i * w.CHUNK + w.CHUNK / 2 + 40
	if biome == "reef":
		return w.spawn_point + Vector2(0, -24)
	var row: int = w.surface[x] - 8
	if biome == "arctic" and w.ceil_y.size() > x:
		row = (w.ceil_y[x] + w.surface[x]) / 2
	while row > 2 and w.solid.has(Vector2i(x, row)):
		row -= 1
	return Vector2(x * w.TILE + 4, row * w.TILE + 4)


func _counts() -> String:
	var vr: Rect2 = w.view_rect().grow(16)
	var c := {"jellies": 0, "schools": 0, "school fish": 0, "other": 0}
	for k in ["jellies", "schools", "other"]:
		for n in _creatures(k):
			var p: Vector2 = n.global_position
			var ar = n.get("area")
			if ar is Rect2:
				p = (ar as Rect2).get_center()
			if not vr.has_point(p) and not (ar is Rect2 and (ar as Rect2).intersects(vr)):
				continue
			c[k] += 1
			if k == "schools":
				var f = n.get("_fish")
				c["school fish"] += f.size() if f is Array else 0
	var lights := 0
	for l in get_tree().root.find_children("*", "PointLight2D", true, false):
		if l.is_visible_in_tree() and vr.has_point(l.global_position):
			lights += 1
	return "on screen: %d jellies, %d schools (%d fish), %d other creatures, %d lights; live creatures %d; nodes %d" % [
		c.jellies, c.schools, c["school fish"], c.other, lights, Game.live_creatures().size(),
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))]


# ------------------------------------------------------------------ profiler
## Every script's _process / _physics_process is taken over (set_process(false)) and called
## from here inside a timer, summed per script file. Rescanned every 0.5 s for new nodes.
## Nodes the world runs itself (_tick_slow) count under world.gd.
var _procs: Array = []          # [node, key]
var _phys: Array = []
var _acc := {}                  # key -> usec this window
var _profiling := false
var _scan_t := 0.0
var _frames := 0


func _key(n: Node) -> String:
	var sc: Script = n.get_script()
	var k: String = sc.resource_path.get_file() if sc else n.get_class()
	return k


func _scan() -> void:
	for n in get_tree().root.find_children("*", "", true, false):
		if n == self or n.get_script() == null:
			continue
		if n.has_method("_process") and n.is_processing():
			n.set_process(false)
			_procs.append([n, _key(n)])
		if n.has_method("_physics_process") and n.is_physics_processing():
			n.set_physics_process(false)
			_phys.append([n, _key(n) + " (physics)"])


func _run_list(list: Array, delta: float) -> void:
	for i in range(list.size() - 1, -1, -1):
		var e: Array = list[i]
		var n = e[0]
		if not is_instance_valid(n) or not n.is_inside_tree():
			list.remove_at(i)
			continue
		if not n.can_process():
			continue
		var t0 := Time.get_ticks_usec()
		if list == _phys:
			n._physics_process(delta)
		else:
			n._process(delta)
		_acc[e[1]] = int(_acc.get(e[1], 0)) + Time.get_ticks_usec() - t0


func _profile_tick(delta: float) -> void:
	if not _profiling:
		return
	_scan_t -= delta
	if _scan_t <= 0.0:
		_scan_t = 0.5
		_scan()
	_run_list(_procs, delta)


func _stop_profile() -> void:
	_profiling = false
	for list in [_procs, _phys]:
		for e in list:
			if is_instance_valid(e[0]):
				if list == _phys:
					e[0].set_physics_process(true)
				else:
					e[0].set_process(true)
	_procs.clear()
	_phys.clear()


func _vps() -> Array:
	var out: Array = [["screen", get_tree().root.get_viewport_rid()], ["world view", w.get_viewport().get_viewport_rid()]]
	var lm_vp = w.lightmap.get("_vp") if w.lightmap else null
	if lm_vp:
		out.append(["lightmap", (lm_vp as SubViewport).get_viewport_rid()])
	for v in out:
		RenderingServer.viewport_set_measure_render_time(v[1], true)
	return out


func _scenario(title: String, at: Vector2, minutes: float, fight: bool) -> void:
	Game.clock_frozen = true
	Game.world_minutes = minutes
	_hold = at
	_holding = true
	await _wait(SETTLE)
	if fight:
		w._summon_voltwing()
		await _wait(6.0)
	if title.begins_with("Jellies"):            # a lion's mane brood + moon jellies right in view
		for e in [["lions_mane", 0, 0], ["lions_mane_medium", -30, 10], ["lions_mane_medium", 30, -6]] \
				+ [["lions_mane_small", -50, 20], ["lions_mane_small", -20, -24], ["lions_mane_small", 20, 24],
				["lions_mane_small", 50, 0], ["lions_mane_small", 0, 30], ["moon_jelly", -70, -10], ["moon_jelly", 70, -14],
				["moon_jelly", -60, 30], ["moon_jelly", 64, 30]]:
			w.spawn_creature(Game.creatures[e[0]], at + Vector2(e[1], e[2]))
		await _wait(2.0)
	print("PERF ==== %s" % title)
	print("PERF   " + _counts())
	var vps := _vps()
	_profiling = true
	_scan_t = 0.0
	await _wait(0.5)
	_acc.clear()
	var rt := {}
	var frames := 0
	var t0 := Time.get_ticks_usec()
	var end := t0 + int(MEASURE * 1000000.0)
	while Time.get_ticks_usec() < end:
		await get_tree().process_frame
		frames += 1
		for v in vps:
			rt[v[0]] = float(rt.get(v[0], 0.0)) + RenderingServer.viewport_get_measured_render_time_cpu(v[1])
	var ms := float(Time.get_ticks_usec() - t0) / 1000.0 / frames
	_stop_profile()
	var rows: Array = []
	var scripts := 0.0
	for k in _acc:
		var v: float = float(_acc[k]) / 1000.0 / frames
		scripts += v
		rows.append([k, v])
	rows.sort_custom(func(a, b): return a[1] > b[1])
	print("PERF   frame %.2f ms (%.0f fps); all scripts %.2f ms; draw calls %.0f" % [ms, 1000.0 / ms, scripts,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	var rtxt := ""
	for v in vps:
		rtxt += "%s %.2f ms, " % [v[0], float(rt[v[0]]) / frames]
	print("PERF   render CPU: " + rtxt)
	for r in rows.slice(0, 14):
		print("PERF     %-34s %6.2f ms  (%4.1f%%)" % [r[0], r[1], 100.0 * r[1] / ms])
	if only == "decor":
		await _decor_split(vps)
	if fight and w.voltwing != null:
		w.end_voltwing()
	if title.begins_with("Jellies"):
		var hud := get_node_or_null("/root/GameRoot/HUD/Root")
		if hud:
			hud.visible = false
		for i in 3:                                 # three shots 0.2 s apart (tentacle motion check)
			await _wait(0.2)
			get_tree().root.get_texture().get_image().save_png(OS.get_environment("TEMP") + "/claude/s/848892262122/scratchpad/jelly_%d.png" % i)


func run() -> void:
	await _wait(3.0)
	var hud := get_node_or_null("/root/GameRoot/HUD/Root")
	_node_report()
	print("PERF lights registered %d, regions %d" % [w.lightmap.light_count(), w._regions.size()])
	print("PERF window %s  hd %s  renderer %s  mobile-cap %d" % [str(get_viewport().get_visible_rect().size),
		str(Game.hd()), str(RenderingServer.get_current_rendering_method()), w.MAX_LIVE_MOBILE])
	var plan := [
		["Reef surface, day", "reef", 720.0, false],
		["Reef surface, night", "reef", 1380.0, false],
		["Kelp surface, night", "kelp", 1380.0, false],
		["Arctic surface, night", "arctic", 1380.0, false],
		["Wrecks surface, night", "wrecks", 1380.0, false],
		["Rocky surface, night", "rocky", 1380.0, false],
		["Voltwing fight (Reef surface, day)", "reef", 720.0, true],
	]
	if only == "voltwing":
		plan = [plan[6]]
	elif only == "decor":
		plan = [["Kelp surface, day (thick sea grass)", "kelp", 720.0, false], ["Reef surface, day", "reef", 720.0, false],
			["Rocky surface, day", "rocky", 720.0, false]]
	elif only == "caves":
		plan = [["Rocky caves, day", "rocky_under", 720.0, false], ["Rocky caves, night", "rocky_under", 1380.0, false]]
	elif only == "jelly":
		plan = [["Jellies in view (Arctic, night)", "arctic", 1380.0, false]]
	elif only == "night":
		plan = plan.slice(1, 6)
	for p in plan:
		await _scenario(p[0], _spot(p[1]), p[2], p[3])
	print("PERF done")
	get_tree().quit()
