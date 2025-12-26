shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────────── TEXTURES ─────────────
uniform sampler2D camo_mask; // Black = base gun, White = camo

// ───────────── COLORS ─────────────
uniform vec3 base_camo_color : source_color = vec3(0.55, 0.15, 0.9);
uniform vec3 vein_color : source_color = vec3(0.9, 0.4, 1.0);

// ───────────── ANIMATION ─────────────
uniform float scroll_speed = 0.25;
uniform float noise_scale = 5.0;
uniform float pulse_speed = 2.0;

// ───────────── GLOW ─────────────
uniform float glow_strength = 3.5;
uniform float vein_glow_strength = 6.0;

// ───────────── STYLE CONTROL ─────────────
uniform float camo_intensity = 0.75; // overall blend
uniform float vein_threshold = 0.78; // higher = thinner veins
uniform float color_cycle_strength = 0.4;

// ───────────── NOISE FUNCTIONS ─────────────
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

	vec2 u = f * f * (3.0 - 2.0 * f);

	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

void fragment() {
	// ───── UV Animation ─────
	vec2 uv = UV * noise_scale;
	uv.y += TIME * scroll_speed;
	uv.x += sin(TIME * 0.3) * 0.15;

	float n = noise(uv);

	// ───── Mask ─────
	float mask = texture(camo_mask, UV).r;

	// ───── Color Cycling ─────
	vec3 cycle = vec3(
		sin(TIME * 0.8),
		sin(TIME * 0.6 + 2.0),
		sin(TIME * 0.9 + 4.0)
	) * color_cycle_strength;

	vec3 camo_color = base_camo_color + cycle;

	// ───── Veins / Cracks ─────
	float veins = step(vein_threshold, n);

	// ───── Breathing Pulse ─────
	float pulse = sin(TIME * pulse_speed) * 0.25 + 0.75;

	// ───── Final Color ─────
	vec3 camo_surface = camo_color * n;
	vec3 vein_surface = vein_color * veins;

	// Blend camo only where mask allows
	ALBEDO = mix(ALBEDO, camo_surface, mask * camo_intensity);

	// ───── Emission ─────
	EMISSION =
		(camo_surface * glow_strength * pulse +
		vein_surface * vein_glow_strength) * mask;
}
