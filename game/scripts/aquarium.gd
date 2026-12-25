extends "res://scripts/paradise.gd"
## Fish test world (`--start=aquarium`, aquarium_test.bat): the Beginner Reef test world with the seabed
## levelled round spawn and a row of every tank size already placed and stocked, plus the fishing kit
## (both nets, spare tanks, glass, Kiln, Fish Food, Sunken Bells). Nothing is saved.

const HALF_W := 70                        # levelled tiles each side of spawn

## [tank id, x offset from spawn (bottom-left cell), residents]
const ROW := [
	["fishbowl", -40, ["tang", "blenny"]],
	["tank_small", -32, ["pacific_seahorse", "bigbelly_seahorse", "blenny"]],
	["tank_medium", -22, ["puffer_spotted", "tang", "tang", "tang", "crab_red_m"]],
	["tank_large", 8, ["lionfish", "spikefin", "seabass", "leafy_seadragon", "scorpionfish", "rock_crab_hermit"]],
	["tank_large", 28, ["sea_turtle", "whitetip", "mosaic_star_glow"]],
	["tank_medium", 48, ["port_jackson", "moray"]],
]


func build(world) -> void:
	w = world
	M = w.get_script().get_script_constant_map()["Mat"]
	NAT = int(w.NAT)
	var bx: int = w.W / 2 - 6
	G = int(w.surface[bx])
	_flatten(bx - HALF_W, bx + HALF_W)
	w._paint()
	w.player.position = Vector2((bx + 2) * w.TILE + 4, (G - 3) * w.TILE)
	w.player.velocity = Vector2.ZERO
	for r in ROW:
		var at := Vector2i(bx + int(r[1]), G - 1)
		if not w.place_object(at, str(r[0]), true):
			push_warning("aquarium: no room for %s" % r[0])
			continue
		var t: Dictionary = w.tanks.tanks.back()
		var inner := Rect2((Vector2(t.o) + Vector2(1.5, 1.5)) * w.TILE, (Vector2(int(t.w), int(t.h)) - Vector2(3, 3)) * w.TILE)
		var i := 0
		for name in r[2]:
			if not Game.creatures.has(name) or not Game.creatures[name].has("speed") and Game.creatures[name].get("ai", "") != "moray":
				continue
			var p := inner.position + Vector2(inner.size.x * (i + 0.5) / float(r[2].size()), inner.size.y * 0.5)
			var c: Node2D = w.spawn_creature(Game.creatures[name], p)
			if c:
				w.tanks._tank_in(t, c, true)
			i += 1
	for x in [bx - 46, bx - 4, bx + 4, bx + 46]:
		lantern_post(x, 4, "titanium_torch" if Game.items.has("titanium_torch") else "glow_lantern")
	obj(bx - 8, G - 1, "kiln")
	w._follow_camera()
	Game.popup.emit(w.player.global_position + Vector2(0, -24), "Welcome to the Aquarium", Color(0.7, 0.95, 1.0))


func _flatten(x0: int, x1: int) -> void:
	for x in range(x0, x1 + 1):
		for y in range(G - 30, G):
			var c := _c(x, y)
			air(x, y)
			w.wall.erase(c)
			w.ropes.erase(c)
			if w.rubble.has(c):
				if is_instance_valid(w.rubble[c]):
					w.rubble[c].queue_free()
				w.rubble.erase(c)
		for y in range(G, G + 4):
			blk(x, y, M.SAND)
		w.surface[x] = G
	for c in w.objects.keys():
		if c.x >= x0 and c.x <= x1 and c.y >= G - 30 and c.y < G:
			w.remove_object(c)
	for k in w.kelps.duplicate():
		var kx: float = k.position.x / w.TILE
		if kx >= x0 - 1 and kx <= x1 + 1:
			w.kelps.erase(k)
			k.queue_free()
	for c in w.deco.keys():
		if c.x >= x0 and c.x <= x1 and c.y < G:
			w._free_deco(c)
