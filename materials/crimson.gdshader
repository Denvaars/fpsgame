shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Deep metallic red
uniform vec3 red_color : source_color = vec3(0.6, 0.02, 0.02);

// PBR controls
uniform float metallic = 1.0;
uniform float roughness = 0.15; // glossy but not mirror

void fragment() {
    // Solid red albedo
    ALBEDO = red_color;

    // Proper PBR response
    METALLIC = metallic;
    ROUGHNESS = roughness;

    // Explicitly kill any emissive contribution
    EMISSION = vec3(0.0);
}
