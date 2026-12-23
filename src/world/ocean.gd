class_name Ocean
extends MeshInstance3D
## Camera-following water surface. height() mirrors wave() in shaders/water.gdshader so
## ships and swimmers sit on the same waves the shader draws.
static var time := 0.0
static var amp := 0.6

static func height(x: float, z: float) -> float:
	return (sin(x * 0.0820 + z * 0.0310 + time * 0.90) * 0.55
		+ sin(x * -0.0470 + z * 0.1130 + time * 1.25) * 0.35
		+ sin(x * 0.1910 + z * 0.1370 + time * 1.70) * 0.16
		+ sin(x * 0.0210 + z * -0.0290 + time * 0.55) * 0.60) * amp

func _ready() -> void:
	var vs := PackedVector3Array()
	var ix := PackedInt32Array()
	var radii: Array[float] = [0.0]
	var r := 1.0
	while r < 5200.0:
		radii.append(r)
		r += maxf(1.6, r * 0.055)
	var seg := 160
	for i in radii.size():
		for k in seg:
			var a := TAU * k / seg
			vs.append(Vector3(cos(a) * radii[i], 0, sin(a) * radii[i]))
	for i in radii.size() - 1:
		for k in seg:
			var a := i * seg + k
			var b := i * seg + (k + 1) % seg
			var c := a + seg
			var d := b + seg
			ix.append_array([a, b, d, a, d, c])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = vs
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, Mats.water())
	mesh = m
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	extra_cull_margin = 200.0
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		var p := cam.global_position
		global_position = Vector3(snappedf(p.x, 2.0), 0, snappedf(p.z, 2.0))
