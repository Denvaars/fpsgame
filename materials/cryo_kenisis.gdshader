shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Base colors
uniform vec3 ice_base : source_color = vec3(0.6, 0.85, 1.0);   // light blue
uniform vec3 ice_highlight : source_color = vec3(1.0, 1.0, 1.0); // frosty highlights

// Material properties
uniform float metallic = 0.0;       // non-metallic ice
uniform float roughness = 0.35;     // moderately rough
uniform float frost_intensity = 0.25; // strength of icy streaks
uniform float frost_scale = 10.0;    // scale of frost patterns

// Procedural frost
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5453123); }
float noise(vec2 p){
    vec2 i = floor(p); vec2 f = fract(p);
    float a=hash(i), b=hash(i+vec2(1.0,0.0)), c=hash(i+vec2(0.0,1.0)), d=hash(i+vec2(1.0,1.0));
    vec2 u = f*f*(3.0-2.0*f);
    return mix(a,b,u.x) + (c-a)*u.y*(1.0-u.x) + (d-b)*u.x*u.y;
}

float frost_pattern(vec2 uv){
    float n = noise(uv*frost_scale);
    return smoothstep(0.5, 0.7, n); // frost streaks
}

void fragment(){
    vec2 uv = UV;
    float frost = frost_pattern(uv);

    // Mix base ice with frosty highlights
    ALBEDO = mix(ice_base, ice_highlight, frost * frost_intensity);

    METALLIC = metallic;
    ROUGHNESS = roughness;
}
