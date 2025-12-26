shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Textures
uniform sampler2D camo_mask;

// Colors
uniform vec3 gold_color : source_color = vec3(1.0, 0.85, 0.1);
uniform vec3 black_color : source_color = vec3(0.0, 0.0, 0.0);

// Material
uniform float metallic_gold = 1.0;
uniform float roughness_gold = 0.05;
uniform float roughness_black = 1.0;
uniform float metallic_black = 0.0;

// Pattern settings
uniform float pattern_scale = 5.0;
uniform float line_threshold = 0.55;

// Noise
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

// Damascus pattern
float damascus(vec2 uv){
    vec2 warp = vec2(noise(uv*2.0), noise(uv*2.0+10.0));
    uv += warp*0.5;
    float l1 = sin(uv.x*15.0 + uv.y*10.0);
    float l2 = sin(uv.x*20.0 - uv.y*18.0);
    float l3 = sin(uv.x*10.0 + uv.y*25.0);
    float combined = (l1+l2+l3)/3.0;
    combined = combined*0.5 + 0.5;
    return step(line_threshold, combined); // 0 or 1
}

void fragment(){
    vec2 uv = UV * pattern_scale;
    float pattern = damascus(uv);

    float mask = texture(camo_mask, UV).r;

    // Start fully black
    vec3 surface_color = black_color;

    // Only overlay gold where pattern exists
    surface_color = mix(surface_color, gold_color, pattern * mask);

    ALBEDO = surface_color;

    METALLIC = mix(metallic_black, metallic_gold, pattern);
    ROUGHNESS = mix(roughness_black, roughness_gold, pattern);

    // No emission
}
