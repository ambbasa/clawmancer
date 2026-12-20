shader_type canvas_item;

uniform float band_size : hint_range(0.0, 0.35) = 0.11;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.32;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.20;
uniform float warm_lift : hint_range(0.0, 0.15) = 0.035;

void fragment() {
	float band = max(smoothstep(band_size, 0.0, UV.y), smoothstep(1.0 - band_size, 1.0, UV.y));
	vec4 c = texture(TEXTURE, UV);
	if (band > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * (band * blur_strength * 7.0);
		c = c * 0.25;
		c += texture(TEXTURE, UV + vec2(-px.x, -px.y)) * 0.0625;
		c += texture(TEXTURE, UV + vec2(0.0, -px.y)) * 0.125;
		c += texture(TEXTURE, UV + vec2(px.x, -px.y)) * 0.0625;
		c += texture(TEXTURE, UV + vec2(-px.x, 0.0)) * 0.125;
		c += texture(TEXTURE, UV + vec2(px.x, 0.0)) * 0.125;
		c += texture(TEXTURE, UV + vec2(-px.x, px.y)) * 0.0625;
		c += texture(TEXTURE, UV + vec2(0.0, px.y)) * 0.125;
		c += texture(TEXTURE, UV + vec2(px.x, px.y)) * 0.0625;
	}
	c.rgb *= vec3(1.0 + warm_lift, 1.0 + warm_lift * 0.45, 1.0 - warm_lift * 0.35);
	float dist = length((UV - vec2(0.5)) * vec2(1.15, 1.0));
	float vig = smoothstep(0.50, 1.10, dist) * vignette_strength;
	c.rgb *= (1.0 - vig);
	COLOR = c;
}
