shader_type canvas_item;
// Cave backdrop (cave_bg.gd): drawn over the natural cave walls, only where the mask says the cell is
// open water with a natural wall behind it, and more the farther it is from solid rock (mask = 0 next
// to rock, 1 four+ blocks away). Stepped to 4 levels so it stays pixel art. Texture: alpha = shape,
// red = tone (far formations grey, near white); empty parts show the void colour.
uniform sampler2D mask : filter_linear, repeat_disable;
uniform vec2 mask_origin = vec2(0.0);
uniform vec2 mask_px = vec2(8.0);
uniform vec4 void_col : source_color = vec4(0.08, 0.06, 0.18, 0.7);
uniform vec4 rock_col : source_color = vec4(0.2, 0.17, 0.38, 0.85);
varying vec2 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec4 tx = texture(TEXTURE, UV);
	vec2 mu = (wpos - mask_origin) / mask_px;
	float m = (mu.x < 0.0 || mu.y < 0.0 || mu.x > 1.0 || mu.y > 1.0) ? 0.0 : texture(mask, mu).r;
	m = floor(m * 4.0 + 0.2) / 4.0;
	vec3 col = void_col.rgb;
	float a = void_col.a;
	if (tx.a > 0.5) {
		col = mix(void_col.rgb, rock_col.rgb, tx.r);
		a = rock_col.a;
	}
	COLOR = vec4(col, a * m * COLOR.a);
}
