shader_type canvas_item;

// Papertrails-calibrated Macro Tilt-Shift Lens + ACES Matte Paper Photography Grade
uniform float focus_center : hint_range(0.0, 1.0) = 0.50;
uniform float focus_band : hint_range(0.05, 0.5) = 0.20;
uniform float max_blur_px : hint_range(0.0, 16.0) = 12.5;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.08;
uniform vec3 shadow_lift : source_color = vec3(0.227, 0.125, 0.047);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.008;

float screen_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

vec3 aces_fit(vec3 x) {
	return clamp((x * (2.51 * x + 0.03)) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0);
}

void fragment() {
	vec2 uv = UV;
	float dy = uv.y - focus_center;
	float dist = max(0.0, abs(dy) - focus_band * 0.5);
	float a = clamp(dist / 0.28, 0.0, 1.0);
	a = a * a * (3.0 - 2.0 * a) * 0.35 + a * 0.65;
	float near_gain = dy > 0.0 ? 1.55 : 1.0;
	float blur_amt = min(a * near_gain, 1.0);

	vec4 col = texture(TEXTURE, uv);
	if (blur_amt > 0.01 && max_blur_px > 0.1) {
		vec2 px = TEXTURE_PIXEL_SIZE * (blur_amt * max_blur_px);
		vec3 sum = vec3(0.0);
		float wsum = 0.0;
		for (int i = 0; i < 20; i++) {
			float fi = float(i);
			float r = pow((fi + 0.5) / 20.0, 0.75);
			float ang = fi * 2.39996323;
			vec2 off = vec2(cos(ang), sin(ang)) * (r * px);
			vec3 s = texture(TEXTURE, clamp(uv + off, vec2(0.0), vec2(1.0))).rgb;
			float sl = dot(s, vec3(0.299, 0.587, 0.114));
			float w = pow(max(r, 0.12), 0.66) * (1.0 + smoothstep(0.75, 1.25, sl) * 0.45);
			sum += s * w;
			wsum += w;
		}
		col.rgb = sum / max(wsum, 0.001);
	} else if (blur_amt < 0.08) {
		// Focus-band unsharp mask to restore crispness after MSAA
		vec2 p = TEXTURE_PIXEL_SIZE;
		vec3 blur4 = (
			texture(TEXTURE, uv + vec2(p.x, 0.0)).rgb +
			texture(TEXTURE, uv - vec2(p.x, 0.0)).rgb +
			texture(TEXTURE, uv + vec2(0.0, p.y)).rgb +
			texture(TEXTURE, uv - vec2(0.0, p.y)).rgb
		) * 0.25;
		vec3 detail = clamp(col.rgb - blur4, vec3(-0.18), vec3(0.18));
		col.rgb = max(col.rgb + detail * 0.26, vec3(0.0));
	}

	// Lateral gobo falloff: left side gently warmer/brighter, right side softly dimmer
	float t = (uv.x - 0.5) * 2.0;
	vec3 c = col.rgb * (1.0 - 0.12 * t) * vec3(1.0 - 0.025 * t, 1.0, 1.0 + 0.05 * t);

	// White-balance tint + ACES Filmic grade
	c *= vec3(1.03, 0.985, 0.975) * 0.96;
	c = aces_fit(c);

	float luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(luma), c, 0.94);
	c = clamp((c - 0.42) * 1.12 + 0.42, 0.0, 1.0);

	// Hue-masked sage-green pull (keeps grass/trees painterly paper green)
	float gm = smoothstep(0.10, 0.30, c.g - c.b) * smoothstep(-0.20, -0.05, c.g - c.r) * 0.40;
	luma = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, mix(vec3(luma), c, 0.45) * vec3(0.97, 1.0, 1.03), gm);

	// Warm umber shadow lift (stops darkest tones crushing to neutral black)
	c += shadow_lift * 0.035 * (1.0 - smoothstep(0.0, 0.45, luma));

	// Mild warm vignette (corners >= 0.72) + fine luma-shaped paper grain
	vec2 vc = uv - vec2(0.5);
	float vig = 1.0 - dot(vc, vc) * vignette_strength * 2.2;
	c *= clamp(vig, 0.72, 1.0);
	float grain = (screen_hash(FRAGCOORD.xy) - 0.5) * grain_strength * (1.0 - blur_amt * 0.75);
	c = clamp(c + vec3(grain), 0.0, 1.0);

	COLOR = vec4(c, col.a);
}
