shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 hive_color : source_color = vec3(0.2, 1.0, 0.4);
uniform vec3 core_color : source_color = vec3(0.6, 1.0, 0.7);

// ───────── ANIMATION ─────────
uniform float scroll_speed = 0.15;
uniform float pulse_speed = 2.5;
uniform float cell_scale = 6.0;

// ───────── STYLE ─────────
uniform float cell_threshold = 0.45;
uniform float camo_blend = 0.85;

// ───────── GLOW ─────────
uniform float hive_glow = 4.0;
uniform float core_glow = 7.0;

// ───────── HASH ─────────
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	// ───── Cell UVs ─────
	vec2 uv = UV * cell_scale;
	uv.y += TIME * scroll_speed;

	// ───── Cell ID ─────
	vec2 cell = floor(uv);
	vec2 local = fract(uv) - 0.5;

	float cell_id = hash(cell);

	// ───── Cell Shape (hard edge) ─────
	float dist = length(local);
	float cell_shape = step(dist, cell_threshold);

	// ───── Per-cell pulse (desynced) ─────
	float pulse =
		sin(TIME * pulse_speed + cell_id * 6.283) * 0.5 + 0.5;

	// ───── Mask ─────
	float mask = texture(camo_mask, UV).r;

	// ───── Colors ─────
	vec3 shell = hive_color * cell_shape;
	vec3 core = core_color * cell_shape * pulse;

	// ───── Surface ─────
	vec3 camo_surface = shell + core * 0.5;
	ALBEDO = mix(ALBEDO, camo_surface, mask * camo_blend);

	// ───── Emission ─────
	EMISSION =
		(shell * hive_glow +
		core * core_glow * pulse) * mask;
}
