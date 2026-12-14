shader_type canvas_item;
// Character looks: swaps each source colour (a slot's default ramp) for the chosen ramp's
// colour at the same index. Colours that match nothing are left alone (eyes, belt, outline).
uniform int count = 0;
uniform vec3 src[32];
uniform vec3 dst[32];
varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	for (int i = 0; i < 32; i++) {
		if (i >= count) {
			break;
		}
		if (distance(c.rgb, src[i]) < 0.006) {
			c.rgb = dst[i];
			break;
		}
	}
	COLOR = c * tint;
}
