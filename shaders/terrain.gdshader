shader_type spatial;
render_mode specular_disabled;
global uniform float wetness;
global uniform float night_glow;
uniform sampler2D noise : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 grass : source_color = vec3(0.36, 0.66, 0.27);
uniform vec3 grass2 : source_color = vec3(0.52, 0.76, 0.3);
uniform vec3 sand : source_color = vec3(0.96, 0.86, 0.6);
uniform vec3 rock : source_color = vec3(0.5, 0.44, 0.42);
uniform vec3 snow : source_color = vec3(0.93, 0.97, 1.0);
uniform vec3 path : source_color = vec3(0.8, 0.66, 0.46);
uniform float snow_line = 999.0;
varying vec3 wp; varying vec3 wn; varying float road;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); road = COLOR.r; }
void fragment(){
	float n1 = texture(noise, wp.xz * 0.013).r;
	float n2 = texture(noise, wp.xz * 0.07 + n1 * 0.2).r;
	float n3 = texture(noise, wp.xz * 0.31).r;
	float h = wp.y + (n2 - 0.5) * 1.6;
	vec3 g = mix(grass, grass2, smoothstep(0.46, 0.5, n1 * 0.6 + n2 * 0.4));
	g *= 0.93 + 0.12 * step(0.56, n3);
	vec3 s = sand * (0.95 + 0.07 * step(0.5, n2)) * (1.0 - 0.18 * smoothstep(0.75, 0.2, wp.y));
	vec3 c = mix(s, g, smoothstep(1.9, 2.1, h));
	float sn = smoothstep(snow_line - 0.6, snow_line + 0.6, h + (n1 - 0.5) * 8.0);
	c = mix(c, snow * (0.94 + 0.06 * step(0.5, n2)), sn);
	float steep = 1.0 - wn.y + (n2 - 0.5) * 0.14;
	float strata = step(0.5, fract(wp.y * 0.45 + n2 * 0.7));
	c = mix(c, rock * (0.82 + 0.2 * strata + 0.12 * step(0.55, n3)), smoothstep(0.27, 0.31, steep));
	c = mix(c, mix(path, path * 0.88, step(0.52, n2)), smoothstep(0.42, 0.5, road + (n2 - 0.5) * 0.35) * (1.0 - sn * 0.7));
	ALBEDO = c * mix(1.0, 0.7, wetness);
	ROUGHNESS = 0.9;
}
void light(){
	float ndl = dot(NORMAL, LIGHT);
	float at = LIGHT_IS_DIRECTIONAL ? smoothstep(0.25, 0.6, ATTENUATION) : (smoothstep(0.03, 0.06, ATTENUATION) * 0.4 + smoothstep(0.18, 0.22, ATTENUATION) * 0.6) * max(ATTENUATION, 0.2);
	float lit = smoothstep(0.02, 0.1, ndl) * 0.6 + smoothstep(0.45, 0.55, ndl) * 0.4;
	DIFFUSE_LIGHT += lit * at * LIGHT_COLOR / PI;
	vec3 hv = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += smoothstep(0.5, 0.6, pow(max(dot(NORMAL, hv), 0.0), 40.0)) * wetness * 0.25 * at * LIGHT_COLOR / PI;
}
