extends Node2D
## Tile lightmap: replaces every PointLight2D in the world with one overlay pass.
##
## Lights are still made as PointLight2D nodes by every script (so nothing else changes), but
## each one that enters the world is taken out of the renderer (editor_only: Godot never lists it,
## so hundreds of lights cost the GPU nothing) and registered here. Each frame the lights near the view are stamped as additive soft
## sprites into a tiny SubViewport (PX pixels per tile) whose background is the ambient colour;
## the 8-bit target clamps at 1.0, so overlapping lights can never go brighter than full light.
## That texture is laid over the world with a multiply blend at Z. Glows that ignored lighting
## before (unshaded materials) are lifted above the overlay so they keep glowing.

const PX := 2                 # lightmap pixels per tile
const MARGIN := 6             # tiles of slack round the view (lights just off screen still reach in)
const Z := 150                # overlay z (hitbox overlay sits at 200)
const LIGHT_K := 0.8          # every light a little dimmer than the old additive lights
const MAX_ON := {"all": 96, "fewer": 40}   # light budget: the nearest N lights in the view are drawn

var world: Node2D
var ambient := Color(1, 1, 1)
var _lights: Array = []        # registered PointLight2D
var _pool: Array = []          # Sprite2D stamps in the viewport
var _vp: SubViewport
var _bg: ColorRect
var _overlay: Sprite2D
var _add: CanvasItemMaterial
var drawn := 0                 # lights stamped last frame (crash breadcrumbs)
# Only lights near the view are checked each frame: `_near` is rebuilt from every light every
# RESCAN frames, or as soon as the view moves NEAR_PAD / 2 from where it was built (perf: the
# world has thousands of decor glows and checking them all every frame cost ~4.5 ms on a PC).
const RESCAN := 15
const NEAR_PAD := 320.0        # px round the lit area; moving lights get this long to come into range
var _near: Array = []
var _near_c := Vector2(INF, INF)
var _rescan := 0


func setup(w: Node2D) -> void:
	world = w
	_vp = SubViewport.new()
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
	_vp.size = Vector2i(64, 64)
	add_child(_vp)
	_bg = ColorRect.new()
	_bg.size = Vector2(4096, 4096)
	_vp.add_child(_bg)
	_add = CanvasItemMaterial.new()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_overlay = Sprite2D.new()
	_overlay.centered = false
	_overlay.texture = _vp.get_texture()
	_overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var mul := CanvasItemMaterial.new()
	mul.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	mul.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_overlay.material = mul
	_overlay.z_as_relative = false
	_overlay.z_index = Z
	_overlay.scale = Vector2.ONE * (float(world.TILE) / PX)
	add_child(_overlay)
	get_tree().node_added.connect(_on_node_added)
	for n in world.find_children("*", "", true, false):   # anything made before setup
		_on_node_added(n)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)


func _on_node_added(n: Node) -> void:
	if not is_instance_valid(world) or not world.is_ancestor_of(n) or is_ancestor_of(n):
		return
	if n is PointLight2D:
		if n.has_meta("lm"):
			return                          # moved (world region grouping): already registered
		n.set_meta("lm", true)
		_near.append(n)                     # a flash made this frame shows this frame
		n.editor_only = true                # out of the renderer entirely (not just muted): the lightmap draws it
		n.range_item_cull_mask = 0
		_lights.append(n)
	elif n is CanvasItem:
		_unshade.call_deferred(n)           # materials are often set right after add_child


## Unshaded glows (additive light sprites) stay bright: lift them over the overlay.
func _unshade(n) -> void:
	if not is_instance_valid(n):
		return
	var m = n.material
	if m is CanvasItemMaterial and m.light_mode == CanvasItemMaterial.LIGHT_MODE_UNSHADED:
		n.z_as_relative = false
		n.z_index = Z + 1


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var inv := vp.get_canvas_transform().affine_inverse()
	var view := inv * vp.get_visible_rect()
	var T: int = world.TILE
	var o := Vector2i(floori(view.position.x / T) - MARGIN, floori(view.position.y / T) - MARGIN)
	var sz := Vector2i(ceili(view.size.x / T) + MARGIN * 2 + 1, ceili(view.size.y / T) + MARGIN * 2 + 1) * PX
	if _vp.size != sz:
		_vp.size = sz
	_bg.color = ambient
	_overlay.position = Vector2(o) * T
	var origin := Vector2(o) * T
	var k := float(PX) / T
	var area := Rect2(origin, Vector2(sz) / k)
	# the short list of lights near the view
	_rescan -= 1
	if _rescan <= 0 or area.get_center().distance_to(_near_c) > NEAR_PAD * 0.5:
		_rescan = RESCAN
		_near_c = area.get_center()
		var wide := area.grow(NEAR_PAD + 256.0)
		_near.clear()
		var q := 0
		while q < _lights.size():
			var l = _lights[q]
			if not is_instance_valid(l):
				_lights[q] = _lights[_lights.size() - 1]
				_lights.pop_back()
				continue
			q += 1
			if wide.has_point(l.global_position):
				_near.append(l)
	# gather the lights that can reach the view
	var live: Array = []
	for l in _near:
		if not is_instance_valid(l):
			continue
		if not l.enabled or l.energy <= 0.0 or l.texture == null or not l.is_visible_in_tree():
			continue
		var gs: Vector2 = l.global_transform.get_scale()
		var r: float = l.texture.get_width() * 0.5 * l.texture_scale * absf(gs.x)
		var p: Vector2 = l.global_position + l.offset
		if p.x + r < area.position.x or p.x - r > area.end.x or p.y + r < area.position.y or p.y - r > area.end.y:
			continue
		live.append([p, r, l])
	var budget: int = MAX_ON.get(str(Touch.cfg.get("lights", "all")), 96)
	if live.size() > budget:                   # light budget: keep the nearest
		var c := view.get_center()
		live.sort_custom(func(a, b): return a[0].distance_squared_to(c) < b[0].distance_squared_to(c))
		live.resize(budget)
	while _pool.size() < live.size():
		var s := Sprite2D.new()
		s.material = _add
		_vp.add_child(s)
		_pool.append(s)
	for j in _pool.size():
		var s: Sprite2D = _pool[j]
		if j >= live.size():
			s.visible = false
			continue
		var e: Array = live[j]
		var l = e[2]
		s.visible = true
		s.texture = l.texture
		s.position = (e[0] - origin) * k
		s.scale = Vector2.ONE * (l.texture_scale * absf(l.global_transform.get_scale().x) * k)
		var col: Color = l.color
		var en: float = l.energy * LIGHT_K
		var lp = l.get_parent()
		if lp is CanvasItem and lp.modulate.a < 1.0:
			en *= lp.modulate.a                    # a creature fading in / out: its light fades with it
		s.modulate = Color(col.r * en, col.g * en, col.b * en, 1.0)
	drawn = live.size()


func light_count() -> int:
	return _lights.size()
