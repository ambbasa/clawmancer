shader_type canvas_item;

// Macro Tilt-Shift Lens + Subtle Painterly Filmic Contrast & Warm/Cool Split Grading
uniform float focus_center : hint_range(0.0, 1.0) = 0.52;
uniform float focus_band : hint_range(0.05, 0.5) = 0.25;
uniform float max_blur_px : hint_range(0.0, 12.0) = 3.8;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.15;

void fragment() {
	vec2 uv = UV;
	float dist = max(0.0, abs(uv.y - focus_center) - focus_band);
	float blur_amt = clamp(dist / 0.28, 0.0, 1.0);
	blur_amt = blur_amt * blur_amt;

	vec4 col = texture(TEXTURE, uv);
	if (blur_amt > 0.01 && max_blur_px > 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE * (blur_amt * max_blur_px);
		vec4 sum = col * 0.28;
		sum += texture(TEXTURE, uv + vec2( px.x,  0.0)) * 0.12;
		sum += texture(TEXTURE, uv + vec2(-px.x,  0.0)) * 0.12;
		sum += texture(TEXTURE, uv + vec2( 0.0,  px.y)) * 0.12;
		sum += texture(TEXTURE, uv + vec2( 0.0, -px.y)) * 0.12;
		sum += texture(TEXTURE, uv + vec2( px.x,  px.y) * 0.75) * 0.06;
		sum += texture(TEXTURE, uv + vec2(-px.x,  px.y) * 0.75) * 0.06;
		sum += texture(TEXTURE, uv + vec2( px.x, -px.y) * 0.75) * 0.06;
		sum += texture(TEXTURE, uv + vec2(-px.x, -px.y) * 0.75) * 0.06;
		col = sum;
	}

	// Crisp S-curve micro-contrast & gentle warm-highlight / cool-shadow painterly polish
	vec3 c = col.rgb;
	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, 1.08);
	vec3 shadow_tint = vec3(0.95, 0.97, 1.04);
	vec3 hi_tint = vec3(1.03, 1.01, 0.97);
	c *= mix(shadow_tint, hi_tint, smoothstep(0.18, 0.78, luma));
	c = clamp((c - 0.5) * 1.05 + 0.5, 0.0, 1.0);

	// Soft optical vignette
	vec2 vc = uv - vec2(0.5);
	float vig = 1.0 - dot(vc, vc) * vignette_strength * 2.1;
	c *= clamp(vig, 0.80, 1.0);

	COLOR = vec4(c, col.a);
}
