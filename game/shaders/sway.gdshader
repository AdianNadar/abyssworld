shader_type canvas_item;
// Plants/coral sway: shears the sprite, top moves most. Phase from world x so neighbours differ.
uniform float amp = 1.0;
uniform float speed = 1.3;
void vertex() {
	vec2 world = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	VERTEX.x += sin(TIME * speed + world.x * 0.07) * amp * (1.0 - UV.y);
}
