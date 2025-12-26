shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 color_core : source_color = vec3(0.2, 0.8, 1.0);
uniform vec3 color_rift : source_color = vec3(0.6, 0.1, 1.0);

// ───────── ANIMATION ─────────
uniform float scroll_speed = 0.35;
uniform float noise_scale = 6.0;
uniform float distortion_strength = 0.25;

// ───────── GLOW ─────────
uniform float glow_strength = 3.0;
uniform float vein_glow = 5.0;

// ───────── STYLE ─────────
uniform float camo_blend = 0.7;
uniform float vein_threshold = 0.75;

// ───────── NOISE ─────────
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);

	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));

	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

void fragment() {
	// ───── UV distortion ─────
	vec2 uv = UV * noise_scale;
	vec2 warp = vec2(
		noise(uv + TIME),
		noise(uv - TIME)
	);
	uv += warp * distortion_strength;

	// Flow direction
	uv.x += TIME * scroll_speed;

	float n = noise(uv);

	// Mask
	float mask = texture(camo_mask, UV).r;

	// Veins
	float veins = step(vein_threshold, n);

	// Color blend
	vec3 base = mix(color_core, color_rift, n);

	vec3 camo = base * n;

	// Surface
	ALBEDO = mix(ALBEDO, camo, mask * camo_blend);

	// Emission
	EMISSION =
		(camo * glow_strength +
		color_rift * veins * vein_glow) * mask;
}
