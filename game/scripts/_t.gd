extends Node

const OUT := "C:/Users/adian_sn4ei98/AppData/Local/Temp/claude/s/937369403479/scratchpad/shots/"
var w = null
var hud = null
var spot := Vector2.ZERO


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png(OUT + name + ".png")
	print("SHOT ", name)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
		hud.set_paused(false)
		w.player.global_position = spot
		w.player.velocity = Vector2.ZERO


func _sel(id: String) -> void:
	for i in Game.INV_SIZE:
		if Game.inv[i] != null and Game.inv[i].id == id:
			var j = Game.inv[0]
			Game.inv[0] = Game.inv[i]
			Game.inv[i] = j
			Game.select(0)
			return


func _ready() -> void:
	await get_tree().create_timer(3.0).timeout
	w = Game.world
	hud = get_node("/root/GameRoot/HUD/Root")
	spot = w.player.global_position + Vector2(0, -24)
	var it = w.get_node_or_null("Interact")
	print("interact ", it, " harpoon dmg ", Game.items["harpoon"].damage, " lance ", Game.items["crab_lance"].range, " ", Game.items["crab_lance"].cooldown)
	_sel("crab_lance")
	await _frames(10)
	it.debug_use = true
	await _frames(8)
	await _shot("l_thrust")
	it.debug_use = false
	await _frames(150)
	_sel("sand_launcher")
	print("sand ", Game.count_item("sand"))
	await _frames(5)
	it.debug_use = true
	await _frames(3)
	await _shot("s_fire")
	it.debug_use = false
	await _frames(5)
	await _shot("s_fly")
	print("sand after ", Game.count_item("sand"))
	it.debug_use = false
	await _frames(30)
	get_tree().quit()
