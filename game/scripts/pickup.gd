extends Sprite2D
## A dropped item stack floating in the water. Pops out, drifts down slowly, and is pulled
## toward the player when close. Stays in the world if the inventory is full.

var id := ""
var n := 1
var vel := Vector2.ZERO
var _t := 0.0
var _full_cd := 0.0
var player: Node2D
var world: Node2D


func setup(w: Node2D, item_id: String, count: int, v: Vector2) -> void:
	world = w
	player = w.player
	id = item_id
	n = count
	vel = v
	texture = Game.items[id].world_tex
	var big: bool = maxi(texture.get_width(), texture.get_height()) > 14
	scale = Vector2.ONE * (0.5 if big else 0.75)
	z_index = 4


func _process(delta: float) -> void:
	_t += delta
	_full_cd -= delta
	var to := player.global_position - global_position
	var d := to.length()
	var reach := 30.0 * (1.0 + float(Game.stats().pickup_range) / 100.0)   # Magnet: +50%
	var room := _t > 0.35 and d < reach and Game.has_room(id)
	if d < reach and _t > 0.35 and not room and _full_cd <= 0.0:
		_full_cd = 1.0                               # full: it just drifts (no tug of war with the player)
		var now := Time.get_ticks_msec()
		if now - Game.full_msg_ms > 20000 or Game.full_msg_ms == 0:   # at most every 20 s, for all pickups
			Game.full_msg_ms = now
			Game.popup.emit(global_position, "Inventory full", Color(1, 0.5, 0.4))
	if room:
		vel = vel.move_toward(to.normalized() * 120.0, 400.0 * delta)
		if d < 7.0:
			var left := Game.add_item(id, n)
			if left < n:
				Game.popup.emit(global_position, "+%d %s" % [n - left, Game.items[id].display], Color(0.9, 1, 0.9))
			if left == 0:
				queue_free()
				return
			n = left
			var now := Time.get_ticks_msec()
			if now - Game.full_msg_ms > 20000 or Game.full_msg_ms == 0:   # at most every 20 s, for all pickups
				Game.full_msg_ms = now
				Game.popup.emit(global_position, "Inventory full", Color(1, 0.5, 0.4))
			vel = -to.normalized() * 30.0
			_t = 0.0
	else:
		vel = vel.move_toward(Vector2(0, 4), 60.0 * delta)
	var next := global_position + vel * delta
	if world.solid_at(next) >= 0:
		vel = -vel * 0.2
	else:
		global_position = next
	offset.y = sin(_t * 3.0) * 1.0
	if _t > 300.0:
		queue_free()
