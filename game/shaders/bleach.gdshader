shader_type canvas_item;
// Bleached (dead) coral: the coral sprite's shading kept, its colour washed out to bone white.
// COLOR arrives as texture x modulate, so a dimmed (back layer) piece comes out greyer.
uniform float amount = 0.92;

void fragment() {
	vec4 c = COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	vec3 w = mix(vec3(0.50, 0.52, 0.55), vec3(0.97, 0.96, 0.92), smoothstep(0.12, 0.75, l));
	COLOR = vec4(mix(c.rgb, w, amount), c.a);
}
