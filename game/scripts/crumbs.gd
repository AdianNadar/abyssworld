extends Node
## Crash breadcrumbs (autoload Crumbs). Every EVERY s while a world is up it writes what is going
## on to user://crumb.json with state "running"; a clean quit, leaving to the menu or the app going
## to the background marks it otherwise. If the game starts and the last crumb still says
## "running", the last session died: it is kept as user://last_crash.json and `crashed` holds a
## one-line summary the menu shows (Copy puts the full crumb on the clipboard).

const PATH := "user://crumb.json"
const CRASH := "user://last_crash.json"
const EVERY := 3.0

var crashed := ""          # summary of the last crash ("" = the last session ended cleanly)
var crash_text := ""       # the whole crumb, for the clipboard
var _t := 0.0
var _state := "menu"
var _peak_mem := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f:
		var txt := f.get_as_text()
		f.close()
		var d = JSON.parse_string(txt)
		if d is Dictionary and str(d.get("state", "")) == "running":
			crash_text = txt + "\n--- log ---\n" + _last_log()
			var o := FileAccess.open(CRASH, FileAccess.WRITE)
			if o:
				o.store_string(txt)
			crashed = "%s %s, %s, %d creatures, %d lights, %d fps, %d MB, %s" % [
				str(d.get("zone", "?")), str(d.get("clock", "")), "night" if d.get("night", false) else "day",
				int(d.get("creatures", 0)), int(d.get("lights", 0)), int(d.get("fps", 0)),
				int(d.get("mem_mb", 0)), ("boss " + str(d.boss)) if str(d.get("boss", "")) != "" else "no boss"]
	_write("menu")


## The end of the previous session's Godot log (user://logs: Godot renames the old log with a
## timestamp when it starts, so the newest timestamped file is the crashed session's).
func _last_log() -> String:
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return "(no log)"
	var files := Array(dir.get_files()).filter(func(f): return str(f).begins_with("godot2") and str(f).ends_with(".log"))
	if files.is_empty():
		return "(no old log)"
	files.sort()
	var f := FileAccess.open("user://logs/" + str(files[-1]), FileAccess.READ)
	if f == null:
		return "(log unreadable)"
	var lines := f.get_as_text().split("\n")
	return "\n".join(lines.slice(maxi(0, lines.size() - 40)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		_write("closed")
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("mobile"):
			_write("background")      # the OS may kill a backgrounded app: that is no crash
	elif what == NOTIFICATION_APPLICATION_RESUMED or what == NOTIFICATION_APPLICATION_FOCUS_IN:
		if _state == "background":
			_t = 0.0                  # write "running" again on the next tick


func _process(delta: float) -> void:
	var w = Game.world
	if w == null or not is_instance_valid(w):
		if _state == "running":
			_write("menu")
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	_write("running")


func _write(state: String) -> void:
	_state = state
	var d := {"state": state, "time": Time.get_datetime_string_from_system()}
	var w = Game.world
	if state == "running" and w != null and is_instance_valid(w):
		var mem := int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0)
		_peak_mem = maxi(_peak_mem, mem)
		var p: Vector2 = w.player.global_position if w.get("player") else Vector2.ZERO
		d.merge({
			"zone": str(w.zone_at(p)) if w.has_method("zone_at") else "?",
			"tile": [int(p.x / 8), int(p.y / 8)],
			"clock": "%02d:%02d" % [int(Game.world_minutes / 60.0) % 24, int(Game.world_minutes) % 60],
			"night": Game.is_night(),
			"boss": str(Game.boss.get("name", "")) if Game.boss is Dictionary else "",
			"creatures": Game.live_creatures().size(),
			"lights": w.lightmap.light_count() if w.get("lightmap") else 0,
			"lights_drawn": w.lightmap.drawn if w.get("lightmap") else 0,
			"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
			"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
			"fps": int(Engine.get_frames_per_second()),
			"mem_mb": mem, "peak_mb": _peak_mem,
			"vram_mb": int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"hd": Game.hd(),
			"renderer": RenderingServer.get_current_rendering_method(),      # what is really running (not the setting)
			"gpu": RenderingServer.get_video_adapter_name(),
			"driver": " ".join(OS.get_video_adapter_driver_info()),
			"api": RenderingServer.get_video_adapter_api_version(),
		})
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
