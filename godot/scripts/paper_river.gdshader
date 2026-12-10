shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
// Official @papercraft Day shadow leak (#a0602c warm amber)
uniform vec3 leak_color : source_color = vec3(0.627, 0.376, 0.173);
uniform float flow_speed = 0.14;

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

	// Gentle meandering edge wobble so the paper river feels hand-cut, never ruler-straight
	float shore_wobble = (vnoise(vec2(uv.x * 16.0, 1.7)) - 0.5) * 0.08;
	float dist_edge = min(uv.y + shore_wobble, 1.0 - uv.y - shore_wobble);

	// Hand-painted turquoise-teal paper water (authored slightly bluer per look.md §9 so warm grade keeps it crisp teal)
	vec3 tex = texture(albedo_tex, vec2(uv.x * 6.0 - t * 0.35, uv.y)).rgb;
	vec3 deep_teal = vec3(0.14, 0.50, 0.56);
	vec3 shallow_aqua = vec3(0.32, 0.66, 0.66);
	vec3 col = mix(shallow_aqua, deep_teal, smoothstep(0.06, 0.36, dist_edge));
	col = mix(col, tex, 0.28);

	// Animated cream cut-paper ripple dashes
	float r1 = vnoise(vec2(uv.x * 26.0 - t * 2.2, uv.y * 7.5 + sin(uv.x * 18.0 + t) * 0.25));
	float r2 = vnoise(vec2(uv.x * 42.0 - t * 3.1 + 4.3, uv.y * 11.0));
	float streak = smoothstep(0.66, 0.82, r1 * 0.65 + r2 * 0.35) * smoothstep(0.04, 0.16, dist_edge);
	col = mix(col, vec3(0.90, 0.87, 0.78), streak * 0.48);

	// Soft parchment shore border & thin darker waterline
	float foam = smoothstep(0.13, 0.05, dist_edge) * smoothstep(0.0, 0.04, dist_edge);
	col = mix(col, vec3(0.86, 0.81, 0.70), foam * 0.56);

	// Subtle matte paper tooth over the river so it stays storybook paper
	float grain = vnoise(uv * vec2(90.0, 18.0));
	col *= 1.0 + (grain - 0.5) * 0.05;

	// Feather outer edge into the pale sage-parchment ground
	if (dist_edge < 0.025) {
		col = mix(vec3(0.72, 0.73, 0.65), col, clamp(dist_edge / 0.025, 0.0, 1.0));
	}

	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + 0.30) / 1.30, 0.0, 1.0);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	DIFFUSE_LIGHT += front * shadowed * LIGHT_COLOR * ALBEDO / PI;
}
