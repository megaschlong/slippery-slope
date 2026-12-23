shader_type spatial;
// Shared cel shader for everything solid. Colour comes from the vertices; vertex alpha
// below 0.5 marks "lit window / lamp" areas that glow at night.
render_mode cull_back, specular_disabled;
global uniform float night_glow;
global uniform float wetness;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform float flash = 0.0;
uniform float gloss = 0.25;
uniform float rim = 0.35;
varying vec3 wpos;
vec3 lin(vec3 c){ return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
void vertex(){ wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec3 c = lin(COLOR.rgb) * tint.rgb;
	c *= mix(1.0, 0.72, wetness * 0.8 * smoothstep(0.2, 0.9, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y));
	ALBEDO = mix(c, vec3(1.0), flash);
	ROUGHNESS = 0.8;
	if (COLOR.a < 0.5) { EMISSION = lin(COLOR.rgb) * (0.15 + night_glow * 2.6); }
	EMISSION += vec3(flash * 0.8);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION += c * smoothstep(0.45, 0.55, f) * rim * 0.35 * (1.0 - night_glow * 0.6);
}
void light(){
	float ndl = dot(NORMAL, LIGHT);
	float a = ATTENUATION;
	float lit = smoothstep(0.02, 0.07, ndl) * 0.62 + smoothstep(0.48, 0.54, ndl) * 0.38;
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.25, 0.6, a) : (smoothstep(0.02, 0.05, a) * 0.35 + smoothstep(0.16, 0.2, a) * 0.65) * max(a, 0.25);
	DIFFUSE_LIGHT += lit * at * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float s = pow(max(dot(NORMAL, h), 0.0), 48.0);
	SPECULAR_LIGHT += smoothstep(0.45, 0.55, s) * (gloss + wetness * 0.35) * at * LIGHT_COLOR / PI;
}
