shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 steel_dark = vec3(0.16, 0.16, 0.16);
uniform vec3 steel_light = vec3(0.28, 0.28, 0.28);

// ───────── MATERIAL ─────────
uniform float metallic_base = 0.9;
uniform float roughness_base = 0.45;

// ───────── STYLE ─────────
uniform float pattern_scale = 6.0;
uniform float edge_sharpness = 0.5; // 0.0 = soft, 1.0 = very hard
uniform float camo_blend = 0.9;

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

	vec2 u = f * f * (3.0 - 2.0 * f);

	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

// ───────── DOMAIN WARP ─────────
float damascus(vec2 uv) {
	vec2 warp;
	warp.x = noise(uv * 1.5);
	warp.y = noise(uv * 1.5 + 10.0);

	float waves = sin((uv.y + warp.x * 2.0) * 8.0);
	// ───── APPLY EDGE SHARPENING ─────
	waves = smoothstep(0.5 - edge_sharpness * 0.5, 0.5 + edge_sharpness * 0.5, waves);
	return waves;
}

void fragment() {
	// ───── UVs ─────
	vec2 uv = UV * pattern_scale;

	// ───── Pattern ─────
	float pattern = damascus(uv);

	// ───── Mask ─────
	float mask = texture(camo_mask, UV).r;

	// ───── Color ─────
	vec3 steel = mix(steel_dark, steel_light, pattern);

	ALBEDO = mix(ALBEDO, steel, mask * camo_blend);

	// ───── PBR ─────
	METALLIC = metallic_base;
	ROUGHNESS = roughness_base + (1.0 - pattern) * 0.15;
}
