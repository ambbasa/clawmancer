shader_type canvas_item;

// Clean 1:1 neutral passthrough (blur, yellow color wash, vignette, and grain disabled)
uniform float focus_center : hint_range(0.0, 1.0) = 0.50;
uniform float focus_band : hint_range(0.05, 0.5) = 0.50;
uniform float max_blur_px : hint_range(0.0, 16.0) = 0.0;
uniform float vignette_strength : hint_range(0.0, 0.5) = 0.0;
uniform vec3 shadow_lift : source_color = vec3(0.0, 0.0, 0.0);
uniform float grain_strength : hint_range(0.0, 0.08) = 0.0;

void fragment() {
	COLOR = texture(TEXTURE, UV);
}
