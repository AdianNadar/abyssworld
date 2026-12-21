extends Sprite2D
## A swimming ally (minion) from an accessory's `ally`: it circles you and darts at hostile
## creatures near you, biting them (once a second each). Kinds (KINDS):
##   ghost_fish    Ghost Charmer: a translucent, additive ghost fish.
##   dark_grouper  Grouper Egg: a medium dark grouper (art/creatures/dark.py dark_grouper_ally.png),
##                 solid, a little slower, with a longer reach for its big mouth.

var world: Node2D
var dmg := 10.0
var vel := Vector2.ZERO
var t := 0.0
var frames := 1
var target: Node2D = null
var _bite := 0.0
const GUARD := 90.0          # attacks enemies this close to the player
const KINDS := {
	"ghost_fish": {"creature": "ghostfish", "ghost": true, "speed": 150.0, "reach": 9.0, "fps": 8.0},
	"dark_grouper": {"file": "res://assets/creatures/dark_grouper_ally.png", "frames": 4, "ghost": false,
			"speed": 130.0, "reach": 16.0, "fps": 5.0, "puff": Color(0.35, 0.3, 0.45)},
}
var _roam := Vector2(-12, -10)
var _roam_t := 0.0
var _seed := randf() * TAU
var speed := 150.0
var reach := 9.0
var fps := 8.0
var puff := Color(0.85, 1.0, 1.0)


func setup(w: Node2D, damage: float, kind := "ghost_fish") -> void:
	world = w
	dmg = damage
	var k: Dictionary = KINDS.get(kind, KINDS.ghost_fish)
	speed = float(k.speed)
	reach = float(k.reach)
	fps = float(k.fps)
	puff = k.get("puff", puff)
	if k.has("file"):
		texture = load(str(k.file))
		frames = int(k.frames)
		hframes = frames
	else:
		var d: Dictionary = Game.creatures.get(str(k.creature), {})
		if d.has("tex"):
			texture = d.tex
			frames = int(d.get("frames", 1))
			hframes = frames
	position = w.player.global_position + Vector2(-12, -10)
	if k.ghost:
		modulate = Color(0.8, 1.0, 1.0, 0.7)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	z_index = 2


func _hostile(c) -> bool:
	if not is_instance_valid(c):
		return false
	if not c.is_in_group("creatures") or not "def" in c:
		return false
	return str(c.def.get("disposition", "")) == "hostile" or (c.has_method("aggressive") and c.aggressive())


func _physics_process(delta: float) -> void:
	t += delta
	_bite -= delta
	frame = int(t * fps) % maxi(1, frames)
	var p: Vector2 = world.player.global_position
	var focus: Node2D = world.player_focus(GUARD * 2.0)
	if focus and focus != target:
		target = focus                                       # whatever you're hitting, it goes for too
	if target == null or not is_instance_valid(target) or not target.is_in_group("creatures") \
			or target.global_position.distance_to(p) > GUARD * 1.6:
		target = null
		var bd := GUARD
		for c in Game.live_creatures():
			if _hostile(c) and c.global_position.distance_to(p) < bd:
				bd = c.global_position.distance_to(p)
				target = c
		if target == null:                                   # nothing hostile: practise on a Training Dummy
			for c in get_tree().get_nodes_in_group("props"):
				if c.has_method("is_dummy") and c.global_position.distance_to(p) < bd:
					bd = c.global_position.distance_to(p)
					target = c
	_roam_t -= delta
	if _roam_t <= 0.0:                                       # idle: pick a new spot round you now and then
		_roam_t = randf_range(1.2, 3.0)
		_roam = Vector2.from_angle(randf_range(-PI, 0.2) if randf() < 0.75 else randf() * TAU) * randf_range(14.0, 34.0)
	var goal := p + _roam + Vector2(cos(t * 1.7 + _seed) * 5.0, sin(t * 2.3 + _seed) * 4.0)
	if target:
		goal = target.global_position
	var want: Vector2 = (goal - position).limit_length(speed)
	if target == null:
		want += world.ally_push(self, 16.0) * 6.0          # idle only: keep apart (attacking, they may bunch up)
	vel = vel.lerp(want * (3.0 if target else 2.0), 1.0 - exp(-4.0 * delta)).limit_length(speed)
	position += vel * delta
	if absf(vel.x) > 4.0:
		flip_h = vel.x < 0.0
	if target and _bite <= 0.0 and target.global_position.distance_to(position) < reach:
		_bite = 1.0
		target.hurt(dmg, position, 50.0)
		world.dust.puff(position, Vector2.ZERO, puff, 4)
