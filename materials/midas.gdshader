shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Color
uniform vec3 gold_color : source_color = vec3(1.0, 0.85, 0.1);

// Material properties
uniform float metallic = 1.0;   // fully metallic
uniform float roughness = 0.05; // smooth, shiny surface

void fragment(){
    ALBEDO = gold_color;
    METALLIC = metallic;
    ROUGHNESS = roughness;
    // No emission, pure PBR
}
