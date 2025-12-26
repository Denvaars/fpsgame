shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 base_red : source_color = vec3(0.6, 0.05, 0.05);
uniform vec3 snow_color : source_color = vec3(1.0, 1.0, 1.0);

// ───────── SNOW SETTINGS ─────────
uniform float snow_density = 0.5; // how many flakes
uniform float snow_speed = 0.5;   // falling speed
uniform float snow_scale = 20.0;  // flake grid scale
uniform float camo_blend = 0.9;

// ───────── NOISE ─────────
float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453123);
}

// Rounded / fluffy flake
float circle(vec2 uv, float radius) {
    float dist = length(uv - 0.5);
    return smoothstep(radius, radius - 0.05, dist); // soft edge
}

void fragment() {
    vec2 uv = UV * snow_scale;

    // fall downward
    uv.y += TIME * snow_speed;

    vec2 cell = floor(uv);
    vec2 local = fract(uv);

    // random seed for each cell
    float seed = hash(cell);

    // only some cells have flakes
    float flake = step(1.0 - snow_density, seed);

    // random flake size
    float flake_radius = 0.3 + 0.2 * fract(seed * 3.14);

    // round, fluffy flake
    float flake_alpha = flake * circle(local, flake_radius);

    // slight variation in brightness
    flake_alpha *= 0.7 + 0.3 * fract(seed * 7.0);

    // Mask
    float mask = texture(camo_mask, UV).r;

    // Base color + flakes
    vec3 color = base_red;
    color = mix(color, snow_color, flake_alpha);

    ALBEDO = mix(ALBEDO, color, mask * camo_blend);

    // Emission for bloom on snow
    EMISSION = snow_color * flake_alpha * 0.8 * mask;
}
