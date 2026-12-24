shader_type canvas_item;
render_mode blend_mul;
// Depth colour gradient (world.gd _depth_rect, z 145, under the lightmap): multiplies the scene toward
// the water's own hue the deeper it is (red fades first), white at the sea surface, `deep` at the
// seabed line (sea_px) and below.
uniform vec2 cam = vec2(0.0);
uniform vec2 view_px = vec2(320.0, 180.0);
uniform float sea_px = 560.0;
uniform vec4 deep : source_color = vec4(0.85, 0.94, 1.0, 1.0);

void fragment() {
	float y = UV.y * view_px.y + cam.y;
	float k = clamp(y / sea_px, 0.0, 1.0);
	k = floor(k * 12.0) / 12.0;
	COLOR = vec4(mix(vec3(1.0), deep.rgb, k), 1.0);
}
