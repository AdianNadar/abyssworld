extends Node2D
## Magma charge (grows at superhot vents) or a placed Charged Crystal.
## Hit it and it starts to fizz: 3 s later it explodes (9 tiles across), hurting every
## creature and the player in the blast. A vent's charge leaves a Charged Crystal behind;
## a placed crystal is used up.

const FUSE := 3.0
const RADIUS := 36.0          # 9 tile blast diameter
const DAMAGE := 40.0

var world: Node2D
var natural := true
var id := "charged_crystal"       # or "dynamite" / "packed_dynamite" (item blast_tiles): lit by right-click, blows up blocks
var fuse := -1.0
var sprite: Sprite2D
var glow: Sprite2D
var light: PointLight2D
var _t := 0.0


func setup(w: Node2D, from_vent: bool, item_id := "charged_crystal") -> void:
	world = w
	natural = from_vent
	id = item_id
	_t = randf() * 10.0
	var tex: Texture2D = load("res://assets/decor/magma_charge.png" if natural else "res://assets/items/%s.png" % id)
	sprite = Sprite2D.new()
	sprite.texture = tex
	sprite.offset = Vector2(0, -tex.get_height() / 2.0 + 1.0)      # stands on its cell's floor
	add_child(sprite)
	var gp: String = tex.resource_path.replace(".png", "_glow.png")
	if ResourceLoader.exists(gp):
		glow = Sprite2D.new()
		glow.texture = load(gp)
		glow.offset = sprite.offset
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		glow.material = m
		add_child(glow)
	light = PointLight2D.new()
	light.texture = w._light_tex
	light.texture_scale = 0.5
	light.color = Color(1.0, 0.55, 0.2)
	light.energy = 0.9
	if manual():
		light.texture_scale = 0.25
	light.position = Vector2(0, -5)
	add_child(light)
	w.charges.append(self)


## Dynamite-style charges (the item has blast_tiles): lit by hand, blast and damage from the item.
func manual() -> bool:
	return Game.items.has(id) and Game.items[id].has("blast_tiles")


func centre() -> Vector2:
	return global_position + Vector2(0, -7)


func hit() -> void:
	if fuse >= 0.0:
		return
	fuse = FUSE
	world.dust.puff(centre(), Vector2(0, -6), Color(1, 0.6, 0.2), 4)


func _process(delta: float) -> void:
	_t += delta
	var pulse := 0.5 + 0.5 * sin(_t * 2.2)
	if fuse >= 0.0:
		fuse -= delta
		var rate := lerpf(6.0, 26.0, 1.0 - fuse / FUSE)     # flickers faster as it is about to go
		pulse = 0.5 + 0.5 * sin(_t * rate)
		sprite.modulate = Color(1, 1, 1).lerp(Color(2.0, 1.6, 1.2), pulse)
		sprite.position.x = roundf(randf_range(-1.0, 1.0) * (1.0 - fuse / FUSE))
		if fuse <= 0.0:
			_explode()
			return
	if glow:
		glow.modulate.a = 0.55 + 0.45 * pulse
	light.energy = 0.7 + 0.5 * pulse + (0.8 if fuse >= 0.0 else 0.0) * pulse


func _explode() -> void:
	var c := centre()
	if manual():
		var d: Dictionary = Game.items[id]
		world.explode(c, float(d.blast_tiles) * 8.0 + 4.0, float(d.damage), false, float(d.blast_tiles))
		world.charges.erase(self)
		queue_free()
		return
	world.explode(c, RADIUS, DAMAGE, false)
	if natural:
		world.spawn_drop(c, "charged_crystal", 1)
	world.charges.erase(self)
	queue_free()
