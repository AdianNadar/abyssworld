extends Control
## The mermaid on the equipment panel. Drop armour or an accessory onto her to equip it;
## equipped pieces are drawn over the figure.

const K := 3.0
var frames: Texture2D
var _t := 0.0
# where each piece sits on the 32x32 idle frame (centre, in frame pixels)
const SPOT := {"head": Vector2(15, 5), "body": Vector2(15, 13), "legs": Vector2(15, 24),
	"acc1": Vector2(9, 14), "acc2": Vector2(22, 26)}


func _ready() -> void:
	frames = load("res://assets/characters/mer_idle.png")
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
	for k in SPOT:
		var s = Game.equip[k]
		if s == null:
			continue
		var tex: Texture2D = Game.items[s.id].tex
		var sz := tex.get_size() * 2.0
		draw_texture_rect(tex, Rect2((SPOT[k] * K - sz / 2.0).round(), sz), false)


func _can_drop_data(_p: Vector2, data) -> bool:
	if not (data is Dictionary and data.has("ref")):
		return false
	var s = Game.get_slot(data.ref)
	return s != null and Game.items[s.id].type in ["armor", "accessory"]


func _drop_data(_p: Vector2, data) -> void:
	var d: Dictionary = Game.items[Game.get_slot(data.ref).id]
	var key: String
	if d.type == "armor":
		key = d.slot
	else:
		key = "acc1" if Game.equip.acc1 == null else ("acc2" if Game.equip.acc2 == null else "acc1")
	Game.move(data.ref, {"kind": "equip", "key": key})
