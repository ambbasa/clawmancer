shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform vec2 uv_scale = vec2(1.0);
uniform vec4 tint_color : source_color = vec4(1.0);
uniform vec3 leak_color : source_color = vec3(0.56, 0.31, 0.20);
uniform float wrap_amount : hint_range(0.0, 0.6) = 0.28;
uniform float fibre_strength : hint_range(0.0, 0.25) = 0.06;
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

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 tex = texture(albedo_tex, uv).rgb * tint_color.rgb;
	float f1 = vnoise(uv * 24.0);
	float f2 = vnoise(uv * 61.0);
	float fiber = f1 * 0.65 + f2 * 0.35;
	tex *= 1.0 + (fiber - 0.5) * fibre_strength;
	tex = mix(tex, vec3(1.0, 0.96, 0.88), flash_amount);

	ALBEDO = tex;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = vec3(1.0, 0.94, 0.84) * flash_amount * 0.52;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	DIFFUSE_LIGHT += clamp(0.78 * front * LIGHT_COLOR * shadowed * ALBEDO / PI, vec3(0.0), vec3(0.95));
}
