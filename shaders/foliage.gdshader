shader_type spatial;
// Toon foliage: sways with the wind; UV2.x holds sway weight (0 at the trunk foot).
render_mode cull_disabled, specular_disabled;
global uniform float wind_power;
global uniform vec2 wind_vec;
global uniform float game_time;
global uniform float wetness;
uniform float snow = 0.0;
uniform float rough = 0.9; // 0.3 tells outline.gdshader to draw no ink here
varying float up;
vec3 lin(vec3 c){ return pow(c, vec3(2.2)); }
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	float ph = dot(w.xz, vec2(0.21, 0.17));
	float s = sin(game_time * (1.3 + wind_power) + ph) * 0.5 + sin(game_time * 3.1 + ph * 2.0 + VERTEX.x) * 0.2 + 0.6;
	vec3 push = vec3(wind_vec.x, 0.0, wind_vec.y) * s * wind_power * UV2.x;
	VERTEX += (inverse(mat3(MODEL_MATRIX)) * push);
	up = NORMAL.y;
}
void fragment(){
	vec3 c = lin(COLOR.rgb);
	c = mix(c, vec3(0.9, 0.95, 1.0), snow * smoothstep(0.25, 0.35, up));
	ALBEDO = c * mix(1.0, 0.75, wetness);
	ROUGHNESS = rough;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	BACKLIGHT = c * 0.35;
}
void light(){
	float ndl = dot(NORMAL, LIGHT);
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.2, 0.6, ATTENUATION) : ATTENUATION;
	float lit = smoothstep(-0.05, 0.02, ndl) * 0.6 + smoothstep(0.42, 0.5, ndl) * 0.4;
	DIFFUSE_LIGHT += lit * at * LIGHT_COLOR / PI;
	float back = smoothstep(0.1, 0.5, -ndl) * at;
	DIFFUSE_LIGHT += back * BACKLIGHT * LIGHT_COLOR / PI;
}
