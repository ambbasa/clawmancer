shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
// Neutral warm-grey studio paper shadow leak (#7a7066)
uniform vec3 leak_color : source_color = vec3(0.478, 0.439, 0.400);
uniform float flow_speed = 0.12;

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

	float shore_wobble = (vnoise(vec2(uv.x * 14.0, 1.7)) - 0.5) * 0.05;
	float dist_edge = min(uv.y + shore_wobble, 1.0 - uv.y - shore_wobble);

	// Calm muted slate-teal printed paper canal matching concept image
	vec3 tex = texture(albedo_tex, vec2(uv.x * 6.0 - t * 0.30, uv.y)).rgb;
	vec3 deep_teal = vec3(0.24, 0.49, 0.53);
	vec3 shallow_aqua = vec3(0.39, 0.61, 0.63);
	vec3 col = mix(shallow_aqua, deep_teal, smoothstep(0.05, 0.34, dist_edge));
	col = mix(col, tex, 0.18);

	// Subtle matte paper ripple dashes
	float r1 = vnoise(vec2(uv.x * 24.0 - t * 2.0, uv.y * 7.5 + sin(uv.x * 16.0 + t) * 0.22));
	float r2 = vnoise(vec2(uv.x * 38.0 - t * 2.8 + 4.3, uv.y * 10.0));
	float streak = smoothstep(0.68, 0.84, r1 * 0.65 + r2 * 0.35) * smoothstep(0.04, 0.16, dist_edge);
	col = mix(col, vec3(0.84, 0.85, 0.82), streak * 0.36);

	// Crisp folded stone-paper canal curb edge
	float curb = smoothstep(0.08, 0.02, dist_edge);
	col = mix(col, vec3(0.56, 0.53, 0.48), curb * 0.72);

	// Subtle matte paper tooth
	float grain = vnoise(uv * vec2(85.0, 18.0));
	col *= 1.0 + (grain - 0.5) * 0.045;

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
