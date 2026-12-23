class_name Island
extends Node3D
## Builds one island from its World entry. detail=true gives the walkable version with
## collision; detail=false gives the cheaper silhouette used on the sea chart.
var id := ""
var def := {}
var detail := true
var noise := FastNoiseLite.new()
var R := 100.0
var N := 0
var cell := 1.6
var hs := PackedFloat32Array()
var pads: Array = [] # [x, z, radius, height]
var roads: Array = [] # [a, b, width]
var dock_at := Vector3.ZERO # shore end of the pier
var dock_dir := Vector3.FORWARD
var pier_end := Vector3.ZERO
var half := 0.0
var lamps: Array = []
var blocked: Array = [] # [pos, radius] that scattering must avoid
var is_deck := false

static func make(island: String, full: bool) -> Island:
	var i := Island.new()
	i.id = island; i.detail = full
	i.build()
	return i

func raw(x: float, z: float) -> float:
	if is_deck:
		var d: Vector2 = def.deck
		var taper := 1.0 - 0.75 * pow(clampf((-z - d.y * 0.45) / (d.y * 0.55), 0.0, 1.0), 2.0)
		return def.deck_h if absf(x) < d.x * taper and absf(z) < d.y else -14.0
	var dd := Vector2(x, z).length()
	var a := atan2(z, x)
	var edge := R * (0.9 + 0.13 * noise.get_noise_2d(cos(a) * 90.0 + 500.0, sin(a) * 90.0) * 2.0)
	var m := 1.0 - smoothstep(edge * 0.68, edge * 1.16, dd)
	var h := lerpf(-11.0, 3.4, m) - maxf(0.0, dd - edge * 1.02) * 0.5
	h += (noise.get_noise_2d(x * 1.3, z * 1.3) * 0.5 + 0.35) * def.hills * smoothstep(0.55, 0.95, m)
	for p: Array in def.peaks:
		var q := Vector2(x - p[0], z - p[1]).length()
		var f := maxf(0.0, 1.0 - q / (p[3] * 1.35))
		var pk: float = p[2] * f * f * (3.0 - 2.0 * f) * (1.0 + 0.16 * noise.get_noise_2d(x * 3.0, z * 3.0))
		if def.get("crater", false): pk = minf(pk, p[2] * 0.74 - maxf(0.0, 13.0 - q) * 0.9)
		h += pk * smoothstep(0.1, 0.6, m)
	return h

func shaped(x: float, z: float) -> float:
	var h := raw(x, z)
	if is_deck: return h
	for r: Array in roads:
		var a: Vector2 = r[0]; var b: Vector2 = r[1]
		var p := Vector2(x, z)
		var c := Geometry2D.get_closest_point_to_segment(p, a, b)
		var d := p.distance_to(c)
		if d < 7.0:
			var t := a.distance_to(c) / maxf(a.distance_to(b), 0.1)
			h = lerpf(h, lerpf(r[3], r[4], t), 1.0 - smoothstep(2.0, 7.0, d))
	for q: Array in pads:
		var d := Vector2(x - q[0], z - q[1]).length()
		if d < q[2] * 1.7: h = lerpf(h, q[3], 1.0 - smoothstep(q[2] * 0.85, q[2] * 1.7, d))
	return h

## Ground height at a world position (island sits at its own origin).
func ground(x: float, z: float) -> float:
	if is_deck:
		return raw(x, z)
	var fx := (x + half) / cell
	var fz := (z + half) / cell
	var ix := int(floorf(fx)); var iz := int(floorf(fz))
	if ix < 0 or iz < 0 or ix >= N - 1 or iz >= N - 1: return -12.0
	var u := fx - ix; var v := fz - iz
	var a := hs[iz * N + ix]; var b := hs[iz * N + ix + 1]
	var c := hs[(iz + 1) * N + ix]; var d := hs[(iz + 1) * N + ix + 1]
	return lerpf(lerpf(a, b, u), lerpf(c, d, u), v)

func poi(k: String) -> Vector3:
	if k == "dock": return dock_at
	var p: Vector2 = def.pois.get(k, Vector2.ZERO)
	return Vector3(p.x, ground(p.x, p.y), p.y)

func build() -> void:
	def = World.ISLANDS[id]
	name = "Island_" + id
	R = def.r
	is_deck = def.style == "deck"
	noise.seed = def.seed; noise.frequency = 0.012; noise.fractal_octaves = 3
	var rng := RandomNumberGenerator.new(); rng.seed = def.seed
	cell = 1.6 if detail else 5.0
	half = R * 1.4
	N = int(half * 2.0 / cell) + 1
	half = (N - 1) * cell * 0.5
	# buildings first: they decide which ground must be level
	var kit := MK.new()
	var infos: Array = []
	for b: Array in def.b:
		var k := MK.new()
		var info := Buildings.build(k, b[0], b[4], rng)
		infos.append([b, info, k])
		if info.pad > 0.0 and not is_deck:
			var h := maxf(raw(b[1], b[2]), 2.7)
			pads.append([float(b[1]), float(b[2]), float(info.pad), h])
		if info.pad > 0.0 or is_deck: blocked.append([Vector2(b[1], b[2]), maxf(info.pad, 6.0)])
	for i in pads.size(): # neighbouring pads share a level so nobody trips over a zoning dispute
		for j in i:
			if Vector2(pads[i][0] - pads[j][0], pads[i][1] - pads[j][1]).length() < (pads[i][2] + pads[j][2]) * 1.15: pads[i][3] = lerpf(pads[j][3], pads[i][3], 0.25)
	_place_dock()
	if not is_deck: _place_roads()
	_terrain()
	for q: Array in infos:
		var b: Array = q[0]; var info: Dictionary = q[1]; var k: MK = q[2]
		var y := ground(b[1], b[2])
		var tf := MK.rt(Vector3(b[1], y, b[2]), Vector3(0, b[3], 0))
		_merge(kit, k, tf)
		if detail: _finish_building(b, info, tf)
		if b[0] == "lift": _lift(kit, b, y)
	if not is_deck: _pier(kit)
	else: _hull(kit)
	var mi := kit.inst(); mi.name = "Buildings"; add_child(mi)
	if not is_deck: _scatter(rng)
	if detail: _props(rng)

func _merge(dst: MK, src: MK, tf: Transform3D) -> void:
	var base := dst.v.size()
	dst.v.append_array(tf * src.v)
	var bt := Transform3D(tf.basis, Vector3.ZERO)
	dst.n.append_array(bt * src.n)
	dst.c.append_array(src.c); dst.w.append_array(src.w)
	assert(dst.v.size() == base + src.v.size())

func _place_dock() -> void:
	var d: Vector2 = (def.dock as Vector2).normalized()
	dock_dir = Vector3(d.x, 0, d.y)
	if is_deck:
		dock_at = Vector3((def.deck as Vector2).x - 2.5, def.deck_h, 12.0 if id == "yacht" else 66.0)
		pier_end = dock_at + dock_dir * 14.0
		return
	var t := R * 0.4
	while t < R * 1.4 and raw(d.x * t, d.y * t) > 1.0: t += 1.0
	dock_at = Vector3(d.x * t, 1.7, d.y * t)
	pier_end = dock_at + dock_dir * 26.0
	pads.append([d.x * (t - 4.0), d.y * (t - 4.0), 5.0, 1.9])
	blocked.append([Vector2(d.x * t, d.y * t), 9.0])

func _place_roads() -> void:
	var hub: Vector2 = def.pois.square
	var lv := func(p: Vector2) -> float:
		for q: Array in pads:
			if Vector2(q[0], q[1]).distance_to(p) < q[2]: return q[3]
		return maxf(raw(p.x, p.y), 2.3)
	var go := func(a: Vector2, b: Vector2):
		var n := maxi(1, int(a.distance_to(b) / 12.0))
		for i in n:
			var p := a.lerp(b, float(i) / n); var q := a.lerp(b, float(i + 1) / n)
			roads.append([p, q, 3.0, lv.call(p), lv.call(q)])
	go.call(Vector2(dock_at.x, dock_at.z) - (def.dock as Vector2).normalized() * 4.0, hub)
	for k: String in def.pois:
		if k in ["square", "beach", "woods", "east", "cave", "camp", "vault", "server", "court", "lift"]: continue
		go.call(hub, def.pois[k])
	if def.pois.has("gate"): go.call(def.pois.gate, def.pois.camp)

func _terrain() -> void:
	hs.resize(N * N)
	var vs := PackedVector3Array(); vs.resize(N * N)
	var ns := PackedVector3Array(); ns.resize(N * N)
	var cs := PackedColorArray(); cs.resize(N * N)
	if is_deck: return
	for j in N:
		var z := j * cell - half
		for i in N: hs[j * N + i] = shaped(i * cell - half, z)
	for j in N:
		var z := j * cell - half
		for i in N:
			var x := i * cell - half
			var h := hs[j * N + i]
			vs[j * N + i] = Vector3(x, h, z)
			ns[j * N + i] = Vector3(hs[j * N + maxi(i - 1, 0)] - hs[j * N + mini(i + 1, N - 1)], 2.0 * cell, hs[maxi(j - 1, 0) * N + i] - hs[mini(j + 1, N - 1) * N + i]).normalized()
			var rd := 9.0
			for r: Array in roads:
				var p := Vector2(x, z)
				if absf(p.x - r[0].x) > 16.0 or absf(p.y - r[0].y) > 16.0: continue
				rd = minf(rd, p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])))
			cs[j * N + i] = Color(1.0 - smoothstep(1.2, 3.4, rd), 0, 0)
	var ix := PackedInt32Array()
	for j in N - 1:
		for i in N - 1:
			var a := j * N + i
			if maxf(maxf(hs[a], hs[a + 1]), maxf(hs[a + N], hs[a + N + 1])) < -10.5: continue
			ix.append_array([a, a + 1, a + N, a + 1, a + N + 1, a + N])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_COLOR] = cs; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("noise", Mats.noise())
	mat.set_shader_parameter("snow_line", def.get("snow", 999.0))
	match def.style:
		"corporate": mat.set_shader_parameter("grass", Color("4fa860")); mat.set_shader_parameter("grass2", Color("62bb6e")); mat.set_shader_parameter("path", Color("c8c4d8")); mat.set_shader_parameter("sand", Color("f2ead8"))
		"sand": mat.set_shader_parameter("grass", Color("e8cd8a")); mat.set_shader_parameter("grass2", Color("dcbf78")); mat.set_shader_parameter("path", Color("b0b0bc"))
		"swamp": mat.set_shader_parameter("grass", Color("5a8a4a")); mat.set_shader_parameter("grass2", Color("7a9a4e")); mat.set_shader_parameter("sand", Color("a89a70")); mat.set_shader_parameter("path", Color("8a7a5a"))
		"volcano": mat.set_shader_parameter("grass", Color("5a4a56")); mat.set_shader_parameter("grass2", Color("6e5a60")); mat.set_shader_parameter("sand", Color("4a4250")); mat.set_shader_parameter("rock", Color("4a3a44")); mat.set_shader_parameter("path", Color("8a8890"))
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new(); mi.mesh = m; mi.name = "Terrain"; add_child(mi)
	if detail:
		var sb := StaticBody3D.new(); var cs2 := CollisionShape3D.new(); var hm := HeightMapShape3D.new()
		hm.map_width = N; hm.map_depth = N
		var sc := PackedFloat32Array(); sc.resize(N * N)
		for i in N * N: sc[i] = hs[i] / cell
		hm.map_data = sc; cs2.shape = hm; cs2.scale = Vector3.ONE * cell
		sb.add_child(cs2); add_child(sb)
	if def.get("crater", false):
		var p: Array = def.peaks[0]
		var lava := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 13; cy.bottom_radius = 13; cy.height = 0.4
		var lm := StandardMaterial3D.new(); lm.emission_enabled = true; lm.emission = Color("ff6a1a"); lm.emission_energy_multiplier = 2.2; lm.albedo_color = Color("ff9a2a"); cy.material = lm
		lava.mesh = cy; lava.position = Vector3(p[0], ground(p[0], p[1]) + 5.0, p[1]); add_child(lava)
		if detail:
			var l := OmniLight3D.new(); l.light_color = Color("ff7a2a"); l.light_energy = 5; l.omni_range = 45; l.position = lava.position + Vector3(0, 6, 0); add_child(l)

func _finish_building(b: Array, info: Dictionary, tf: Transform3D) -> void:
	for q: Array in info.boxes:
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new()
		bx.size = q[0]; cs.shape = bx; sb.add_child(cs); add_child(sb)
		sb.transform = tf * MK.rt(q[1], Vector3(0, q[2], 0))
	for q: Array in info.signs:
		if q[0] == "": continue
		var l := Label3D.new()
		l.text = q[0]; l.font = Mats.title_font(); l.font_size = 96; l.pixel_size = 0.0062 * q[3]; l.outline_size = 26
		l.modulate = Color("fff6d8"); l.outline_modulate = Color("2a1a30"); l.alpha_cut = Label3D.ALPHA_CUT_OPAQUE_PREPASS
		l.transform = tf * MK.rt(q[1], Vector3(0, q[2], 0)); add_child(l)
	for p: Vector3 in info.lamps: lamps.append(tf * p)

func _lift(kit: MK, b: Array, y0: float) -> void:
	var a := Vector2(b[1], b[2]); var e: Vector2 = b[4].to
	var prev := Vector3(a.x, y0 + 5.4, a.y)
	var line: Array = [prev]
	for i in range(1, 6):
		var p := a.lerp(e, i / 5.0); var g := maxf(ground(p.x, p.y), 0.0)
		kit.home().cyl(0.28, 0.22, 7.0, Vector3(p.x, g + 3.3, p.y), Color("c8d0dc"), 8)
		kit.box(Vector3(3.4, 0.3, 0.3), Vector3(p.x, g + 6.7, p.y), Color("d8423c"), Vector3.ZERO, 0.04)
		line.append(Vector3(p.x, g + 6.7, p.y))
	for s: float in [-1.5, 1.5]:
		var q: Array = []
		for p: Vector3 in line: q.append(p + Vector3(s, 0, 0))
		kit.tube(q, [0.05], Color("3a3a46"), 4)
	set_meta("lift", line)
	if detail:
		for i in 7:
			var k := MK.new()
			k.tube([Vector3(0, 0, 0), Vector3(0, -1.4, 0)], [0.05], Color("3a3a46"), 4)
			k.box(Vector3(1.6, 0.12, 0.6), Vector3(0, -2.2, 0), Color("ffd23c"), Vector3.ZERO, 0.04); k.box(Vector3(1.6, 0.8, 0.1), Vector3(0, -1.8, -0.3), Color("ffd23c"), Vector3(-8, 0, 0), 0.04)
			var ch := k.inst(); ch.set_meta("t", i / 7.0); ch.add_to_group("liftchair"); add_child(ch)

func _pier(k: MK) -> void:
	var side := Vector3(-dock_dir.z, 0, dock_dir.x)
	var yaw := rad_to_deg(atan2(dock_dir.x, dock_dir.z))
	for i in 20:
		k.home().box(Vector3(4.2, 0.2, 1.2), dock_at + dock_dir * (i * 1.4 - 1.5) + Vector3(0, 0.15, 0), Color("a8764a").lightened((i * 7 % 5) * 0.03), Vector3(0, yaw + (i * 13 % 5) - 2, 0), 0.04)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			var p := dock_at + dock_dir * (i * 5.0) + side * s * 2.0
			k.cyl(0.2, 0.2, 7.0, Vector3(p.x, -1.2, p.z), Color("5a3a2a"), 8); k.cyl(0.24, 0.24, 0.16, Vector3(p.x, 2.35, p.z), Color("f4ead0"), 8)
	if detail:
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(4.2, 0.5, 29); cs.shape = bx; sb.add_child(cs)
		sb.transform = MK.rt(dock_at + dock_dir * 12.0 + Vector3(0, 0.0, 0), Vector3(0, yaw, 0)); add_child(sb)
		lamps.append(dock_at + side * 2.0 + Vector3(0, 3.0, 0)); lamps.append(pier_end + side * 2.0 + Vector3(0, 3.0, 0))
		for p in [dock_at + side * 2.0, pier_end + side * 2.0]: k.cyl(0.08, 0.08, 3.2, p + Vector3(0, 1.4, 0), Color("3a3a46"), 6); k.ball(Vector3.ONE * 0.22, p + Vector3(0, 3.1, 0), MK.glow(Color("ffdf8a")), 8, 6)

func _hull(k: MK) -> void:
	var d: Vector2 = def.deck; var h: float = def.deck_h
	var white := Color("fbfcff"); var band := Color("ff7ab8") if id == "cruise" else Color("2a3a5a")
	k.home()
	var seg := 26
	var prev := {}
	for i in seg + 1:
		var z := lerpf(-d.y, d.y, float(i) / seg)
		var tp := 1.0 - 0.75 * pow(clampf((-z - d.y * 0.45) / (d.y * 0.55), 0.0, 1.0), 2.0)
		var cur := {z = z, w = d.x * tp}
		if i > 0:
			for s: float in [-1.0, 1.0]:
				for q in [[h + 0.05, h * 0.62, 1.0, 1.0, white], [h * 0.62, h * 0.5, 1.0, 0.99, band], [h * 0.5, -4.0, 0.99, 0.78, white if id == "yacht" else Color("3a4a7a")]]:
					var A := Vector3(s * prev.w * q[2], q[0], prev.z); var B := Vector3(s * cur.w * q[2], q[0], cur.z); var C := Vector3(s * cur.w * q[3], q[1], cur.z); var D := Vector3(s * prev.w * q[3], q[1], prev.z)
					k.quad(A, B, C, D, Vector3(s, 0.1, -0.15).normalized(), q[4])
				k.box(Vector3(0.12, 0.12, absf(cur.z - prev.z) + 0.1), Vector3(s * (prev.w + cur.w) * 0.5, h + 1.15, (prev.z + cur.z) * 0.5), Color("d8b04a"), Vector3(0, -rad_to_deg(atan2(s * (cur.w - prev.w), cur.z - prev.z)) * -1.0, 0))
				k.cyl(0.05, 0.05, 1.1, Vector3(s * cur.w, h + 0.6, cur.z), Color("d8b04a"), 5)
			var pl := Color("d8a86a").darkened(0.06 * (i % 2))
			k.quad(Vector3(-prev.w, h, prev.z), Vector3(prev.w, h, prev.z), Vector3(cur.w, h, cur.z), Vector3(-cur.w, h, cur.z), Vector3.UP, pl)
			var px := -d.x
			while detail and px < d.x: # caulking between the planks
				if absf(px) < minf(prev.w, cur.w) - 0.4: k.box(Vector3(0.05, 0.02, absf(cur.z - prev.z)), Vector3(px, h + 0.012, (prev.z + cur.z) * 0.5), Color("a87a48"))
				px += 1.1
			if detail:
				for s: float in [-1.0, 1.0]:
					var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.5, 5, absf(cur.z - prev.z) + 1.0); cs.shape = bx; sb.add_child(cs)
					sb.transform = MK.rt(Vector3(s * ((prev.w + cur.w) * 0.5 + 0.2), h + 2.0, (prev.z + cur.z) * 0.5), Vector3(0, rad_to_deg(atan2(s * (cur.w - prev.w), cur.z - prev.z)), 0)); add_child(sb)
		prev = cur
	for z: float in [-d.y, d.y]:
		var w: float = d.x * (0.25 if z < 0 else 1.0)
		k.quad(Vector3(-w, h, z), Vector3(w, h, z), Vector3(w * 0.78, -4, z), Vector3(-w * 0.78, -4, z), Vector3(0, 0, signf(z)), white)
	if detail:
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(d.x * 2 + 4, 2, d.y * 2 + 4); cs.shape = bx; sb.add_child(cs); sb.position = Vector3(0, h - 1.0, 0); add_child(sb)
		for z: float in [-d.y - 0.2, d.y + 0.2]:
			var s2 := StaticBody3D.new(); var c2 := CollisionShape3D.new(); var b2 := BoxShape3D.new(); b2.size = Vector3(d.x * 2, 5, 0.6); c2.shape = b2; s2.add_child(c2); s2.position = Vector3(0, h + 2, z); add_child(s2)

func free_spot(p: Vector2, pad := 1.0) -> bool:
	for b: Array in blocked:
		if (b[0] as Vector2).distance_to(p) < b[1] + pad: return false
	for r: Array in roads:
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, r[0], r[1])) < 3.0 + pad: return false
	return true

func _scatter(rng: RandomNumberGenerator) -> void:
	var st: String = def.style
	var area := R * R / 10000.0
	var dn := 1.0 if detail else 0.45
	var sets: Array = [] # [builder, count, min height, max height, collide radius, material, max slope, scale]
	var f := Mats.foliage()
	match st:
		"alpine": sets = [["palm", 46, 1.4, 8.0, 0.4, f, 0.35], ["pine", 95, 6.0, 24.0, 0.45, f, 0.6], ["pine", 60, 24.0, 55.0, 0.45, Mats.snowy(), 0.7], ["bush", 60, 2.2, 14.0, 0.0, f, 0.4], ["rock", 36, 0.4, 60.0, 0.9, Mats.toon(), 0.9]]
		"tropic": sets = [["palm", 85, 1.3, 12.0, 0.4, f, 0.45], ["bush", 100, 2.2, 22.0, 0.0, f, 0.5], ["rock", 40, 0.2, 40.0, 0.9, Mats.toon(), 0.9]]
		"corporate": sets = [["palm", 30, 1.4, 8.0, 0.4, f, 0.35], ["bush", 90, 2.4, 12.0, 0.0, f, 0.4], ["pine", 24, 5.0, 26.0, 0.4, f, 0.6], ["rock", 20, 0.4, 30.0, 0.9, Mats.toon(), 0.9]]
		"sand": sets = [["palm", 26, 1.4, 6.0, 0.4, f, 0.35], ["rock", 40, 0.2, 20.0, 0.9, Mats.toon(), 0.9], ["bush", 16, 2.2, 10.0, 0.0, f, 0.4]]
		"swamp": sets = [["mangrove", 95, -0.9, 6.0, 0.7, f, 0.5], ["bush", 70, 1.6, 10.0, 0.0, f, 0.4], ["rock", 14, 0.2, 10.0, 0.9, Mats.toon(), 0.9]]
		"volcano": sets = [["rock", 120, 0.4, 60.0, 0.9, Mats.toon(), 0.95], ["pine", 0, 3.0, 20.0, 0.4, f, 0.4]]
	if detail and st != "volcano" and st != "sand": sets.append(["tuft", 5200, 2.2, 24.0, 0.0, f, 0.4])
	for s: Array in sets:
		var kinds := 1 if s[0] == "tuft" else 3
		var tfs: Array = []
		for q in kinds: tfs.append([])
		var want := int(s[1] * area * (1.0 if s[0] == "tuft" else dn))
		var tries := 0
		while want > 0 and tries < s[1] * area * 9:
			tries += 1
			var p := Vector2.from_angle(rng.randf() * TAU) * sqrt(rng.randf()) * R * 1.1
			var h := ground(p.x, p.y)
			if h < s[2] or h > s[3]: continue
			var sl := absf(ground(p.x + 1, p.y) - h) + absf(ground(p.x, p.y + 1) - h)
			if sl > s[6] * 1.6 or not free_spot(p, 0.0 if s[0] == "tuft" else 1.2): continue
			var sc := rng.randf_range(0.8, 1.3)
			tfs[rng.randi() % kinds].append(Transform3D(Basis.from_euler(Vector3(0, rng.randf() * TAU, 0)).scaled(Vector3.ONE * sc), Vector3(p.x, h - 0.08, p.y)))
			want -= 1
			if detail and s[4] > 0.0:
				var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = s[4] * sc; cy.height = 4.0; cs.shape = cy; sb.add_child(cs); sb.position = Vector3(p.x, h + 1.4, p.y); add_child(sb)
				blocked.append([p, s[4] * 1.5])
		for q in kinds:
			if tfs[q].is_empty(): continue
			var k := MK.new(); var r2 := RandomNumberGenerator.new(); r2.seed = q * 17 + 3
			match s[0]:
				"palm": Buildings.palm(k, r2)
				"pine": Buildings.pine(k, r2)
				"bush": Buildings.bush(k, r2, Color("4fae4a") if st != "swamp" else Color("6a9a4e"))
				"rock": Buildings.rock(k, r2, Color("8a8494") if st != "volcano" else Color("5a4a54"))
				"mangrove": Buildings.mangrove(k, r2)
				"tuft": Buildings.tuft(k, r2)
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = k.mesh(s[5]); mm.instance_count = tfs[q].size()
			for i in tfs[q].size(): mm.set_instance_transform(i, tfs[q][i])
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm
			if s[0] == "tuft": mi.material_override = Mats.tuft(); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mi)

func _props(rng: RandomNumberGenerator) -> void:
	var k := MK.new()
	for i in 26: # crates and barrels near the square
		var c: Vector2 = def.pois.square if i % 2 else Vector2(dock_at.x, dock_at.z)
		var p := c + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(6, 20)
		var h := ground(p.x, p.y)
		if h < 1.5 or not free_spot(p, 0.6): continue
		var at := Vector3(p.x, h, p.y); var yaw := rng.randf() * 90.0
		if rng.randf() < 0.5:
			k.box(Vector3.ONE * 0.95, at + Vector3(0, 0.45, 0), Color("b8824e"), Vector3(0, yaw, 0), 0.05); k.box(Vector3(1.0, 0.14, 1.0), at + Vector3(0, 0.82, 0), Color("8a5a36"), Vector3(0, yaw, 0)); k.box(Vector3(1.0, 0.14, 1.0), at + Vector3(0, 0.08, 0), Color("8a5a36"), Vector3(0, yaw, 0))
		else:
			k.lathe([Vector2(0.36, 0), Vector2(0.46, 0.5), Vector2(0.36, 1.05), Vector2(0, 1.05)], at, Color("a86a3a"), 12)
			for y: float in [0.22, 0.82]: k.lathe([Vector2(0.43, y - 0.05), Vector2(0.44, y + 0.05)], at, Color("4a4a58"), 12)
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(0.9, 1, 0.9); cs.shape = bx; sb.add_child(cs); sb.position = at + Vector3(0, 0.5, 0); add_child(sb)
	add_child(k.inst())
	for i in mini(lamps.size(), 12):
		var l := OmniLight3D.new(); l.light_color = Color("ffc46a"); l.omni_range = 13.0; l.omni_attenuation = 1.0; l.position = lamps[i]; l.add_to_group("lamp"); l.light_energy = 0.0
		l.distance_fade_enabled = true; l.distance_fade_begin = 60; l.distance_fade_length = 20; l.shadow_enabled = i < 3
		add_child(l)

func _process(_dt: float) -> void:
	if not detail: return
	var night := clampf(1.0 - absf(G.hour - 12.5) / 6.4, 0.0, 1.0)
	var e := smoothstep(0.12, 0.0, night) * 2.4
	for l in get_tree().get_nodes_in_group("lamp"): (l as OmniLight3D).light_energy = e; (l as OmniLight3D).visible = e > 0.02
	if has_meta("lift"):
		var line: Array = get_meta("lift")
		for c: Node3D in get_tree().get_nodes_in_group("liftchair"):
			var t := fposmod(float(c.get_meta("t")) + Ocean.time * 0.012, 1.0) * 2.0
			var s := -1.5 if t < 1.0 else 1.5
			var u := (t if t < 1.0 else 2.0 - t) * (line.size() - 1)
			var i := mini(int(u), line.size() - 2)
			c.position = (line[i] as Vector3).lerp(line[i + 1], u - i) + Vector3(s, 0, 0); c.rotation.z = sin(Ocean.time * 1.4 + t * 9.0) * 0.08
