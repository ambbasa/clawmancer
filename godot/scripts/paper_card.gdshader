shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform vec4 tint_color : source_color = vec4(1.0);
// Neutral warm-grey studio paper shadow leak (#7a7066 — zero yellow/orange cast)
uniform vec3 leak_color : source_color = vec3(0.478, 0.439, 0.400);
uniform float wrap_amount : hint_range(0.0, 0.6) = 0.28;
uniform float alpha_scissor : hint_range(0.0, 1.0) = 0.45;
uniform float fibre_strength : hint_range(0.0, 0.25) = 0.020;
uniform float cut_edge_strength : hint_range(0.0, 1.0) = 0.0;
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

float paper_fibre(vec2 uv) {
	vec2 q = uv * 38.0;
	float warp = (vnoise(q * 0.22) - 0.5) * 0.95;
	float f1 = vnoise(q + vec2(warp, -warp));
	float f2 = vnoise(q * 2.7 + vec2(-warp * 0.6, warp * 0.9));
	float cloud = vnoise(uv * 6.5);
	return f1 * 0.48 + f2 * 0.30 + cloud * 0.22;
}

void fragment() {
	vec2 sample_uv = uv_rect.xy + UV * uv_rect.zw;
	vec4 tex = texture(albedo_tex, sample_uv);
	if (tex.a < alpha_scissor) {
		discard;
	}

	float f0 = paper_fibre(UV);
	float fx = paper_fibre(UV + vec2(0.008, 0.0));
	float fy = paper_fibre(UV + vec2(0.0, 0.008));

	vec3 col = tex.rgb * tint_color.rgb;
	col *= 1.0 + (f0 - 0.5) * fibre_strength;

	// Soft hinge-line contact darkening at bottom of standing card (UV.y = 1.0 is base)
	float base_ao = mix(0.86, 1.0, smoothstep(0.0, 0.14, 1.0 - UV.y));
	col *= base_ao;

	// Optional lit-side thin paper bevel only when explicitly enabled
	if (cut_edge_strength > 0.01) {
		vec2 tex_sz = max(vec2(textureSize(albedo_tex, 0)), vec2(1.0));
		vec2 px = 1.2 / tex_sz;
		float a_up = texture(albedo_tex, clamp(sample_uv + vec2(0.0, -px.y), uv_rect.xy, uv_rect.xy + uv_rect.zw)).a;
		float a_lt = texture(albedo_tex, clamp(sample_uv + vec2(-px.x, 0.0), uv_rect.xy, uv_rect.xy + uv_rect.zw)).a;
		if (a_up < alpha_scissor || a_lt < alpha_scissor) {
			col = mix(col, vec3(0.95, 0.93, 0.89), 0.20 * cut_edge_strength);
		}
	}

	col = mix(col, vec3(1.0, 0.98, 0.95), flash_amount);

	NORMAL = normalize(NORMAL + (TANGENT * (f0 - fx) + BINORMAL * (f0 - fy)) * (fibre_strength * 2.0));
	ALBEDO = col;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = back_glow * 0.35 + vec3(1.0, 0.98, 0.95) * flash_amount * 0.55;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float back = clamp((-nl + 0.14) / 1.14, 0.0, 1.0);
	vec3 shadowed = mix(leak_color, vec3(1.0), ATTENUATION);
	// Subtle neutral-cream paper bounce (no orange/yellow shift)
	DIFFUSE_LIGHT += (front * shadowed + back * 0.06 * vec3(0.96, 0.94, 0.90) * shadowed) * LIGHT_COLOR * ALBEDO / PI;
}
