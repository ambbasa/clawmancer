shader_type canvas_item;

// Base diorama tilt-shift & warm obsidian framing (backward-compatible defaults)
uniform float band_size : hint_range(0.0, 0.35) = 0.145;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.42;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float warm_lift : hint_range(0.0, 0.15) = 0.025;

// Reactive Cinema Post-FX channels driven by WorldView + FeedbackBus (zero extra render passes)
uniform float chromatic_strength : hint_range(0.0, 0.035) = 0.0;
uniform float speedline_strength : hint_range(0.0, 1.0) = 0.0;
uniform float flash_strength : hint_range(0.0, 0.65) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.92, 0.72, 1.0);
uniform float ult_dim_strength : hint_range(0.0, 0.65) = 0.0;
uniform float zoom_punch : hint_range(0.0, 0.08) = 0.0;
uniform float fx_time = 0.0;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	// Subtle radial zoom punch on heavy impacts
	vec2 uv = vec2(0.5) + centered * (1.0 - zoom_punch);
	uv = clamp(uv, vec2(0.001), vec2(0.999));

	float band = max(smoothstep(band_size, 0.0, uv.y), smoothstep(1.0 - band_size, 1.0, uv.y));
	vec4 c = texture(TEXTURE, uv);

	if (band > 0.001 && blur_strength > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * (band * blur_strength * 7.0);
		c = c * 0.25;
		c += texture(TEXTURE, uv + vec2(-px.x, -px.y)) * 0.0625;
		c += texture(TEXTURE, uv + vec2(0.0, -px.y)) * 0.125;
		c += texture(TEXTURE, uv + vec2(px.x, -px.y)) * 0.0625;
		c += texture(TEXTURE, uv + vec2(-px.x, 0.0)) * 0.125;
		c += texture(TEXTURE, uv + vec2(px.x, 0.0)) * 0.125;
		c += texture(TEXTURE, uv + vec2(-px.x, px.y)) * 0.0625;
		c += texture(TEXTURE, uv + vec2(0.0, px.y)) * 0.125;
		c += texture(TEXTURE, uv + vec2(px.x, px.y)) * 0.0625;
	}

	// Radial RGB chromatic aberration punch on crits / ultimates / jackpots
	float dist = length(centered * vec2(1.15, 1.0));
	if (chromatic_strength > 0.0005) {
		vec2 dir = centered * (chromatic_strength * (0.45 + dist * 1.35));
		float r = texture(TEXTURE, clamp(uv + dir, vec2(0.001), vec2(0.999))).r;
		float b = texture(TEXTURE, clamp(uv - dir, vec2(0.001), vec2(0.999))).b;
		c.r = mix(c.r, r, 0.95);
		c.b = mix(c.b, b, 0.95);
	}

	// Warm diorama lift
	c.rgb *= vec3(1.0 + warm_lift, 1.0 + warm_lift * 0.45, 1.0 - warm_lift * 0.35);

	// Outer vignette + dramatic ultimate / finisher spotlight dim
	float vig = smoothstep(0.50, 1.10, dist) * vignette_strength;
	float ult_vig = smoothstep(0.24, 0.88, dist) * ult_dim_strength;
	c.rgb *= clamp(1.0 - vig - ult_vig, 0.18, 1.0);

	// Procedural anime radial speed-lines around outer periphery during heavy impacts
	if (speedline_strength > 0.01) {
		float ang = atan(centered.y, centered.x);
		float s1 = sin(ang * 44.0 + fx_time * 18.0);
		float s2 = sin(ang * 79.0 - fx_time * 11.0);
		float streak = smoothstep(0.68, 0.96, s1 * 0.62 + s2 * 0.38);
		float rim = smoothstep(0.36, 0.78, dist);
		c.rgb += flash_color.rgb * (streak * rim * speedline_strength * 0.58);
	}

	// WCAG-capped 2-frame impact flash tint
	if (flash_strength > 0.002) {
		c.rgb = mix(c.rgb, flash_color.rgb * 1.28, clamp(flash_strength, 0.0, 0.52));
	}

	COLOR = c;
}
