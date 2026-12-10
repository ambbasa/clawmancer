shader_type canvas_item;

// Papertrails-inspired Miniature Tilt-Shift DOF + Warm Storybook Film Grading
uniform float focus_center : hint_range(0.0, 1.0) = 0.53;
uniform float focus_band : hint_range(0.05, 0.5) = 0.46;
uniform float max_blur_px : hint_range(0.0, 16.0) = 1.5;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.14;
uniform vec3 shadow_lift : source_color = vec3(0.227, 0.125, 0.047);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.010;
uniform float sharpen_strength : hint_range(0.0, 0.6) = 0.28;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	float dist = abs(UV.y - focus_center);
	// Asymmetric miniature lens: top horizon blurs slightly faster than bottom foreground
	float top_boost = UV.y < focus_center ? 1.18 : 0.92;
	float blur_amt = smoothstep(focus_band * 0.5, focus_band * 0.5 + 0.30, dist * top_boost);
	float r = blur_amt * max_blur_px;

	vec3 col;
	if (r > 0.25) {
		// 9-tap soft circular bokeh kernel
		vec3 acc = texture(TEXTURE, UV).rgb * 0.20;
		acc += texture(TEXTURE, UV + vec2( r,  0.0) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2(-r,  0.0) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2( 0.0,  r) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2( 0.0, -r) * px).rgb * 0.10;
		float d = r * 0.7071;
		acc += texture(TEXTURE, UV + vec2( d,  d) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2(-d,  d) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2( d, -d) * px).rgb * 0.10;
		acc += texture(TEXTURE, UV + vec2(-d, -d) * px).rgb * 0.10;
		col = acc;
	} else {
		vec3 c = texture(TEXTURE, UV).rgb;
		if (sharpen_strength > 0.001) {
			vec3 n = texture(TEXTURE, UV + vec2(0.0, -px.y)).rgb;
			vec3 s = texture(TEXTURE, UV + vec2(0.0,  px.y)).rgb;
			vec3 e = texture(TEXTURE, UV + vec2( px.x, 0.0)).rgb;
			vec3 w = texture(TEXTURE, UV + vec2(-px.x, 0.0)).rgb;
			vec3 blur_c = (n + s + e + w) * 0.25;
			col = clamp(c + (c - blur_c) * sharpen_strength * (1.0 - blur_amt), 0.0, 1.0);
		} else {
			col = c;
		}
	}

	// Warm Papertrails storybook grade: subtle shadow umber lift + gentle contrast + saturation polish
	float luma = dot(col, vec3(0.299, 0.587, 0.114));
	float shadow_mask = pow(1.0 - clamp(luma, 0.0, 1.0), 2.2);
	col += shadow_lift * shadow_mask * 0.025;
	col = (col - 0.5) * 1.07 + 0.5;
	float luma2 = dot(col, vec3(0.299, 0.587, 0.114));
	col = mix(vec3(luma2), col, 0.96);

	// Soft warm vignette framing the diorama
	vec2 vc = (UV - 0.5) * vec2(1.15, 1.0);
	float vig = smoothstep(0.42, 0.92, length(vc));
	col = mix(col, col * vec3(0.84, 0.77, 0.68), vig * vignette_strength * 2.2);

	// Fine organic paper grain
	if (grain_strength > 0.0005) {
		float g = hash12(floor(FRAGCOORD.xy * 0.75)) - 0.5;
		col += vec3(g) * grain_strength;
	}

	COLOR = vec4(clamp(col, 0.0, 1.0), 1.0);
}
