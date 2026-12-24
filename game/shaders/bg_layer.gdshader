shader_type canvas_item;
// Parallax background layers: gentle water wobble (rows shift by whole pixels, more toward the top
// of the texture so ridges stay planted and kelp tops sway), and atmospheric fog: the layer is
// mixed toward the live water colour by fog_k (far layers more). Tinted silhouettes (haze,
// foreground) use tint_only: the texture's alpha with the tint colour.
uniform vec4 fog : source_color = vec4(0.05, 0.2, 0.35, 1.0);
uniform float fog_k = 0.0;
uniform float wob = 0.0;          // px of sway at the top of the texture
uniform float speed = 0.8;
uniform float tint_only = 0.0;
uniform vec4 tint : source_color = vec4(1.0);

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE;
	float row = floor(UV.y / ps.y);
	float k = pow(1.0 - UV.y, 1.4);
	float off = floor(sin(row * 0.07 + TIME * speed) * wob * k + sin(TIME * speed * 0.6 + row * 0.013) * wob * 0.4 + 0.5);
	vec4 tx = texture(TEXTURE, vec2(UV.x - off * ps.x, UV.y));
	vec4 c = tx * COLOR;
	if (tint_only > 0.5) {
		c = vec4(tint.rgb, tx.a * tint.a * COLOR.a);
	} else {
		c.rgb = mix(c.rgb, fog.rgb, fog_k);
	}
	COLOR = c;
}
