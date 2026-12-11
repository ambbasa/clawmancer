shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 leak_color : source_color = vec3(0.478, 0.439, 0.400);
uniform float flow_speed = 0.10;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * flow_speed;
	float dist_edge = min(uv.y, 1.0 - uv.y);

	// Keep raised stone curbs stationary along top/bottom 18% of strip, gently scroll water interior
	float is_water = smoothstep(0.14, 0.22, dist_edge);
	float scroll_x = uv.x * 7.5 - t * 0.35 * is_water;
	vec3 tex = texture(albedo_tex, vec2(scroll_x, uv.y)).rgb;

	// Subtle animated paper ripple highlights inside water channel only
	float r1 = vnoise(vec2(uv.x * 26.0 - t * 1.8, uv.y * 8.0 + sin(uv.x * 16.0 + t) * 0.2));
	float streak = smoothstep(0.72, 0.86, r1) * is_water;
	vec3 col = mix(tex, vec3(0.84, 0.86, 0.84), streak * 0.24);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + 0.28) / 1.28, 0.0, 1.0);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	DIFFUSE_LIGHT += front * shadowed * LIGHT_COLOR * ALBEDO / PI;
}
