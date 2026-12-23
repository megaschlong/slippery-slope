class_name Buildings
extends RefCounted
## Building kit. build() draws into a MeshKit at the origin and returns collision boxes
## ([size, centre, yaw]), sign text placements and lamp positions.

static func build(k: MK, type: String, o: Dictionary, r: RandomNumberGenerator) -> Dictionary:
	var out := {boxes = [], signs = [], lamps = [], pad = 9.0, spin = ""}
	var wood := Color("9a6a42"); var dark := Color("5a3a2a"); var cream := Color("fff0d0"); var stone := Color("9a96a8")
	var win := MK.glow(Color("ffdf8a"))
	var col := Color(o.get("col", "c24a38"))
	match type:
		"chalet":
			k.box(Vector3(8, 1.0, 7), Vector3(0, 0.3, 0), stone, Vector3.ZERO, 0.12)
			k.box(Vector3(7.4, 3.2, 6.4), Vector3(0, 2.3, 0), cream, Vector3.ZERO, 0.08)
			for x: float in [-3.7, -1.25, 1.25, 3.7]: k.box(Vector3(0.28, 3.3, 0.28), Vector3(x, 2.3, 3.22), wood, Vector3.ZERO, 0.04)
			k.box(Vector3(7.8, 0.3, 0.4), Vector3(0, 3.95, 3.2), wood, Vector3.ZERO, 0.05)
			k.gable(Vector3(8.6, 3.9, 8.6), Vector3(0, 3.9, 0), col, cream.darkened(0.06), Vector3(0, 0, 0), 0.3)
			for s: float in [-1.0, 1.0]: k.box(Vector3(8.9, 0.34, 1.9), Vector3(0, 6.75, s * 0.8), Color("f4faff"), Vector3(s * 42, 0, 0), 0.14)
			k.box(Vector3(1.5, 2.3, 0.2), Vector3(0, 1.95, 3.25), dark, Vector3.ZERO, 0.06)
			k.ball(Vector3.ONE * 0.09, Vector3(0.5, 1.9, 3.42), Color("f2c14a"), 8, 5)
			for x: float in [-2.45, 2.45]:
				k.box(Vector3(1.35, 1.25, 0.14), Vector3(x, 2.5, 3.24), win)
				for s: float in [-1.0, 1.0]: k.box(Vector3(0.42, 1.4, 0.1), Vector3(x + s * 0.95, 2.5, 3.3), col.lightened(0.1), Vector3.ZERO, 0.03)
				k.box(Vector3(1.8, 0.32, 0.45), Vector3(x, 1.72, 3.4), wood, Vector3.ZERO, 0.05)
				for i in 5: k.ball(Vector3.ONE * 0.15, Vector3(x - 0.65 + i * 0.32, 1.96, 3.42), Color.from_hsv(r.randf(), 0.65, 1.0), 6, 4)
				k.box(Vector3(0.14, 1.2, 1.2), Vector3(signf(x) * 3.72, 2.5, 0), win)
			k.box(Vector3(1.1, 2.4, 1.1), Vector3(2.4, 7.0, -1.6), stone, Vector3.ZERO, 0.1)
			k.box(Vector3(1.3, 0.3, 1.3), Vector3(2.4, 8.2, -1.6), stone.darkened(0.2), Vector3.ZERO, 0.08)
			out.boxes = [[Vector3(8, 8, 7), Vector3(0, 4, 0), 0.0]]
			out.signs = [[o.get("sign", ""), Vector3(0, 4.5, 3.6), 0.0, 1.0]]
			out.lamps = [Vector3(1.3, 3.4, 4.0)]
		"hall":
			k.box(Vector3(15, 1.2, 10), Vector3(0, 0.4, 0), stone, Vector3.ZERO, 0.15)
			for i in 3: k.box(Vector3(6 - i * 0.4, 0.34, 1.0), Vector3(0, 0.17 + i * 0.3, 6.0 - i * 0.6), stone.lightened(0.12), Vector3.ZERO, 0.05)
			k.box(Vector3(14, 5.4, 9), Vector3(0, 3.7, 0), cream, Vector3.ZERO, 0.12)
			for x: float in [-6.6, -3.4, 3.4, 6.6]: k.cyl(0.42, 0.36, 5.2, Vector3(x, 3.6, 4.9), Color("fffaf0"), 12)
			k.box(Vector3(15, 0.7, 2.0), Vector3(0, 6.5, 4.6), col, Vector3.ZERO, 0.12)
			k.gable(Vector3(15.4, 3.4, 11), Vector3(0, 6.5, 0), col.darkened(0.12), cream, Vector3.ZERO, 0.35)
			k.box(Vector3(2.4, 3.4, 0.3), Vector3(0, 2.7, 4.55), dark, Vector3.ZERO, 0.08)
			for x: float in [-5.0, 5.0]:
				k.box(Vector3(1.7, 2.5, 0.2), Vector3(x, 3.4, 4.52), win)
				k.box(Vector3(2.1, 0.25, 0.4), Vector3(x, 2.0, 4.6), wood, Vector3.ZERO, 0.05)
			for s: float in [-1.0, 1.0]:
				for z: float in [-2.4, 1.4]: k.box(Vector3(0.2, 2.3, 1.5), Vector3(s * 7.0, 3.4, z), win)
			k.box(Vector3(3.2, 4.0, 3.2), Vector3(0, 10.6, 0), cream, Vector3.ZERO, 0.12)
			k.cyl(1.05, 1.05, 0.2, Vector3(0, 11.1, 1.62), Color("fffdf0"), 20, Vector3(90, 0, 0))
			k.box(Vector3(0.12, 0.8, 0.08), Vector3(0, 11.4, 1.76), dark); k.box(Vector3(0.55, 0.12, 0.08), Vector3(0.22, 11.1, 1.76), dark)
			k.lathe([Vector2(2.6, 0), Vector2(1.3, 1.4), Vector2(0.4, 3.4), Vector2(0, 4.6)], Vector3(0, 12.5, 0), col.darkened(0.12), 4, Vector3(0, 45, 0), Vector3.ONE, true)
			out.boxes = [[Vector3(15, 12, 10), Vector3(0, 6, 0), 0.0]]
			out.signs = [[o.get("sign", "TOWN HALL"), Vector3(0, 6.5, 5.7), 0.0, 1.7]]
			out.lamps = [Vector3(-3.4, 3.8, 6.2), Vector3(3.4, 3.8, 6.2)]; out.pad = 14.0
		"school":
			var br := Color("d9704a")
			k.box(Vector3(17, 5.0, 8), Vector3(0, 2.7, 0), br, Vector3.ZERO, 0.12)
			k.box(Vector3(17.6, 0.5, 8.6), Vector3(0, 5.35, 0), cream, Vector3.ZERO, 0.1)
			for i in 6:
				var x := -7.0 + i * 2.8
				if i in [2, 3]: continue
				k.box(Vector3(1.9, 2.0, 0.2), Vector3(x, 3.0, 4.02), win); k.box(Vector3(2.2, 0.2, 0.35), Vector3(x, 1.9, 4.08), cream)
			k.box(Vector3(5.2, 6.6, 1.2), Vector3(0, 3.4, 4.2), cream, Vector3.ZERO, 0.12)
			k.box(Vector3(2.8, 3.0, 0.2), Vector3(0, 1.8, 4.85), Color("3a78b8"), Vector3.ZERO, 0.06)
			k.gable(Vector3(5.6, 1.8, 3.2), Vector3(0, 6.7, 4.0), Color("3a78b8"), cream, Vector3(0, 0, 0), 0.25)
			k.cyl(0.08, 0.06, 7.0, Vector3(10.5, 3.5, 4.0), Color("e8e8f0"), 8)
			k.box(Vector3(2.2, 1.3, 0.05), Vector3(11.7, 6.2, 4.0), Color("2fae8f"))
			out.boxes = [[Vector3(17, 7, 9.4), Vector3(0, 3, 0.4), 0.0]]
			out.signs = [["ST. ADEQUATE'S SCHOOL", Vector3(0, 5.7, 4.9), 0.0, 0.8]]; out.lamps = [Vector3(0, 4.0, 5.8)]; out.pad = 13.0
		"hut":
			for p in [Vector3(-2.4, 0, -2), Vector3(2.4, 0, -2), Vector3(-2.4, 0, 2), Vector3(2.4, 0, 2)]: k.cyl(0.2, 0.17, 3.6, p + Vector3(0, 1.6, 0), dark, 8)
			k.box(Vector3(5.4, 0.35, 4.8), Vector3(0, 0.55, 0), wood, Vector3.ZERO, 0.06)
			for i in 9: k.box(Vector3(0.52, 2.3 + r.randf() * 0.15, 0.16), Vector3(-2.2 + i * 0.55, 1.85, -1.95), wood.lightened(r.randf() * 0.18), Vector3(0, 0, r.randf_range(-2, 2)), 0.03)
			for s: float in [-1.0, 1.0]: for i in 7: k.box(Vector3(0.16, 2.3, 0.52), Vector3(s * 2.35, 1.85, -1.7 + i * 0.55), wood.lightened(r.randf() * 0.18), Vector3.ZERO, 0.03)
			for i in 9:
				if absf(i - 4) <= 1: continue
				k.box(Vector3(0.52, 2.3, 0.16), Vector3(-2.2 + i * 0.55, 1.85, 1.95), wood.lightened(r.randf() * 0.18), Vector3.ZERO, 0.03)
			k.lathe([Vector2(4.6, 0), Vector2(3.0, 1.2), Vector2(1.3, 2.4), Vector2(0.3, 3.1), Vector2(0, 3.2)], Vector3(0, 2.9, 0), Color("e0b85a"), 12, Vector3.ZERO, Vector3(1, 1, 0.9), true)
			k.lathe([Vector2(4.75, 0), Vector2(4.4, 0.35)], Vector3(0, 2.72, 0), Color("b88a3a"), 12, Vector3.ZERO, Vector3(1, 1, 0.9), true)
			k.box(Vector3(0.9, 1.0, 0.1), Vector3(-1.5, 1.9, 2.05), win)
			out.boxes = [[Vector3(5.2, 5, 4.4), Vector3(0, 2.5, 0), 0.0]]
			out.signs = [[o.get("sign", ""), Vector3(0, 3.25, 3.9), 0.0, 0.8]]; out.lamps = [Vector3(1.8, 2.7, 2.9)]; out.pad = 7.0
		"office":
			var fl: int = o.get("floors", 3)
			var gl := Color("4a5a9a"); var fr := Color("e4e6f2")
			var wd := 13.0 if fl > 3 else 9.0
			var ht := fl * 3.4
			k.box(Vector3(wd + 1.2, 0.6, wd * 0.75 + 1.2), Vector3(0, 0.2, 0), fr.darkened(0.15), Vector3.ZERO, 0.1)
			k.box(Vector3(wd, ht, wd * 0.75), Vector3(0, ht * 0.5 + 0.4, 0), gl, Vector3.ZERO, 0.08)
			for f in fl + 1: k.box(Vector3(wd + 0.4, 0.35, wd * 0.75 + 0.4), Vector3(0, 0.5 + f * 3.4, 0), fr, Vector3.ZERO, 0.06)
			for f in fl:
				for i in int(wd / 1.7):
					var lit := r.randf() < 0.55
					for s: float in [-1.0, 1.0]: k.box(Vector3(1.25, 2.4, 0.1), Vector3(-wd * 0.5 + 1.1 + i * 1.7, 2.2 + f * 3.4, s * (wd * 0.375 + 0.02)), MK.glow(Color("c8e8ff")) if lit else Color("7a96d8"))
				for i in int(wd * 0.75 / 1.7):
					for s: float in [-1.0, 1.0]: k.box(Vector3(0.1, 2.4, 1.25), Vector3(s * (wd * 0.5 + 0.02), 2.2 + f * 3.4, -wd * 0.375 + 1.1 + i * 1.7), MK.glow(Color("c8e8ff")) if r.randf() < 0.5 else Color("7a96d8"))
			k.box(Vector3(2.8, 2.7, 0.4), Vector3(0, 1.75, wd * 0.375 + 0.1), Color("1b1836"), Vector3.ZERO, 0.05)
			k.box(Vector3(4.4, 0.25, 2.0), Vector3(0, 3.4, wd * 0.375 + 1.0), Color("8a7ae8"), Vector3.ZERO, 0.06)
			if fl > 3:
				k.box(Vector3(4, 1.6, 3), Vector3(-2, ht + 1.4, 0), fr.darkened(0.1), Vector3.ZERO, 0.1)
				k.cyl(0.09, 0.04, 5.0, Vector3(3, ht + 3, 0), dark, 6); k.ball(Vector3.ONE * 0.25, Vector3(3, ht + 5.6, 0), MK.glow(Color("ff4a5a")), 8, 5)
			out.boxes = [[Vector3(wd + 0.6, ht + 1, wd * 0.75 + 0.6), Vector3(0, ht * 0.5, 0), 0.0]]
			out.signs = [[o.get("sign", ""), Vector3(0, 4.3 if fl > 3 else 3.95, wd * 0.375 + 0.35), 0.0, 1.0]]; out.lamps = [Vector3(0, 3.0, wd * 0.375 + 1.8)]; out.pad = wd * 0.9
		"booth":
			k.box(Vector3(3.2, 1.1, 2.2), Vector3(0, 0.65, 0), Color("3a5aa8"), Vector3.ZERO, 0.08)
			k.box(Vector3(3.6, 0.16, 2.6), Vector3(0, 1.26, 0), cream, Vector3.ZERO, 0.04)
			for x: float in [-1.5, 1.5]: k.cyl(0.07, 0.07, 2.4, Vector3(x, 2.2, -0.8), dark, 6)
			for i in 6: k.box(Vector3(0.62, 0.14, 2.8), Vector3(-1.55 + i * 0.62, 3.4, 0), Color.WHITE if i % 2 else Color("e2483d"), Vector3(8, 0, 0), 0.03)
			for i in 6: k.box(Vector3(0.3, 0.34, 0.12), Vector3(-1.1 + i * 0.42, 1.5, 0.2), Color("7aa85a"), Vector3(0, r.randf() * 40, 0), 0.02)
			out.boxes = [[Vector3(3.4, 2.4, 2.4), Vector3(0, 1.2, 0), 0.0]]
			out.signs = [[o.get("sign", "INFO"), Vector3(0, 2.95, 1.45), 0.0, 0.8]]; out.pad = 5.0
		"stall":
			var cc := Color.from_hsv(r.randf(), 0.6, 0.95)
			k.box(Vector3(3, 0.9, 1.3), Vector3(0, 0.55, 0), wood, Vector3.ZERO, 0.06)
			for x: float in [-1.4, 1.4]: k.cyl(0.07, 0.07, 2.6, Vector3(x, 1.4, -0.5), dark, 6)
			for i in 5: k.box(Vector3(0.64, 0.1, 2.0), Vector3(-1.28 + i * 0.64, 2.65, 0.1), Color.WHITE if i % 2 else cc, Vector3(14, 0, 0), 0.02)
			for i in 9: k.ball(Vector3.ONE * r.randf_range(0.12, 0.2), Vector3(r.randf_range(-1.3, 1.3), 1.15, r.randf_range(-0.4, 0.4)), Color.from_hsv(r.randf(), 0.7, 0.95), 8, 5)
			out.boxes = [[Vector3(3, 2, 1.3), Vector3(0, 1, 0), 0.0]]; out.pad = 4.0
		"fountain":
			k.lathe([Vector2(3.0, 0), Vector2(3.1, 0.8), Vector2(2.7, 0.9), Vector2(2.6, 0.5), Vector2(0, 0.5)], Vector3.ZERO, stone.lightened(0.15), 20)
			k.cyl(2.6, 2.6, 0.1, Vector3(0, 0.62, 0), Color("5ad0e0"), 20)
			k.lathe([Vector2(0.5, 0.4), Vector2(0.35, 1.8), Vector2(1.3, 2.2), Vector2(1.4, 2.45), Vector2(0, 2.3)], Vector3.ZERO, stone, 14)
			k.lathe([Vector2(0.1, 2.3), Vector2(0.5, 3.4), Vector2(0.2, 3.5), Vector2(0, 3.0)], Vector3.ZERO, Color("bff0f8"), 10)
			out.boxes = [[Vector3(5, 1.6, 5), Vector3(0, 0.6, 0), 0.0]]; out.pad = 6.0
		"statue":
			k.box(Vector3(2.2, 1.4, 2.2), Vector3(0, 0.7, 0), stone, Vector3.ZERO, 0.14)
			var bz := Color("6ab09a")
			k.lathe([Vector2(0.7, 0), Vector2(0.75, 0.7), Vector2(0.4, 1.6), Vector2(0.2, 1.8)], Vector3(0, 1.4, 0), bz, 14)
			k.ball(Vector3(0.5, 0.55, 0.5), Vector3(0, 3.6, 0), bz, 14, 9); k.cone(0.12, 0.5, Vector3(0, 3.55, 0.4), Color("5a9a86"), 8, Vector3(95, 0, 0))
			k.tube([Vector3(0.5, 2.7, 0), Vector3(1.1, 3.3, 0.2), Vector3(1.2, 4.2, 0.3)], [0.16], bz); k.tube([Vector3(-0.5, 2.7, 0), Vector3(-0.9, 2.1, 0.2), Vector3(-0.4, 1.9, 0.4)], [0.16], bz)
			out.boxes = [[Vector3(2.2, 4, 2.2), Vector3(0, 2, 0), 0.0]]; out.pad = 4.0
		"wall": # Gladys's wall
			var ln: float = o.get("len", 60)
			var n := int(ln / 4.0)
			for i in n:
				var x := -ln * 0.5 + 2.0 + i * 4.0
				if absf(x) < 4.5: continue
				k.box(Vector3(4.05, 6.4, 2.0), Vector3(x, 2.6, 0), Color("d8c8a8").darkened(r.randf() * 0.08), Vector3.ZERO, 0.1)
				for j in 2: k.box(Vector3(1.2, 1.0, 0.6), Vector3(x - 1 + j * 2, 6.3, 0.7), Color("c8b48c"), Vector3.ZERO, 0.08)
				if i % 3 == 0: k.box(Vector3(1.3, 0.9, 0.1), Vector3(x, 3.4, 1.06), Color.WHITE, Vector3(0, 0, r.randf_range(-6, 6)))
			for s: float in [-1.0, 1.0]:
				k.box(Vector3(3.4, 9, 3.4), Vector3(s * 5.4, 4.0, 0), Color("c8b48c"), Vector3.ZERO, 0.14)
				k.lathe([Vector2(2.8, 0), Vector2(0, 3)], Vector3(s * 5.4, 8.5, 0), Color("88b36a"), 4, Vector3(0, 45, 0), Vector3.ONE, true)
				out.boxes.append([Vector3(ln * 0.5 - 4, 8, 2.2), Vector3(s * (ln * 0.25 + 2.0), 3, 0), 0.0])
				out.lamps.append(Vector3(s * 3.4, 5.0, -1.6))
			k.box(Vector3(8, 1.0, 1.4), Vector3(0, 7.2, 0), Color("88b36a"), Vector3.ZERO, 0.1)
			out.signs = [["NO SOLICITING. NO CYCLING. NO.", Vector3(0, 7.2, 0.8), 0.0, 0.75], ["HAVE A COMPLIANT DAY", Vector3(0, 7.2, -0.8), 180.0, 0.75]]; out.pad = 8.0
		"tents", "tent":
			for i in (5 if type == "tents" else 1):
				var p := Vector3(cos(i * 1.3) * 7.0, 0, sin(i * 1.3) * 7.0) if type == "tents" else Vector3.ZERO
				var cc := Color.from_hsv(r.randf(), 0.7, 0.98)
				k.lathe([Vector2(2.4, 0), Vector2(2.2, 0.4), Vector2(0.9, 2.2), Vector2(0, 2.7)], p, cc, 6, Vector3(0, r.randf() * 60, 0), Vector3.ONE, true)
				k.cone(0.7, 1.7, p + Vector3(0, 0, 1.75), Color("1d1626"), 3, Vector3(-18, 0, 0))
				out.boxes.append([Vector3(3.2, 2.4, 3.2), p + Vector3(0, 1.1, 0), 0.0])
			if type == "tents":
				for i in 7: # racked bicycles
					var p := Vector3(-4 + i * 1.1, 0.45, -9)
					for s: float in [-0.5, 0.5]:
						var ring: Array = []
						for q in 13: ring.append(p + Vector3(0, sin(TAU * q / 12) * 0.4, s + cos(TAU * q / 12) * 0.4))
						k.tube(ring, [0.04], dark, 4)
					k.tube([p + Vector3(0, 0, -0.5), p + Vector3(0, 0.45, -0.1), p + Vector3(0, 0, 0.0), p + Vector3(0, 0.55, 0.38), p + Vector3(0, 0, 0.5)], [0.04], Color.from_hsv(r.randf(), 0.8, 1.0), 5)
			out.pad = 13.0 if type == "tents" else 4.0
		"lift":
			k.box(Vector3(5, 3.4, 4), Vector3(0, 1.9, 0), Color("d8423c"), Vector3.ZERO, 0.12); k.box(Vector3(5.6, 0.4, 4.6), Vector3(0, 3.8, 0), Color("f4faff"), Vector3.ZERO, 0.12)
			k.box(Vector3(3, 1.4, 0.2), Vector3(0, 2.4, 2.02), win)
			k.cyl(1.5, 1.5, 0.25, Vector3(0, 5.4, -1), dark, 18); k.cyl(0.2, 0.2, 2.0, Vector3(0, 4.6, -1), stone, 8)
			out.boxes = [[Vector3(5, 5, 4), Vector3(0, 2, 0), 0.0]]; out.signs = [["CHAIRLIFT  (MOSTLY)", Vector3(0, 3.75, 2.4), 0.0, 0.6]]; out.pad = 7.0
		"cannon": # snow cannon
			k.box(Vector3(1.4, 0.5, 1.8), Vector3(0, 0.5, 0), Color("f2c14a"), Vector3.ZERO, 0.08)
			k.cyl(0.95, 0.75, 1.9, Vector3(0, 1.9, 0.2), Color("3a8ad8"), 16, Vector3(68, 0, 0)); k.cyl(1.05, 1.05, 0.25, Vector3(0, 2.3, 1.1), Color.WHITE, 16, Vector3(68, 0, 0))
			out.boxes = [[Vector3(1.8, 3, 2), Vector3(0, 1.4, 0), 0.0]]; out.pad = 4.0
		"shipframe":
			for i in 8:
				var z := -7.0 + i * 2.0
				var s := 1.0 - pow(absf(i - 3.5) / 5.0, 2.0)
				k.tube([Vector3(-2.8 * s, 4, z), Vector3(-2.4 * s, 1.6, z), Vector3(0, 0.4, z), Vector3(2.4 * s, 1.6, z), Vector3(2.8 * s, 4, z)], [0.16], wood, 6)
			k.box(Vector3(0.4, 0.4, 16), Vector3(0, 0.35, 0), dark, Vector3.ZERO, 0.05)
			out.boxes = [[Vector3(4, 3, 15), Vector3(0, 1.4, 0), 0.0]]; out.pad = 9.0
		"fire":
			for i in 6: k.box(Vector3(0.28, 0.28, 1.6), Vector3(0, 0.25, 0), dark, Vector3(18, i * 60, 0), 0.04)
			for i in 4: k.cone(0.45 - i * 0.07, 1.3 - i * 0.2, Vector3(cos(i * 2.0) * 0.18, 0.3, sin(i * 2.0) * 0.18), MK.glow(Color("ff9a2a") if i % 2 else Color("ffd84a")), 7)
			for i in 8: k.ball(Vector3(0.34, 0.26, 0.34), Vector3(cos(TAU * i / 8) * 1.3, 0.1, sin(TAU * i / 8) * 1.3), stone, 7, 5)
			out.lamps = [Vector3(0, 1.6, 0)]; out.pad = 5.0
		"tower":
			for p in [Vector3(-1.4, 0, -1.4), Vector3(1.4, 0, -1.4), Vector3(-1.4, 0, 1.4), Vector3(1.4, 0, 1.4)]: k.tube([p, Vector3(p.x * 0.8, 8, p.z * 0.8)], [0.2], dark, 6)
			for i in 3: k.box(Vector3(2.8, 0.16, 0.16), Vector3(0, 1.8 + i * 2.2, 1.3), wood, Vector3(0, 0, 24 if i % 2 else -24)); k.box(Vector3(0.16, 0.16, 2.8), Vector3(1.3, 1.8 + i * 2.2, 0), wood, Vector3(24 if i % 2 else -24, 0, 0))
			k.box(Vector3(3.6, 0.3, 3.6), Vector3(0, 8, 0), wood, Vector3.ZERO, 0.05); k.box(Vector3(3.6, 0.9, 0.15), Vector3(0, 8.6, 1.75), wood); k.box(Vector3(3.6, 0.9, 0.15), Vector3(0, 8.6, -1.75), wood)
			k.lathe([Vector2(2.9, 0), Vector2(0, 2)], Vector3(0, 10.4, 0), Color("e0b85a"), 8, Vector3.ZERO, Vector3.ONE, true)
			for p in [Vector3(-1.5, 9.4, -1.5), Vector3(1.5, 9.4, 1.5), Vector3(-1.5, 9.4, 1.5), Vector3(1.5, 9.4, -1.5)]: k.cyl(0.1, 0.1, 2.4, p, dark, 6)
			out.boxes = [[Vector3(3, 8, 3), Vector3(0, 4, 0), 0.0]]; out.lamps = [Vector3(0, 9.6, 0)]; out.pad = 5.0
		"rocks": # corporate gravel garden
			k.cyl(6, 6, 0.2, Vector3(0, 0.08, 0), Color("ece8dc"), 28)
			for i in 4: k.lathe([Vector2(5.4 - i * 1.1, 0.19), Vector2(5.2 - i * 1.1, 0.24), Vector2(5.0 - i * 1.1, 0.19)], Vector3.ZERO, Color("cfc8b4"), 28)
			for q in [[-1.6, 0.6, 1.0], [1.4, -0.8, 1.4], [2.2, 1.6, 0.7]]: k.ball(Vector3(q[2], q[2] * 0.9, q[2] * 0.8), Vector3(q[0], q[2] * 0.35, q[1]), Color("6a6a80"), 7, 5); out.boxes.append([Vector3.ONE * q[2] * 1.5, Vector3(q[0], q[2] * 0.4, q[1]), 0.0])
			out.signs = [["MEDITATION / OVERFLOW PARKING", Vector3(0, 0.9, 6.0), 0.0, 0.5]]; out.pad = 8.0
		"cubicles":
			for i in 6:
				var p := Vector3((i % 3 - 1) * 3.0, 0, (i / 3) * 3.0 - 1.5)
				k.box(Vector3(2.8, 1.6, 0.12), p + Vector3(0, 0.8, -1.3), Color("8a90b8"), Vector3.ZERO, 0.03); k.box(Vector3(0.12, 1.6, 2.6), p + Vector3(-1.4, 0.8, 0), Color("9aa0c8"), Vector3.ZERO, 0.03)
				k.box(Vector3(2.0, 0.1, 0.9), p + Vector3(0, 0.85, -0.8), cream); k.box(Vector3(0.8, 0.55, 0.08), p + Vector3(0, 1.25, -0.95), Color("20283a")); k.box(Vector3(0.7, 0.45, 0.02), p + Vector3(0, 1.25, -0.9), MK.glow(Color("8ad0ff")))
				out.boxes.append([Vector3(2.8, 1.8, 0.3), p + Vector3(0, 0.9, -1.2), 0.0])
			out.pad = 7.0
		"mailheap", "caseheap":
			for i in 34:
				var a := r.randf() * TAU; var d := sqrt(r.randf()) * 3.6; var y := maxf(0.0, 2.6 - d * 0.75) * r.randf()
				if type == "mailheap": k.box(Vector3(1.0, 0.12, 0.65), Vector3(cos(a) * d, y + 0.2, sin(a) * d), Color("fffaf0").darkened(r.randf() * 0.12), Vector3(r.randf_range(-20, 20), r.randf() * 360, r.randf_range(-20, 20)), 0.02)
				else: _case(k, Vector3(cos(a) * d, y + 0.45, sin(a) * d), r)
			k.ball(Vector3(3.0, 1.9, 3.0), Vector3(0, 0, 0), Color("f0ead8") if type == "mailheap" else Color("7a5a4a"), 10, 6)
			out.boxes = [[Vector3(4.4, 2.2, 4.4), Vector3(0, 1, 0), 0.0]]; out.pad = 6.0
		"casefort":
			for ly in 5:
				for i in 9:
					if ly < 3 and absi(i - 4) <= 1: continue
					for z: float in [3.5, -3.5]: _case(k, Vector3(-6.4 + i * 1.6, 0.55 + ly * 1.05, z), r, 1.35)
				for i in 4: for x: float in [-6.6, 6.6]: _case(k, Vector3(x, 0.55 + ly * 1.05, -2.4 + i * 1.6), r, 1.35, 90.0)
			k.box(Vector3(14.6, 0.4, 8.4), Vector3(0, 5.8, 0), Color("6a4a3a"), Vector3.ZERO, 0.08)
			for x: float in [-6.4, 6.4]: k.cyl(0.08, 0.08, 4, Vector3(x, 7.6, 3.4), dark, 6); k.box(Vector3(1.6, 1.0, 0.05), Vector3(x + 0.85, 9.0, 3.4), Color("8a2f4a"))
			out.boxes = [[Vector3(14.4, 7, 8), Vector3(0, 3.4, 0), 0.0]]; out.signs = [["UNCLAIMED PALACE", Vector3(0, 4.9, 4.2), 0.0, 1.0]]; out.lamps = [Vector3(0, 3.4, 5.0)]; out.pad = 12.0
		"carousel":
			k.lathe([Vector2(5.4, 0), Vector2(5.4, 0.7), Vector2(3.4, 0.9), Vector2(3.3, 0.0)], Vector3.ZERO, Color("3a3a46"), 24, Vector3.ZERO, Vector3(1, 1, 0.7))
			k.lathe([Vector2(3.3, 0.6), Vector2(2.9, 1.4), Vector2(0, 1.5)], Vector3.ZERO, Color("c8ccd8"), 24, Vector3.ZERO, Vector3(1, 1, 0.7))
			for i in 9: _case(k, Vector3(cos(TAU * i / 9) * 4.4, 1.2, sin(TAU * i / 9) * 3.1), r)
			out.boxes = [[Vector3(8.6, 1.6, 6), Vector3(0, 0.8, 0), 0.0]]; out.signs = [["CAROUSEL 9  -  DELAYED (1987)", Vector3(0, 2.4, 0), 0.0, 0.7]]; out.pad = 8.0
		"planewreck":
			k.lathe([Vector2(0, -7), Vector2(1.2, -6), Vector2(1.7, -3), Vector2(1.7, 4), Vector2(0.4, 9)], Vector3(0, 1.4, 0), Color("e8eef4"), 14, Vector3(84, 0, 6))
			k.box(Vector3(13, 0.25, 2.6), Vector3(1.5, 1.6, 0), Color("c8d4e0"), Vector3(0, 12, -9), 0.06); k.box(Vector3(0.2, 3.2, 2), Vector3(0.6, 3.8, -8), Color("e2483d"), Vector3(-24, 0, 8), 0.05)
			for i in 6: k.box(Vector3(0.1, 0.5, 0.4), Vector3(1.66, 1.9, -3 + i * 1.2), win)
			out.boxes = [[Vector3(3.2, 3, 15), Vector3(0, 1.2, 0), 0.0]]; out.pad = 8.0
		"skull":
			var bn := Color("f0e8d4")
			k.ball(Vector3(8, 8.5, 7), Vector3(0, 7.5, 0), bn, 18, 12); k.box(Vector3(9, 4.5, 6), Vector3(0, 2.0, 1.6), bn, Vector3.ZERO, 0.6)
			for s: float in [-1.0, 1.0]: k.ball(Vector3(2.1, 2.4, 1.2), Vector3(s * 2.9, 7.6, 6.0), Color("2a1f38"), 12, 8); k.ball(Vector3.ONE * 0.5, Vector3(s * 2.9, 7.4, 6.9), MK.glow(Color("ff5a3a")), 8, 6)
			k.lathe([Vector2(1.0, 0), Vector2(0, 1.8)], Vector3(0, 4.7, 6.7), Color("2a1f38"), 3, Vector3(0, 30, 0), Vector3(1, 1, 0.4), true)
			for i in 6: k.box(Vector3(1.0, 1.5, 0.5), Vector3(-3.2 + i * 1.28, 3.1, 4.7), Color.WHITE, Vector3.ZERO, 0.12)
			k.box(Vector3(4, 2.4, 0.4), Vector3(0, 1.0, 4.55), Color("2a1f38"))
			out.boxes = [[Vector3(13, 14, 11), Vector3(0, 6, 0), 0.0]]; out.signs = [["ACTUAL SIZE: ASK STAFF", Vector3(0, 0.5, 7.4), 0.0, 0.7]]; out.pad = 12.0
		"ride":
			k.cyl(0.5, 0.35, 10, Vector3(0, 5, 0), Color("e2483d"), 10)
			for i in 6:
				var a := TAU * i / 6; var e := Vector3(cos(a) * 5, 6.4, sin(a) * 5)
				k.tube([Vector3(0, 9.4, 0), e + Vector3(0, 1.6, 0)], [0.12], cream, 5); k.ball(Vector3(1.0, 0.7, 1.0), e, Color.from_hsv(i / 6.0, 0.65, 1.0), 10, 6, Vector3.ZERO, 0.0, 0.6)
			k.lathe([Vector2(2.4, 9.6), Vector2(0, 12)], Vector3.ZERO, Color("ffd23c"), 10, Vector3.ZERO, Vector3.ONE, true)
			out.boxes = [[Vector3(1.4, 10, 1.4), Vector3(0, 5, 0), 0.0]]; out.pad = 8.0
		"coaster":
			var pts: Array = []
			for i in 41:
				var a := TAU * i / 40.0
				pts.append(Vector3(cos(a) * 20 - 6, 5.0 + sin(a * 3.0) * 3.2 + 1.5, sin(a) * 13 - 22))
			for s: float in [-0.45, 0.45]:
				var q: Array = []
				for p: Vector3 in pts: q.append(p + Vector3(s, 0, s))
				k.tube(q, [0.12], Color("3a78e0"), 5)
			for i in range(0, 40, 2): k.tube([pts[i], Vector3(pts[i].x, -4, pts[i].z)], [0.13], cream, 5)
			out.pad = 0.0
		"keep":
			var st := Color("b0a898")
			k.box(Vector3(16, 6, 12), Vector3(0, 2.6, 0), st, Vector3.ZERO, 0.2)
			for i in 8: for z: float in [-5.6, 5.6]: k.box(Vector3(1.1, 1.0, 0.8), Vector3(-7.2 + i * 2.05, 6.0, z), st.lightened(0.08), Vector3.ZERO, 0.08)
			for x: float in [-8, 8]: for z: float in [-6, 6]:
				k.cyl(2.2, 1.9, 9.5, Vector3(x, 4.2, z), st.darkened(0.06), 14); k.cyl(2.3, 2.3, 0.8, Vector3(x, 9.2, z), st.lightened(0.1), 14); k.cone(2.5, 2.8, Vector3(x, 9.6, z), Color("7a8a5a"), 14)
			k.box(Vector3(3.6, 4.4, 0.4), Vector3(0, 2.2, 6.0), dark, Vector3.ZERO, 0.1)
			for x: float in [-4.6, 4.6]: k.box(Vector3(0.8, 1.8, 0.2), Vector3(x, 3.6, 6.02), win)
			k.cyl(0.1, 0.08, 7, Vector3(0, 9, 0), dark, 6)
			out.boxes = [[Vector3(20, 10, 16), Vector3(0, 4, 0), 0.0]]; out.signs = [["WELCOME, I SUPPOSE", Vector3(0, 5.2, 6.3), 0.0, 1.0]]; out.lamps = [Vector3(-2.6, 3.6, 7.2), Vector3(2.6, 3.6, 7.2)]; out.pad = 16.0
		"guns":
			for i in 3:
				var p := Vector3(i * 2.6 - 2.6, 0, 0)
				k.box(Vector3(1.0, 0.6, 1.8), p + Vector3(0, 0.6, 0), wood, Vector3.ZERO, 0.06); k.lathe([Vector2(0.42, -0.4), Vector2(0.4, 0.4), Vector2(0.28, 2.0), Vector2(0.36, 2.2)], p + Vector3(0, 1.1, -0.2), Color("3a3a46"), 12, Vector3(82, 0, 0))
				for s: float in [-1.0, 1.0]: k.cyl(0.42, 0.42, 0.16, p + Vector3(s * 0.6, 0.45, 0.3), dark, 12, Vector3(0, 0, 90))
				out.boxes.append([Vector3(1.2, 1.6, 2.4), p + Vector3(0, 0.8, 0.4), 0.0])
			for i in 6: k.ball(Vector3.ONE * 0.26, Vector3(4.6 + (i % 3) * 0.5 - (i / 3) * -0.25, 0.26 + (i / 3) * 0.42, 0), Color("2a2a36"), 8, 6)
			out.pad = 6.0
		"yurt":
			var s := 1.6 if o.get("big", false) else 1.0
			k.lathe([Vector2(3.4, 0), Vector2(3.5, 2.4)], Vector3.ZERO, Color("f2ead8"), 18, Vector3.ZERO, Vector3.ONE * s)
			k.lathe([Vector2(3.9, 2.3), Vector2(2.2, 3.7), Vector2(0.6, 4.4), Vector2(0, 4.4)], Vector3.ZERO, Color("a8d8b8"), 18, Vector3.ZERO, Vector3.ONE * s)
			k.lathe([Vector2(3.55, 1.9), Vector2(3.6, 2.2)], Vector3.ZERO, Color("d8b8e8"), 18, Vector3.ZERO, Vector3.ONE * s)
			k.box(Vector3(1.5, 2.1, 0.3) * s, Vector3(0, 1.05, 3.4) * s, Color("b07ab8"), Vector3.ZERO, 0.08)
			for q: float in [-1.0, 1.0]: k.ball(Vector3(0.4, 0.4, 0.12) * s, Vector3(q * 1.7, 1.4, 3.02) * s, win, 12, 6, Vector3(0, q * 29, 0))
			out.boxes = [[Vector3(6, 4.4, 6) * s, Vector3(0, 2, 0), 0.0]]; out.lamps = [Vector3(1.4, 2.2, 4.0) * s]; out.pad = 6.5 * s
			if s > 1.0: out.signs = [["THE UNBURDENING (CASH OR CARD)", Vector3(0, 4.2, 6.2), 0.0, 0.8]]
		"tubs":
			for i in 3:
				var p := Vector3(i * 3.4 - 3.4, 0, (i % 2) * 1.6)
				k.cyl(1.4, 1.5, 1.1, p + Vector3(0, 0.5, 0), wood, 14); k.cyl(1.25, 1.25, 0.06, p + Vector3(0, 1.0, 0), Color("8ae0c8"), 14); out.boxes.append([Vector3(2.6, 1.2, 2.6), p + Vector3(0, 0.6, 0), 0.0])
			out.pad = 7.0
		"crystals":
			for i in 7:
				var a := i * 2.4
				k.lathe([Vector2(0.5, 0), Vector2(0.55, 1.4 + r.randf() * 1.6), Vector2(0, 2.4 + r.randf() * 2.0)], Vector3(cos(a) * 1.1, -0.2, sin(a) * 1.1), MK.glow(Color.from_hsv(0.72 + r.randf() * 0.15, 0.4, 1.0)), 5, Vector3(cos(a) * 14, 0, -sin(a) * 14), Vector3.ONE, true)
			out.boxes = [[Vector3(2.4, 3, 2.4), Vector3(0, 1.4, 0), 0.0]]; out.lamps = [Vector3(0, 2.8, 0)]; out.pad = 4.0
		"claims": # the Department of Claims: a DMV cut into a volcano
			var g := Color("8a90a0")
			k.box(Vector3(20, 8, 9), Vector3(0, 3.8, -2), g, Vector3.ZERO, 0.2); k.box(Vector3(21, 1.0, 10), Vector3(0, 8.0, -2), g.darkened(0.2), Vector3.ZERO, 0.15)
			for i in 6: k.box(Vector3(1.2, 7, 1.2), Vector3(-9 + i * 3.6, 3.6, 2.9), g.lightened(0.16), Vector3.ZERO, 0.12)
			k.box(Vector3(3.2, 4.4, 0.3), Vector3(0, 2.4, 2.6), Color("20242c")); k.box(Vector3(2.6, 3.8, 0.1), Vector3(0, 2.2, 2.8), MK.glow(Color("8ad0a0")))
			for i in 4: k.box(Vector3(1.6, 1.0, 0.1), Vector3(-7.2 + i * 4.8, 4.8, 2.56), MK.glow(Color("d0f0d8")))
			out.boxes = [[Vector3(20, 9, 9), Vector3(0, 4, -1.4), 0.0]]; out.signs = [["DEPARTMENT OF CLAIMS", Vector3(0, 7.9, 3.2), 0.0, 1.7], ["ABANDON HOPE. TAKE A NUMBER.", Vector3(0, 6.6, 3.6), 0.0, 0.7]]; out.lamps = [Vector3(0, 3, 4.6)]; out.pad = 14.0
		"queue":
			for row in 4: for i in 5:
				k.cyl(0.06, 0.06, 1.1, Vector3(-6 + i * 3, 0.55, row * 2 - 3), Color("d8b04a"), 6); k.ball(Vector3.ONE * 0.12, Vector3(-6 + i * 3, 1.14, row * 2 - 3), Color("d8b04a"), 6, 4)
				if i < 4: k.tube([Vector3(-6 + i * 3, 1.0, row * 2 - 3), Vector3(-4.5 + i * 3, 0.75, row * 2 - 3), Vector3(-3 + i * 3, 1.0, row * 2 - 3)], [0.05], Color("8a2f3a"), 5)
			out.pad = 9.0
		"vents":
			for i in 4:
				var a := i * 1.9
				k.lathe([Vector2(1.6, 0), Vector2(0.8, 1.3), Vector2(0.5, 1.5), Vector2(0.4, 1.1)], Vector3(cos(a) * 3.4, -0.2, sin(a) * 3.4), Color("4a3a44"), 9, Vector3.ZERO, Vector3.ONE, true); k.cyl(0.42, 0.42, 0.05, Vector3(cos(a) * 3.4, 1.0, sin(a) * 3.4), MK.glow(Color("ff7a2a")), 9)
				out.boxes.append([Vector3(1.6, 1.4, 1.6), Vector3(cos(a) * 3.4, 0.6, sin(a) * 3.4), 0.0])
			out.lamps = [Vector3(0, 1.4, 0)]; out.pad = 6.0
		"cabin":
			var bg: bool = o.get("big", false)
			var w := 26.0 if bg else 11.0; var d := 34.0 if bg else 22.0
			for f in (3 if bg else 2):
				k.box(Vector3(w - f * 2, 3.2, d - f * 4), Vector3(0, 1.7 + f * 3.3, 0), Color("fbfcff"), Vector3.ZERO, 0.2); k.box(Vector3(w - f * 2 + 0.7, 0.25, d - f * 4 + 0.7), Vector3(0, 3.35 + f * 3.3, 0), Color("ff7ab8") if bg else Color("2a3a5a"), Vector3.ZERO, 0.06)
				for i in int((d - f * 4) / 2.4): for s: float in [-1.0, 1.0]: k.box(Vector3(0.1, 1.2, 1.5), Vector3(s * (w * 0.5 - f + 0.02), 1.9 + f * 3.3, -(d - f * 4) * 0.5 + 1.6 + i * 2.4), win)
				for i in int((w - f * 2) / 2.4): for s: float in [-1.0, 1.0]: k.box(Vector3(1.5, 1.2, 0.1), Vector3(-(w - f * 2) * 0.5 + 1.4 + i * 2.4, 1.9 + f * 3.3, s * ((d - f * 4) * 0.5 + 0.02)), win)
			out.boxes = [[Vector3(w, 9, d), Vector3(0, 4.5, 0), 0.0]]; out.pad = 0.0
			out.signs = [["NO REFUNDS ON JOY" if bg else "HIS / HERS / LAWYERS", Vector3(0, 3.9, d * 0.5 + 0.5), 0.0, 1.0]]; out.lamps = [Vector3(0, 3, d * 0.5 + 1.5)]
		"pool":
			var bg: bool = o.get("big", false)
			var s := 1.7 if bg else 1.0
			k.box(Vector3(9 * s, 0.35, 7 * s), Vector3(0, 0.15, 0), Color("e8f4f8"), Vector3.ZERO, 0.08); k.box(Vector3(7.6 * s, 0.1, 5.6 * s), Vector3(0, 0.33, 0), MK.glow(Color("3ad0e8")))
			for i in 6: k.box(Vector3(0.8, 0.25, 1.9), Vector3((-5.4 if i % 2 else 5.4) * s, 0.4, (-2 + (i / 2) * 2) * s), Color("ffd23c") if i % 3 else Color("ff7ab8"), Vector3.ZERO, 0.06)
			out.pad = 0.0
		"slide":
			var pts: Array = []
			for i in 40: var a := i * 0.42; pts.append(Vector3(cos(a) * 3.4, 12.0 - i * 0.29, sin(a) * 3.4))
			k.tube(pts, [0.75], Color("28c8e0"), 10); k.cyl(0.3, 0.3, 12.5, Vector3(0, 6.2, 0), cream, 8)
			out.boxes = [[Vector3(6, 12, 6), Vector3(0, 6, 0), 0.0]]; out.pad = 0.0
		"funnel":
			for z: float in [-5, 5]: k.lathe([Vector2(2.6, 9), Vector2(2.3, 16), Vector2(2.5, 16.4), Vector2(2.0, 16.4), Vector2(2.0, 15)], Vector3(0, 0, z), Color("ff7ab8"), 18, Vector3(-8, 0, 0)); k.lathe([Vector2(2.48, 13), Vector2(2.42, 14.2)], Vector3(0, 0, z), Color.WHITE, 18, Vector3(-8, 0, 0))
			out.pad = 0.0
		"stage":
			k.box(Vector3(10, 0.9, 6), Vector3(0, 0.45, 0), Color("5a3a7a"), Vector3.ZERO, 0.08); k.box(Vector3(10, 6, 0.3), Vector3(0, 3.6, -2.9), Color("2a1f48"), Vector3.ZERO, 0.06)
			for s: float in [-1.0, 1.0]: k.box(Vector3(1.2, 2.4, 1.2), Vector3(s * 4.2, 2.1, -1.6), Color("20202c"), Vector3.ZERO, 0.08); k.cyl(0.4, 0.4, 0.1, Vector3(s * 4.2, 2.4, -0.96), Color("8a8aa0"), 14, Vector3(90, 0, 0))
			for i in 7: k.ball(Vector3.ONE * 0.2, Vector3(-4.2 + i * 1.4, 6.5, -2.6), MK.glow(Color.from_hsv(i / 7.0, 0.7, 1.0)), 8, 6)
			out.boxes = [[Vector3(10, 0.9, 6), Vector3(0, 0.45, 0), 0.0], [Vector3(10, 6, 0.4), Vector3(0, 3.5, -2.9), 0.0]]; out.pad = 0.0; out.lamps = [Vector3(0, 5, 1)]
	return out

static func _case(k: MK, p: Vector3, r: RandomNumberGenerator, s := 1.0, yaw := -1.0) -> void:
	var c := Color.from_hsv(r.randf(), r.randf_range(0.35, 0.75), r.randf_range(0.55, 0.95))
	var y := yaw if yaw >= 0.0 else (r.randf() * 360.0 if s == 1.0 else r.randf_range(-5, 5))
	var t := Vector3(0, y, 0) if s > 1.0 else Vector3(r.randf_range(-25, 25), y, r.randf_range(-25, 25))
	k.box(Vector3(1.15, 0.78, 0.36) * s, p, c, t, 0.05); k.box(Vector3(1.17, 0.07, 0.38) * s, p, c.darkened(0.35), t)

static func palm(k: MK, r: RandomNumberGenerator) -> void:
	k.sway = 0.35; k.sway_y = 7.0
	var pts: Array = []; var ln := r.randf_range(-0.9, 0.9); var h := r.randf_range(5.5, 7.6)
	for i in 7: pts.append(Vector3(ln * pow(i / 6.0, 2.0) * 1.6, h * i / 6.0 - 0.3, 0))
	k.tube(pts, [0.34, 0.27, 0.24, 0.22, 0.2, 0.18, 0.2], Color("a87a4a"), 7)
	var top: Vector3 = pts[6]
	for i in 9:
		var a := TAU * i / 9.0 + r.randf() * 0.3; var d := Vector3(cos(a), 0, sin(a)); var sd := Vector3(-d.z, 0, d.x)
		var g := Color("3fa648").lerp(Color("7ccf4a"), r.randf())
		var prev := top; var pw := 0.12
		for q in 5:
			var f := (q + 1) / 5.0
			var p := top + d * (3.3 * f) + Vector3(0, 0.85 * sin(f * 2.2) - 1.5 * f * f, 0); var w := 0.62 * sin(minf(f * 2.6, PI * 0.92)) + 0.03
			for s: float in [-1.0, 1.0]:
				var e0 := prev + sd * pw * s - Vector3(0, pw * 0.5, 0); var e1 := p + sd * w * s - Vector3(0, w * 0.5, 0)
				k.quad(prev, e0, e1, p, (Vector3.UP + sd * s * 0.45).normalized(), g if s > 0 else g.darkened(0.12))
			prev = p; pw = w
	for i in 3: k.ball(Vector3.ONE * 0.24, top + Vector3(cos(i * 2.1) * 0.3, -0.25, sin(i * 2.1) * 0.3), Color("7a4a2a"), 8, 6)

static func pine(k: MK, r: RandomNumberGenerator) -> void:
	k.sway = 0.12; k.sway_y = 7.0
	var h := r.randf_range(5.0, 7.5)
	k.cyl(0.32, 0.22, 1.8, Vector3(0, 0.6, 0), Color("6a4632"), 7)
	for i in 4:
		var f := i / 4.0
		k.lathe([Vector2(2.1 * (1.0 - f * 0.75), 0), Vector2(1.0 * (1.0 - f * 0.7), h * 0.17), Vector2(0.05, h * 0.36)], Vector3(0, 1.1 + f * h * 0.8, 0), Color("2f7a4e").lerp(Color("4a9a58"), f), 9, Vector3(0, r.randf() * 40, 0), Vector3.ONE, true)

static func bush(k: MK, r: RandomNumberGenerator, c := Color("4fae4a")) -> void:
	k.sway = 0.1; k.sway_y = 1.5
	for i in 5: k.ball(Vector3.ONE * r.randf_range(0.45, 0.8), Vector3(cos(i * 1.3) * 0.6, 0.45 + (i % 2) * 0.25, sin(i * 1.3) * 0.6), c.lightened(r.randf() * 0.16), 8, 6)
	for i in 5: k.ball(Vector3.ONE * 0.11, Vector3(cos(i * 1.4) * 1.05, 0.7 + r.randf() * 0.5, sin(i * 1.4) * 1.05), Color.from_hsv(r.randf(), 0.65, 1.0), 5, 4)

static func mangrove(k: MK, r: RandomNumberGenerator) -> void:
	k.sway = 0.14; k.sway_y = 6.0
	for i in 6: k.tube([Vector3(cos(i) * 1.5, -0.6, sin(i) * 1.5), Vector3(cos(i) * 0.6, 1.2, sin(i) * 0.6), Vector3(0, 2.0, 0)], [0.1, 0.13, 0.2], Color("6a5444"), 5)
	k.tube([Vector3(0, 1.8, 0), Vector3(0.3, 3.6, 0.1)], [0.26, 0.18], Color("6a5444"), 7)
	for i in 6: k.ball(Vector3(1.5, 0.9, 1.5) * r.randf_range(0.8, 1.15), Vector3(cos(i * 1.1) * 1.4, 4.0 + (i % 2) * 0.6, sin(i * 1.1) * 1.4), Color("4a8a5a").lightened(r.randf() * 0.14), 8, 6)

static func rock(k: MK, r: RandomNumberGenerator, c := Color("8a8494")) -> void:
	for i in 3: k.ball(Vector3(r.randf_range(0.6, 1.3), r.randf_range(0.5, 1.2), r.randf_range(0.6, 1.2)), Vector3(cos(i * 2.2) * 0.8, 0.2, sin(i * 2.2) * 0.8), c.darkened(r.randf() * 0.12), 6, 4, Vector3(r.randf() * 60, r.randf() * 360, 0))

static func tuft(k: MK, r: RandomNumberGenerator) -> void:
	k.sway = 0.22; k.sway_y = 0.6
	for i in 7:
		var a := r.randf() * TAU; var p := Vector3(cos(a), 0, sin(a)) * r.randf() * 0.28; var d := Vector3(cos(a), 0, sin(a)); var s := Vector3(-d.z, 0, d.x) * 0.05; var h := r.randf_range(0.28, 0.6)
		k.tri(p - s, p + s, p + d * 0.14 + Vector3(0, h, 0), (Vector3.UP + d * 0.3).normalized(), Color("5cb040").lerp(Color("a0d850"), r.randf()))
