class_name ShipModel
extends RefCounted
## Boats built from hull cross-sections. Sails hang under a "Sails" node so they can furl.
const SPEC := {
	player = {len = 9.0, wid = 3.3, high = 1.9, col = "2fae8f", trim = "ffd23c", sail = "fff3d6", sail2 = "2fae8f", masts = 1},
	pirate = {len = 11.0, wid = 3.8, high = 2.4, col = "8a4b2a", trim = "d9483b", sail = "f4e6c8", sail2 = "d9483b", masts = 2},
	pirate_big = {len = 16.0, wid = 5.2, high = 3.6, col = "6a3322", trim = "ffd23c", sail = "d9483b", sail2 = "f4e6c8", masts = 3},
	ninja = {len = 11.0, wid = 3.0, high = 1.8, col = "2a2450", trim = "8a7ae8", sail = "3a3470", sail2 = "8a7ae8", masts = 2},
	ninja_big = {len = 15.0, wid = 4.6, high = 2.9, col = "1b1836", trim = "ff9ad0", sail = "2a2450", sail2 = "ff9ad0", masts = 3},
	merchant = {len = 10.5, wid = 4.4, high = 2.4, col = "b0894a", trim = "5aa0a8", sail = "fffaf0", sail2 = "5aa0a8", masts = 1},
	jolly = {len = 13.0, wid = 4.4, high = 3.0, col = "fbfcff", trim = "ff7ab8", sail = "", sail2 = "", masts = 0},
	jolly_big = {len = 26.0, wid = 8.0, high = 5.5, col = "fbfcff", trim = "ff7ab8", sail = "", sail2 = "", masts = 0},
}

static func build(kind: String) -> Node3D:
	var s: Dictionary = SPEC[kind]
	var root := Node3D.new()
	var k := MK.new()
	var L: float = s.len
	var W: float = s.wid
	var H: float = s.high
	var masts: int = s.masts
	var col := Color(s.col)
	var tr := Color(s.trim)
	var deck := Color("d8a86a")
	var prev := {}
	var seg := 16
	for i in seg + 1:
		var t := float(i) / seg # 0 stern, 1 bow
		var w := W * 0.5 * (1.0 - pow(maxf(0.0, t - 0.45) / 0.55, 2.2)) * lerpf(0.82, 1.0, minf(t * 3.0, 1.0))
		var sh := H * (0.72 + 0.5 * pow(t, 3.0) + 0.42 * pow(1.0 - t, 3.0))
		var cur := {z = lerpf(-L * 0.5, L * 0.5, t), w = maxf(w, 0.05), y = sh, b = -0.9 + 0.7 * pow(t, 5.0)}
		if i == 0:
			k.quad(Vector3(-cur.w, cur.y, cur.z), Vector3(cur.w, cur.y, cur.z), Vector3(cur.w * 0.5, cur.b, cur.z), Vector3(-cur.w * 0.5, cur.b, cur.z), Vector3(0, 0, -1), col.darkened(0.1))
			prev = cur
			continue
		for x: float in [-1.0, 1.0]:
			var rows := [[1.0, 1.0, 0.0, 0.16, tr], [1.0, 1.02, 0.16, 0.42, col], [1.02, 0.99, 0.42, 0.52, tr.darkened(0.1)], [0.99, 0.5, 0.52, 1.0, col.darkened(0.12)]]
			for r: Array in rows:
				var A := Vector3(x * prev.w * r[0], lerpf(prev.y, prev.b, r[2]), prev.z)
				var B := Vector3(x * cur.w * r[0], lerpf(cur.y, cur.b, r[2]), cur.z)
				var C := Vector3(x * cur.w * r[1], lerpf(cur.y, cur.b, r[3]), cur.z)
				var D := Vector3(x * prev.w * r[1], lerpf(prev.y, prev.b, r[3]), prev.z)
				k.quad(A, B, C, D, Vector3(x, -0.1, 0.25 * t).normalized(), r[4])
			k.tube([Vector3(x * prev.w, prev.y, prev.z), Vector3(x * cur.w, cur.y, cur.z)], [0.09], tr.lightened(0.1), 5)
		k.quad(Vector3(-prev.w, H * 0.62, prev.z), Vector3(prev.w, H * 0.62, prev.z), Vector3(cur.w, H * 0.62, cur.z), Vector3(-cur.w, H * 0.62, cur.z), Vector3.UP, deck.darkened(0.07 * (i % 2)))
		prev = cur
	k.tube([Vector3(0, H * 1.1, L * 0.48), Vector3(0, H * 1.5, L * 0.68)], [0.12, 0.05], Color("5a3a2a"), 6)
	var sails := Node3D.new()
	sails.name = "Sails"
	root.add_child(sails)
	if kind == "player": # half a boat, half a ski gondola
		var y := H * 0.62
		k.box(Vector3(2.0, 1.9, 2.3), Vector3(0, y + 1.0, -L * 0.24), Color("d8423c"), Vector3.ZERO, 0.2)
		k.box(Vector3(2.04, 0.75, 1.7), Vector3(0, y + 1.25, -L * 0.24), MK.glow(Color("bfe8ff")))
		k.box(Vector3(2.2, 0.22, 2.5), Vector3(0, y + 2.05, -L * 0.24), Color("f4faff"), Vector3.ZERO, 0.08)
		k.tube([Vector3(0, y + 2.1, -L * 0.24), Vector3(0, y + 2.9, -L * 0.24), Vector3(0.5, y + 3.0, -L * 0.24)], [0.08], Color("3a3a46"), 6)
		for x: float in [-1.0, 1.0]:
			k.box(Vector3(0.16, 0.05, 3.2), Vector3(x * W * 0.5, H * 0.5, -0.6), Color("3a8ad8"), Vector3(0, 0, x * 62), 0.02)
	elif masts == 0:
		var fl := 3 if kind == "jolly_big" else 2
		for f in fl:
			k.box(Vector3(W * (0.8 - f * 0.14), H * 0.42, L * (0.62 - f * 0.12)), Vector3(0, H * (0.85 + f * 0.42), -L * 0.05), col, Vector3.ZERO, 0.12)
			k.box(Vector3(W * (0.81 - f * 0.14), H * 0.16, L * (0.58 - f * 0.12)), Vector3(0, H * (0.88 + f * 0.42), -L * 0.05), MK.glow(Color("bfe8ff")))
			k.box(Vector3(W * (0.86 - f * 0.14), 0.12, L * (0.66 - f * 0.12)), Vector3(0, H * (1.07 + f * 0.42), -L * 0.05), tr)
		k.cyl(W * 0.13, W * 0.11, H * 0.8, Vector3(0, H * (1.2 + fl * 0.42), -L * 0.12), tr, 14, Vector3(-8, 0, 0))
	else:
		k.box(Vector3(W * 0.7, H * 0.55, L * 0.2), Vector3(0, H * 0.88, -L * 0.38), col.lightened(0.08), Vector3.ZERO, 0.08)
		for x: float in [-0.25, 0.25]:
			k.box(Vector3(W * 0.16, H * 0.2, 0.05), Vector3(x * W, H * 0.9, -L * 0.485), MK.glow(Color("ffdf8a")))
	var mast_z: Array = [[], [0.1], [0.22, -0.16], [0.3, 0.04, -0.2]][masts]
	for i in masts:
		var z: float = L * mast_z[i]
		var mh: float = L * (0.78 if i == 0 or masts < 3 else 0.88)
		k.cyl(0.17, 0.1, mh, Vector3(0, mh * 0.5 + H * 0.5, z), Color("6a4632"), 8)
		k.ball(Vector3.ONE * 0.16, Vector3(0, mh + H * 0.5, z), tr, 8, 6)
		var sk := MK.new()
		var lev := 2 if L > 10 else 1
		for q in lev: _sail(sk, s, kind, lev, q, mh, H, W, z)
		sails.add_child(sk.inst())
	var gn := 3 if L < 14 else 5
	for x: float in [-1.0, 1.0]:
		for i in gn: k.cyl(0.16, 0.13, 0.7, Vector3(x * W * 0.5, H * 0.52, (i - gn / 2) * 1.7), Color("2a2a36"), 8, Vector3(0, 0, 90))
	root.add_child(k.inst())
	var fk := MK.new()
	fk.box(Vector3(0.05, 0.8, 1.4), Vector3(0, 0.3, -0.75), Color.WHITE)
	var f := fk.inst()
	f.name = "Flag"
	f.position = Vector3(0, (L * 0.78 if masts > 0 else H * 2.6) + H * 0.5 + 0.4, L * (mast_z[0] if masts > 0 else -0.12))
	root.add_child(f)
	return root

static func _sail(sk: MK, s: Dictionary, kind: String, lev: int, q: int, mh: float, H: float, W: float, z: float) -> void:
	var top := mh * (0.95 - q * 0.42) + H * 0.5
	var ht := mh * (0.38 if lev == 2 else 0.68)
	var wt := W * (0.95 + q * 0.35) * (1.25 if lev == 1 else 1.0)
	sk.tube([Vector3(-wt * 0.55, top, z), Vector3(wt * 0.55, top, z)], [0.07], Color("6a4632"), 6)
	var pt := func(u: float, v: float) -> Vector3:
		return Vector3((u - 0.5) * wt * (1.0 + v * 0.14), top - v * ht, z + sin(u * PI) * sin(v * PI * 0.85 + 0.25) * wt * 0.26 + 0.06)
	for a in 8:
		var sc := Color(s.sail) if (a / 2) % 2 == 0 else Color(s.sail2)
		if kind.begins_with("ninja"): sc = Color(s.sail2) if a in [3, 4] else Color(s.sail)
		if kind == "merchant": sc = Color(s.sail)
		for b in 4:
			var p0: Vector3 = pt.call(a / 8.0, b / 4.0)
			var p1: Vector3 = pt.call((a + 1) / 8.0, b / 4.0)
			var p2: Vector3 = pt.call((a + 1) / 8.0, (b + 1) / 4.0)
			var p3: Vector3 = pt.call(a / 8.0, (b + 1) / 4.0)
			var nn := (p1 - p0).cross(p3 - p0).normalized()
			if nn.z < 0: nn = -nn
			var bk := Vector3(0, 0, 0.03)
			sk.quad(p0, p1, p2, p3, nn, sc)
			sk.quad(p0 - bk, p1 - bk, p2 - bk, p3 - bk, -nn, sc.darkened(0.1))
