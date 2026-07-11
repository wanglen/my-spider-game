shader_type spatial;
render_mode cull_back;

// Bold shonen toon for dungeon surfaces — warm stone paint, purple shadow bands, hatch, ink rim.

uniform vec4 albedo_color : source_color = vec4(0.72, 0.58, 0.48, 1.0);
uniform sampler2D albedo_texture : source_color, hint_default_white;
uniform bool use_albedo_texture = true;
uniform vec2 uv_scale = vec2(2.0, 2.0);

uniform vec4 shadow_color : source_color = vec4(0.18, 0.08, 0.22, 1.0);
uniform vec4 mid_color : source_color = vec4(0.42, 0.28, 0.32, 1.0);
uniform vec4 lit_color : source_color = vec4(0.92, 0.72, 0.55, 1.0);
uniform vec4 highlight_color : source_color = vec4(1.0, 0.88, 0.7, 1.0);

uniform float shade_threshold : hint_range(0.0, 1.0) = 0.4;
uniform float mid_threshold : hint_range(0.0, 1.0) = 0.12;
uniform float shade_softness : hint_range(0.001, 0.25) = 0.045;

uniform float rim_amount : hint_range(0.0, 2.0) = 0.35;
uniform float rim_threshold : hint_range(0.0, 1.0) = 0.62;
uniform vec4 rim_color : source_color = vec4(0.85, 0.4, 0.75, 1.0);

uniform float specular_intensity : hint_range(0.0, 2.0) = 0.25;
uniform float hatch_strength : hint_range(0.0, 1.0) = 0.4;
uniform float hatch_scale : hint_range(1.0, 120.0) = 18.0;

uniform float light_gain : hint_range(0.1, 2.0) = 0.65;
uniform float ambient_floor : hint_range(0.0, 0.5) = 0.12;
uniform float saturation_boost : hint_range(0.0, 1.5) = 0.2;

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 paint = albedo_color.rgb;
	if (use_albedo_texture) {
		paint *= texture(albedo_texture, uv).rgb;
	}
	float luma = dot(paint, vec3(0.299, 0.587, 0.114));
	paint = mix(vec3(luma), paint, 1.0 + saturation_boost);

	// Keep ambient contribution warm-dungeon, not neon.
	ALBEDO = mix(shadow_color.rgb, paint, 0.7);
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}

void light() {
	float ndotl = max(dot(NORMAL, LIGHT), 0.0);
	float mid_w = mix(
		step(mid_threshold, ndotl),
		smoothstep(mid_threshold - shade_softness, mid_threshold + shade_softness, ndotl),
		0.35
	);
	float lit_w = mix(
		step(shade_threshold, ndotl),
		smoothstep(shade_threshold - shade_softness, shade_threshold + shade_softness, ndotl),
		0.35
	);
	float hot_w = step(shade_threshold + 0.22, ndotl);

	vec3 tone = shadow_color.rgb;
	tone = mix(tone, mid_color.rgb, mid_w);
	tone = mix(tone, mix(ALBEDO, lit_color.rgb, 0.55), lit_w);
	tone = mix(tone, highlight_color.rgb, hot_w * 0.35);

	float shade_mask = 1.0 - mid_w;
	vec2 uv = UV * uv_scale;
	float hatch = step(0.36, abs(fract((uv.x + uv.y * 0.85) * hatch_scale) - 0.5));
	// Second hatch pass for denser manga wall shade.
	float hatch2 = step(0.4, abs(fract((uv.x * 0.7 - uv.y) * hatch_scale * 0.65) - 0.5));
	float hatch_mix = max(hatch, hatch2 * 0.65);
	tone = mix(tone, tone * vec3(0.55, 0.4, 0.62), hatch_mix * shade_mask * hatch_strength);

	float lux = min(length(LIGHT_COLOR) * length(ATTENUATION), 1.35) * light_gain;
	vec3 diffuse = tone * lux;
	diffuse += shadow_color.rgb * ambient_floor * 0.35;

	float rim = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	rim = pow(smoothstep(rim_threshold, 1.0, rim), 1.35) * rim_amount * lux;
	diffuse += rim_color.rgb * rim * 0.4;

	vec3 half_vec = normalize(VIEW + LIGHT);
	float spec = pow(clamp(dot(NORMAL, half_vec), 0.0, 1.0), 120.0);
	spec = step(0.88, spec) * specular_intensity * lit_w * lux;
	diffuse += highlight_color.rgb * spec * 0.45;

	DIFFUSE_LIGHT += diffuse;
	SPECULAR_LIGHT += vec3(0.0);
}
