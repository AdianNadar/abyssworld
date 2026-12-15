extends Node2D
## The Sundial (Monument, item `sundial`): made by world.place_object as a child of the placed
## column sprite (top-left at 0,0). It draws the dial's hand from assets/items/sundial_hand.png
## (12 frames, frame i = hour 2i: noon straight up, midnight straight down) and the glows:
##   * the moon on the crest glows softly through the night (Game.night_k),
##   * the sun on the plinth glows by day; at noon (Game.is_noon, 12-1 PM) it pulses bright and
##     lights the water round it.
## world._tick_sundials sets Game.near_sundial when you are within 10 tiles (the HUD clock).

const SUN_AT := Vector2(9, 28)
const MOON_AT := Vector2(9, 6)
var world: Node2D
var hand: Sprite2D
var sun: Sprite2D
var moon: Sprite2D
var sun_light: PointLight2D
var moon_light: PointLight2D
var _t := 0.0


func setup(w: Node2D) -> void:
	world = w
	moon = _glow("res://assets/items/sundial_moon.png")
	sun = _glow("res://assets/items/sundial_sun.png")
	hand = Sprite2D.new()
	hand.texture = load("res://assets/items/sundial_hand.png")
	hand.hframes = 12
	hand.centered = false
	add_child(hand)
	sun_light = _light(SUN_AT, Color(1.0, 0.82, 0.45))
	moon_light = _light(MOON_AT, Color(0.6, 0.75, 1.0))
	_update()


func _glow(path: String) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = load(path)
	g.centered = false
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	g.material = m
	add_child(g)
	return g


func _light(at: Vector2, col: Color) -> PointLight2D:
	var l := PointLight2D.new()
	l.texture = world._light_tex
	l.position = at
	l.color = col
	l.texture_scale = 0.35
	l.energy = 0.0
	add_child(l)
	return l


func _process(delta: float) -> void:
	_t += delta
	_update()


func _update() -> void:
	var hour := fmod(Game.world_minutes, 1440.0) / 60.0
	hand.frame = int(floor(hour / 2.0)) % 12
	var nk := Game.night_k()
	moon.modulate.a = 0.15 + 0.7 * nk + 0.1 * sin(_t * 1.3) * nk
	moon_light.energy = 0.45 * nk
	if Game.is_noon():                                  # noon: the sun pulses and glows
		var p := 0.5 + 0.5 * sin(_t * 4.0)
		sun.modulate.a = 0.65 + 0.35 * p
		sun.scale = Vector2.ONE
		sun_light.energy = 0.9 + 0.9 * p
		sun_light.texture_scale = 0.6 + 0.25 * p
	else:
		sun.modulate.a = 0.35 * (1.0 - nk)
		sun_light.energy = 0.25 * (1.0 - nk)
		sun_light.texture_scale = 0.35
