shader_type canvas_item;
// One draw for a whole bait school (bait_ball.gd MultiMeshInstance2D): each instance is a QuadMesh
// the size of one frame; INSTANCE_CUSTOM.x picks the frame of the horizontal sheet, the instance
// colour carries the fish's own fade. QuadMesh UVs are upside down in 2D: flipped back here.
uniform float frames = 2.0;

void vertex() {
	UV = vec2((UV.x + floor(INSTANCE_CUSTOM.x + 0.5)) / frames, 1.0 - UV.y);
}

void fragment() {
	COLOR = texture(TEXTURE, UV) * COLOR;
}
