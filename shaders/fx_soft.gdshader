shader_type spatial;
// Billboard puff for particles: hard toon edge, two tones.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float ragged = 0.18;
void vertex(){
	mat4 mv = VIEW_MATRIX * mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = mv * mat4(vec4(s, 0.0, 0.0, 0.0), vec4(0.0, s, 0.0, 0.0), vec4(0.0, 0.0, s, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}
void fragment(){
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x);
	float r = length(p) + sin(a * 5.0 + COLOR.r * 20.0) * ragged * 0.5 + sin(a * 3.0) * ragged * 0.4;
	if (r > 0.8) discard;
	ALBEDO = COLOR.rgb * mix(1.0, 0.78, step(0.15, p.y - p.x * 0.4));
	ALPHA = COLOR.a;
}
