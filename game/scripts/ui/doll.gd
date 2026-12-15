extends Control
## The mermaid on the equipment panel. Drop armour or an accessory onto her to equip it;
## worn gear is not drawn on her (it lives in the slots around her).

const K := 3.0
var frames: Texture2D
var _t := 0.0


func _ready() -> void:
	frames = load("res://assets/characters/mer_idle.png")
	material = Game.look_material()
	Game.look_changed.connect(func(): Game.set_look(material, Game.look))
	custom_minimum_size = Vector2(32, 32) * K
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.06, 0.13, 0.7))
	var fr := int(_t * 7.0) % 8
	draw_texture_rect_region(frames, Rect2(Vector2.ZERO, size), Rect2(fr * 32, 0, 32, 32))


func _can_drop_data(_p: Vector2, data) -> bool:
	if not (data is Dictionary and data.has("ref")):
		return false
	var s = Game.get_slot(data.ref)
	return s != null and Game.items[s.id].type in ["armor", "accessory", "mount", "hook"]


func _drop_data(_p: Vector2, data) -> void:
	var d: Dictionary = Game.items[Game.get_slot(data.ref).id]
	Game.move(data.ref, {"kind": "equip", "key": get_parent().get_parent().equip_key(d)})
