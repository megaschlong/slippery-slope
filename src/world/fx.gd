class_name Fx
extends RefCounted
## One-shot effects: puffs, sparks, floating words.
static func puff(parent: Node, pos: Vector3, col := Color.WHITE, n := 10, size := 0.7, speed := 3.0, life := 0.7, up := 1.0) -> void:
	if parent == null or not parent.is_inside_tree(): return
	var p := GPUParticles3D.new()
	p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 0.95; p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP; m.spread = 80; m.initial_velocity_min = speed * 0.4; m.initial_velocity_max = speed
	m.gravity = Vector3(0, up, 0); m.damping_min = 2; m.damping_max = 4
	m.scale_min = size * 0.6; m.scale_max = size * 1.3
	var c := Curve.new(); c.add_point(Vector2(0, 0.5)); c.add_point(Vector2(0.2, 1)); c.add_point(Vector2(1, 0))
	var ct := CurveTexture.new(); ct.curve = c; m.scale_curve = ct
	m.color = col
	p.process_material = m
	var q := QuadMesh.new(); q.material = Mats.puff(); p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p); p.global_position = pos; p.emitting = true
	p.get_tree().create_timer(life + 0.4).timeout.connect(p.queue_free)

static func chunks(parent: Node, pos: Vector3, col: Color, n := 12, size := 0.18, speed := 7.0, life := 1.0) -> void:
	if parent == null or not parent.is_inside_tree(): return
	var p := GPUParticles3D.new()
	p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = 1.0; p.local_coords = false
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP; m.spread = 65; m.initial_velocity_min = speed * 0.5; m.initial_velocity_max = speed; m.gravity = Vector3(0, -16, 0)
	m.scale_min = 0.6; m.scale_max = 1.5; m.particle_flag_rotate_y = true; m.color = col
	p.process_material = m
	var b := BoxMesh.new(); b.size = Vector3(size, size * 0.5, size * 1.6); var mt := StandardMaterial3D.new(); mt.vertex_color_use_as_albedo = true; mt.roughness = 1; b.material = mt; p.draw_pass_1 = b
	parent.add_child(p); p.global_position = pos; p.emitting = true
	p.get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)

static func word(parent: Node, pos: Vector3, txt: String, col := Color("ffd23c"), size := 1.0, life := 0.9) -> void:
	if parent == null or not parent.is_inside_tree(): return
	var l := Label3D.new(); l.text = txt; l.font = Mats.title_font(); l.font_size = 110; l.pixel_size = 0.006 * size; l.outline_size = 34; l.modulate = col; l.outline_modulate = Color("20142e")
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 10; l.outline_render_priority = 9
	parent.add_child(l); l.global_position = pos; l.scale = Vector3.ONE * 0.3
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position", pos + Vector3(randf_range(-0.3, 0.3), 1.1, 0), life)
	tw.tween_property(l, "modulate:a", 0.0, 0.2); tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.2)
	tw.tween_callback(l.queue_free)

static func ring(parent: Node, pos: Vector3, r: float, col := Color("ffd23c"), life := 0.45) -> void:
	var mi := MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 0.9; t.outer_radius = 1.0; t.material = Mats.flat(col, true); mi.mesh = t; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi); mi.global_position = pos; mi.scale = Vector3.ONE * 0.2
	var tw := mi.create_tween(); tw.tween_property(mi, "scale", Vector3(r, r * 0.4, r), life).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_callback(mi.queue_free)
