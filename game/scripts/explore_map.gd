extends Node
## Fog-of-war map: one pixel per tile, revealed around the player as they swim
## (Terraria-style). `texture` feeds the minimap and the full map (M).

const REVEAL_R := 15
const UNSEEN := Color(0.02, 0.03, 0.06, 1.0)
const MAP_COL := [Color8(232, 214, 168), Color8(150, 112, 192), Color8(64, 104, 140),
	Color8(48, 56, 92), Color8(168, 126, 80), Color8(230, 166, 60), Color8(70, 110, 60), Color8(176, 96, 56), Color8(170, 130, 96),
	Color8(196, 226, 246), Color8(96, 146, 206), Color8(150, 168, 186), Color8(84, 98, 118),
	Color8(164, 154, 134), Color8(76, 80, 88), Color8(96, 78, 62), Color8(120, 104, 86), Color8(70, 58, 50),
	Color8(52, 48, 58), Color8(255, 110, 40), Color8(180, 220, 236), Color8(214, 140, 84), Color8(226, 222, 212),
	Color8(100, 160, 64), Color8(56, 66, 84), Color8(236, 190, 70), Color8(210, 200, 172),
	Color8(124, 146, 176), Color8(80, 104, 74), Color8(160, 110, 196), Color8(92, 96, 108), Color8(214, 174, 120),
	Color8(58, 52, 78), Color8(104, 62, 76), Color8(240, 196, 64), Color8(150, 166, 182)]
const WALL_COL := Color8(22, 34, 60)

var world: Node2D
var img: Image
var texture: ImageTexture
var seen := PackedByteArray()
var _t := 0.0
var _dirty := false


func setup(w: Node2D) -> void:
	world = w
	img = Image.create(w.W, w.H, false, Image.FORMAT_RGBA8)
	img.fill(UNSEEN)
	seen.resize(w.W * w.H)
	seen.fill(0)
	texture = ImageTexture.create_from_image(img)
	_reveal(true)


func colour(p: Vector2i) -> Color:
	var n := float(absi((p.x * 73856093) ^ (p.y * 19349663)) % 7) / 7.0 - 0.5     # texture grain
	if world.solid.has(p):
		var c: Color = MAP_COL[int(world.solid[p])]
		if not world.solid.has(p + Vector2i.UP):
			c = c.lightened(0.18)                                              # surface edge
		return c.darkened(0.08 + n * 0.1)
	if world.objects.has(p):
		return Color8(140, 255, 220)
	if world.wall.has(p):
		return WALL_COL.lightened(n * 0.08)
	var t := clampf(float(p.y) / world.H, 0.0, 1.0)
	return Color8(36, 104, 150).lerp(Color8(6, 18, 40), pow(t, 0.8))


func cell_changed(p: Vector2i) -> void:
	if world != null and world._built:
		world.edited[p] = true                   # saved with the world
	if img and world.in_world(p) and seen[p.y * world.W + p.x]:
		img.set_pixelv(p, colour(p))
		_dirty = true


## A saved world's explored map (world.save_state "map", zstd-compressed `seen`).
func load_seen(data: PackedByteArray, n: int) -> void:
	if n != world.W * world.H:
		return
	var s := data.decompress(n, FileAccess.COMPRESSION_ZSTD)
	if s.size() != n:
		return
	seen = s
	var i := s.find(1)
	while i >= 0:
		img.set_pixel(i % world.W, i / world.W, colour(Vector2i(i % world.W, i / world.W)))
		i = s.find(1, i + 1)
	texture.update(img)


func _process(delta: float) -> void:
	if world == null:
		return
	_t += delta
	if _t > 0.15:
		_t = 0.0
		_reveal(false)
	if _dirty:
		texture.update(img)
		_dirty = false


func _reveal(_force: bool) -> void:
	var c: Vector2i = Vector2i((world.player.global_position / world.TILE).floor())
	for y in range(c.y - REVEAL_R, c.y + REVEAL_R + 1):
		for x in range(c.x - REVEAL_R, c.x + REVEAL_R + 1):
			if x < 0 or y < 0 or x >= world.W or y >= world.H:
				continue
			var i: int = y * world.W + x
			if seen[i]:
				continue
			if (x - c.x) * (x - c.x) + (y - c.y) * (y - c.y) > REVEAL_R * REVEAL_R:
				continue
			seen[i] = 1
			img.set_pixel(x, y, colour(Vector2i(x, y)))
			_dirty = true
