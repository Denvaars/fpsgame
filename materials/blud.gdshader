shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 crack_color : source_color = vec3(1.0, 0.05, 0.05);

// ───────── ANIMATION ─────────
uniform float scroll_speed = 0.3;
uniform float noise_scale = 7.0;

// ───────── STYLE ─────────
uniform float crack_threshold = 0.75; // higher = thinner cracks
uniform float camo_blend = 0.85;

// ───────── GLOW ─────────
uniform float crack_glow = 6.0;

// ───────── NOISE ─────────
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);

	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));

	vec2 u = step(0.5, f); // HARD EDGE interpolation

	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

void fragment() {
	// ───── UV motion ─────
	vec2 uv = UV * noise_scale;
	uv.x += TIME * scroll_speed;

	float n = noise(uv);

	// ───── Mask ─────
	float mask = texture(camo_mask, UV).r;

	// ───── Hard crack bands ─────
	float cracks = step(crack_threshold, n);

	// ───── Surface ─────
	vec3 camo_surface = mix(vec3(0.0), crack_color, cracks);

	ALBEDO = mix(ALBEDO, camo_surface, mask * camo_blend);

	// ───── Emission ─────
	EMISSION = crack_color * cracks * crack_glow * mask;
}
