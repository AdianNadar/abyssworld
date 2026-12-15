extends Node2D
## A thrown Harpoon on its line: flies toward the cursor (up to `range` px), spears the
## first creature it touches, then reels back to the player. Hitting a block also turns it back.

var world: Node2D
var def: Dictionary
var tip := Vector2.ZERO
var vel := Vector2.ZERO
var state := "out"
const SPEED := 360.0
const REEL := 430.0


func setup(w: Node2D, d: Dictionary, target: Vector2) -> void:
	world = w
	def = d
	z_index = 2
	tip = w.player.global_position
	vel = (target - tip).normalized() * SPEED
	if vel == Vector2.ZERO:
		vel = Vector2(w.player.facing, 0) * SPEED


func _physics_process(delta: float) -> void:
	var hand: Vector2 = world.player.global_position + Vector2(world.player.facing * 3.0, 0)
	if state == "out":
		var nxt := tip + vel * delta
		if world.solid.has(Vector2i((nxt / 8.0).floor())) or nxt.distance_to(hand) > float(def.range):
			state = "back"
		else:
			tip = nxt
			for c in get_tree().get_nodes_in_group("creatures"):
				var rr := 7.0
				if c.has_method("hit_radius"):
					rr = c.hit_radius()
				if c.global_position.distance_to(tip) < rr + 3.0:
					c.hurt(float(def.damage) * Game.damage_mult() * randf_range(0.9, 1.1), hand, float(def.knockback))
					world.dust.puff(tip, Vector2.ZERO, Color(0.9, 0.3, 0.3), 4)
					state = "back"
					break
			for sc in world.fish_root.get_children():
				if sc.has_method("hit_segment"):
					sc.hit_segment(tip - vel * delta, tip, float(def.damage))
	else:
		tip = tip.move_toward(hand, REEL * delta)
		if tip.distance_to(hand) < 6.0:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var hand: Vector2 = world.player.global_position + Vector2(world.player.facing * 3.0, 0)
	# the line sags a little between hand and harpoon
	var mid := (hand + tip) / 2.0 + Vector2(0, minf(8.0, hand.distance_to(tip) * 0.06))
	var prev := hand
	for i in range(1, 9):
		var t := i / 8.0
		var q := hand.lerp(mid, t).lerp(mid.lerp(tip, t), t)
		draw_line(prev, q, Color(0.78, 0.68, 0.48, 0.9), 1.0)
		prev = q
	var ang := (tip - hand).angle()
	draw_set_transform(tip, ang + PI / 4.0, Vector2.ONE)
	draw_texture(def.world_tex, -def.world_tex.get_size() / 2.0 - Vector2(-3, 3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
