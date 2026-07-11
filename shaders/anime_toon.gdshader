shader_type spatial;
render_mode cull_back;

// Option D shonen toon — cel bands that still darken with the dungeon lights.

uniform vec4 albedo_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white;
uniform bool use_albedo_texture = true;

uniform vec4 shadow_color : source_color = vec4(0.07, 0.02, 0.12, 1.0);
uniform vec4 mid_color : source_color = vec4(0.18, 0.06, 0.28, 1.0);
uniform vec4 lit_color : source_color = vec4(0.55, 0.22, 0.65, 1.0);
uniform vec4 highlight_color : source_color = vec4(0.75, 0.45, 0.85, 1.0);

uniform float shade_threshold : hint_range(0.0, 1.0) = 0.42;
uniform float mid_threshold : hint_range(0.0, 1.0) = 0.1;
uniform float shade_softness : hint_range(0.001, 0.2) = 0.04;

uniform float rim_amount : hint_range(0.0, 2.0) = 0.55;
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.55;
uniform vec4 rim_color : source_color = vec4(0.7, 0.25, 0.75, 1.0);

uniform float specular_intensity : hint_range(0.0, 2.0) = 0.45;
uniform float hatch_strength : hint_range(0.0, 1.0) = 0.55;
uniform float hatch_scale : hint_range(1.0, 80.0) = 26.0;

uniform float emission_strength : hint_range(0.0, 4.0) = 0.0;
uniform vec4 emission_color : source_color = vec4(1.0, 0.28, 0.1, 1.0);

uniform float light_gain : hint_range(0.1, 2.0) = 0.55;
uniform float ambient_floor : hint_range(0.0, 0.4) = 0.08;

void fragment() {
	vec3 paint = albedo_color.rgb;
	if (use_albedo_texture) {
		vec4 tex = texture(albedo_texture, UV);
		paint *= tex.rgb;
	}
	// Bias toward shadow purple so ambient contribution stays dungeon-dark.
	ALBEDO = mix(shadow_color.rgb, paint, 0.55);
	EMISSION = emission_color.rgb * emission_strength;
	ROUGHNESS = 0.95;
	METALLIC = 0.0;
}

void light() {
	float ndotl = max(dot(NORMAL, LIGHT), 0.0);
	float mid_w = smoothstep(mid_threshold - shade_softness, mid_threshold + shade_softness, ndotl);
	float lit_w = smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndotl);
	mid_w = mix(step(mid_threshold, ndotl), mid_w, 0.35);
	lit_w = mix(step(shade_threshold, ndotl), lit_w, 0.35);
	float hot_w = step(shade_threshold + 0.2, ndotl);

	vec3 paint = ALBEDO;
	vec3 tone = shadow_color.rgb;
	tone = mix(tone, mid_color.rgb, mid_w);
	tone = mix(tone, mix(paint, lit_color.rgb, 0.75), lit_w);
	tone = mix(tone, highlight_color.rgb, hot_w * 0.45);

	float shade_mask = 1.0 - mid_w;
	float hatch = step(0.34, abs(fract((UV.x * 1.1 + UV.y) * hatch_scale) - 0.5));
	tone = mix(tone, tone * vec3(0.5, 0.35, 0.65), hatch * shade_mask * hatch_strength);

	// Scene light strength — keeps the spider dim in dark halls.
	float lux = length(LIGHT_COLOR) * length(ATTENUATION);
	lux = min(lux, 1.25) * light_gain;

	vec3 diffuse = tone * lux;
	diffuse += shadow_color.rgb * ambient_floor * ATTENUATION * 0.25;

	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	rim = pow(smoothstep(rim_threshold, 1.0, rim), 1.3) * rim_amount * lux;
	diffuse += rim_color.rgb * rim * 0.5;

	vec3 half_vec = normalize(VIEW + LIGHT);
	float spec = pow(clamp(dot(NORMAL, half_vec), 0.0, 1.0), 160.0);
	spec = step(0.85, spec) * specular_intensity * lit_w * lux;
	diffuse += highlight_color.rgb * spec * 0.6;

	DIFFUSE_LIGHT += diffuse;
	SPECULAR_LIGHT += vec3(0.0);
}
