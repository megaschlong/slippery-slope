class_name Actor
extends Node3D
## Procedural cartoon person (or pelican, robot, goose, fruitcake). A look dictionary picks
## the silhouette; animation is code-driven so every body shape can use every move.

var look := {}
var h := 1.3 # total height in metres
var body: Node3D
var head: Node3D
var arms: Array[Node3D] = []
var fore: Array[Node3D] = []
var legs: Array[Node3D] = []
var shin: Array[Node3D] = []
var pupils: Array[Node3D] = []
var lids: Array[Node3D] = []
var brows: Array[Node3D] = []
var mouth_mi: MeshInstance3D
var meshes: Array[GeometryInstance3D] = []
var hand_slot: Node3D

var speed := 0.0
var phase := 0.0
var t := 0.0
var talk := 0.0
var mood := "normal"
var act := ""
var act_t := 0.0
var act_len := 0.4
var blink := 2.0
var ko := false
var hip := 0.45
var seed_off := 0.0
var airborne := false
var look_at_dir := Vector3.ZERO

static var _cache := {}

static func make(lk: Dictionary) -> Actor:
	var a := Actor.new()
	a.look = lk
	a.build()
	return a

func gl(k: String, d): return look.get(k, d)

func _mk(key: String, fn: Callable, parent: Node3D, pos := Vector3.ZERO) -> MeshInstance3D:
	var id := str(look.hash()) + key
	if not _cache.has(id):
		var k := MK.new()
		fn.call(k)
		_cache[id] = k.mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = _cache[id]
	mi.position = pos
	parent.add_child(mi)
	meshes.append(mi)
	return mi

func build() -> void:
	seed_off = randf() * 10.0
	h = gl("h", 1.3)
	match gl("kind", "person"):
		"pelican": _build_bird(false)
		"goose": _build_bird(true)
		"robot": _build_robot()
		"cake": _build_cake()
		_: _build_person()

func _head_profile(kind: String) -> Array:
	# radius, height, both relative to a head one unit tall
	match kind:
		"pear": return [[0, 0], [.34, .02], [.47, .14], [.48, .3], [.4, .5], [.3, .7], [.25, .85], [.14, .97], [0, 1]]
		"egg": return [[0, 0], [.2, .02], [.33, .14], [.42, .35], [.43, .55], [.37, .77], [.22, .94], [0, 1]]
		"peanut": return [[0, 0], [.27, .02], [.39, .14], [.38, .3], [.29, .47], [.32, .62], [.4, .77], [.33, .92], [.15, .99], [0, 1]]
		"brick": return [[0, 0], [.34, .01], [.41, .06], [.42, .5], [.41, .9], [.34, .98], [0, 1]]
		"bean": return [[0, 0], [.22, .02], [.29, .1], [.3, .5], [.29, .85], [.2, .97], [0, 1]]
		"onion": return [[0, 0], [.25, .01], [.46, .12], [.53, .32], [.45, .52], [.24, .68], [.12, .82], [.06, .94], [0, 1]]
		"melon": return [[0, 0], [.3, .03], [.5, .2], [.56, .45], [.5, .72], [.3, .92], [0, 1]]
	return [[0, 0], [.4, .2], [.45, .5], [.4, .8], [0, 1]]

func _rad_at(pr: Array, y: float) -> float:
	for i in pr.size() - 1:
		if y >= pr[i][1] and y <= pr[i + 1][1]:
			return lerpf(pr[i][0], pr[i + 1][0], inverse_lerp(pr[i][1], pr[i + 1][1], y))
	return 0.3

func _build_person() -> void:
	var skin: Color = gl("skin", Color("e8b48c"))
	var top: Color = gl("top", Color("3c8dbc"))
	var bot: Color = gl("bottom", Color("44506b"))
	var shoe: Color = gl("shoe", Color("3a2b2b"))
	var trim: Color = gl("trim", top.darkened(0.3))
	var girth: float = gl("girth", 1.0)
	var hs: float = gl("head", 0.46) # head height as a share of total height
	var hh := h * hs
	hip = h * gl("leg", 0.2)
	var torso_h := h - hh * 0.93 - hip
	body = Node3D.new(); add_child(body); body.position.y = hip
	var tr := h * 0.17 * girth
	var shape: String = gl("body", "gourd")
	var pr: Array
	match shape:
		"barrel": pr = [[.75, 0], [1.05, .2], [1.12, .5], [.92, .8], [.5, 1]]
		"stick": pr = [[.62, 0], [.66, .3], [.62, .7], [.4, 1]]
		"bell": pr = [[1.35, 0], [1.1, .2], [.78, .55], [.58, .85], [.36, 1]]
		"wedge": pr = [[.6, 0], [.72, .3], [1.0, .75], [.9, .92], [.4, 1.02]]
		_: pr = [[.8, 0], [1.08, .15], [1.02, .4], [.72, .7], [.5, .9], [.34, 1]]
	_mk("torso", func(k: MK):
		var p: Array = [Vector2(0, -0.02)]
		for q in pr: p.append(Vector2(q[0] * tr, q[1] * torso_h))
		p.append(Vector2(0, torso_h))
		k.lathe(p, Vector3.ZERO, bot, 18, Vector3.ZERO, Vector3(1, 1, 0.86), false, top, 2 if shape != "bell" else 1)
		var bw: float = pr[1][0] * tr
		if gl("belt", true): k.cyl(bw * 1.03, bw * 1.03, h * 0.035, Vector3(0, torso_h * 0.14, 0), trim, 18)
		_garnish_torso(k, tr, torso_h, pr), body)
	# legs
	for s: float in [-1.0, 1.0]:
		var l := Node3D.new(); body.add_child(l)
		l.position = Vector3(s * tr * 0.52, 0.02, 0)
		legs.append(l)
		var lr: float = h * 0.052 * gl("limb", 1.0)
		_mk("leg", func(k: MK): k.tube([Vector3(0, 0.03, 0), Vector3(0, -hip * 0.52, 0)], [lr * 1.15, lr], bot), l)
		var sh := Node3D.new(); l.add_child(sh); sh.position.y = -hip * 0.5
		shin.append(sh)
		_mk("shin", func(k: MK):
			k.ball(Vector3.ONE * lr, Vector3.ZERO, bot, 8, 5)
			k.tube([Vector3.ZERO, Vector3(0, -hip * 0.42, 0)], [lr, lr * 0.9], bot)
			var fs: float = h * 0.085 * gl("foot", 1.0)
			k.ball(Vector3(fs * 0.85, fs * 0.72, fs * 1.55), Vector3(0, -hip * 0.5 + fs * 0.3, fs * 0.55), shoe, 12, 7, Vector3.ZERO, 0.3, 1.0)
			k.ball(Vector3(fs * 0.9, fs * 0.22, fs * 1.62), Vector3(0, -hip * 0.5 + fs * 0.12, fs * 0.55), shoe.lightened(0.5), 12, 4), sh)
	# arms
	var sleeve: Color = gl("sleeve", top)
	var hand: Color = gl("glove", skin)
	var al: float = torso_h * 0.42 * gl("arm", 1.0)
	for s: float in [-1.0, 1.0]:
		var a := Node3D.new(); body.add_child(a)
		a.position = Vector3(s * tr * (0.95 if shape == "wedge" else 0.62), torso_h * 0.84, 0)
		arms.append(a)
		var ar: float = h * 0.04 * gl("limb", 1.0)
		_mk("arm", func(k: MK):
			k.ball(Vector3.ONE * ar * 1.25, Vector3.ZERO, sleeve, 8, 5)
			k.tube([Vector3.ZERO, Vector3(0, -al, 0)], [ar * 1.2, ar], sleeve), a)
		var f := Node3D.new(); a.add_child(f); f.position.y = -al
		fore.append(f)
		_mk("fore", func(k: MK):
			k.ball(Vector3.ONE * ar, Vector3.ZERO, sleeve, 8, 5)
			k.tube([Vector3.ZERO, Vector3(0, -al * 0.85, 0)], [ar, ar * 1.05], sleeve if gl("long", true) else skin)
			k.cyl(ar * 1.35, ar * 1.35, ar * 0.8, Vector3(0, -al * 0.8, 0), trim, 10)
			var hr := h * 0.052
			k.ball(Vector3(hr, hr * 1.1, hr * 0.8), Vector3(0, -al * 0.95, 0), hand, 10, 6)
			for q in 3:
				k.ball(Vector3(hr * 0.33, hr * 0.62, hr * 0.33), Vector3(0, -al * 0.95 - hr * 0.95, (q - 1) * hr * 0.55), hand, 7, 5, Vector3((q - 1) * -18, 0, 0))
			k.ball(Vector3(hr * 0.33, hr * 0.55, hr * 0.33), Vector3(-s * hr * 0.75, -al * 0.95 - hr * 0.2, hr * 0.5), hand, 7, 5, Vector3(-30, 0, s * 30)), f)
		if s > 0.0:
			hand_slot = Node3D.new(); f.add_child(hand_slot); hand_slot.position.y = -al * 0.98
	# head
	head = Node3D.new(); body.add_child(head); head.position.y = torso_h * 0.95
	_build_head(head, hh, skin)

func _garnish_torso(k: MK, r: float, th: float, pr: Array) -> void:
	var front := func(y: float) -> Vector3:
		var rr := 0.0
		for i in pr.size() - 1:
			if y >= pr[i][1] and y <= pr[i + 1][1]: rr = lerpf(pr[i][0], pr[i + 1][0], inverse_lerp(pr[i][1], pr[i + 1][1], y))
		return Vector3(0, y * th, rr * r * 0.86)
	var trim: Color = gl("trim", Color.WHITE)
	for e in gl("extras", []):
		match e:
			"tie":
				var p: Vector3 = front.call(0.85)
				var q: Vector3 = front.call(0.35)
				k.box(Vector3(r * 0.22, r * 0.2, 0.02), p + Vector3(0, 0, 0.015), trim)
				k.tube([p + Vector3(0, 0, 0.01), q + Vector3(0, 0, 0.02)], [r * 0.09, r * 0.17], trim, 4)
			"buttons":
				for i in 3: k.ball(Vector3.ONE * r * 0.09, front.call(0.3 + i * 0.2), trim, 8, 5)
			"sash": k.tube([Vector3(-r * 0.75, th * 0.8, r * 0.1), front.call(0.5) + Vector3(0, 0, 0.03), Vector3(r * 1.05, th * 0.2, r * 0.25)], [r * 0.13], trim, 6)
			"badge": k.ball(Vector3(r * 0.2, r * 0.2, 0.02), front.call(0.6) + Vector3(-r * 0.4, 0, -r * 0.05), Color("ffd23c"), 6, 4)
			"shoulders":
				for s: float in [-1.0, 1.0]: k.box(Vector3(r * 0.95, r * 0.34, r * 0.9), Vector3(s * r * 0.82, th * 0.88, 0), gl("top", Color.WHITE).lightened(0.08), Vector3(0, 0, s * -10), 0.03)
			"apron": k.box(Vector3(r * 1.3, th * 0.55, 0.04), front.call(0.34) + Vector3(0, 0, 0.012), trim, Vector3(-6, 0, 0), 0.015)
			"cape": k.lathe([Vector2(r * 1.55, -th * 0.2), Vector2(r * 1.15, th * 0.5), Vector2(r * 0.5, th * 0.93)], Vector3(0, 0, -r * 0.35), trim, 12, Vector3.ZERO, Vector3(1, 1, 0.55))
			"scarf": k.lathe([Vector2(r * 0.5, th * 0.82), Vector2(r * 0.68, th * 0.9), Vector2(r * 0.5, th * 1.0)], Vector3.ZERO, trim, 14)
			"bag": k.box(Vector3(r * 0.45, th * 0.42, r * 0.95), Vector3(r * 1.1, th * 0.12, 0), trim, Vector3.ZERO, 0.02)
			"stripes":
				for i in 3:
					var y := 0.32 + i * 0.18
					var f: Vector3 = front.call(y)
					k.lathe([Vector2(f.z / 0.86 * 1.02, f.y - th * 0.035), Vector2(f.z / 0.86 * 1.0, f.y + th * 0.035)], Vector3.ZERO, trim, 18, Vector3.ZERO, Vector3(1, 1, 0.86))
			"tank":
				k.cyl(r * 0.36, r * 0.36, th * 0.7, Vector3(0, th * 0.5, -r * 1.0), trim, 10)

func _build_head(hd: Node3D, hh: float, skin: Color) -> void:
	var kind: String = gl("skull", "egg")
	var pr := _head_profile(kind)
	var wide: float = gl("wide", 1.0)
	var ey: float = gl("eye_y", 0.55)
	var fz := _rad_at(pr, ey) * hh * 0.92
	_mk("head", func(k: MK):
		var p: Array = []
		for q in pr: p.append(Vector2(q[0] * hh * wide, q[1] * hh))
		k.lathe(p, Vector3.ZERO, skin, 22, Vector3.ZERO, Vector3(1, 1, 0.92))
		if gl("mask", false): # wrap everything but an eye slit
			var mc: Color = gl("top", Color.BLACK)
			var lo: Array = []; var hi: Array = []
			for i in 13:
				var y := i / 12.0
				var q := Vector2(_rad_at(pr, y) * hh * wide * 1.05 + 0.004, y * hh * 1.02 - 0.004)
				if y <= ey - 0.1: lo.append(q)
				if y >= ey + 0.14: hi.append(q)
			k.lathe(lo, Vector3.ZERO, mc, 20, Vector3.ZERO, Vector3(1, 1, 0.92))
			k.lathe(hi, Vector3.ZERO, mc, 20, Vector3.ZERO, Vector3(1, 1, 0.92))
			k.box(Vector3(hh * 0.1, hh * 0.34, 0.02), Vector3(hh * 0.12, hh * 0.35, -fz * 1.12), gl("trim", mc), Vector3(16, 0, 14))
			k.box(Vector3(hh * 0.1, hh * 0.3, 0.02), Vector3(-hh * 0.08, hh * 0.36, -fz * 1.12), gl("trim", mc), Vector3(20, 0, -10))
		# ears
		if not gl("mask", false):
			for s: float in [-1.0, 1.0]:
				k.ball(Vector3(hh * 0.05, hh * 0.1, hh * 0.075) * gl("ear", 1.0), Vector3(s * _rad_at(pr, 0.45) * hh * wide * 1.03, hh * 0.45, -hh * 0.02), skin.darkened(0.06), 8, 6)
		# nose
		var ns: float = hh * 0.085 * gl("nose_size", 1.0)
		var np := Vector3(0, hh * (ey - 0.13), _rad_at(pr, ey - 0.13) * hh * 0.92)
		var nc: Color = skin.lerp(Color("d9584a"), gl("nose_red", 0.22))
		if not gl("mask", false):
			match gl("nose", "bulb"):
				"bulb": k.ball(Vector3(ns, ns * 0.9, ns * 1.1), np + Vector3(0, 0, ns * 0.55), nc, 10, 7)
				"long": k.tube([np + Vector3(0, ns * 0.9, -ns * 0.2), np + Vector3(0, 0, ns * 2.1), np + Vector3(0, -ns * 0.5, ns * 1.9)], [ns * 0.35, ns * 0.55, ns * 0.3], nc, 8)
				"wedge": k.lathe([Vector2(0, -ns), Vector2(ns * 0.95, -ns * 0.9), Vector2(ns * 0.2, ns * 1.3), Vector2(0, ns * 1.4)], np + Vector3(0, 0, ns * 0.25), nc, 4, Vector3(0, 45, 0))
				"button": k.ball(Vector3.ONE * ns * 0.6, np + Vector3(0, 0, ns * 0.3), nc, 8, 6)
		_hair(k, pr, hh, wide, ey, fz)
		_hat(k, pr, hh, wide), hd)
	# eyes: tall ovals set apart, with lids that carry most of the acting
	var ex: float = hh * gl("eye_gap", 0.15)
	var er: float = hh * 0.105 * gl("eye", 1.0)
	for s: float in [-1.0, 1.0]:
		var e := Node3D.new(); hd.add_child(e)
		var zz := fz * sqrt(maxf(0.1, 1.0 - pow(ex / (fz / 0.92 * wide), 2.0)))
		e.position = Vector3(s * ex, hh * ey, zz - er * 0.25)
		e.rotation.y = s * 0.28
		_mk("eye", func(k: MK): k.ball(Vector3(er * 0.82, er * 1.12, er * 0.62), Vector3.ZERO, Color("fffdf4"), 14, 9), e)
		var pu := _mk("pupil", func(k: MK):
			k.ball(Vector3(er * 0.3, er * 0.36, er * 0.12), Vector3.ZERO, gl("iris", Color("1d1626")), 10, 6)
			k.ball(Vector3(er * 0.1, er * 0.1, er * 0.06), Vector3(er * 0.1, er * 0.14, er * 0.1), Color.WHITE, 6, 4), e, Vector3(-s * er * 0.12, 0, er * 0.56))
		pupils.append(pu)
		var ld := Node3D.new(); e.add_child(ld)
		_mk("lid", func(k: MK): k.ball(Vector3(er * 0.9, er * 1.2, er * 0.74), Vector3.ZERO, (gl("lid", skin.darkened(0.14)) as Color), 14, 6, Vector3.ZERO, 0.5, 1.0), ld)
		lids.append(ld)
		var bc: Color = gl("brow", (gl("hair_col", Color("3b2417")) as Color).darkened(0.15))
		var br := _mk("brow%d" % int(s), func(k: MK): k.tube([Vector3(-er * 0.85, 0, 0), Vector3(0, er * 0.18, er * 0.12), Vector3(er * 0.85, 0, 0)], [er * 0.12, er * 0.22, er * 0.12], bc, 6), e, Vector3(0, er * 1.55, er * 0.25))
		brows.append(br)
		if gl("glasses", false):
			_mk("glass", func(k: MK):
				var ring: Array = []
				for i in 17: ring.append(Vector3(cos(TAU * i / 16) * er * 1.25, sin(TAU * i / 16) * er * 1.35, er * 0.75))
				k.tube(ring, [er * 0.11], gl("glass_col", Color("2b2233")), 5)
				k.tube([Vector3(-s * er * 1.2, 0, er * 0.75), Vector3(-s * er * 1.9, 0, er * 0.95)], [er * 0.09], gl("glass_col", Color("2b2233")), 5), e)
	if not gl("mask", false):
		var mw: float = hh * 0.36 * gl("mouth", 1.0)
		var my: float = ey - 0.31
		var mr := _rad_at(pr, my) * hh * wide
		mouth_mi = MeshInstance3D.new()
		mouth_mi.mesh = _mouth_patch(mw, mw * 0.8, mr * 1.012)
		mouth_mi.position = Vector3(0, hh * my, 0)
		hd.add_child(mouth_mi)
		mouth_mi.set_instance_shader_parameter("smile", gl("smile", 0.3))
		mouth_mi.set_instance_shader_parameter("teeth", gl("teeth", 1.0))

func _mouth_patch(wd: float, ht: float, r: float) -> ArrayMesh:
	var vs := PackedVector3Array(); var uv := PackedVector2Array(); var ns := PackedVector3Array(); var ix := PackedInt32Array()
	for i in 9:
		var u := i / 8.0
		var a := (u - 0.5) * wd / r
		for j in 2:
			vs.append(Vector3(sin(a) * r, (0.5 - j) * ht, cos(a) * r * 0.92 + 0.008))
			uv.append(Vector2(u, j)); ns.append(Vector3(sin(a), 0, cos(a)))
	for i in 8:
		var q := i * 2
		ix.append_array([q, q + 2, q + 1, q + 1, q + 2, q + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_NORMAL] = ns; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); m.surface_set_material(0, Mats.mouth())
	return m

func _cap(k: MK, pr: Array, hh: float, wide: float, from: float, col: Color, grow := 1.06, off := Vector3.ZERO, tilt := Vector3.ZERO) -> void:
	var p: Array = []
	for i in 10:
		var y := lerpf(from, 1.0, i / 9.0)
		p.append(Vector2(_rad_at(pr, y) * hh * wide * grow + 0.003, y * hh * 1.0 + (grow - 1.0) * hh * 0.5))
	k.lathe(p, off, col, 18, tilt, Vector3(1, 1, 0.92))

func _hair(k: MK, pr: Array, hh: float, wide: float, ey: float, fz: float) -> void:
	var col: Color = gl("hair_col", Color("3b2417"))
	match gl("hair", "none"):
		"tuft":
			for i in 5: k.cone(hh * 0.06, hh * 0.24, Vector3((i - 2) * hh * 0.05, hh * 0.95, 0), col, 6, Vector3(-12, 0, (2 - i) * 16))
		"bob":
			_cap(k, pr, hh, wide, 0.72, col, 1.12)
			k.lathe([Vector2(hh * 0.5 * wide, hh * 0.2), Vector2(hh * 0.53 * wide, hh * 0.42), Vector2(hh * 0.45 * wide, hh * 0.78)], Vector3(0, 0, -hh * 0.1), col, 16, Vector3.ZERO, Vector3(1, 1, 0.8))
		"curls":
			for i in 22:
				var a := i * 2.4; var y := 0.62 + 0.4 * (i / 21.0)
				if cos(a) > 0.55 and y < 0.8: continue
				var r := _rad_at(pr, minf(y, 0.97)) * hh * wide
				k.ball(Vector3.ONE * hh * 0.115, Vector3(sin(a) * r, y * hh, cos(a) * r * 0.92), col, 8, 6)
		"beehive":
			k.lathe([Vector2(hh * 0.44 * wide, hh * 0.66), Vector2(hh * 0.5, hh * 0.85), Vector2(hh * 0.45, hh * 1.1), Vector2(hh * 0.33, hh * 1.4), Vector2(hh * 0.16, hh * 1.6), Vector2(0, hh * 1.65)], Vector3(0, 0, -hh * 0.06), col, 16)
			for i in 3: k.lathe([Vector2(hh * (0.5 - i * 0.07), hh * (0.93 + i * 0.2)), Vector2(hh * (0.51 - i * 0.07), hh * (0.97 + i * 0.2))], Vector3(0, 0, -hh * 0.06), col.lightened(0.15), 16)
		"slick":
			_cap(k, pr, hh, wide, 0.78, col, 1.07)
			k.ball(Vector3(hh * 0.3, hh * 0.12, hh * 0.25), Vector3(hh * 0.05, hh * 0.97, fz * 0.45), col, 12, 6, Vector3(-14, 0, -8))
		"spikes":
			for i in 16:
				var a := i * 2.4; var q := 0.72 + 0.27 * (i / 15.0)
				var r := _rad_at(pr, minf(q, 0.98)) * hh * wide * 0.9
				k.cone(hh * 0.1, hh * 0.3, Vector3(sin(a) * r, q * hh, cos(a) * r), col, 6, Vector3(rad_to_deg(cos(a)) * 0.9 * (1.2 - q), 0, -rad_to_deg(sin(a)) * 0.9 * (1.2 - q)))
		"long":
			_cap(k, pr, hh, wide, 0.74, col, 1.09)
			k.lathe([Vector2(hh * 0.3, -hh * 0.35), Vector2(hh * 0.46 * wide, hh * 0.1), Vector2(hh * 0.48 * wide, hh * 0.55), Vector2(hh * 0.4 * wide, hh * 0.85)], Vector3(0, 0, -hh * 0.16), col, 16, Vector3.ZERO, Vector3(1, 1, 0.72))
		"bun":
			_cap(k, pr, hh, wide, 0.72, col, 1.07)
			k.ball(Vector3.ONE * hh * 0.17, Vector3(0, hh * 1.06, -hh * 0.1), col, 10, 7)
		"comb": # a doomed comb-over
			for i in 5: k.tube([Vector3(-hh * 0.34 * wide, hh * (0.72 + i * 0.02), hh * (0.12 - i * 0.07)), Vector3(0, hh * 1.03, hh * (0.14 - i * 0.07)), Vector3(hh * 0.3 * wide, hh * 0.83, hh * (0.1 - i * 0.07))], [hh * 0.02], col, 5)
			k.lathe([Vector2(hh * 0.45 * wide, hh * 0.3), Vector2(hh * 0.46 * wide, hh * 0.55)], Vector3(0, 0, -hh * 0.07), col, 16, Vector3.ZERO, Vector3(1, 1, 0.8))
	match gl("beard", ""):
		"full": k.lathe([Vector2(0, -hh * 0.2), Vector2(hh * 0.22, -hh * 0.08), Vector2(_rad_at(pr, 0.1) * hh * wide * 1.1, hh * 0.06), Vector2(_rad_at(pr, 0.2) * hh * wide * 1.06, hh * 0.17)], Vector3(0, 0, hh * 0.03), col, 16)
		"stache":
			for s: float in [-1.0, 1.0]: k.ball(Vector3(hh * 0.15, hh * 0.05, hh * 0.05), Vector3(s * hh * 0.1, hh * (ey - 0.215), _rad_at(pr, ey - 0.2) * hh * 0.92 + hh * 0.02), col, 10, 6, Vector3(0, s * 20, s * -16))
		"braids":
			for s: float in [-1.0, 1.0]:
				for i in 4: k.ball(Vector3.ONE * hh * (0.075 - i * 0.008), Vector3(s * hh * 0.13, hh * (0.08 - i * 0.12), _rad_at(pr, 0.1) * hh * 0.85), col, 8, 6)
			k.lathe([Vector2(0, -hh * 0.03), Vector2(_rad_at(pr, 0.08) * hh * wide * 1.08, hh * 0.05), Vector2(_rad_at(pr, 0.17) * hh * wide * 1.05, hh * 0.15)], Vector3(0, 0, hh * 0.02), col, 16)

func _hat(k: MK, pr: Array, hh: float, wide: float) -> void:
	var col: Color = gl("hat_col", Color("8b2f2f"))
	var tr: Color = gl("hat_trim", Color("f2d14a"))
	var r := _rad_at(pr, 0.8) * hh * wide
	var top := hh * 0.86
	match gl("hat", ""):
		"tricorn":
			k.lathe([Vector2(r * 1.0, top - hh * 0.08), Vector2(r * 1.02, top + hh * 0.1), Vector2(r * 0.7, top + hh * 0.26), Vector2(0, top + hh * 0.3)], Vector3.ZERO, col, 16)
			for i in 3:
				var a := TAU * i / 3.0 + PI / 6.0 + PI / 3
				k.box(Vector3(r * 2.7, hh * 0.24, hh * 0.05), Vector3(sin(a) * r * 1.05, top + hh * 0.08, cos(a) * r * 1.05), col.lightened(0.05), Vector3(-14, rad_to_deg(a), 0), 0.015)
				k.box(Vector3(r * 2.7, hh * 0.04, hh * 0.07), Vector3(sin(a) * r * 1.02, top + hh * 0.2, cos(a) * r * 1.02), tr, Vector3(-14, rad_to_deg(a), 0))
		"bandana":
			_cap(k, pr, hh, wide, 0.7, col, 1.07)
			k.ball(Vector3(hh * 0.07, hh * 0.07, hh * 0.07), Vector3(r * 1.0, hh * 0.72, -r * 0.5), col, 8, 5)
			k.box(Vector3(hh * 0.09, hh * 0.24, 0.02), Vector3(r * 1.1, hh * 0.58, -r * 0.55), col, Vector3(0, 30, 14))
		"helmet":
			_cap(k, pr, hh, wide, 0.66, col, 1.16)
			k.lathe([Vector2(r * 1.24, hh * 0.69), Vector2(r * 1.3, hh * 0.72), Vector2(r * 1.22, hh * 0.76)], Vector3.ZERO, tr, 18)
			k.box(Vector3(hh * 0.1, hh * 0.05, hh * 0.8), Vector3(0, hh * 1.06, 0), tr, Vector3.ZERO, 0.02)
			k.ball(Vector3.ONE * hh * 0.09, Vector3(0, hh * 0.92, r * 1.05), Color(1, 0.96, 0.7, 0.4), 10, 6)
		"visor":
			k.lathe([Vector2(r * 1.05, hh * 0.72), Vector2(r * 1.05, hh * 0.82)], Vector3.ZERO, col, 18)
			k.ball(Vector3(r * 1.0, hh * 0.03, r * 0.8), Vector3(0, hh * 0.76, r * 0.95), col, 14, 5)
		"cap":
			_cap(k, pr, hh, wide, 0.74, col, 1.1)
			k.ball(Vector3(r * 0.9, hh * 0.03, r * 0.75), Vector3(0, hh * 0.78, r * 1.05), tr, 14, 5)
		"captain":
			k.cyl(r * 1.05, r * 1.05, hh * 0.12, Vector3(0, hh * 0.82, 0), Color("22273c"), 18)
			k.cyl(r * 1.15, r * 1.5, hh * 0.13, Vector3(0, hh * 0.94, 0), Color("fbfaf2"), 18)
			k.ball(Vector3(r * 0.9, hh * 0.03, r * 0.6), Vector3(0, hh * 0.76, r * 0.85), Color("22273c"), 12, 5)
			k.ball(Vector3(hh * 0.07, hh * 0.07, 0.02), Vector3(0, hh * 0.86, r * 1.08), tr, 8, 5)
		"tophat":
			k.cyl(r * 1.6, r * 1.6, hh * 0.04, Vector3(0, hh * 0.85, 0), col, 18)
			k.cyl(r * 0.95, r * 1.1, hh * 0.6, Vector3(0, hh * 1.15, 0), col, 18)
			k.cyl(r * 1.0, r * 1.0, hh * 0.1, Vector3(0, hh * 0.92, 0), tr, 18)
		"straw":
			k.lathe([Vector2(r * 1.9, hh * 0.8), Vector2(r * 1.05, hh * 0.86), Vector2(r * 0.95, hh * 1.08), Vector2(0, hh * 1.12)], Vector3.ZERO, Color("e9cf83"), 18)
			k.cyl(r * 1.06, r * 1.04, hh * 0.07, Vector3(0, hh * 0.9, 0), col, 18)
		"bike":
			for i in 5: k.ball(Vector3(hh * 0.07, hh * 0.09, r * 1.35), Vector3((i - 2) * hh * 0.13, hh * (0.95 - absf(i - 2) * 0.03), -hh * 0.03), col if i % 2 == 0 else tr, 8, 6)
		"viking":
			_cap(k, pr, hh, wide, 0.7, col, 1.1)
			for s: float in [-1.0, 1.0]: k.tube([Vector3(s * r, hh * 0.82, 0), Vector3(s * r * 1.6, hh * 0.92, 0), Vector3(s * r * 1.75, hh * 1.2, 0)], [hh * 0.08, hh * 0.06, 0.004], Color("f3ead0"))
		"crown":
			k.lathe([Vector2(r * 1.02, hh * 0.78), Vector2(r * 1.12, hh * 0.94)], Vector3.ZERO, tr, 14)
			for i in 7: k.cone(hh * 0.06, hh * 0.16, Vector3(sin(TAU * i / 7) * r * 1.08, hh * 0.92, cos(TAU * i / 7) * r * 1.08), tr, 5)
		"sprout":
			k.tube([Vector3(0, hh * 0.96, 0), Vector3(0.01, hh * 1.12, 0)], [hh * 0.02], Color("4c9a3a"))
			for s: float in [-1.0, 1.0]: k.ball(Vector3(hh * 0.11, hh * 0.025, hh * 0.06), Vector3(s * hh * 0.1, hh * 1.14, 0), Color("6cc24a"), 8, 5, Vector3(0, 0, s * 24))
	if gl("patch", false):
		var hy := hh * gl("eye_y", 0.55) as float
		k.ball(Vector3(hh * 0.13, hh * 0.13, hh * 0.05), Vector3(hh * gl("eye_gap", 0.15), hy, _rad_at(pr, 0.55) * hh * 0.97), Color("1d1626"), 10, 6, Vector3(0, 20, 0))
		k.lathe([Vector2(_rad_at(pr, 0.62) * hh * wide * 1.03, hh * 0.63), Vector2(_rad_at(pr, 0.62) * hh * wide * 1.03, hh * 0.66)], Vector3.ZERO, Color("1d1626"), 18, Vector3(0, 0, -10), Vector3(1, 1, 0.95))

func _build_bird(goose: bool) -> void:
	var col: Color = gl("top", Color("f7f3e6"))
	var bk: Color = gl("trim", Color("f29f38"))
	hip = h * 0.22
	body = Node3D.new(); add_child(body); body.position.y = hip
	_mk("b", func(k: MK):
		k.ball(Vector3(h * 0.2, h * 0.19, h * 0.32), Vector3(0, h * 0.14, -h * 0.03), col, 16, 10, Vector3(-14, 0, 0))
		k.cone(h * 0.13, h * 0.24, Vector3(0, h * 0.16, -h * 0.27), col.darkened(0.12), 8, Vector3(-105, 0, 0))
		if goose:
			k.lathe([Vector2(h * 0.09, h * 0.24), Vector2(h * 0.14, h * 0.27), Vector2(h * 0.07, h * 0.33)], Vector3(0, 0, h * 0.13), Color("1f3a7a"), 12)
			k.ball(Vector3(h * 0.05, h * 0.05, 0.02), Vector3(0, h * 0.24, h * 0.27), Color("ffd23c"), 8, 5), body)
	for s: float in [-1.0, 1.0]:
		var l := Node3D.new(); body.add_child(l); l.position = Vector3(s * h * 0.09, 0.02, 0); legs.append(l)
		var sh := Node3D.new(); l.add_child(sh); shin.append(sh)
		_mk("l", func(k: MK):
			k.tube([Vector3.ZERO, Vector3(0, -hip, 0)], [h * 0.02], bk, 6)
			k.ball(Vector3(h * 0.07, h * 0.015, h * 0.1), Vector3(0, -hip + 0.01, h * 0.05), bk, 8, 4), l)
		var a := Node3D.new(); body.add_child(a); a.position = Vector3(s * h * 0.17, h * 0.22, 0); arms.append(a)
		var f := Node3D.new(); a.add_child(f); fore.append(f)
		_mk("w%d" % int(s), func(k: MK):
			k.ball(Vector3(h * 0.035, h * 0.15, h * 0.24), Vector3(s * h * 0.02, -h * 0.08, -h * 0.05), col.darkened(0.08), 10, 7, Vector3(-20, 0, 0))
			k.ball(Vector3(h * 0.03, h * 0.08, h * 0.16), Vector3(s * h * 0.02, -h * 0.1, -h * 0.2), Color("3a3446"), 8, 6, Vector3(-20, 0, 0)), a)
	hand_slot = Node3D.new(); body.add_child(hand_slot); hand_slot.position = Vector3(h * 0.2, h * 0.1, h * 0.1)
	_mk("n", func(k: MK): k.tube([Vector3(0, h * 0.18, h * 0.16), Vector3(0, h * 0.32, h * 0.27), Vector3(0, h * 0.46, h * 0.22), Vector3(0, h * 0.55, h * 0.2)], [h * 0.09, h * 0.065, h * 0.055, h * 0.06], col, 10), body)
	head = Node3D.new(); body.add_child(head); head.position = Vector3(0, h * 0.56, h * 0.2)
	_mk("h", func(k: MK):
		k.ball(Vector3(h * 0.1, h * 0.095, h * 0.115), Vector3(0, h * 0.04, 0), col, 14, 9)
		if goose:
			k.lathe([Vector2(h * 0.055, 0), Vector2(h * 0.045, h * 0.09), Vector2(0, h * 0.16)], Vector3(0, h * 0.02, h * 0.08), bk, 10, Vector3(96, 0, 0), Vector3(1, 1, 0.6))
			k.cyl(h * 0.1, h * 0.14, h * 0.06, Vector3(0, h * 0.14, 0), Color("fbfaf2"), 14)
			k.ball(Vector3(h * 0.1, h * 0.012, h * 0.07), Vector3(0, h * 0.11, h * 0.09), Color("22273c"), 10, 4)
		else:
			k.lathe([Vector2(h * 0.05, 0), Vector2(h * 0.045, h * 0.25), Vector2(h * 0.02, h * 0.4), Vector2(0, h * 0.42)], Vector3(0, h * 0.045, h * 0.07), bk, 10, Vector3(104, 0, 0), Vector3(1, 1, 0.4))
			k.ball(Vector3(h * 0.05, h * 0.1, h * 0.19), Vector3(0, -h * 0.05, h * 0.23), Color("f7c04a"), 12, 8, Vector3(16, 0, 0), 0.0, 0.62)
			k.box(Vector3(h * 0.17, h * 0.02, h * 0.17), Vector3(0, h * 0.14, -h * 0.01), Color("2b2340"), Vector3(0, 45, 0))
			k.tube([Vector3(0, h * 0.15, 0), Vector3(h * 0.1, h * 0.12, 0), Vector3(h * 0.11, h * 0.06, 0)], [h * 0.008], Color("ffd23c"), 5), head)
	for s: float in [-1.0, 1.0]:
		var e := Node3D.new(); head.add_child(e); e.position = Vector3(s * h * 0.062, h * 0.065, h * 0.07); e.rotation.y = s * 0.7
		var er := h * 0.042
		_mk("e", func(k: MK): k.ball(Vector3(er, er * 1.1, er * 0.7), Vector3.ZERO, Color.WHITE, 12, 8), e)
		pupils.append(_mk("p", func(k: MK): k.ball(Vector3(er * 0.36, er * 0.4, er * 0.15), Vector3.ZERO, Color("1d1626"), 8, 5), e, Vector3(-s * er * 0.2, 0, er * 0.62)))
		var ld := Node3D.new(); e.add_child(ld)
		_mk("ld", func(k: MK): k.ball(Vector3(er * 1.08, er * 1.2, er * 0.82), Vector3.ZERO, bk.darkened(0.1), 12, 5, Vector3.ZERO, 0.5, 1.0), ld)
		lids.append(ld)

func _build_robot() -> void:
	hip = h * 0.14
	var col: Color = gl("top", Color("7f93a8"))
	var tr: Color = gl("trim", Color("e2483d"))
	body = Node3D.new(); add_child(body); body.position.y = hip
	_mk("b", func(k: MK):
		k.box(Vector3(h * 0.34, h * 0.3, h * 0.26), Vector3(0, h * 0.16, 0), col, Vector3.ZERO, 0.04)
		k.box(Vector3(h * 0.24, h * 0.05, 0.03), Vector3(0, h * 0.22, h * 0.135), Color("20283a"))
		k.box(Vector3(h * 0.2, h * 0.11, 0.05), Vector3(0, h * 0.09, h * 0.14), Color("fff7dc"), Vector3(12, 0, 0))
		k.cyl(h * 0.045, h * 0.045, h * 0.32, Vector3(0, h * 0.44, 0), col.darkened(0.2), 10), body)
	for s: float in [-1.0, 1.0]:
		var l := Node3D.new(); body.add_child(l); l.position = Vector3(s * h * 0.17, 0, 0); legs.append(l)
		var sh := Node3D.new(); l.add_child(sh); shin.append(sh)
		_mk("l", func(k: MK):
			k.cyl(h * 0.12, h * 0.12, h * 0.07, Vector3(0, -hip + h * 0.12, 0), Color("2d2a38"), 16, Vector3(0, 0, 90))
			k.cyl(h * 0.05, h * 0.05, h * 0.08, Vector3(0, -hip + h * 0.12, 0), tr, 10, Vector3(0, 0, 90)), l)
		var a := Node3D.new(); body.add_child(a); a.position = Vector3(s * h * 0.2, h * 0.26, 0); arms.append(a)
		var f := Node3D.new(); a.add_child(f); f.position.y = -h * 0.14; fore.append(f)
		_mk("a", func(k: MK): k.tube([Vector3.ZERO, Vector3(0, -h * 0.14, 0)], [h * 0.028], col.darkened(0.25)), a)
		_mk("f", func(k: MK):
			k.tube([Vector3.ZERO, Vector3(0, -h * 0.12, 0)], [h * 0.028], col.darkened(0.25))
			for q: float in [-1.0, 1.0]: k.box(Vector3(h * 0.03, h * 0.09, h * 0.02), Vector3(0, -h * 0.16, q * h * 0.03), tr, Vector3(q * 16, 0, 0)), f)
		if s > 0: hand_slot = Node3D.new(); f.add_child(hand_slot); hand_slot.position.y = -h * 0.16
	head = Node3D.new(); body.add_child(head); head.position.y = h * 0.58
	_mk("h", func(k: MK):
		k.lathe([Vector2(0, 0), Vector2(h * 0.12, 0), Vector2(h * 0.17, h * 0.05), Vector2(h * 0.17, h * 0.16), Vector2(h * 0.11, h * 0.26), Vector2(0, h * 0.29)], Vector3.ZERO, col.lightened(0.1), 20, Vector3.ZERO, Vector3(1, 1, 0.75))
		k.box(Vector3(h * 0.23, h * 0.1, 0.03), Vector3(0, h * 0.13, h * 0.118), Color("20283a"), Vector3.ZERO, 0.01)
		k.box(Vector3(h * 0.16, h * 0.03, 0.02), Vector3(0, h * 0.055, h * 0.118), tr)
		k.cyl(h * 0.03, h * 0.03, h * 0.05, Vector3(0, h * 0.31, 0), MK.glow(tr), 8), head)
	for s: float in [-1.0, 1.0]:
		var e := Node3D.new(); head.add_child(e); e.position = Vector3(s * h * 0.05, h * 0.135, h * 0.133)
		pupils.append(_mk("p", func(k: MK): k.ball(Vector3(h * 0.026, h * 0.034, 0.012), Vector3.ZERO, Color(0.5, 1, 0.72, 0.4), 10, 6), e))

func _build_cake() -> void:
	hip = h * 0.2
	body = Node3D.new(); add_child(body); body.position.y = hip
	_mk("b", func(k: MK):
		k.lathe([Vector2(0, 0), Vector2(h * 0.36, 0), Vector2(h * 0.4, h * 0.05), Vector2(h * 0.38, h * 0.42), Vector2(h * 0.3, h * 0.5), Vector2(0, h * 0.5)], Vector3.ZERO, Color("6b3b22"), 20)
		k.lathe([Vector2(h * 0.41, h * 0.36), Vector2(h * 0.41, h * 0.45), Vector2(h * 0.31, h * 0.54), Vector2(0, h * 0.55)], Vector3.ZERO, Color("fdf3dc"), 20)
		for i in 9: k.ball(Vector3(h * 0.05, h * (0.05 + 0.05 * (i % 3)), h * 0.03), Vector3(sin(TAU * i / 9) * h * 0.4, h * 0.36, cos(TAU * i / 9) * h * 0.4), Color("fdf3dc"), 8, 6)
		var cs := [Color("d8322f"), Color("3f9b3f"), Color("f2b632"), Color("a43fa0")]
		for i in 26:
			var a := i * 2.4
			k.ball(Vector3.ONE * h * 0.035, Vector3(sin(a) * h * 0.385, h * (0.05 + 0.27 * fposmod(i * 0.37, 1.0)), cos(a) * h * 0.385), cs[i % 4], 7, 5)
		k.ball(Vector3.ONE * h * 0.08, Vector3(0, h * 0.62, 0), Color("d8322f"), 10, 7)
		k.box(Vector3(h * 0.2, h * 0.12, 0.015), Vector3(h * 0.33, h * 0.46, h * 0.18), Color("fff7dc"), Vector3(0, 30, 14)), body)
	head = Node3D.new(); body.add_child(head); head.position.y = 0
	for s: float in [-1.0, 1.0]:
		var l := Node3D.new(); body.add_child(l); l.position = Vector3(s * h * 0.17, 0.02, 0); legs.append(l)
		var sh := Node3D.new(); l.add_child(sh); shin.append(sh)
		_mk("l", func(k: MK):
			k.tube([Vector3.ZERO, Vector3(0, -hip * 0.9, 0)], [h * 0.03], Color("c9b8a0"), 6)
			k.ball(Vector3(h * 0.08, h * 0.05, h * 0.13), Vector3(0, -hip + h * 0.04, h * 0.05), Color("a86aa0"), 10, 6), l)
		var a := Node3D.new(); body.add_child(a); a.position = Vector3(s * h * 0.4, h * 0.26, 0); arms.append(a)
		var f := Node3D.new(); a.add_child(f); f.position.y = -h * 0.13; fore.append(f)
		_mk("a", func(k: MK): k.tube([Vector3.ZERO, Vector3(0, -h * 0.13, 0)], [h * 0.028], Color("c9b8a0"), 6), a)
		_mk("f", func(k: MK):
			k.tube([Vector3.ZERO, Vector3(0, -h * 0.1, 0)], [h * 0.028], Color("c9b8a0"), 6)
			k.ball(Vector3.ONE * h * 0.06, Vector3(0, -h * 0.13, 0), Color("fbfaf2"), 8, 6), f)
		var e := Node3D.new(); head.add_child(e); e.position = Vector3(s * h * 0.12, h * 0.27, h * 0.36); e.rotation.y = s * 0.3
		var er := h * 0.075
		_mk("e", func(k: MK): k.ball(Vector3(er, er * 1.2, er * 0.7), Vector3.ZERO, Color("fffdf4"), 12, 8), e)
		pupils.append(_mk("p", func(k: MK): k.ball(Vector3(er * 0.36, er * 0.4, er * 0.15), Vector3.ZERO, Color("1d1626"), 8, 5), e, Vector3(0, 0, er * 0.64)))
		var ld := Node3D.new(); e.add_child(ld)
		_mk("ld", func(k: MK): k.ball(Vector3(er * 1.1, er * 1.28, er * 0.82), Vector3.ZERO, Color("8a5232"), 12, 5, Vector3.ZERO, 0.5, 1.0), ld)
		lids.append(ld)
	mouth_mi = MeshInstance3D.new()
	mouth_mi.mesh = _mouth_patch(h * 0.26, h * 0.18, h * 0.405)
	mouth_mi.position = Vector3(0, h * 0.12, 0.02)
	head.add_child(mouth_mi)
	mouth_mi.set_instance_shader_parameter("smile", 0.1)

## Give the actor something to hold: sword, mic, clipboard, oar...
func hold(kind: String) -> void:
	if hand_slot == null: return
	for ch in hand_slot.get_children(): ch.queue_free()
	if kind == "": return
	var k := MK.new()
	match kind:
		"sword":
			k.box(Vector3(0.05, 0.06, 0.22), Vector3(0, 0, 0.06), Color("f2c14a"), Vector3.ZERO, 0.01)
			k.box(Vector3(0.022, 0.09, 0.75), Vector3(0, 0, 0.5), Color("dfe8f2"), Vector3.ZERO, 0.01)
		"cutlass":
			k.ball(Vector3(0.05, 0.08, 0.08), Vector3(0, 0, 0.04), Color("f2c14a"), 8, 6)
			k.tube([Vector3(0, 0, 0.1), Vector3(0, 0.03, 0.4), Vector3(0, 0.14, 0.72)], [0.035, 0.05, 0.004], Color("dfe8f2"), 4)
		"katana":
			k.box(Vector3(0.04, 0.04, 0.2), Vector3(0, 0, -0.02), Color("2b2340"))
			k.box(Vector3(0.09, 0.09, 0.02), Vector3(0, 0, 0.1), Color("f2c14a"))
			k.tube([Vector3(0, 0, 0.1), Vector3(0, 0.02, 0.5), Vector3(0, 0.07, 0.85)], [0.022, 0.022, 0.004], Color("eaf4ff"), 4)
		"clipboard":
			k.box(Vector3(0.02, 0.36, 0.26), Vector3(0, 0, 0.12), Color("9a6a3c"), Vector3.ZERO, 0.005)
			k.box(Vector3(0.022, 0.3, 0.21), Vector3(-0.008, -0.01, 0.12), Color("fffdf0"))
			k.box(Vector3(0.04, 0.05, 0.1), Vector3(0, 0.17, 0.12), Color("aab4c4"))
		"case":
			k.box(Vector3(0.1, 0.3, 0.42), Vector3(0, -0.2, 0.0), Color("8a4b2a"), Vector3.ZERO, 0.02)
			k.box(Vector3(0.03, 0.05, 0.14), Vector3(0, -0.03, 0.0), Color("f2c14a"))
		"mic":
			k.cyl(0.02, 0.025, 0.2, Vector3(0, 0, 0.06), Color("2b2340"), 8, Vector3(90, 0, 0))
			k.ball(Vector3.ONE * 0.05, Vector3(0, 0, 0.18), Color("c8d0dc"), 10, 7)
		"pump":
			k.cyl(0.03, 0.03, 0.6, Vector3(0, 0, 0.25), Color("e84f8a"), 8, Vector3(90, 0, 0))
			k.box(Vector3(0.22, 0.04, 0.04), Vector3(0, 0, 0.58), Color("2b2340"))
		"foam":
			k.ball(Vector3(0.05, 0.13, 0.16), Vector3(0, 0, 0.16), Color("3aa0e0"), 10, 7)
			k.ball(Vector3(0.045, 0.05, 0.2), Vector3(0, 0.05, 0.42), Color("3aa0e0"), 10, 7)
		"mug":
			k.cyl(0.07, 0.07, 0.14, Vector3(0, 0, 0.08), Color("f4efe2"), 12)
			k.cyl(0.06, 0.06, 0.02, Vector3(0, 0.065, 0.08), Color("5b351d"), 12)
	var mi := k.inst()
	hand_slot.add_child(mi)

func play(a: String, length := 0.4) -> void:
	act = a; act_t = 0.0; act_len = length

func say(sec: float) -> void: talk = sec

func set_tint(col: Color) -> void:
	for m in meshes: m.set_instance_shader_parameter("tint", col)

func flash(v := 1.0) -> void:
	for m in meshes: m.set_instance_shader_parameter("flash", v)
	if v > 0.0:
		var tw := create_tween()
		tw.tween_interval(0.08)
		tw.tween_callback(flash.bind(0.0))

func _process(dt: float) -> void:
	if body == null: return
	t += dt
	var run := clampf(speed / 5.0, 0.0, 1.4)
	phase += dt * (6.0 + speed * 1.7) * (1.0 if speed > 0.15 else 0.0)
	if speed <= 0.15: phase = lerp_angle(phase, 0.0, minf(1.0, dt * 8.0))
	var sw := sin(phase)
	var amp := 0.95 * clampf(speed / 3.0, 0.0, 1.0)
	var br := sin((t + seed_off) * 2.2)
	if ko:
		body.rotation.x = lerp_angle(body.rotation.x, -PI * 0.5, minf(1.0, dt * 14.0))
		body.position.y = lerpf(body.position.y, h * 0.14, minf(1.0, dt * 12.0))
		for i in arms.size(): arms[i].rotation.z = lerpf(arms[i].rotation.z, (1.0 if i else -1.0) * 1.7, dt * 9.0)
		for l in lids: l.rotation.x = 1.5
		_mouth(0.6, dt)
		return
	body.position.y = hip + absf(cos(phase)) * 0.09 * h * clampf(speed / 3.0, 0, 1) + br * 0.006 * h
	body.rotation = Vector3(run * 0.16, sw * 0.12 * amp, sin(phase) * 0.07 * amp)
	body.scale = Vector3(1.0 - br * 0.008, 1.0 + br * 0.012, 1.0 - br * 0.008)
	head.rotation = Vector3(-run * 0.12 + sin(t * 1.1 + seed_off) * 0.03, -sw * 0.1 * amp + sin(t * 0.53 + seed_off) * 0.14 * (1.0 - clampf(speed, 0, 1)), sin(phase * 0.5) * 0.04)
	for i in legs.size():
		var s := 1.0 if i else -1.0
		legs[i].rotation.x = -sw * s * amp
		if shin[i].position.y != 0.0: shin[i].rotation.x = maxf(0.0, cos(phase) * s) * amp * 1.2
		if gl("kind", "") == "robot": legs[i].rotation.x = phase * 0.7
	for i in arms.size():
		var s := 1.0 if i else -1.0
		arms[i].rotation = Vector3(sw * s * amp * 0.9, 0, s * (0.16 + br * 0.02))
		fore[i].rotation = Vector3(-0.2 - amp * 0.7, 0, 0)
	if airborne:
		for i in arms.size(): arms[i].rotation = Vector3(-0.4, 0, (1.0 if i else -1.0) * 1.9)
		for i in legs.size(): legs[i].rotation.x = (0.5 if i else -0.3)
	if act != "":
		act_t += dt
		var k := clampf(act_t / act_len, 0.0, 1.0)
		var a1: Node3D = arms[1] if arms.size() > 1 else null
		match act:
			"slash":
				var e := ease(k, 0.35)
				a1.rotation = Vector3(lerpf(-2.8, 0.3, e), 0, lerpf(0.5, -0.5, e)); fore[1].rotation.x = lerpf(-1.0, -0.1, e)
				body.rotation.y = lerpf(0.6, -0.5, e)
			"slash2":
				var e := ease(k, 0.35)
				a1.rotation = Vector3(-1.5, lerpf(-1.4, 1.3, e), 0); fore[1].rotation.x = -0.15
				body.rotation.y = lerpf(-0.8, 0.7, e)
			"stab":
				var e := sin(k * PI)
				a1.rotation = Vector3(-1.5 * e, 0, 0); fore[1].rotation.x = -1.4 * (1.0 - e); body.rotation.x = 0.35 * e
			"throw":
				var e := ease(k, 0.4)
				a1.rotation = Vector3(lerpf(-3.0, -0.6, e), 0, 0.1); fore[1].rotation.x = lerpf(-1.4, 0.0, e)
			"shout":
				a1.rotation = Vector3(-1.6, 0, 0); fore[1].rotation.x = -0.05
				body.rotation.x = -0.22 + sin(act_t * 50.0) * 0.02
				talk = maxf(talk, 0.05)
			"hit": body.rotation.x = -0.5 * sin(k * PI); head.rotation.x = -0.4 * sin(k * PI)
			"cheer":
				for i in arms.size(): arms[i].rotation = Vector3(0, 0, (1.0 if i else -1.0) * (2.6 + sin(act_t * 14.0) * 0.25))
				body.position.y += absf(sin(act_t * 9.0)) * 0.12
			"wave": a1.rotation = Vector3(0, 0, 2.5 + sin(act_t * 12.0) * 0.35)
			"shrug":
				for i in arms.size():
					arms[i].rotation = Vector3(-0.3, 0, (1.0 if i else -1.0) * 0.55 * sin(k * PI)); fore[i].rotation.x = -1.5 * sin(k * PI)
			"point": a1.rotation = Vector3(-1.45, 0.2, 0); fore[1].rotation.x = 0.0
			"dance":
				body.rotation.y = sin(act_t * 7.0) * 0.5; body.position.y += absf(sin(act_t * 7.0)) * 0.08
				for i in arms.size(): arms[i].rotation = Vector3(-1.4 + sin(act_t * 14.0 + i * PI) * 0.7, 0, (1.0 if i else -1.0) * 0.7)
			"cower":
				for i in arms.size(): arms[i].rotation = Vector3(-2.5, 0, (1.0 if i else -1.0) * -0.3); fore[i].rotation.x = -1.2
				body.scale.y = 0.85; body.position.y = hip * 0.9
			"guard": a1.rotation = Vector3(-1.2, -0.5, 0); fore[1].rotation.x = -0.9
			"roll": body.rotation.x = k * TAU; body.position.y = hip * 0.7 + sin(k * PI) * 0.15
			"pedal": pass
		if k >= 1.0 and act not in ["cheer", "dance", "guard", "cower", "point"]: act = ""
		elif k >= 1.0 and act_len > 0.0 and act_t > act_len: act = ""
	# face
	blink -= dt
	var lid := -0.55
	match mood:
		"angry": lid = -0.1
		"smug": lid = 0.18
		"tired": lid = 0.35
		"shock": lid = -1.2
		"sad": lid = 0.05
	lid += gl("lid_rest", 0.0)
	if blink < 0.0:
		lid = 1.5
		if blink < -0.11: blink = randf_range(1.6, 5.0)
	for i in lids.size(): lids[i].rotation.x = lerpf(lids[i].rotation.x, lid, minf(1.0, dt * 26.0))
	for i in brows.size():
		var s := 1.0 if i else -1.0
		var rz := 0.0; var up := 0.0
		match mood:
			"angry": rz = 0.45 * s; up = -0.22
			"sad": rz = -0.4 * s; up = 0.05
			"shock": up = 0.35
			"smug": rz = 0.25 if i else 0.1; up = 0.2 if i else -0.1
		brows[i].rotation.z = lerpf(brows[i].rotation.z, rz, dt * 10.0)
		var by: float = h * gl("head", 0.46) * 0.105 * gl("eye", 1.0)
		brows[i].position.y = lerpf(brows[i].position.y, by * (1.55 + up), dt * 10.0)
	if talk > 0.0:
		talk -= dt
		_mouth(0.25 + 0.55 * absf(sin(t * 17.0) * sin(t * 6.3 + 1.0)), dt * 2.0)
		head.rotation.x += sin(t * 9.0) * 0.04
		if act == "" and arms.size() > 1:
			arms[1].rotation.x -= 0.5 + sin(t * 5.0) * 0.25; fore[1].rotation.x -= 0.8
	else: _mouth(0.0 if mood != "shock" else 0.6, dt)

var _m := 0.0
func _mouth(v: float, dt: float) -> void:
	_m = lerpf(_m, v, minf(1.0, dt * 18.0))
	if mouth_mi: mouth_mi.set_instance_shader_parameter("open_amt", _m)
	elif gl("kind", "") in ["pelican", "goose"]: head.rotation.x -= _m * 0.35
