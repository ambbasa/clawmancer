shader_type canvas_item;

uniform bool enabled = true;
uniform float color_steps = 18.0;
uniform float dither_strength = 0.032;
uniform float outline_threshold = 0.16;
uniform vec4 outline_color : source_color = vec4(0.08, 0.06, 0.13, 1.0);

float bayer4(ivec2 p) {
	int x = p.x & 3;
	int y = p.y & 3;
	int idx = y * 4 + x;
	const float m[16] = float[16](
		 0.0,  8.0,  2.0, 10.0,
		12.0,  4.0, 14.0,  6.0,
		 3.0, 11.0,  1.0,  9.0,
		15.0,  7.0, 13.0,  5.0
	);
	return (m[idx] / 16.0) - 0.5;
}

float luma(vec3 c) {
	return dot(c, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	if (!enabled) {
		COLOR = base;
	} else {
		vec2 px = TEXTURE_PIXEL_SIZE;
		vec3 c_c = base.rgb;
		vec3 c_l = texture(TEXTURE, UV + vec2(-px.x, 0.0)).rgb;
		vec3 c_r = texture(TEXTURE, UV + vec2( px.x, 0.0)).rgb;
		vec3 c_u = texture(TEXTURE, UV + vec2(0.0, -px.y)).rgb;
		vec3 c_d = texture(TEXTURE, UV + vec2(0.0,  px.y)).rgb;

		// Crisp 1-pixel edge outline in low-res SubViewport pixel space
		float edge = max(
			max(length(c_c - c_l), length(c_c - c_r)),
			max(length(c_c - c_u), length(c_c - c_d))
		);

		// Bayer 4x4 ordered dithering + stepped color quantization
		ivec2 pix = ivec2(floor(UV / px));
		float d = bayer4(pix) * dither_strength;
		vec3 col = clamp(c_c + vec3(d), 0.0, 1.0);
		col = floor(col * color_steps + 0.5) / color_steps;

		// Only darken outer/darker side of high-contrast edges for clean pixel art outlines
		float lc = luma(c_c);
		float neighbor_max = max(max(luma(c_l), luma(c_r)), max(luma(c_u), luma(c_d)));
		if (edge > outline_threshold && lc <= neighbor_max + 0.02) {
			col = mix(col, outline_color.rgb, 0.68);
		}
		COLOR = vec4(col, base.a);
	}
}
