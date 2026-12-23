shader_type spatial;
render_mode cull_disabled, specular_disabled, depth_draw_always;
global uniform float game_time;
global uniform float wave_amp;
global uniform vec3 sun_dir_g;
global uniform vec4 sun_col_g : source_color;
global uniform vec4 sky_hor_g : source_color;
global uniform vec4 sky_top_g : source_color;
global uniform float night_glow;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform sampler2D dtex : hint_depth_texture, filter_linear, repeat_disable;
uniform sampler2D stex : hint_screen_texture, filter_linear, repeat_disable;
uniform vec3 shallow : source_color = vec3(0.16, 0.8, 0.76);
uniform vec3 mid : source_color = vec3(0.02, 0.5, 0.7);
uniform vec3 deep : source_color = vec3(0.01, 0.22, 0.5);
varying vec3 wp; varying float crest;
// Must stay in step with Ocean.height() in src/world/ocean.gd
float wave(vec2 p, float t){
	return (sin(dot(p, vec2(0.0820, 0.0310)) + t * 0.90) * 0.55
		+ sin(dot(p, vec2(-0.0470, 0.1130)) + t * 1.25) * 0.35
		+ sin(dot(p, vec2(0.1910, 0.1370)) + t * 1.70) * 0.16
		+ sin(dot(p, vec2(0.0210, -0.0290)) + t * 0.55) * 0.60);
}
void vertex(){
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float far = 1.0 - smoothstep(250.0, 900.0, distance(w.xz, CAMERA_POSITION_WORLD.xz));
	float e = 0.6;
	float h = wave(w.xz, game_time);
	float hx = wave(w.xz + vec2(e, 0.0), game_time);
	float hz = wave(w.xz + vec2(0.0, e), game_time);
	float a = wave_amp * far;
	VERTEX.y += h * a;
	NORMAL = normalize(vec3((h - hx) * a / e, 1.0, (h - hz) * a / e));
	wp = w + vec3(0.0, h * a, 0.0);
	crest = h * a;
}
void fragment(){
	float d = textureLod(dtex, SCREEN_UV, 0.0).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	float scene = -v.z / v.w;
	float surf = -VERTEX.z;
	vec3 wview = normalize(wp - CAMERA_POSITION_WORLD);
	float thick = max(scene - surf, 0.0);
	float vdepth = thick * clamp(abs(wview.y) * 1.1 + 0.1, 0.0, 1.0);
	float t = game_time;
	float n = texture(noise, wp.xz * 0.018 + vec2(t * 0.007, t * 0.004)).r;
	float n2 = texture(noise, wp.xz * 0.045 - vec2(t * 0.012, -t * 0.009)).r;
	float n3 = texture(noise, wp.xz * 0.16 + vec2(-t * 0.02, t * 0.015)).r;
	vec2 off = (vec2(n2, n3) - 0.5) * 0.03 * clamp(thick * 0.3, 0.0, 1.0);
	vec3 below = texture(stex, SCREEN_UV + off).rgb;
	float q = vdepth + (n - 0.5) * 1.5;
	vec3 c = mix(shallow, mid, smoothstep(1.6, 2.2, q) * 0.6 + smoothstep(4.0, 4.8, q) * 0.4);
	c = mix(c, deep, smoothstep(7.0, 9.0, q) * 0.5 + smoothstep(12.0, 15.0, q) * 0.5);
	float day = clamp(sun_dir_g.y * 2.0 + 0.25, 0.0, 1.0);
	vec3 lightc = mix(sky_top_g.rgb * 0.5 + vec3(0.05, 0.07, 0.14), sun_col_g.rgb, day) ;
	c *= mix(vec3(0.35, 0.42, 0.62), vec3(1.0), day) * mix(vec3(1.0), sun_col_g.rgb, 0.45);
	vec3 nrm = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(n2 - 0.5, 0.0, n3 - 0.5) * 0.35);
	float fres = pow(1.0 - clamp(dot(nrm, -wview), 0.0, 1.0), 4.0);
	vec3 skyc = mix(sky_hor_g.rgb, sky_top_g.rgb, 0.35);
	c = mix(c, skyc, smoothstep(0.18, 0.8, fres) * 0.42);
	c = mix(c * 1.08, c * 0.86, smoothstep(0.45, 0.55, n2 * 0.6 + n3 * 0.4));
	c = mix(below, c, clamp(0.35 + vdepth * 0.3, 0.0, 1.0));
	// foam: shore rings, crests, drifting streaks
	float ring = sin(vdepth * 3.2 - t * 1.6 + n * 6.0) * 0.5 + 0.5;
	float shore = smoothstep(1.5, 0.0, vdepth) * step(0.42, ring * 0.6 + n3 * 0.55) + step(vdepth, 0.16 + n3 * 0.22);
	float cr = smoothstep(0.72, 0.76, crest * 0.5 + (n3 - 0.5) * 0.9 + (wave_amp - 0.7) * 0.16);
	float streak = smoothstep(0.7, 0.712, n2 * 0.55 + n3 * 0.45) * 0.3 * smoothstep(400.0, 60.0, surf);
	float foam = clamp(shore + cr * 0.85 + streak, 0.0, 1.0);
	c = mix(c, mix(vec3(0.42, 0.5, 0.68), vec3(1.0), day) * mix(vec3(1.0), sun_col_g.rgb, 0.3), foam);
	// sun / moon glitter
	vec3 hv = normalize(normalize(sun_dir_g) - wview);
	float sp = pow(max(dot(nrm, hv), 0.0), 260.0);
	float gl = smoothstep(0.35, 0.45, sp + (n3 - 0.55) * 0.5 * pow(max(dot(nrm, hv), 0.0), 24.0));
	c += gl * lightc * 0.9;
	ALBEDO = vec3(0.0);
	EMISSION = c * 0.82;
	ALPHA = 1.0;
	ROUGHNESS = 1.0;
}
