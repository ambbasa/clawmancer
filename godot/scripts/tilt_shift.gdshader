shader_type canvas_item;

// xikhar/papercraft Law 6: Macro Tilt-Shift Lens (sharp center band, soft top/bottom miniature DOF)
uniform float focus_center : hint_range(0.0, 1.0) = 0.52;
uniform float focus_band : hint_range(0.05, 0.5) = 0.24;
uniform float max_blur_px : hint_range(0.0, 12.0) = 4.2;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.14;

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

	// Subtle optical lens vignette (never yellow/colored tint!)
	vec2 vc = uv - vec2(0.5);
	float vig = 1.0 - dot(vc, vc) * vignette_strength * 2.2;
	col.rgb *= clamp(vig, 0.78, 1.0);
	COLOR = col;
}
