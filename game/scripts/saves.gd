extends Node
## Save files (autoload "Saves"), Terraria-style: characters and worlds are separate, so any
## character can visit any world.
##   user://characters/<id>.json  name, look, inventory, equipment, life, Fishapedia
##   user://worlds/<id>.json      meta: name, seed, created, last played, clock
##   user://worlds/<id>.dat       the world's changes since generation (world.save_state)
## A world is rebuilt from its seed and then its changes are applied. The player always
## starts at the Tide Beacon (spawn) when joining.
## Also owns the loading curtain (logo + bubbles, ui/loading.gd) that covers scene changes.

const MAX_WORLDS := 3
const MAX_CHARS := 5
const CDIR := "user://characters/"
const WDIR := "user://worlds/"
const MENU := "res://scenes/menu.tscn"
const GAME := "res://scenes/game.tscn"
const Loading = preload("res://scripts/ui/loading.gd")

var char_id := ""
var world_id := ""
var world_save := {}          # the .dat of the world being joined (read by world.gd while it builds)
var curtain: CanvasLayer
var loading: Control
var _busy := false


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


## True while playing a saved character in a saved world (not a test world).
func active() -> bool:
	return char_id != "" and world_id != ""


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func quit_game() -> void:
	if active() and Game.world != null and is_instance_valid(Game.world):
		save_all()
	get_tree().quit()


# ------------------------------------------------------------------ files
func _new_id() -> String:
	return "%d_%04d" % [int(Time.get_unix_time_from_system()), randi() % 10000]


func _read_json(path: String):
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	return JSON.parse_string(f.get_as_text())


func _write_json(path: String, d: Dictionary) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_error("can't write " + path)
		return
	f.store_string(JSON.stringify(d, " "))
	f.close()
	DirAccess.rename_absolute(tmp, path)       # never leave a half-written save


func _list(dir: String) -> Array:
	var out: Array = []
	for fn in DirAccess.get_files_at(dir):
		if fn.ends_with(".json"):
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
	DirAccess.remove_absolute(WDIR + id + ".json")
	DirAccess.remove_absolute(WDIR + id + ".dat")


func world_meta(id: String) -> Dictionary:
	var d = _read_json(WDIR + id + ".json")
	return d if d is Dictionary else {}


func _read_dat(id: String) -> Dictionary:
	var f := FileAccess.open(WDIR + id + ".dat", FileAccess.READ)
	if f == null:
		return {}
	var d = f.get_var()
	return d if d is Dictionary else {}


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
	DirAccess.rename_absolute(tmp, WDIR + world_id + ".dat")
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
	await _cover("Saving", "Your world is safe...")
	save_all()
	char_id = ""
	world_id = ""
	get_tree().paused = false
	Game.world = null
	get_tree().change_scene_to_file(MENU)
	await _settle()
	Game.reset_player()
	_busy = false
	_uncover()


## Test worlds / smoke tests: straight into the dev world with the test kit.
func start_dev() -> void:
	char_id = ""
	world_id = ""
	world_save = {}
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
