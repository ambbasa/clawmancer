shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform vec4 tint_color : source_color = vec4(1.0);
uniform vec3 leak_color : source_color = vec3(0.290, 0.196, 0.118);
uniform float wrap_amount : hint_range(0.0, 0.6) = 0.18;
uniform float fibre_strength : hint_range(0.0, 0.25) = 0.085;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;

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

// 3d-paper-material inspired domain-warped laid fibre + formation cloud field
float paper_field(vec2 uv) {
	vec2 q = uv * 26.0;
	float w = (vnoise(q * 0.18) - 0.5) * 1.1;
	float ang = (vnoise(q * 0.11 + vec2(3.1, 7.4)) - 0.5) * 1.3;
	float ca = cos(ang);
	float sa = sin(ang);
	vec2 rq = mat2(vec2(ca, -sa), vec2(sa, ca)) * (q + vec2(w, -w * 0.7));
	float laid = vnoise(rq * vec2(1.0, 2.8));
	float tooth = vnoise(q * 2.7 + vec2(-w * 0.5, w * 0.8));
	float cloud = vnoise(uv * 5.5);
	return laid * 0.45 + tooth * 0.30 + cloud * 0.25;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 tex = texture(albedo_tex, uv).rgb * tint_color.rgb;

	float f0 = paper_field(uv);
	float fx = paper_field(uv + vec2(0.006, 0.0));
	float fy = paper_field(uv + vec2(0.0, 0.006));

	// Subtle warm cotton/washi formation modulation
	tex *= 1.0 + (f0 - 0.5) * fibre_strength;
	tex = mix(tex, vec3(1.0, 0.96, 0.88), flash_amount);

	// Raking-light paper tooth normal perturbation
	NORMAL = normalize(NORMAL + (TANGENT * (f0 - fx) + BINORMAL * (f0 - fy)) * (fibre_strength * 2.2));
	ALBEDO = tex;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = vec3(1.0, 0.94, 0.84) * flash_amount * 0.52;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float back = clamp((-nl + 0.12) / 1.12, 0.0, 1.0);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	vec3 trans = vec3(0.92, 0.62, 0.38) * back * 0.06 * shadowed;
	DIFFUSE_LIGHT += (front * shadowed + trans) * LIGHT_COLOR * ALBEDO / PI;
}
