shader_type spatial;
render_mode blend_add, depth_draw_never, cull_disabled, unshaded;

// Volumetric crepuscular sun shaft (3d-sky-rays inspired): soft edge fade, vertical decay, gentle dust shimmer
uniform vec4 ray_color : source_color = vec4(1.0, 0.93, 0.76, 0.14);
uniform float shimmer_speed = 0.45;

void fragment() {
	// Horizontal soft cylinder/beam falloff
	float edge_x = sin(clamp(UV.x, 0.0, 1.0) * 3.14159265);
	edge_x = pow(edge_x, 1.6);

	// Vertical attenuation: brighter near skylight, fades softly onto the workshop table
	float grad_y = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.12, UV.y);

	// Subtle slow drifting dust/light striations along the shaft
	float wave = 0.82 + 0.18 * sin(UV.x * 14.0 + TIME * shimmer_speed) * cos(UV.y * 6.0 - TIME * shimmer_speed * 0.7);

	// Fresnel fade so rays disappear smoothly when viewed edge-on
	float fres = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 0.65);

	float a = ray_color.a * edge_x * grad_y * wave * fres;
	ALBEDO = ray_color.rgb;
	ALPHA = clamp(a, 0.0, 0.35);
}
