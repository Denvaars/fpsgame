shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Base metallic settings
uniform float metallic = 1.0;
uniform float roughness = 0.15; // slightly rough for subtle reflections

// Base color
uniform vec3 base_color : source_color = vec3(0.6, 0.6, 0.65);

// Iridescent settings
uniform float iridescence_strength = 1.0;  // intensity of color shift
uniform float iridescence_frequency = 3.0; // how fast colors cycle across the surface

// Helper: convert HSV to RGB
vec3 hsv2rgb(vec3 c){
    vec4 K = vec4(1.0, 2.0/3.0, 1.0/3.0, 3.0);
    vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
    return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment(){
    // Use world normal to create hue shift
    vec3 n = NORMAL;

    // Angle-based hue shift
    float hue = fract((atan(n.z, n.x) / (2.0 * 3.141592)) * iridescence_frequency);

    // Optional: vary hue with view angle
    // float hue = fract(dot(n, VIEW) * 0.5 + 0.5);

    vec3 iridescent_color = hsv2rgb(vec3(hue, iridescence_strength, 1.0));

    // Combine with base color for more realistic tint
    ALBEDO = mix(base_color, iridescent_color, iridescence_strength);

    METALLIC = metallic;
    ROUGHNESS = roughness;

    // No emission needed; reflective PBR gives the shine
}
