class_name HDTexture
extends Texture2D
## HD art (test): wraps a 2x texture from res://assets_hd/ so it reports the classic 1x size
## and draws into 1x-sized rects. Sprites, frames, regions, offsets and hit boxes keep working
## in world units; the GPU just gets twice the pixels. Made by Game.tex(); off with --nohd.

var inner: Texture2D
var k := 2.0


func _get_width() -> int:
	return int(inner.get_width() / k)


func _get_height() -> int:
	return int(inner.get_height() / k)


func _has_alpha() -> bool:
	return true


func _is_pixel_opaque(x: int, y: int) -> bool:
	return true


func _draw(to_canvas_item: RID, pos: Vector2, modulate: Color, transpose: bool) -> void:
	inner.draw_rect(to_canvas_item, Rect2(pos, get_size()), false, modulate, transpose)


func _draw_rect(to_canvas_item: RID, rect: Rect2, tile: bool, modulate: Color, transpose: bool) -> void:
	inner.draw_rect(to_canvas_item, rect, tile, modulate, transpose)


func _draw_rect_region(to_canvas_item: RID, rect: Rect2, src_rect: Rect2, modulate: Color, transpose: bool,
		clip_uv: bool) -> void:
	inner.draw_rect_region(to_canvas_item, rect, Rect2(src_rect.position * k, src_rect.size * k), modulate,
			transpose, clip_uv)


## The 1x-sized image (nearest downscale), for code that reads pixels (break fragments).
func image_1x() -> Image:
	var img := inner.get_image()
	if img == null:
		return null
	if img.is_compressed():
		img.decompress()
	img.resize(get_width(), get_height(), Image.INTERPOLATE_NEAREST)
	return img
