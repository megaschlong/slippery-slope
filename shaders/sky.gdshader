shader_type sky;
global uniform float game_time;
global uniform vec4 sky_hor_g : source_color;
global uniform vec4 sky_top_g : source_color;
global uniform vec4 sun_col_g : source_color;
global uniform vec3 sun_dir_g;
global uniform float night_glow;
uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform float cloud = 0.35;
uniform float storm = 0.0;
uniform float lightning = 0.0;
float hash(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void sky(){
	vec3 d = EYEDIR;
	float y = max(d.y, 0.0);
	float b = floor(pow(y, 0.55) * 9.0 + hash(floor(d.xz * 0.0)) ) / 9.0;
	vec3 c = mix(sky_hor_g.rgb, sky_top_g.rgb, mix(pow(y, 0.55), b, 0.35));
	vec3 sd = normalize(sun_dir_g);
	float sdot = dot(d, sd);
	float day = smoothstep(-0.12, 0.1, sd.y);
	c += sun_col_g.rgb * (smoothstep(0.9, 1.0, sdot) * 0.22 + smoothstep(0.985, 0.9855, sdot) * 0.12) * day * (1.0 - storm * 0.8);
	c = mix(c, sun_col_g.rgb * 2.2, smoothstep(0.9975, 0.9978, sdot) * day * (1.0 - storm));
	// moon: opposite the sun, with a bite taken out of it
	float md = dot(d, -sd);
	float bite = dot(d, normalize(-sd + vec3(0.018, 0.012, 0.0)));
	c = mix(c, vec3(1.3, 1.28, 1.1), smoothstep(0.9982, 0.9984, md) * (1.0 - smoothstep(0.9988, 0.999, bite)) * night_glow);
	c += vec3(0.25, 0.3, 0.45) * smoothstep(0.975, 1.0, md) * night_glow * 0.5;
	if (d.y > 0.0) {
		vec2 g = d.xz / (d.y + 0.35) * 42.0;
		vec2 id = floor(g); float hs = hash(id);
		vec2 f = fract(g) - 0.5 - (vec2(hash(id + 3.0), hash(id + 7.0)) - 0.5) * 0.6;
		float star = step(0.93, hs) * smoothstep(0.09, 0.05, length(f)) * (0.6 + 0.4 * sin(game_time * 2.0 + hs * 90.0));
		c += star * night_glow * (1.0 - storm);
	}
	if (d.y > 0.015) {
		vec2 p = d.xz / (d.y + 0.12) * 0.11 + vec2(game_time * 0.0011, game_time * 0.0006);
		float n = texture(noise, p).r * 0.6 + texture(noise, p * 2.7 + 0.3).r * 0.28 + texture(noise, p * 7.0).r * 0.12;
		float th = 0.74 - cloud * 0.42;
		float m = smoothstep(th, th + 0.02, n);
		float sh = smoothstep(th + 0.05, th + 0.075, texture(noise, p + sd.xz * 0.012).r * 0.6 + texture(noise, p * 2.7 + 0.3).r * 0.28 + 0.06);
		vec3 lit = mix(mix(sky_hor_g.rgb, vec3(1.0), 0.72 * day), sun_col_g.rgb, 0.25 * day) * mix(0.28, 1.05, day);
		vec3 dark = mix(sky_top_g.rgb, lit, 0.55);
		vec3 cl = mix(lit, dark, sh);
		cl = mix(cl, vec3(0.2, 0.23, 0.29) * mix(0.35, 1.0, day), storm * 0.85);
		cl += lightning * vec3(0.8, 0.85, 1.0) * (0.4 + n);
		c = mix(c, cl, m * smoothstep(0.015, 0.09, d.y) * 0.96);
	}
	c += lightning * 0.25;
	COLOR = c;
}
