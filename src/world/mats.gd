class_name Mats
extends RefCounted
## Shared materials and textures.
static var _c := {}

static func _sh(key: String, path: String) -> ShaderMaterial:
	if not _c.has(key):
		var m := ShaderMaterial.new()
		m.shader = load(path)
		_c[key] = m
	return _c[key]

static func toon() -> ShaderMaterial: return _sh("toon", "res://shaders/toon.gdshader")
static func foliage() -> ShaderMaterial: return _sh("fol", "res://shaders/foliage.gdshader")
static func tuft() -> ShaderMaterial:
	var m := _sh("tuft", "res://shaders/foliage.gdshader"); m.set_shader_parameter("rough", 0.3); return m
static func snowy() -> ShaderMaterial:
	var m := _sh("folsnow", "res://shaders/foliage.gdshader")
	m.set_shader_parameter("snow", 1.0)
	return m
static func mouth() -> ShaderMaterial: return _sh("mouth", "res://shaders/mouth.gdshader")
static func puff() -> ShaderMaterial: return _sh("puff", "res://shaders/fx_soft.gdshader")
static func outline() -> ShaderMaterial: return _sh("outline", "res://shaders/outline.gdshader")
static func water() -> ShaderMaterial:
	var m := _sh("water", "res://shaders/water.gdshader")
	m.set_shader_parameter("noise", noise())
	return m

static func noise() -> Texture2D:
	if not _c.has("noise"):
		var f := FastNoiseLite.new()
		f.seed = 7; f.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		f.frequency = 0.012; f.fractal_octaves = 4
		var im := f.get_seamless_image(512, 512, false, false, 0.2, true)
		im.generate_mipmaps()
		_c["noise"] = ImageTexture.create_from_image(im)
	return _c["noise"]

static func flat(col: Color, unshaded := false) -> StandardMaterial3D:
	var k := "f" + col.to_html() + str(unshaded)
	if not _c.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = col
		if unshaded: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		if col.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 1.0
		_c[k] = m
	return _c[k]

static func title_font() -> Font: return load("res://fonts/Bangers-Regular.ttf")
static func mono_font() -> Font: return load("res://fonts/CourierPrime-Bold.ttf")
