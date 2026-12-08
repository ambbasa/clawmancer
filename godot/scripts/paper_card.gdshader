shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 tint_color : source_color = vec4(1.0);
uniform vec3 leak_color : source_color = vec3(0.32, 0.28, 0.25);
uniform float wrap_amount : hint_range(0.0, 0.6) = 0.30;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.38;
uniform float fibre_strength : hint_range(0.0, 0.25) = 0.015;
uniform float cut_edge_strength : hint_range(0.0, 1.0) = 0.0;
uniform float unshaded_clarity : hint_range(0.0, 1.0) = 0.58;
uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec3 back_glow : source_color = vec3(0.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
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
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}

	vec3 col = tex.rgb * tint_color.rgb;
	if (fibre_strength > 0.001) {
		float f0 = vnoise(UV * 18.0);
		col *= 1.0 + (f0 - 0.5) * fibre_strength;
	}

	if (cut_edge_strength > 0.01) {
		vec2 tex_sz = max(vec2(textureSize(albedo_tex, 0)), vec2(1.0));
		vec2 px = 1.5 / tex_sz;
		float a_up = texture(albedo_tex, UV + vec2(0.0, -px.y)).a;
		float a_dn = texture(albedo_tex, UV + vec2(0.0,  px.y)).a;
		float a_lt = texture(albedo_tex, UV + vec2(-px.x, 0.0)).a;
		float a_rt = texture(albedo_tex, UV + vec2( px.x, 0.0)).a;
		float min_a = min(min(a_up, a_dn), min(a_lt, a_rt));
		if (min_a < alpha_scissor) {
			col = mix(col, vec3(0.18, 0.12, 0.09), 0.72 * cut_edge_strength);
		}
	}

	col = mix(col, vec3(1.0, 0.96, 0.88), flash_amount);

	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	// Preserve crisp hand-painted papercraft colors (matching claw canopy clarity) while still keeping soft directional lighting & shadows
	EMISSION = col * (unshaded_clarity * 0.62) + back_glow * 0.32 + vec3(1.0, 0.94, 0.84) * flash_amount * 0.55;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float back_wrap = clamp((-nl + 0.18) * 0.38, 0.0, 0.38);
	float wrap_l = max(front, back_wrap);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	float lit_weight = 1.0 - (unshaded_clarity * 0.52);
	DIFFUSE_LIGHT += (wrap_l * lit_weight) * LIGHT_COLOR * shadowed * ALBEDO / PI;
}
