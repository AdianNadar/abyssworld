extends Node
var f := 0
var dir := "C:/Users/adian_sn4ei98/abyssal/art/out/shots/"
var dol: Node2D
var d0 := Vector2.ZERO
func _near(name_pre: String) -> Node2D:
	for c in get_tree().get_nodes_in_group("creatures"):
		if str(c.def.name).begins_with(name_pre):
			return c
	return null
func _process(_d: float) -> void:
	f += 1
	var w: Node2D = Game.world
	if w == null: return
	if f == 5: w.load_biome("rocky")
	if f == 20:
		var u := _near("urchin_float")
		w.player.position = u.global_position + Vector2(-36, -8)
	if f == 50: get_viewport().get_texture().get_image().save_png(dir + "rkc_urchin2.png")
	if f == 60:
		var u := _near("urchin_")
		w.player.position = u.global_position + Vector2(-30, -16)
	if f == 90: get_viewport().get_texture().get_image().save_png(dir + "rkc_urchin3.png")
	if f == 100:
		var s := _near("seastar")
		w.player.position = s.global_position + Vector2(-34, 0)
	if f == 140: get_viewport().get_texture().get_image().save_png(dir + "rkc_star.png")
	if f == 150:
		w.load_biome("reef")
	if f == 160:
		w._spawn_dolphin_pod()
		dol = _near("dolphin")
		w.player.position = dol.global_position + Vector2(20, -10)
	if f == 175:
		d0 = dol.position
		dol.hurt(5.0, dol.global_position + Vector2(0, -20), 60.0)
	if f == 235:
		print("DOLPHIN moved after hit ", int(d0.distance_to(dol.position)), " vel ", dol.vel.round())
		get_viewport().get_texture().get_image().save_png(dir + "rkc_dolphin.png")
	if f == 240: get_tree().quit()
