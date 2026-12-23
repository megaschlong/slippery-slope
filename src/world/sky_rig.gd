class_name SkyRig
extends Node3D
## Sun, sky, fog, weather particles, lightning. One rig serves both sea and shore.
var env := Environment.new()
var sun := DirectionalLight3D.new()
var moon := DirectionalLight3D.new()
var we := WorldEnvironment.new()
var rain: GPUParticles3D
var snow: GPUParticles3D
var splash: GPUParticles3D
var leaves: GPUParticles3D
var sky_mat := ShaderMaterial.new()
var ink: MeshInstance3D
var cur := {cloud = 0.35, storm = 0.0, rain = 0.0, snow = 0.0, fog = 0.0, wind = 0.35, wave = 0.55}
var flash := 0.0
var next_bolt := 6.0
var bolt: MeshInstance3D
var indoor := false
signal thunder

const KINDS := {
	clear = {cloud = 0.3, storm = 0.0, rain = 0.0, snow = 0.0, fog = 0.0, wind = 0.35, wave = 0.5},
	breeze = {cloud = 0.55, storm = 0.0, rain = 0.0, snow = 0.0, fog = 0.03, wind = 0.75, wave = 0.85},
	overcast = {cloud = 0.95, storm = 0.35, rain = 0.0, snow = 0.0, fog = 0.2, wind = 0.5, wave = 0.8},
	rain = {cloud = 1.0, storm = 0.55, rain = 0.6, snow = 0.0, fog = 0.35, wind = 0.7, wave = 1.0},
	storm = {cloud = 1.15, storm = 1.0, rain = 1.0, snow = 0.0, fog = 0.5, wind = 1.5, wave = 1.9},
	fog = {cloud = 0.8, storm = 0.2, rain = 0.0, snow = 0.0, fog = 1.0, wind = 0.12, wave = 0.3},
	snow = {cloud = 0.95, storm = 0.15, rain = 0.0, snow = 1.0, fog = 0.3, wind = 0.45, wave = 0.55},
}
# hour: [horizon, top, sun colour, energy, ambient]
const DAY := [
	[0.0, "1b2350", "0a0f2c", "8fa4e0", 0.0, "3c4a80"],
	[4.8, "2c2f63", "121a40", "8fa4e0", 0.0, "464f86"],
	[6.2, "ffb184", "4a6cb0", "ff9a5c", 0.8, "8c7ea6"],
	[8.0, "cfe6ee", "3a90dc", "ffe0a8", 1.0, "9fb4cf"],
	[12.0, "a8dcf2", "1f78d4", "fff4dc", 1.15, "a9c4dc"],
	[16.0, "d8e4e4", "2f7fd0", "ffe6b4", 1.1, "a8b4c8"],
	[18.2, "ff9a62", "5a55a5", "ff8a4a", 1.05, "9a7c9c"],
	[19.4, "a8567c", "2a2a66", "ff7a5a", 0.25, "5f5488"],
	[20.6, "2a2c60", "0f1538", "8fa4e0", 0.0, "424e86"],
	[24.0, "1b2350", "0a0f2c", "8fa4e0", 0.0, "3c4a80"],
]

func _ready() -> void:
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("noise", Mats.noise())
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	env.ssao_light_affect = 0.15
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_aerial_perspective = 0.0
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 120.0
	env.volumetric_fog_anisotropy = 0.6
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.04
	we.environment = env
	add_child(we)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 0.6
	sun.light_volumetric_fog_energy = 2.0
	add_child(sun)
	moon.light_color = Color("9db4ff")
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 110.0
	add_child(moon)
	ink = MeshInstance3D.new()
	var q := QuadMesh.new(); q.size = Vector2(1, 1)
	ink.mesh = q
	var im := Mats.outline(); im.render_priority = -100
	ink.material_override = im
	ink.extra_cull_margin = 16000.0
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ink)
	rain = _emitter(3200, 0.9, Vector3(0.03, 1.1, 0.03), Color(0.75, 0.86, 1.0, 0.5), Vector3(26, 1, 26), 30.0, 14.0)
	snow = _emitter(2600, 7.0, Vector3(0.11, 0.11, 0.11), Color(1, 1, 1, 0.95), Vector3(30, 6, 30), 2.4, 9.0)
	leaves = _emitter(70, 5.0, Vector3(0.22, 0.03, 0.12), Color("8fd05a"), Vector3(30, 5, 30), 0.8, 4.0)
	bolt = MeshInstance3D.new()
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	set_weather(G.weather, true)
	apply(0.0)

func _emitter(n: int, life: float, sz: Vector3, col: Color, ext: Vector3, fall: float, height: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n; p.lifetime = life; p.preprocess = life
	p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = ext
	m.direction = Vector3.DOWN; m.spread = 3.0
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = fall * 0.85; m.initial_velocity_max = fall * 1.15
	if fall < 5.0:
		m.turbulence_enabled = true; m.turbulence_noise_strength = 1.4; m.turbulence_noise_scale = 4.0
	p.process_material = m
	var bm := BoxMesh.new(); bm.size = sz
	bm.material = Mats.flat(col, true)
	p.draw_pass_1 = bm
	p.position.y = height
	p.set_meta("h", height)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.emitting = false
	add_child(p)
	return p

var target := {}
func set_weather(k: String, now := false) -> void:
	target = KINDS.get(k, KINDS.clear)
	if now: cur = target.duplicate()

func _process(dt: float) -> void:
	for k in cur: cur[k] = lerpf(cur[k], target[k], minf(1.0, dt * 0.35))
	apply(dt)

func apply(dt: float) -> void:
	var hr: float = G.hour
	var a: Array = DAY[0]; var b: Array = DAY[1]
	for i in DAY.size() - 1:
		if hr >= DAY[i][0] and hr <= DAY[i + 1][0]: a = DAY[i]; b = DAY[i + 1]
	var f := inverse_lerp(a[0], b[0], hr)
	f = f * f * (3.0 - 2.0 * f)
	var hor := Color(a[1]).lerp(Color(b[1]), f)
	var top := Color(a[2]).lerp(Color(b[2]), f)
	var sc := Color(a[3]).lerp(Color(b[3]), f)
	var en: float = lerpf(a[4], b[4], f)
	var am := Color(a[5]).lerp(Color(b[5]), f)
	var st: float = cur.storm
	var day := clampf(en, 0.0, 1.0)
	var grey := Color(0.36, 0.41, 0.48) * lerpf(0.3, 1.0, day)
	hor = hor.lerp(grey, st * 0.8); top = top.lerp(grey * 0.7, st * 0.8)
	var ang := (hr - 6.0) / 12.0 * PI
	var dir := Vector3(cos(ang) * 0.85, sin(ang), 0.42).normalized()
	sun.look_at_from_position(dir * 100.0, Vector3.ZERO, Vector3.UP if absf(dir.y) < 0.98 else Vector3.RIGHT)
	sun.light_color = sc
	sun.light_energy = en * (1.0 - st * 0.72)
	sun.visible = en > 0.01
	moon.look_at_from_position(-dir * 100.0 + Vector3(0, 20, 0), Vector3.ZERO)
	var night := clampf(1.0 - en / 0.6, 0.0, 1.0)
	moon.light_energy = night * 0.42 * (1.0 - st * 0.6)
	moon.visible = night > 0.02 and not sun.visible
	flash = maxf(0.0, flash - dt * 3.2)
	var fl := flash * (0.6 + 0.4 * sin(flash * 40.0))
	env.ambient_light_color = am.lerp(grey, st * 0.4)
	env.ambient_light_energy = lerpf(0.62, 0.62, day) + fl * 2.5
	env.fog_light_color = hor
	env.fog_density = 0.0004 + cur.fog * 0.009 + st * 0.0008
	env.fog_light_energy = 1.0
	env.volumetric_fog_density = 0.0 if G.quality < 2 else 0.0025 + cur.fog * 0.02
	env.volumetric_fog_enabled = G.quality >= 2
	env.volumetric_fog_albedo = hor.lerp(Color.WHITE, 0.4)
	sky_mat.set_shader_parameter("cloud", cur.cloud)
	sky_mat.set_shader_parameter("storm", st)
	sky_mat.set_shader_parameter("lightning", fl)
	Ocean.time += dt
	Ocean.amp = cur.wave
	var rs := RenderingServer
	rs.global_shader_parameter_set("game_time", Ocean.time)
	rs.global_shader_parameter_set("wave_amp", Ocean.amp)
	rs.global_shader_parameter_set("night_glow", maxf(night, st * 0.4))
	rs.global_shader_parameter_set("wetness", clampf(cur.rain * 1.3, 0.0, 1.0))
	rs.global_shader_parameter_set("wind_vec", G.wind)
	rs.global_shader_parameter_set("wind_power", cur.wind)
	rs.global_shader_parameter_set("sun_dir_g", dir)
	rs.global_shader_parameter_set("sun_col_g", sc)
	rs.global_shader_parameter_set("sky_hor_g", hor)
	rs.global_shader_parameter_set("sky_top_g", top)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var fwd := -cam.global_basis.z; fwd.y = 0
		var c := cam.global_position + fwd * 12.0
		var w3: Vector3 = Vector3(G.wind.x, 0, G.wind.y) * float(cur.wind)
		for q: Array in [[rain, cur.rain, 9.0], [snow, cur.snow, 3.0], [leaves, clampf(cur.wind - 0.55, 0, 1), 7.0]]:
			var p: GPUParticles3D = q[0]
			p.emitting = q[1] > 0.05 and not indoor
			p.amount_ratio = clampf(q[1], 0.05, 1.0)
			p.global_position = c + Vector3(0, p.get_meta("h"), 0) - w3 * 3.0
			var m: ParticleProcessMaterial = p.process_material
			m.gravity = w3 * q[2]
		rain.rotation = Vector3.ZERO
	if st > 0.8 and dt > 0.0:
		next_bolt -= dt
		if next_bolt < 0.0:
			next_bolt = randf_range(3.5, 11.0)
			strike()
	if flash < 0.4: bolt.visible = false

func strike() -> void:
	flash = 1.0
	thunder.emit()
	var cam := get_viewport().get_camera_3d()
	if cam:
		var k := MK.new()
		var fwd := -cam.global_basis.z; fwd.y = 0; fwd = fwd.normalized().rotated(Vector3.UP, randf_range(-0.6, 0.6))
		var p := cam.global_position + fwd * randf_range(180, 380); p.y = 170
		var pts: Array = [p]
		while p.y > 0.0:
			p += Vector3(randf_range(-14, 14), -randf_range(10, 24), randf_range(-14, 14)); pts.append(p)
		k.tube(pts, [1.6, 1.3, 1.0, 0.9, 0.8], Color(0.9, 0.95, 1.0), 5)
		bolt.mesh = k.mesh(Mats.flat(Color(2.2, 2.4, 3.0), true))
		bolt.visible = true
	var d := randf_range(0.3, 1.4)
	get_tree().create_timer(d).timeout.connect(func(): Snd.sfx("thunder", -2.0 if d < 0.8 else -7.0, randf_range(0.85, 1.1)))
