shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Base colors
uniform vec3 base_black : source_color = vec3(0.02, 0.02, 0.03); // almost black
uniform vec3 icy_tint : source_color = vec3(0.3, 0.45, 0.6); // subtle blue

// Material properties
uniform float metallic = 1.0;
uniform float roughness = 0.05; // very smooth, glossy
uniform float edge_tint_strength = 0.15; // how strong the icy edges are

void fragment(){
    // View angle-based icy tint
    float fresnel = pow(1.0 - dot(NORMAL, VIEW), 3.0); // edge facing camera
    vec3 edge_color = mix(base_black, icy_tint, fresnel * edge_tint_strength);

    ALBEDO = edge_color;
    METALLIC = metallic;
    ROUGHNESS = roughness;

    // No emission, purely PBR
}
