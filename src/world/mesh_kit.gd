class_name MK
extends RefCounted
## Small procedural modelling kit. Every solid in the game is built from these calls, so
## there are no imported 3D assets. Colours are stored per vertex; alpha 0.4 means "glows at night".

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var w := PackedVector2Array() # sway weight for foliage
var xf := Transform3D.IDENTITY
var sway := 0.0
var sway_y := 0.0 # when > 0, sway grows with height up to this value

static func glow(col: Color) -> Color:
	return Color(col.r, col.g, col.b, 0.4)

func _tri(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3, nd: Vector3, col: Color) -> void:
	# Godot front faces are clockwise; flip whenever the winding disagrees with the normals.
	if (d - a).cross(b - a).dot(na + nb + nd) < 0.0:
		var t := b; b = d; d = t
		t = nb; nb = nd; nd = t
	for p in [[a, na], [b, nb], [d, nd]]:
		var q: Vector3 = xf * (p[0] as Vector3)
		v.append(q)
		n.append((xf.basis * (p[1] as Vector3)).normalized())
		c.append(col)
		w.append(Vector2(sway if sway_y <= 0.0 else sway * pow(clampf(q.y / sway_y, 0, 1), 2.0), 0))

func tri(a: Vector3, b: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
	_tri(a, b, d, nrm, nrm, nrm, col)

func quad(a: Vector3, b: Vector3, d: Vector3, e: Vector3, nrm: Vector3, col: Color) -> void:
	_tri(a, b, d, nrm, nrm, nrm, col)
	_tri(a, d, e, nrm, nrm, nrm, col)

static func rt(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(rot * PI / 180.0).scaled_local(scl), pos)

func at(pos: Vector3, rot := Vector3.ZERO, scl := Vector3.ONE) -> MK:
	xf = rt(pos, rot, scl)
	return self

func home() -> MK:
	xf = Transform3D.IDENTITY
	return self

## Box centred on pos; bev chamfers all edges, which is what gives buildings their toy look.
func box(size: Vector3, pos: Vector3, col: Color, rot := Vector3.ZERO, bev := 0.0) -> MK:
	var old := xf
	xf = xf * rt(pos, rot)
	var h := size * 0.5
	var b := minf(bev, minf(h.x, minf(h.y, h.z)) * 0.9)
	for ax in 3:
		var u := (ax + 1) % 3
		var t := (ax + 2) % 3
		for s: float in [-1.0, 1.0]:
			var nr := Vector3.ZERO; nr[ax] = s
			var pts: Array[Vector3] = []
			for k in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var p := Vector3.ZERO
				p[ax] = h[ax] * s; p[u] = (h[u] - b) * k[0]; p[t] = (h[t] - b) * k[1]
				pts.append(p)
			quad(pts[0], pts[1], pts[2], pts[3], nr, col)
	if b > 0.0:
		var hi := col.lightened(0.12)
		for ax in 3:
			var u := (ax + 1) % 3
			var t := (ax + 2) % 3
			for su: float in [-1.0, 1.0]:
				for st: float in [-1.0, 1.0]:
					var nr := Vector3.ZERO; nr[u] = su; nr[t] = st; nr = nr.normalized()
					var pts: Array[Vector3] = []
					for k in [[-1.0, 0], [1.0, 0], [1.0, 1], [-1.0, 1]]:
						var p := Vector3.ZERO
						p[ax] = (h[ax] - b) * k[0]
						p[u] = su * (h[u] - (0.0 if k[1] == 0 else b)); p[t] = st * (h[t] - (b if k[1] == 0 else 0.0))
						pts.append(p)
					quad(pts[0], pts[1], pts[2], pts[3], nr, hi)
		for sx: float in [-1.0, 1.0]:
			for sy: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					var s := Vector3(sx, sy, sz)
					tri(Vector3(h.x, h.y - b, h.z - b) * s, Vector3(h.x - b, h.y, h.z - b) * s, Vector3(h.x - b, h.y - b, h.z) * s, s.normalized(), hi)
	xf = old
	return self

## Solid of revolution around Y. profile: (radius, y) from bottom to top.
func lathe(profile: Array, pos: Vector3, col: Color, seg := 14, rot := Vector3.ZERO, scl := Vector3.ONE, flat := false, col2 = null, split := -1) -> MK:
	var old := xf
	xf = xf * rt(pos, rot, scl)
	var m := profile.size()
	var nr: Array[Vector2] = []
	for i in m:
		var a: Vector2 = profile[maxi(i - 1, 0)]
		var b: Vector2 = profile[mini(i + 1, m - 1)]
		var d := (b - a)
		nr.append(Vector2(d.y, -d.x).normalized() if d.length() > 0.0001 else Vector2(0, 1))
	for i in m - 1:
		var p0: Vector2 = profile[i]
		var p1: Vector2 = profile[i + 1]
		var cc: Color = col if (col2 == null or i < split) else col2
		for k in seg:
			var a0 := TAU * k / seg
			var a1 := TAU * (k + 1) / seg
			var d0 := Vector3(cos(a0), 0, sin(a0))
			var d1 := Vector3(cos(a1), 0, sin(a1))
			var A := d0 * p0.x + Vector3.UP * p0.y
			var B := d1 * p0.x + Vector3.UP * p0.y
			var C := d1 * p1.x + Vector3.UP * p1.y
			var D := d0 * p1.x + Vector3.UP * p1.y
			var n0 := nr[i]
			var n1 := nr[i + 1]
			if flat:
				var e := p1 - p0
				n0 = Vector2(e.y, -e.x).normalized(); n1 = n0
				d0 = (d0 + d1).normalized(); d1 = d0
			var nA := d0 * n0.x + Vector3.UP * n0.y
			var nB := d1 * n0.x + Vector3.UP * n0.y
			var nC := d1 * n1.x + Vector3.UP * n1.y
			var nD := d0 * n1.x + Vector3.UP * n1.y
			if p0.x > 0.0001: _tri(A, B, C, nA, nB, nC, cc)
			if p1.x > 0.0001: _tri(A, C, D, nA, nC, nD, cc)
	xf = old
	return self

func cyl(r0: float, r1: float, h: float, pos: Vector3, col: Color, seg := 12, rot := Vector3.ZERO) -> MK:
	# pos is the centre
	var y := h * 0.5
	lathe([Vector2(r0, -y), Vector2(r1, y)], pos, col, seg, rot)
	lathe([Vector2(0, -y), Vector2(r0, -y)], pos, col, seg, rot, Vector3.ONE, true)
	lathe([Vector2(r1, y), Vector2(0, y)], pos, col, seg, rot, Vector3.ONE, true)
	return self

func ball(r: Vector3, pos: Vector3, col: Color, seg := 14, rings := 8, rot := Vector3.ZERO, from := 0.0, to := 1.0) -> MK:
	var pr: Array = []
	for i in rings + 1:
		var a := PI * lerpf(from, to, float(i) / rings) - PI * 0.5
		pr.append(Vector2(maxf(cos(a), 0.0), sin(a)))
	return lathe(pr, pos, col, seg, rot, r)

func cone(r: float, h: float, pos: Vector3, col: Color, seg := 10, rot := Vector3.ZERO, flat := false) -> MK:
	lathe([Vector2(0, 0), Vector2(r, 0)], pos, col, seg, rot, Vector3.ONE, true)
	return lathe([Vector2(r, 0), Vector2(0, h)], pos, col, seg, rot, Vector3.ONE, flat)

func tube(pts: Array, rad: Array, col: Color, seg := 8) -> MK:
	var m := pts.size()
	for i in m - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := (b - a).normalized()
		var side := d.cross(Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT).normalized()
		var up := side.cross(d)
		var r0: float = rad[mini(i, rad.size() - 1)]
		var r1: float = rad[mini(i + 1, rad.size() - 1)]
		for k in seg:
			var a0 := TAU * k / seg
			var a1 := TAU * (k + 1) / seg
			var d0 := side * cos(a0) + up * sin(a0)
			var d1 := side * cos(a1) + up * sin(a1)
			_tri(a + d0 * r0, a + d1 * r0, b + d1 * r1, d0, d1, d1, col)
			_tri(a + d0 * r0, b + d1 * r1, b + d0 * r1, d0, d1, d0, col)
	return self

## Gable roof: ridge runs along x.
func gable(size: Vector3, pos: Vector3, col: Color, wall: Color, rot := Vector3.ZERO, thick := 0.18) -> MK:
	var old := xf
	xf = xf * rt(pos, rot)
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var ang := rad_to_deg(atan2(size.y, hz))
	var ln := sqrt(size.y * size.y + hz * hz) + 0.35
	for s: float in [-1.0, 1.0]:
		var mid := Vector3(0, size.y * 0.5 - 0.09, s * hz * 0.5) + Vector3(0, -0.1, s * 0.12)
		box(Vector3(size.x + 0.6, thick, ln), mid, col, Vector3(s * ang, 0, 0), 0.05)
	for s: float in [-1.0, 1.0]:
		tri(Vector3(s * hx, 0, -hz), Vector3(s * hx, 0, hz), Vector3(s * hx, size.y, 0), Vector3(s, 0, 0), wall)
	xf = old
	return self

func mesh(mat: Material = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	if v.is_empty(): return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV2] = w
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat if mat else Mats.toon())
	return m

func inst(mat: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(mat)
	return mi
