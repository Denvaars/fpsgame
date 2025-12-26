shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 energy_color : source_color = vec3(0.2, 0.6, 1.0);

// ───────── ANIMATION ─────────
uniform float scroll_speed = 0.25;
uniform float noise_scale = 7.5;
uniform float pulse_speed = 3.0;

// ───────── STYLE ─────────
uniform float band_threshold = 0.7;
uniform float camo_blend = 0.85;

// ───────── GLOW ─────────
uniform float energy_glow = 5.0;

// ───────── NOISE ─────────
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = step(0.5, f); // hard edges

	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));

	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

void fragment() {
	// ───── UV flow ─────
	vec2 uv = UV * noise_scale;
	uv.x += TIME * scroll_speed;

	float n = noise(uv);

	// ───── Mask ─────
	float mask = texture(camo_mask, UV).r;

	// ───── Hard bands ─────
	float bands = step(band_threshold, n);

	// ───── Pulse ─────
	float pulse = sin(TIME * pulse_speed) * 0.5 + 0.5;

	// ───── Surface ─────
	vec3 camo_surface = energy_color * bands;

	ALBEDO = mix(ALBEDO, camo_surface, mask * camo_blend);

	// ───── Emission (Pulsing) ─────
	EMISSION = energy_color * bands * energy_glow * pulse * mask;
}
