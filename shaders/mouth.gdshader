shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
instance uniform float open_amt = 0.0;
instance uniform float smile = 0.3;
instance uniform float teeth = 1.0;
global uniform float night_glow;
void fragment(){
	vec2 p = (UV - 0.5) * vec2(2.0, -2.0);
	float curve = smile * (p.x * p.x) * 0.55 - smile * 0.2;
	float y = p.y - curve;
	float halfw = 0.82;
	float env = sqrt(max(0.0, 1.0 - (p.x / halfw) * (p.x / halfw)));
	float top = env * (0.08 + open_amt * 0.22);
	float bot = -env * (0.08 + open_amt * 0.72);
	float ins = step(y, top) * step(bot, y) * step(abs(p.x), halfw);
	if (ins < 0.5) discard;
	float edge = min(top - y, y - bot);
	vec3 c = vec3(0.32, 0.05, 0.1);
	if (y < bot + env * open_amt * 0.45) c = vec3(0.92, 0.38, 0.42);
	if (teeth > 0.5 && y > top - 0.2 * open_amt - 0.02 && open_amt > 0.12) c = vec3(1.0, 0.98, 0.9);
	if (edge < 0.07) c = vec3(0.07, 0.05, 0.12);
	ALBEDO = c * c * mix(1.0, 0.55, night_glow);
}
