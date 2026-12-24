extends Node
## Touch controls (autoload "Touch"): player settings and the live state the on-screen
## controls (ui/touch_controls.gd) write and the game reads.
##   player.gd    move stick (added to WASD), dash / hook / ride buttons press the real actions
##   interact.gd  in touch mode the mouse is ignored: the use stick or a finger on the world
##                aims and uses the selected item; interact mode makes it a right-click
## Settings (user://settings.json, per device, not per character) are changed in the Controls
## panel (ui/controls_panel.gd), reachable from the title screen and the in-game settings.
## Also: the phone's Back button acts as Esc, and the game saves when the app is put away.

signal changed

const FILE := "user://settings.json"
const DEFAULTS := {
	"map_rolled": false,       # minimap rolled up like a scroll (HUD; saved with the controls)
	"mode": "auto",            # auto (touch screens / phones) | on | off
	"button_scale": 1.0,       # 0.6 .. 1.8
	"stick_scale": 1.0,        # 0.6 .. 1.8
	"opacity": 0.75,           # 0.2 .. 1.0
	"deadzone": 0.18,          # fraction of the stick radius that does nothing
	"aim_reach": 1.0,          # how far the use stick reaches (x the item's reach)
	"floating": false,         # move stick appears where your thumb lands (else fixed)
	"smart_mining": true,      # mine a 3-tall column / 2-wide row when swimming toward the dig
	"smart_aim": true,         # weapons lock onto the nearest creature when the use stick isn't pushed
	"tap_to_use": true,        # touching the world uses the item there (mine / place / attack)
	"left_handed": false,      # mirror the layout
	"left_y": 0.0,             # raise (+) / lower (-) the left side's controls, x100 px
	"right_y": 0.0,            # the same for the right side
	"haptics": true,           # short vibration on button presses
	"god_mode": false,         # Settings > God Mode: no damage, star button = item browser (testing)
	"layout": {},              # control id -> [anchor, x, y] (moved in Edit Layout)
	"fps": "auto",             # frame rate cap: auto | 30 | 60 | max (the screen's refresh rate)
	"effects": "high",         # high | low (low: no light rays or parallax layers)
	"lights": "all",           # all | fewer (fewer: creatures don't glow)
	"blood": true,             # Settings > Blood: kills leave blood in the water (blood.gd)
	"v": 3,                    # settings version (2: fixed move stick by default; 3: auto frame rate)
}

var cfg := DEFAULTS.duplicate(true)

# live state (written by the touch controls each frame)
var move := Vector2.ZERO           # move stick, length 0..1
var use_vec := Vector2.ZERO        # use stick, length 0..1 (ZERO inside the dead zone)
var use_stick := false             # a thumb is on the use stick
var tap := false                   # a finger is on the world (tap to use)
var tap_world := Vector2.ZERO      # where, in world coordinates
var tap_id := 0                    # counts world touches: a new value = a new tap (doors / chests open on it)
var alt := false                   # interact mode: uses act as right-click (walls, chests, fuses)
var last_aim := Vector2(1, -0.4)   # the last direction aimed (hook fires this way with no stick)
var editing := false               # Edit Layout is open


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for arg in OS.get_cmdline_user_args():   # --touch[=WxH]: test the phone layout on a PC (never saved;
		if arg.begins_with("--touch"):        # WxH sizes the window like a phone, e.g. 2400x1080)
			_forced = true
			var wh := arg.substr(8).split("x")
			if wh.size() == 2:
				(func(): get_window().size = Vector2i(int(wh[0]), int(wh[1]))).call_deferred()
	var f := FileAccess.open(FILE, FileAccess.READ)
	if f:
		var d = JSON.parse_string(f.get_as_text())
		if d is Dictionary and d.get("touch") is Dictionary:
			for k in d.touch:
				if DEFAULTS.has(k) or k == "hd_art":
					cfg[k] = d.touch[k]
			if int(d.touch.get("v", 1)) < 2:          # older settings: the move stick is now fixed
				cfg.floating = false
			if int(d.touch.get("v", 1)) < 3:          # older settings: the frame rate starts on Auto
				cfg.fps = "auto"
			cfg.v = 3
	apply_gfx()


## Frame rate setting: caps the frame rate; at "max" the physics steps match the screen's
## refresh rate (a 90 Hz phone moving the diver 60 times a second looks juddery).
func apply_gfx() -> void:
	var rate := DisplayServer.screen_get_refresh_rate()
	var mode := str(cfg.fps)
	if mode == "auto":
		mode = AUTO_STEPS[_auto_i]
	match mode:
		"30":
			Engine.max_fps = 30
			Engine.physics_ticks_per_second = 60
		"60":
			Engine.max_fps = 60
			Engine.physics_ticks_per_second = 60
		_:
			Engine.max_fps = 0
			Engine.physics_ticks_per_second = clampi(roundi(rate), 60, 144) if rate > 0.0 else 60
	Engine.max_physics_steps_per_frame = maxi(8, Engine.physics_ticks_per_second / 8)


## Auto frame rate: aims for the screen's refresh rate; if the game can't keep up (the average
## over AUTO_WINDOW s stays under AUTO_LOW of the cap) it drops to 60, then 30; once it has been
## running at its cap for AUTO_UP s it tries the next step up again. Quiet: no message.
const AUTO_STEPS := ["max", "60", "30"]
const AUTO_WINDOW := 3.0
const AUTO_LOW := 0.85
const AUTO_UP := 20.0
var _auto_i := 0
var _auto_t := 0.0
var _auto_frames := 0
var _auto_good := 0.0
var _auto_need := AUTO_UP                # doubles each time a step up fails (no flip-flopping)


func _process(delta: float) -> void:
	if str(cfg.fps) != "auto":
		return
	_auto_t += delta
	_auto_frames += 1
	if _auto_t < AUTO_WINDOW:
		return
	var fps := _auto_frames / _auto_t
	_auto_t = 0.0
	_auto_frames = 0
	var rate := DisplayServer.screen_get_refresh_rate()
	var cap := float(Engine.max_fps) if Engine.max_fps > 0 else (rate if rate > 0.0 else 60.0)
	if fps < cap * AUTO_LOW and _auto_i < AUTO_STEPS.size() - 1:
		_auto_i += 1                          # can't keep up: one step down
		_auto_good = 0.0
		_auto_need = minf(_auto_need * 2.0, 300.0)
		apply_gfx()
	elif _auto_i > 0 and fps >= cap * 0.97:
		_auto_good += AUTO_WINDOW             # holding the cap with ease: try one step up later
		if _auto_good >= _auto_need:
			_auto_i -= 1
			_auto_good = 0.0
			apply_gfx()
	else:
		_auto_good = 0.0


## Auto: always on phones / tablets; on a PC with a touch screen the controls appear when you
## touch the screen and step aside again the moment you use the mouse or keyboard.
var _forced := false


func active() -> bool:
	if _forced:
		return true
	match str(cfg.mode):
		"on": return true
		"off": return false
	return OS.has_feature("mobile") or _touch_seen


var _touch_seen := false


func _input(e: InputEvent) -> void:
	if OS.has_feature("mobile") or str(cfg.mode) != "auto":
		return
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return                                  # mouse made from a touch (or a touch made from the mouse)
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		if not _touch_seen:
			_touch_seen = true
			changed.emit()
	elif _touch_seen and (e is InputEventKey or e is InputEventMouseButton \
			or (e is InputEventMouseMotion and (e as InputEventMouseMotion).relative.length() > 2.0)):
		_touch_seen = false
		clear()
		changed.emit()


func set_cfg(k: String, v) -> void:
	cfg[k] = v
	save()
	if k == "fps":
		apply_gfx()
	changed.emit()


func save() -> void:
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"touch": cfg}, " "))


## Is the player using the selected item through touch right now?
func using() -> bool:
	return active() and (use_stick or tap)


## Where to fire the hook: along the use stick, else toward the finger on the world, else the
## last direction aimed.
func aim_dir(from: Vector2) -> Vector2:
	if use_vec != Vector2.ZERO:
		return use_vec.normalized()
	if tap and tap_world != from:
		return (tap_world - from).normalized()
	if move.length() > 0.3:
		return move.normalized()
	return last_aim.normalized()


func buzz(ms := 18) -> void:
	if cfg.haptics and active():
		Input.vibrate_handheld(ms)


func clear() -> void:
	move = Vector2.ZERO
	use_vec = Vector2.ZERO
	use_stick = false
	tap = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:          # Android back button = Esc
		for pressed in [true, false]:
			var e := InputEventKey.new()
			e.keycode = KEY_ESCAPE
			e.physical_keycode = KEY_ESCAPE
			e.pressed = pressed
			Input.parse_input_event(e)
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if OS.has_feature("mobile") and Saves.active() and Game.world != null and is_instance_valid(Game.world):
			Saves.save_all()                            # phones may close a paused app without warning
