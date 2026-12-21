extends Node
## Save files (autoload "Saves"), Terraria-style: characters and worlds are separate, so any
## character can visit any world.
##   user://characters/<id>.json  name, look, inventory, equipment, life, Fishapedia
##   user://worlds/<id>.json      meta: name, seed, created, last played, clock
##   user://worlds/<id>.dat       the world's changes since generation (world.save_state)
## A world is rebuilt from its seed and then its changes are applied. The player always
## starts at the Tide Beacon (spawn) when joining.
## Also owns the loading curtain (logo + bubbles, ui/loading.gd) that covers scene changes.
## Crash safety: every file is written to .tmp then renamed over the old one, and the old one is
## kept as .bak first; a save that won't read falls back to its .bak.
## Autosave (saved worlds only, quiet: a small "Saving..." in the corner): every AUTOSAVE s, a few
## seconds after a boss fight ends, and when the app goes to the background (phone tab switch).
## Never mid boss fight (a save abandons the fight), so it waits until the fight is over.
## Save & Quit / Save & Leave: the save is written, then the saving screen (ui/saving_screen.gd)
## shows for 5 s.

const MAX_WORLDS := 3
const MAX_CHARS := 5
const CDIR := "user://characters/"
const WDIR := "user://worlds/"
const MENU := "res://scenes/menu.tscn"
const GAME := "res://scenes/game.tscn"
const Loading = preload("res://scripts/ui/loading.gd")
const SavingScreen = preload("res://scripts/ui/saving_screen.gd")
const AUTOSAVE := 180.0
const AFTER_BOSS := 3.0

var char_id := ""
var world_id := ""
var world_save := {}          # the .dat of the world being joined (read by world.gd while it builds)
var preset := {}              # a Preset World (presets.gd) being played: never saved
var curtain: CanvasLayer
var loading: Control
var _busy := false
var _auto_t := 0.0
var _boss_was := false
var _after_boss := -1.0
var _note: Label
var _note_t := 0.0
var _saving: Control = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(CDIR)
	DirAccess.make_dir_recursive_absolute(WDIR)
	get_tree().set_auto_accept_quit(false)        # closing the window saves first
	curtain = CanvasLayer.new()
	curtain.layer = 120
	add_child(curtain)
	loading = Loading.new()
	loading.visible = false
	curtain.add_child(loading)
	_note = Label.new()
	_note.text = "Saving..."
	_note.add_theme_font_override("font", Game.font)
	_note.add_theme_font_size_override("font_size", 8)
	_note.add_theme_color_override("font_color", Color(0.75, 0.92, 1.0))
	_note.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.1))
	_note.add_theme_constant_override("outline_size", 2)
	_note.visible = false
	var nl := CanvasLayer.new()
	nl.layer = 110
	add_child(nl)
	nl.add_child(_note)


func _process(delta: float) -> void:
	if _note.visible:
		_note_t -= delta
		_note.modulate.a = clampf(_note_t / 0.4, 0.0, 1.0)
		var vr := get_viewport().get_visible_rect()
		_note.position = vr.end - Vector2(54, 16)
		if _note_t <= 0.0:
			_note.visible = false
	if not active() or _busy or Game.world == null or not is_instance_valid(Game.world) or not Game.world._built:
		_auto_t = 0.0
		return
	var boss := _fighting()
	if _boss_was and not boss:
		_after_boss = AFTER_BOSS                    # a fight just ended (won or not): save soon
	_boss_was = boss
	if _after_boss >= 0.0:
		_after_boss -= delta
		if _after_boss < 0.0:
			autosave()
	_auto_t += delta
	if _auto_t >= AUTOSAVE:
		autosave()


## A boss fight (or the crab statue's repair) is going on: a save would abandon it.
func _fighting() -> bool:
	var w = Game.world
	return not Game.boss.is_empty() or (w != null and is_instance_valid(w) and not w.boss_ev.is_empty()) \
			or (w != null and is_instance_valid(w) and (w.goliath_up() or is_instance_valid(w.swarm)))


## A quiet save in the background; skipped (retried soon) while a boss fight is on.
func autosave() -> void:
	if not active() or _busy or Game.world == null or not is_instance_valid(Game.world):
		return
	if _fighting():
		_auto_t = AUTOSAVE - 10.0                   # try again in 10 s
		return
	_auto_t = 0.0
	save_all()
	_note.visible = true
	_note_t = 1.6


## True while playing a saved character in a saved world (not a test world).
func active() -> bool:
	return char_id != "" and world_id != ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()
	elif what == NOTIFICATION_APPLICATION_PAUSED or (what == NOTIFICATION_APPLICATION_FOCUS_OUT and OS.has_feature("mobile")):
		autosave()                                  # the app went to the background: it may never come back


func quit_game() -> void:
	if _busy:
		return
	if active() and Game.world != null and is_instance_valid(Game.world):
		_busy = true
		save_all()
		await _saving_screen()
	get_tree().quit()


## The saving screen: the save is already written; it shows for its 5 s over everything, the
## world running underneath (so the boy moves) but the player can't do or suffer anything.
func _saving_screen() -> void:
	var sc := SavingScreen.new()
	curtain.add_child(sc)
	sc.setup(Game.world)
	sc.modulate.a = 0.0
	get_tree().paused = false
	Game.input_locked = true
	var was_tank := Game.tank
	Game.tank = true
	var tw := create_tween()
	tw.tween_property(sc, "modulate:a", 1.0, 0.25)
	await get_tree().create_timer(SavingScreen.TIME, true, false, true).timeout
	Game.tank = was_tank
	Game.input_locked = false
	_saving = sc


# ------------------------------------------------------------------ files
func _new_id() -> String:
	return "%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]


func _read_json(path: String):
	for p in [path, path + ".bak"]:            # damaged (a crash mid-write)? the backup
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary:
			return d
	return null


func _write_json(path: String, d: Dictionary) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("can't write " + path)
		return
	f.store_string(JSON.stringify(d, " "))
	f.close()
	_swap(tmp, path)


## Put a fully written .tmp in place: the current file becomes the .bak first, so there is
## always one whole copy on disk whatever moment the game dies.
func _swap(tmp: String, path: String) -> void:
	if FileAccess.file_exists(path):
		if FileAccess.file_exists(path + ".bak"):
			DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(tmp, path)       # never leave a half-written save


func _list(dir: String) -> Array:
	var out: Array = []
	var names := {}
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".json"):
			names[fn] = true
		elif fn.ends_with(".json.bak") and not FileAccess.file_exists(dir + fn.trim_suffix(".bak")):
			names[fn.trim_suffix(".bak")] = true  # only the backup survived: list it (read falls back)
	for fn in names:
		var d = _read_json(dir + fn)
		if d is Dictionary:
			d["id"] = fn.get_basename()
			out.append(d)
	out.sort_custom(func(a, b): return float(a.get("played", 0)) > float(b.get("played", 0)))
	return out


# ------------------------------------------------------------------ characters
func list_chars() -> Array:
	return _list(CDIR)


func create_char(name_: String, lk: Dictionary) -> String:
	Game.reset_player()
	Game.char_name = name_
	Game.look = lk.duplicate()
	Game.starter_kit()
	var id := _new_id()
	var d := Game.char_data()
	d["created"] = Time.get_unix_time_from_system()
	d["played"] = d.created
	_write_json(CDIR + id + ".json", d)
	return id


func delete_char(id: String) -> void:
	DirAccess.remove_absolute(CDIR + id + ".json")
	DirAccess.remove_absolute(CDIR + id + ".json.bak")


func save_char() -> void:
	if char_id == "":
		return
	var old = _read_json(CDIR + char_id + ".json")
	var d := Game.char_data()
	d["created"] = old.get("created", Time.get_unix_time_from_system()) if old is Dictionary else Time.get_unix_time_from_system()
	d["played"] = Time.get_unix_time_from_system()
	_write_json(CDIR + char_id + ".json", d)


# ------------------------------------------------------------------ worlds
func list_worlds() -> Array:
	return _list(WDIR)


func can_create_world() -> bool:
	return list_worlds().size() < MAX_WORLDS


func create_world(name_: String, seed_text := "") -> String:
	if not can_create_world():
		return ""
	var sd := randi() % 2147483647
	var st := seed_text.strip_edges()
	if st != "":
		sd = int(st) if st.is_valid_int() else absi(st.hash())
	var id := _new_id()
	var now := Time.get_unix_time_from_system()
	_write_json(WDIR + id + ".json", {"name": name_, "seed": sd, "created": now, "played": now, "minutes": 480.0, "fresh": true})
	return id


func delete_world(id: String) -> void:
	for ext in [".json", ".dat", ".json.bak", ".dat.bak"]:
		DirAccess.remove_absolute(WDIR + id + ext)


func world_meta(id: String) -> Dictionary:
	var d = _read_json(WDIR + id + ".json")
	return d if d is Dictionary else {}


func _read_dat(id: String) -> Dictionary:
	for p in [WDIR + id + ".dat", WDIR + id + ".dat.bak"]:
		var f := FileAccess.open(p, FileAccess.READ)
		if f == null:
			continue
		var d = f.get_var()
		if d is Dictionary and d.has("cells"):
			return d
	return {}


func save_world() -> void:
	var w = Game.world
	if world_id == "" or w == null or not is_instance_valid(w):
		return
	var data: Dictionary = w.save_state()
	var tmp := WDIR + world_id + ".dat.tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("can't write world " + world_id)
		return
	f.store_var(data)
	f.close()
	_swap(tmp, WDIR + world_id + ".dat")
	var meta := world_meta(world_id)
	meta.erase("fresh")
	meta["played"] = Time.get_unix_time_from_system()
	meta["minutes"] = Game.world_minutes
	_write_json(WDIR + world_id + ".json", meta)


func save_all() -> void:
	save_world()
	save_char()


# ------------------------------------------------------------------ joining / leaving
## Load the character, then build and enter the world (behind the loading curtain).
func play(cid: String, wid: String) -> void:
	if _busy:
		return
	var cd = _read_json(CDIR + cid + ".json")
	var meta := world_meta(wid)
	if not cd is Dictionary or meta.is_empty():
		return
	_busy = true
	char_id = cid
	world_id = wid
	Game.reset_session()
	Game.apply_char(cd)
	Game.world_minutes = float(meta.get("minutes", 480.0))
	world_save = _read_dat(wid)
	world_save["seed"] = int(meta.seed)
	world_save["fresh"] = bool(meta.get("fresh", false)) or not world_save.has("cells")
	await _cover("Entering %s" % str(meta.name), "Generating the ocean...")
	get_tree().paused = false
	loading.set_progress(0.0, "Generating the ocean...")
	get_tree().change_scene_to_file(GAME)
	await _settle()
	var t0 := Time.get_ticks_msec()
	while (Game.world == null or not Game.world._built) and Time.get_ticks_msec() - t0 < 180000:
		await get_tree().process_frame             # the build yields per stage; the bar fills meanwhile
	await _settle()
	if world_save.fresh:
		save_world()                          # the new world's starting chest is saved at once
	world_save = {}
	_busy = false
	_uncover()


## Save, then back to the title screen.
func leave() -> void:
	if _busy:
		return
	_busy = true
	save_all()
	await _saving_screen()
	await _cover("Leaving", "Back to the surface...")
	if is_instance_valid(_saving):
		_saving.queue_free()
	char_id = ""
	world_id = ""
	preset = {}
	get_tree().paused = false
	Game.world = null
	get_tree().change_scene_to_file(MENU)
	await _settle()
	Game.reset_player()
	_busy = false
	_uncover()


## Test worlds / smoke tests: straight into the dev world with the test kit.
## A Preset World from the menu (presets.gd: a boss fight, a test world, Ocean Paradise): built
## fresh every time, never saved; world.gd reads `preset` (biome, full, start, kit).
func start_preset(p: Dictionary) -> void:
	char_id = ""
	world_id = ""
	world_save = {}
	preset = p
	Game.reset_player()
	get_tree().change_scene_to_file(GAME)


func start_dev() -> void:
	char_id = ""
	world_id = ""
	world_save = {}
	preset = {}
	Game.reset_player()
	Game.give_test_kit()
	get_tree().change_scene_to_file(GAME)


func _cover(title: String, sub: String) -> void:
	loading.show_text(title, sub)
	loading.progress = -1.0                       # no bar unless a world build reports progress
	loading.visible = true
	loading.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(loading, "modulate:a", 1.0, 0.35)
	await tw.finished
	for i in 3:                                   # make sure the curtain is on screen before the build stalls
		await get_tree().process_frame


func _settle() -> void:
	for i in 4:
		await get_tree().process_frame


func _uncover() -> void:
	var tw := create_tween()
	tw.tween_interval(0.25)
	tw.tween_property(loading, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): loading.visible = false)
