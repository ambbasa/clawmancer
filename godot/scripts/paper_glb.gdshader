shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0);
// Official @papercraft Day shadow leak (#a0602c warm amber)
uniform vec3 leak_color : source_color = vec3(0.627, 0.376, 0.173);
uniform float wrap_amount : hint_range(0.0, 0.6) = 0.44;
uniform float fibre_strength : hint_range(0.0, 0.25) = 0.045;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.16;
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

float paper_field(vec2 uv) {
	vec2 q = uv * 34.0;
	float w = (vnoise(q * 0.20) - 0.5) * 0.9;
	float f1 = vnoise(q + vec2(w, -w));
	float f2 = vnoise(q * 2.5 + vec2(-w * 0.6, w * 0.8));
	float cloud = vnoise(uv * 7.0);
	return f1 * 0.45 + f2 * 0.30 + cloud * 0.25;
}

void fragment() {
	vec3 raw_tex = texture(albedo_tex, UV).rgb;
	// Lift dark baked shading in 3D hero textures so units read as bright illustrated cardstock
	vec3 lifted = pow(max(raw_tex, vec3(0.002)), vec3(0.76)) * 1.12;
	vec3 tex = clamp(lifted, vec3(0.0), vec3(1.15)) * tint_color.rgb;

	float f0 = paper_field(UV);
	float fx = paper_field(UV + vec2(0.007, 0.0));
	float fy = paper_field(UV + vec2(0.0, 0.007));

	tex *= 1.0 + (f0 - 0.5) * fibre_strength;

	// Subtle warm cream cardstock edge rim so folded 3D silhouettes pop cleanly
	float ndv = clamp(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.0, 1.0);
	float rim = pow(1.0 - ndv, 2.6) * rim_strength;
	tex = mix(tex, vec3(1.0, 0.93, 0.80), rim * 0.45);

	tex = mix(tex, vec3(1.0, 0.96, 0.88), flash_amount);

	NORMAL = normalize(NORMAL + (TANGENT * (f0 - fx) + BINORMAL * (f0 - fy)) * (fibre_strength * 1.6));
	ALBEDO = tex;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
	SPECULAR = 0.0;
	EMISSION = vec3(1.0, 0.94, 0.84) * flash_amount * 0.52;
}

void light() {
	float nl = dot(NORMAL, LIGHT);
	float front = clamp((nl + wrap_amount) / (1.0 + wrap_amount), 0.0, 1.0);
	float back = clamp((-nl + 0.16) / 1.16, 0.0, 1.0);
	// Soften self-shadowing slightly on miniature 3D units so limbs never turn muddy brown
	float soft_att = mix(0.32, 1.0, ATTENUATION);
	vec3 shadowed = mix(leak_color, vec3(1.0), soft_att);
	vec3 trans = vec3(1.0, 0.69, 0.44) * back * 0.14 * shadowed;
	DIFFUSE_LIGHT += (front * shadowed + trans) * LIGHT_COLOR * ALBEDO / PI;
}
