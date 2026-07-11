shader_type spatial;
render_mode cull_front, unshaded, shadows_disabled, depth_draw_opaque;

// Screen-space ink outline (stable on thin skinned legs — avoids black shard spray).

uniform float outline_width : hint_range(0.0, 8.0) = 2.8;
uniform vec4 outline_color : source_color = vec4(0.04, 0.02, 0.07, 1.0);

void vertex() {
	vec3 view_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 n_xy = view_normal.xy;
	float n_len = length(n_xy);
	vec2 offset = n_len > 0.001 ? normalize(n_xy) : vec2(0.0);
	offset *= outline_width * clip.w;
	offset /= max(VIEWPORT_SIZE, vec2(1.0));
	clip.xy += offset * 2.0;
	POSITION = clip;
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
