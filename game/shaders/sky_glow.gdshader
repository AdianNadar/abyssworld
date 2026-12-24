shader_type canvas_item;
// Dawn / dusk glow over the ocean backdrop (world._tick_env): the warm colour laid over the water,
// strongest at the top of the screen (like a sky seen through the surface), fading lower down.
uniform vec4 col : source_color = vec4(1.0, 0.5, 0.2, 1.0);
uniform float k_top = 0.0;
uniform float k_bot = 0.0;

void fragment() {
	float k = mix(k_top, k_bot, smoothstep(0.0, 1.0, UV.y));
	COLOR = vec4(col.rgb, k);
}
