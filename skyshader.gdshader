shader_type sky;

uniform vec3 top_color : source_color = vec3(0.1, 0.2, 0.6);
uniform vec3 horizon_color : source_color = vec3(0.8, 0.6, 0.4);
uniform float horizon_height = 0.2;

uniform float cloud_scale = 3.0;
uniform float cloud_speed = 0.015;
uniform float cloud_density = 0.6;
uniform float cloud_softness = 0.5;
uniform vec3 cloud_color : source_color = vec3(1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);

	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));

	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(a, b, u.x) +
	       (c - a) * u.y * (1.0 - u.x) +
	       (d - b) * u.x * u.y;
}

float fbm(vec2 p) {
	float value = 0.0;
	float amplitude = 0.5;

	for (int i = 0; i < 5; i++) {
		value += amplitude * noise(p);
		p *= 2.0;
		amplitude *= 0.5;
	}

	return value;
}

void sky() {
	// Sky gradient
	float h = clamp(EYEDIR.y * 0.5 + 0.5, 0.0, 1.0);
	h = smoothstep(horizon_height, 1.0, h);
	vec3 sky_color = mix(horizon_color, top_color, h);

	// Cloud coordinates
	vec2 uv = EYEDIR.xz * cloud_scale;
	uv += TIME * cloud_speed;

	// Fractal cloud noise
	float n = fbm(uv);

	// Cloud shaping (NO hard edges)
	float clouds = smoothstep(
		cloud_density - cloud_softness,
		cloud_density + cloud_softness,
		n
	);

	// Fade clouds near horizon
	clouds *= h;

	vec3 cloud_layer = cloud_color * clouds;

	COLOR = mix(sky_color, cloud_layer, clouds);
}
