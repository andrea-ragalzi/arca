shader_type spatial;
render_mode unshaded;
// Low-light CCTV feed for the station monitors. UV spans the screen face; the
// red vertex colour picks a different camera view per screen. A procedural
// corridor perspective, grain, scanlines, a slow roll band and an overlay
// strip with the camera stamp. No textures, so every monitor stays one draw.

uniform vec4 tint : source_color = vec4(0.62, 0.78, 0.72, 1.0);
uniform float brightness = 0.95;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float cam = floor(COLOR.r * 6.0);
	float seed = COLOR.r * 17.0;
	// Corridor perspective: floor and ceiling converge on a vanishing point.
	vec2 vp = vec2(0.5 + 0.18 * sin(seed * 2.1), 0.52 + 0.05 * cos(seed));
	vec2 d = uv - vp;
	float depth = clamp(abs(d.y) * 3.2, 0.0, 1.0);
	float walls = smoothstep(0.0, 0.02, abs(abs(d.x) - abs(d.y) * (0.9 + 0.4 * fract(seed))));
	float floor_band = step(0.0, -d.y) * (0.18 + 0.25 * depth);
	float ceiling_band = step(0.0, d.y) * (0.10 + 0.15 * depth);
	float image = 0.22 + floor_band + ceiling_band - (1.0 - walls) * 0.12;
	// Door and fixture rectangles along the walls, distinct per camera.
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		vec2 c = vec2(fract(seed * (1.7 + fi)) * 0.8 + 0.1, 0.45 + 0.1 * sin(seed + fi));
		vec2 size = vec2(0.05 + 0.04 * fract(seed * 3.1 + fi), 0.14);
		vec2 q = abs(uv - c) - size;
		image += (1.0 - step(0.0, max(q.x, q.y))) * (0.12 + 0.1 * fi);
	}
	// Ceiling lights.
	image += smoothstep(0.03, 0.0, length((uv - vec2(vp.x, 0.92)) * vec2(1.0, 3.0))) * 0.5;
	float grain = hash(floor(uv * vec2(160.0, 120.0)) + floor(TIME * 18.0)) - 0.5;
	image += grain * 0.12;
	float scan = mix(0.78, 1.0, step(0.5, fract(uv.y * 96.0)));
	float roll = smoothstep(0.0, 0.06, abs(fract(uv.y - TIME * 0.07 - seed) - 0.5) - 0.44);
	image *= scan * mix(1.25, 1.0, roll);
	// Overlay strip: timestamp blocks and camera number.
	float strip = step(0.88, uv.y) * step(uv.x, 0.62) * step(0.04, uv.x);
	float glyphs = step(0.45, hash(vec2(floor(uv.x * 40.0), cam))) * step(0.9, uv.y) * step(uv.y, 0.96);
	image = mix(image, 0.9, strip * glyphs * 0.8);
	float vignette = 1.0 - 0.55 * dot(uv - 0.5, uv - 0.5) * 2.0;
	vec3 color = tint.rgb * clamp(image, 0.0, 1.2) * vignette * brightness;
	ALBEDO = vec3(0.012, 0.016, 0.016) + color;
}
