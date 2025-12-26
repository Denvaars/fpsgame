shader_type spatial;
render_mode unshaded, cull_back;

uniform vec3 color_a : source_color = vec3(0.5, 0.0, 0.9);
uniform vec3 color_b : source_color = vec3(1.0, 0.3, 1.0);

uniform float scale = 2.0;
uniform float motion_strength = 0.3;
uniform float brightness = 2.5;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.1, 0.2, 0.3));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	// World-space coordinates (this is the magic)
	vec3 wp = WORLD_POSITION * scale;

	// Time-based distortion
	wp += vec3(
		sin(TIME + wp.y),
		cos(TIME + wp.x),
		sin(TIME * 0.7)
	) * motion_strength;

	// Layered noise
	float n1 = hash(floor(wp * 4.0));
	float n2 = hash(floor(wp * 8.0));
	float n3 = hash(floor(wp * 16.0));

	float field = n1 * 0.5 + n2 * 0.3 + n3 * 0.2;

	// Star-like specks
	float stars = step(0.92, hash(floor(wp * 20.0)));

	vec3 color =
		mix(color_a, color_b, field) +
		color_b * stars * 1.5;

	ALBEDO = color * brightness;
}
