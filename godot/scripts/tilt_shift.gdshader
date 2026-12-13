shader_type canvas_item;

uniform float band_size : hint_range(0.0, 0.35) = 0.12;
uniform float blur_strength : hint_range(0.0, 1.0) = 0.35;
uniform float grain_strength : hint_range(0.0, 0.15) = 0.025;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.22;

void fragment() {
	float band = max(smoothstep(band_size, 0.0, UV.y), smoothstep(1.0 - band_size, 1.0, UV.y));
	vec4 c = texture(TEXTURE, UV);
	if (band > 0.001) {
		vec2 px = TEXTURE_PIXEL_SIZE * (band * blur_strength * 8.0);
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
	float g = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453);
	c.rgb += (g - 0.5) * grain_strength;
	float dist = length((UV - vec2(0.5)) * vec2(1.15, 1.0));
	float vig = smoothstep(0.48, 1.08, dist) * vignette_strength;
	c.rgb *= (1.0 - vig);
	COLOR = c;
}
