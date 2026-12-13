shader_type canvas_item;
render_mode blend_add, unshaded;
// Glowmask overlay: same sway as sway.gdshader, additive + gentle pulse.
uniform float amp = 1.0;
uniform float speed = 1.3;
varying float wx;
void vertex() {
	wx = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).x;
	VERTEX.x += sin(TIME * speed + wx * 0.07) * amp * (1.0 - UV.y);
}
void fragment() {
	COLOR = texture(TEXTURE, UV) * (0.75 + 0.25 * sin(TIME * 2.0 + wx * 0.13));
}
