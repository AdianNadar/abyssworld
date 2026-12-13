shader_type canvas_item;
render_mode blend_add;
// Screen-space sun shafts: 9 slanted beams that drift, flicker, break into travelling
// gaps (scattering) and shift slightly with the camera. Output is quantised to steps
// so it stays pixel-art at 320x180.
uniform float fade = 1.0;
uniform float cam_x = 0.0;
uniform vec3 tint = vec3(0.55, 0.85, 1.0);
uniform float strength = 0.55;

float h(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	float t = TIME;
	float a = 0.0;
	for (int i = 0; i < 9; i++) {
		float fi = float(i) + 1.0;
		float slope = 0.18 + 0.2 * h(fi * 3.1);
		float x0 = h(fi * 1.3) + t * (0.003 + 0.008 * h(fi * 7.7)) + sin(t * 0.21 + fi) * 0.025
				- cam_x * (0.00003 + 0.00006 * h(fi));
		float x = uv.x - x0 - uv.y * slope;
		x -= floor(x + 0.5);
		float w = 0.006 + 0.03 * h(fi * 5.3);
		float flick = 0.45 + 0.55 * sin(t * (0.25 + 0.5 * h(fi * 9.1)) + fi * 2.3);
		float b = smoothstep(w, 0.0, abs(x));
		b *= 0.55 + 0.45 * sin(uv.y * (7.0 + 9.0 * h(fi)) - t * (0.5 + h(fi * 2.0)) + fi);
		a += b * max(flick, 0.0) * (0.35 + 0.65 * h(fi * 4.4));
	}
	float fall = pow(1.0 - uv.y, 1.3);
	float haze = 0.22 * pow(1.0 - uv.y, 2.6);
	float v = (a * 0.6 * fall + haze) * fade * strength;
	v = floor(v * 28.0) / 28.0;
	COLOR = vec4(tint * v, 1.0);
}
