extends Node2D
## A hit target for part of The Dead Swarm: the attack-2 blob. Weapons find it in the
## "creatures" group; its hits go to the boss (dead_swarm.gd `blob_hurt`), never to its health.

var boss: Node2D
var def: Dictionary


func setup(b: Node2D) -> void:
	boss = b
	def = b.def
	add_to_group("creatures")


func hit_test(a: Vector2, b: Vector2) -> bool:
	return Geometry2D.get_closest_point_to_segment(global_position, a, b).distance_to(global_position) < boss._blob_r()


func hit_radius() -> float:
	return boss._blob_r()


func hurt(amount: float, from: Vector2, knock: float) -> bool:
	boss.blob_hurt(amount * Game.undead_k(boss), from, knock)   # Bone armour vs the undead
	return false
