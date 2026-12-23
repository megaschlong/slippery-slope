shader_type spatial;
// Full-screen ink pass: draws lines where depth or surface direction jumps.
render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled, cull_disabled, shadows_disabled, blend_mix;
uniform sampler2D dtex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D ntex : hint_normal_roughness_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color = vec3(0.07, 0.05, 0.12);
uniform float width = 1.35;
uniform float fade_far = 260.0;
void vertex(){ POSITION = vec4(VERTEX.xy * 2.0, 1.0, 1.0); }
float ld(vec2 uv, mat4 ip){ float d = textureLod(dtex, uv, 0.0).r; vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0); return -v.z / v.w; }
float tag(vec2 uv){ return step(abs(textureLod(ntex, uv, 0.0).w - 0.3), 0.06); }
vec3 nn(vec2 uv){ return textureLod(ntex, uv, 0.0).xyz * 2.0 - 1.0; }
void fragment(){
	vec2 px = width * vec2(VIEWPORT_SIZE.y / 1080.0) / VIEWPORT_SIZE;
	vec2 uv = SCREEN_UV;
	float c = ld(uv, INV_PROJECTION_MATRIX);
	float l = ld(uv - vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float r = ld(uv + vec2(px.x, 0.0), INV_PROJECTION_MATRIX);
	float u = ld(uv - vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float d = ld(uv + vec2(0.0, px.y), INV_PROJECTION_MATRIX);
	float lap = max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c)) / min(c, min(min(l, r), min(u, d)));
	float e = smoothstep(0.02, 0.045, lap);
	vec3 n0 = nn(uv);
	float nd = 0.0;
	nd = max(nd, 1.0 - dot(normalize(n0), normalize(nn(uv + vec2(px.x, 0.0)))));
	nd = max(nd, 1.0 - dot(normalize(n0), normalize(nn(uv + vec2(0.0, px.y)))));
	e = max(e, smoothstep(0.35, 0.6, nd) * smoothstep(70.0, 25.0, c) * 0.85);
	if (c > 3500.0) e = max(smoothstep(0.02, 0.045, lap), 0.0);
	e *= 1.0 - max(max(tag(uv), max(tag(uv - vec2(px.x, 0.0)), tag(uv + vec2(px.x, 0.0)))), max(tag(uv - vec2(0.0, px.y)), tag(uv + vec2(0.0, px.y))));
	float near = min(c, min(min(l, r), min(u, d)));
	ALBEDO = ink;
	ALPHA = e * mix(1.0, 0.25, smoothstep(40.0, fade_far, near)) * (1.0 - smoothstep(fade_far, fade_far * 3.0, near) * 0.8);
}
