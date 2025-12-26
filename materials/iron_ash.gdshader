shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// ───────── TEXTURES ─────────
uniform sampler2D camo_mask;

// ───────── COLORS ─────────
uniform vec3 gold_color : source_color = vec3(1.0, 0.85, 0.1);
uniform vec3 black_color : source_color = vec3(0.0, 0.0, 0.0); // truly black

// ───────── MATERIAL ─────────
uniform float metallic_gold = 1.0;
uniform float roughness_gold = 0.05;
uniform float camo_blend = 0.95;

// ───────── PATTERN SETTINGS ─────────
uniform float pattern_scale = 5.0;      // overall swirl size
uniform float line_threshold = 0.55;    // controls thickness of gold lines

// ───────── HELPER FUNCTIONS ─────────
// High-frequency smooth noise
float hash(vec2 p){
    return fract(sin(dot(p, vec2(127.1,311.7))) * 43758.5453123);
}

float noise(vec2 p){
    vec2 i = floor(p);
    vec2 f = fract(p);
    float a = hash(i);
    float b = hash(i + vec2(1.0,0.0));
    float c = hash(i + vec2(0.0,1.0));
    float d = hash(i + vec2(1.0,1.0));
    vec2 u = f*f*(3.0-2.0*f);
    return mix(a,b,u.x) + (c-a)*u.y*(1.0-u.x) + (d-b)*u.x*u.y;
}

// Domain-warped Damascus swirl pattern
float damascus(vec2 uv){
    vec2 warp = vec2(
        noise(uv * 2.0),
        noise(uv * 2.0 + 10.0)
    );
    uv += warp * 0.5;

    // Multiple sine layers for dense, flowing swirls
    float layer1 = sin(uv.x * 15.0 + uv.y * 10.0);
    float layer2 = sin(uv.x * 20.0 - uv.y * 18.0);
    float layer3 = sin(uv.x * 10.0 + uv.y * 25.0);

    float combined = (layer1 + layer2 + layer3) / 3.0;
    combined = combined * 0.5 + 0.5; // map to 0-1

    // Hard edges for gold lines
    return step(line_threshold, combined);
}

void fragment(){
    vec2 uv = UV * pattern_scale;

    // Get swirl pattern
    float pattern = damascus(uv);

    // Mask for gun wrap
    float mask = texture(camo_mask, UV).r;

    // Color
    vec3 surface_color = mix(black_color, gold_color, pattern);
    ALBEDO = mix(ALBEDO, surface_color, mask * camo_blend);

    // Metallic / roughness
    METALLIC = mix(0.0, metallic_gold, pattern); // black fully non-metallic
    ROUGHNESS = mix(1.0, roughness_gold, pattern); // black fully matte

    // Emission only for gold lines to make them pop
    EMISSION = gold_color * pattern * mask;
}
