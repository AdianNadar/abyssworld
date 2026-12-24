shader_type canvas_item;
render_mode blend_add;
// Screen-space sun shafts: 9 slanted beams that drift, flicker, break into travelling
// gaps (scattering) and shift slightly with the camera. Output is quantised to steps
// so it stays pixel-art.
//  occl   : 1-row strip, per screen column the screen-v of the first solid block from the top
//           (world ambience.top_row). A pixel only gets light if nothing is above it along the
//           beam's slant, so shafts stop at overhangs, arches and roofs.
//  motes  : marine-snow specks that only show where a beam passes (world-anchored via cam).
//  shimmer: wavy bright bands just under the sea surface (top_v = screen v of the world top).
//  front  : the world-space pass in front of the play field (no haze / shimmer, weaker).
uniform float fade = 1.0;
uniform float cam_x = 0.0;
uniform vec3 tint = vec3(0.55, 0.85, 1.0);
uniform float strength = 0.55;
uniform sampler2D occl : filter_nearest, repeat_disable;
uniform float use_occl = 0.0;
uniform vec2 cam = vec2(0.0);          // world px of the view's top-left corner
uniform vec2 view_px = vec2(320.0, 180.0);
uniform float motes = 1.0;
uniform float shimmer = 0.0;
uniform float top_v = -1.0;
uniform float front = 0.0;
uniform float fall_px = 1000.0;
uniform float ripples = 0.0;           // light ripples from the waves above, drifting through the open water         // beams fade with world depth (px below the sea surface), not screen height

float h(float n) { return fract(sin(n) * 43758.5453); }

float lit(vec2 uv) {
	if (use_occl < 0.5) return 1.0;
	float o = texture(occl, vec2(uv.x, 0.5)).r;
	float x1 = uv.x - max(uv.y - o, 0.0) * 0.28;
	float o1 = texture(occl, vec2(clamp(x1, 0.0, 1.0), 0.5)).r;
	float o2 = min(o, o1);
	return smoothstep(o2 + 0.004, o2 - 0.012, uv.y);
}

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
		float w = 0.009 + 0.038 * h(fi * 5.3);
		float flick = 0.45 + 0.55 * sin(t * (0.25 + 0.5 * h(fi * 9.1)) + fi * 2.3);
		float b = smoothstep(w, 0.0, abs(x));
		b *= 0.55 + 0.45 * sin(uv.y * (7.0 + 9.0 * h(fi)) - t * (0.5 + h(fi * 2.0)) + fi);
		a += b * max(flick, 0.0) * (0.35 + 0.65 * h(fi * 4.4));
	}
	float L = lit(uv);
	float wy = max(uv.y * view_px.y + cam.y, 0.0);
	float fall = exp(-wy / fall_px);
	float haze = (1.0 - front) * 0.22 * pow(1.0 - uv.y, 2.6);
	float v = (a * 0.6 * fall * L + haze) * fade * strength;
	// marine snow caught in the light: 1 px specks on a drifting world-anchored grid
	vec2 p = floor(uv * view_px + cam);
	vec2 drift = vec2(t * 2.5, t * 4.0);
	vec2 q = floor((p + floor(drift)) / 7.0);
	float r = h(q.x * 17.13 + q.y * 131.7);
	vec2 spot = floor(vec2(h(r * 91.0), h(r * 47.0)) * 6.0);
	float mote = (r > 0.82 && mod(p + floor(drift), 7.0) == spot) ? 1.0 : 0.0;
	mote *= 0.5 + 0.5 * sin(t * 2.0 + r * 40.0);
	v += mote * motes * min(a, 1.2) * 1.4 * fall * L * fade * strength;
	// light ripples: the waves overhead focus sunlight into a slow, wavering net of bright lines
	if (ripples > 0.0) {
		vec2 rp = p * vec2(1.0, 1.6);
		float n1 = sin(rp.x * 0.045 + t * 0.55 + 2.2 * sin(rp.y * 0.031 + t * 0.35));
		float n2 = sin(rp.x * 0.031 - t * 0.42 + 2.6 * sin(rp.y * 0.043 - t * 0.5 + 1.7));
		float net = smoothstep(0.86, 0.98, 1.0 - abs(n1 * n2));
		v += net * ripples * fall * fall * L * fade * (0.6 + 0.4 * a);
	}
	// surface shimmer: wavy bands of light under the sea surface, reaching far down near the top
	if (shimmer > 0.0 && top_v > -2.0) {
		float d = (uv.y - top_v) * view_px.y;          // px below the surface
		if (d >= 0.0 && d < 260.0) {
			float wv = sin(p.x * 0.11 + t * 1.8 + 2.0 * sin(p.x * 0.031 - t * 0.7)) + sin(p.x * 0.27 - t * 2.6);
			float band = step(1.15, wv) * step(mod(d + floor(sin(p.x * 0.05 + t) * 3.0), 9.0), 1.0);
			float edge = d < 2.0 ? 1.0 : 0.0;
			v += (band * 0.6 + edge) * exp(-d / 70.0) * shimmer * fade;
		}
	}
	v = floor(v * 28.0) / 28.0;
	COLOR = vec4(tint * v, 1.0);
}
