extends Node2D
## Colossus's Helm: while you dash, eight green shell plates lock round you in a ring
## (turtle_ward.png, art/items/colossus_items.py; the helm's dash_guard takes that share off every
## hit during a dash, in Game.damage).

var player: Node2D
var _a := 0.0
var _t := 0.0
static var _tex: Texture2D = null


func setup(p: Node2D) -> void:
	player = p
	z_index = 7
	if _tex == null:
		_tex = load("res://assets/items/turtle_ward.png")


func _process(delta: float) -> void:
	_t += delta
	_a = move_toward(_a, 1.0 if Game.dashing else 0.0, delta * 10.0)
	queue_redraw()


func _draw() -> void:
	if _a <= 0.0:
		return
	var c: Vector2 = (player.global_position - global_position).round()
	var S := 34.0
	var f := int(_t * 10.0) % 2
	draw_texture_rect_region(_tex, Rect2(c - Vector2(S, S) / 2.0, Vector2(S, S)), Rect2(f * S, 0, S, S), Color(1, 1, 1, _a))
