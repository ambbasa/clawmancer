shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform float rim_power : hint_range(1.0, 6.0) = 2.3;
uniform float rim_strength : hint_range(0.0, 3.0) = 1.85;
uniform float core_glow : hint_range(0.0, 3.0) = 0.85;
uniform float swirl_speed : hint_range(0.0, 5.0) = 2.0;

varying vec3 v_local_pos;
varying vec3 v_center_view;
varying vec3 v_frag_view;

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / max(dot(ba, ba), 1e-5), 0.0, 1.0);
	return length(pa - ba * h);
}

// 1. Fire Flame emblem (iconic blazing curved teardrop + distinct inner flame tongue)
float icon_fire(vec2 p) {
	p.y += 0.06;
	float t = clamp((p.y + 0.40) / 0.88, 0.0, 1.0);
	float w = mix(0.36, 0.02, pow(t, 0.82));
	float sway = sin(p.y * 5.0 + TIME * 2.8) * 0.04 * smoothstep(-0.15, 0.45, p.y);
	vec2 q = vec2((p.x - sway) / max(w, 0.022), (p.y + 0.02) / 0.44);
	float outer_d = (length(vec2(q.x, max(q.y, 0.0) * 1.0 + min(q.y, 0.0) * 1.25)) - 1.0) * 0.22;
	// Twin curved side licks for classic fantasy fire crest
	float lick_l = sd_segment(p, vec2(-0.16, -0.22), vec2(-0.24, 0.14)) - 0.075 * (1.0 - smoothstep(-0.1, 0.2, p.y));
	float lick_r = sd_segment(p, vec2( 0.18, -0.18), vec2( 0.22, 0.08)) - 0.068 * (1.0 - smoothstep(-0.1, 0.15, p.y));
	float body = min(outer_d, min(lick_l, lick_r));
	// Crisp inner core dark cutout so flame silhouette pops strongly
	vec2 qi = vec2((p.x - sway * 0.35) / 0.13, (p.y + 0.18) / 0.20);
	float inner_cut = length(qi) - 1.0;
	float outer_m = 1.0 - smoothstep(-0.018, 0.036, body);
	float cut_m = 1.0 - smoothstep(-0.12, 0.12, inner_cut);
	return clamp(outer_m * (1.0 - cut_m * 0.65), 0.0, 1.0);
}

// 2. Frost 6-point Snowflake emblem (60-degree radial fold + chevron crystal barbs)
float icon_frost(vec2 p) {
	float ang = atan(p.y, p.x);
	float r = length(p);
	float sector = 3.14159265 / 3.0;
	float a = abs(mod(ang + sector * 0.5, sector) - sector * 0.5);
	vec2 fp = vec2(cos(a), sin(a)) * r;
	float spoke = sd_segment(fp, vec2(0.0, 0.0), vec2(0.48, 0.0)) - 0.044;
	float barb1 = sd_segment(fp, vec2(0.24, 0.0), vec2(0.36, 0.125)) - 0.034;
	float barb2 = sd_segment(fp, vec2(0.35, 0.0), vec2(0.44, 0.082)) - 0.028;
	float hex_core = abs(r - 0.125) - 0.030;
	float d = min(min(spoke, barb1), min(barb2, hex_core));
	return 1.0 - smoothstep(-0.015, 0.034, d);
}

// 3. Volt Lightning Bolt emblem (bold razor-sharp Z thunderbolt)
float icon_volt(vec2 p) {
	float s1 = sd_segment(p, vec2( 0.16,  0.50), vec2(-0.20,  0.04)) - 0.078;
	float s2 = sd_segment(p, vec2(-0.20,  0.04), vec2( 0.17, -0.02)) - 0.068;
	float s3 = sd_segment(p, vec2( 0.17, -0.02), vec2(-0.18, -0.50)) - 0.072;
	float taper = smoothstep(0.54, 0.34, abs(p.y));
	float d = min(s1, min(s2, s3)) + (1.0 - taper) * 0.04;
	return 1.0 - smoothstep(-0.016, 0.034, d);
}

// 4. Heal Emerald Leaf + Radiant Vein emblem
float icon_heal(vec2 p) {
	float ca = 0.866;
	float sa = -0.500;
	vec2 lp = vec2(p.x * ca - p.y * sa, p.x * sa + p.y * ca);
	float lw = 0.27 * sqrt(max(1.0 - (lp.y / 0.46) * (lp.y / 0.46), 0.0));
	float leaf_edge = abs(abs(lp.x) - lw);
	float leaf_in = max(abs(lp.x) - lw, abs(lp.y) - 0.46);
	float stem = sd_segment(lp, vec2(0.0, -0.52), vec2(0.0, 0.38)) - 0.034;
	float vein_a = sd_segment(lp, vec2(0.0, -0.08), vec2( 0.16, 0.10)) - 0.024;
	float vein_b = sd_segment(lp, vec2(0.0, -0.08), vec2(-0.16, 0.10)) - 0.024;
	float vein_c = sd_segment(lp, vec2(0.0,  0.12), vec2( 0.12, 0.28)) - 0.022;
	float vein_d = sd_segment(lp, vec2(0.0,  0.12), vec2(-0.12, 0.28)) - 0.022;
	float outline_m = (1.0 - smoothstep(0.018, 0.056, leaf_edge)) * (1.0 - smoothstep(-0.02, 0.03, abs(lp.y) - 0.46));
	float fill_m = 1.0 - smoothstep(-0.02, 0.03, leaf_in);
	float vein_m = 1.0 - smoothstep(-0.012, 0.026, min(stem, min(min(vein_a, vein_b), min(vein_c, vein_d))));
	return clamp(fill_m * 0.38 + outline_m * 0.85 + vein_m * 0.95, 0.0, 1.0);
}

void vertex() {
	v_local_pos = VERTEX;
	v_center_view = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	v_frag_view = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 base = COLOR.rgb;
	vec3 n = normalize(NORMAL);
	vec3 v = normalize(VIEW);
	float ndotv = clamp(dot(n, v), 0.0, 1.0);
	float fresnel = pow(1.0 - ndotv, rim_power);
	float core = pow(ndotv, 1.9);

	// Camera-upright 2D coordinate inside the crystal sphere [-1, +1]
	vec3 rel_v = v_frag_view - v_center_view;
	float rad_v = max(length(rel_v), 0.001);
	vec2 icon_uv = rel_v.xy / rad_v;
	float inner_clip = 1.0 - smoothstep(0.68, 0.88, length(icon_uv));

	// Classify elemental orb type from per-instance COLOR.rgb + rich art-directed jewel tint
	float icon_val = 0.0;
	vec3 jewel_col = base;
	if (base.b > base.r && base.b > base.g) {
		icon_val = icon_frost(icon_uv * 1.12);
		jewel_col = vec3(0.04, 0.56, 1.00);
	} else if (base.g > base.r && base.g >= base.b) {
		icon_val = icon_heal(icon_uv * 1.12);
		jewel_col = vec3(0.06, 0.78, 0.24);
	} else if (base.g > base.r * 0.28) {
		icon_val = icon_volt(icon_uv * 1.12);
		jewel_col = vec3(1.00, 0.62, 0.02);
	} else {
		icon_val = icon_fire(icon_uv * 1.12);
		jewel_col = vec3(1.00, 0.16, 0.02);
	}
	icon_val *= inner_clip;

	// Subtle internal magical swirl behind the suspended elemental emblem
	vec3 p = normalize(v_local_pos + vec3(0.0001));
	float t = TIME * swirl_speed;
	float swirl = smoothstep(0.24, 0.88, 0.5 + 0.30 * sin(p.x * 10.0 + p.y * 7.0 + t) * cos(p.z * 8.0 - t * 0.7));

	// Crisp glass dome specular highlights
	vec3 light_dir = normalize(vec3(-0.42, 0.82, 0.42));
	float spec_main = pow(clamp(dot(n, normalize(light_dir + v)), 0.0, 1.0), 110.0);
	vec3 rim_dir = normalize(vec3(0.56, 0.48, -0.40));
	float spec_back = pow(clamp(dot(n, normalize(rim_dir + v)), 0.0, 1.0), 38.0);

	// Rich deeply-saturated jewel body so blazing white-gold elemental icon pops with ultra contrast!
	vec3 deep_jewel = jewel_col * 0.22;
	vec3 mid_jewel = jewel_col * 0.68;
	vec3 hot_icon = mix(jewel_col, vec3(1.0, 1.0, 0.96), 0.86);

	ALBEDO = mix(deep_jewel, mid_jewel, pow(ndotv, 1.15) * (0.74 + 0.26 * swirl));
	ROUGHNESS = 0.03;
	METALLIC = 0.06;
	SPECULAR = 0.98;

	float pulse = 0.93 + 0.07 * sin(TIME * 3.0 + v_center_view.x * 4.0);
	vec3 inner_halo = jewel_col * (core * core_glow * 0.55 * (0.75 + 0.25 * swirl));
	vec3 icon_em = hot_icon * (icon_val * 2.85 * pulse);
	vec3 jewel_rim = mix(jewel_col, vec3(1.0, 0.98, 0.92), 0.28) * (fresnel * rim_strength);
	vec3 glass_glint = vec3(1.0, 0.99, 0.95) * (spec_main * 1.55 + spec_back * 0.38);

	EMISSION = inner_halo + icon_em + jewel_rim + glass_glint;
}
