class_name Rhythm
extends CanvasLayer
## Four-lane press junket. Notes are generated on the beat of audio/music/rhythm.ogg (120 bpm).
signal done(won: bool)
const BPM := 120.0
const KEYS := ["A", "S", "W", "D"]
const COLS := ["ff6ad0", "ffc83c", "1fa79a", "5a8af0"]
var notes: Array = []
var root := Control.new()
var lanes: Array = []
var hits := 0
var total := 0
var streak := 0
var best := 0
var mood_v := 60.0
var bar: ProgressBar
var txt: Label
var t0 := 0.0
var over := false
var a1: Actor
var a2: Actor
const GOOD := ["ICONIC", "RELATABLE", "SO BRAVE", "NO COMMENT", "ICONIC-ER", "GOWN!"]
const BAD := ["AWKWARD", "SHE BLINKED", "FULL SENTENCE", "TRUTH", "HE SAID 'THE'"]

func play(s: Dictionary) -> bool:
	layer = 6; add_child(root); Style.full(root); var bg := ColorRect.new(); bg.color = Color("2a1f48"); Style.full(bg); root.add_child(bg)
	var vp := SubViewport.new(); vp.size = Vector2i(1920, 1080); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); var tr := TextureRect.new(); tr.texture = vp.get_texture(); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; Style.full(tr); root.add_child(tr)
	var we := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color("3a2468"); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color("a888e0"); en.ambient_light_energy = 0.6; en.glow_enabled = true; we.environment = en; vp.add_child(we)
	var k := MK.new(); k.box(Vector3(26, 0.6, 10), Vector3(0, -0.3, 0), Color("5a3a8a"), Vector3.ZERO, 0.1)
	for i in 13: k.box(Vector3(1.8, 9, 0.3), Vector3(-12 + i * 2, 4, -4), Color("c2387a") if i % 2 else Color("a02a68"), Vector3.ZERO, 0.2)
	for i in 12: k.ball(Vector3.ONE * 0.22, Vector3(-11 + i * 2, 0.1, 4.4), MK.glow(Color("ffe88a")))
	vp.add_child(k.inst())
	for q in [[-5, "ff6ad0"], [0, "ffffff"], [5, "5ad8ff"]]: var l := SpotLight3D.new(); l.position = Vector3(q[0], 9, 5); l.look_at_from_position(l.position, Vector3(q[0] * 0.8, 0.5, 0)); l.light_color = Color(q[1]); l.light_energy = 9; l.spot_range = 20; l.spot_angle = 26; l.shadow_enabled = true; vp.add_child(l)
	var ids: Array = s.get("pair", ["delphine", "brock"]); a1 = Actor.make(Cast.look(ids[0])); a2 = Actor.make(Cast.look(ids[1])); a1.hold("mic"); vp.add_child(a1); vp.add_child(a2); a1.position = Vector3(-4.6, 0, 0.5); a2.position = Vector3(4.6, 0, 0.5); a1.rotation.y = 0.3; a2.rotation.y = -0.3; a1.play("dance", 999); a2.play("dance", 999)
	var c := Camera3D.new(); c.position = Vector3(0, 2.3, 8.6); c.fov = 52; vp.add_child(c); c.look_at(Vector3(0, 1.5, 0))
	var ink := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2.ONE; ink.mesh = qm; ink.material_override = Mats.outline(); ink.extra_cull_margin = 16000; vp.add_child(ink)
	for i in 4:
		var p := ColorRect.new(); p.color = Color(Color(COLS[i]), 0.22); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); p.size = Vector2(120, 1080); p.offset_left = -260 + i * 130; p.offset_right = p.offset_left + 120; p.offset_bottom = 2000; root.add_child(p); lanes.append(p)
		var b := Style.panel(Color(COLS[i]), 6); b.custom_minimum_size = Vector2(120, 80); var l := Style.label(KEYS[i], 46, Color.WHITE, true, 12); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; b.add_child(l); b.position = Vector2(0, 880); p.add_child(b); p.set_meta("pad", b)
	bar = Style.bar(Color("ff6ad0"), 620, 34); bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); bar.offset_left = -310; bar.offset_top = 30; bar.offset_right = 310; bar.offset_bottom = 64; root.add_child(bar)
	var hl := Style.label("PUBLIC OPINION", 26, Color.WHITE, true, 10); hl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); hl.offset_top = 66; hl.offset_left = -80; root.add_child(hl)
	txt = Style.label("", 64, Style.GOLD, true, 18); txt.set_anchors_and_offsets_preset(Control.PRESET_CENTER); txt.grow_horizontal = Control.GROW_DIRECTION_BOTH; txt.offset_top = -120; root.add_child(txt)
	Snd.music(""); await get_tree().create_timer(0.4).timeout; Snd.music("rhythm")
	var r := RandomNumberGenerator.new(); r.seed = int(s.get("seed", 5)); var beat := 60.0 / BPM; var tm := beat * 8.0; var dens := float(s.get("dens", 0.5)); var last := -1; var n := int(s.get("beats", 84))
	for i in n * 2:
		var on := i % 2 == 0; var use := on and (i % 4 == 0 or r.randf() < dens + 0.25) or (not on and r.randf() < dens * 0.38)
		if not use: continue
		last = (last + 1 + r.randi() % 3) % 4; notes.append({t = tm + i * beat * 0.5, l = last, n = null, d = false})
		if on and i % 16 == 0 and dens > 0.45: notes.append({t = tm + i * beat * 0.5, l = (last + 2) % 4, n = null, d = false})
	total = notes.size(); t0 = Time.get_ticks_msec() / 1000.0
	if G.test: get_tree().create_timer(0.3).timeout.connect(func(): _finish(true))
	var w: bool = await done; Snd.music(""); return w

func now() -> float: return Time.get_ticks_msec() / 1000.0 - t0

func _process(_dt: float) -> void:
	if t0 == 0.0 or over: return
	var tm := now(); bar.value = lerpf(bar.value, mood_v, 0.1); var left := false
	for q: Dictionary in notes:
		if q.d: continue
		left = true; var y: float = 880.0 - (q.t - tm) * 620.0
		if y < -90.0: continue
		if q.n == null:
			var p := Style.panel(Color(COLS[q.l]).lightened(0.2), 4); p.custom_minimum_size = Vector2(110, 46); lanes[q.l].add_child(p); q.n = p
		q.n.position = Vector2(5, y + 16)
		if tm - q.t > 0.16: _miss(q)
	if not left or mood_v <= 0.0: _finish(mood_v >= 40.0)

func _miss(q: Dictionary) -> void: q.d = true; if q.n: q.n.queue_free(); streak = 0; mood_v = maxf(0.0, mood_v - 4.5 * (0.5 if G.easy else 1.0)); _pop(BAD.pick_random(), Color("ff6a5a"))

func _pop(s: String, c: Color) -> void: txt.text = s; txt.add_theme_color_override("font_color", c); txt.modulate.a = 1.0; txt.scale = Vector2.ONE * 1.2; var tw := create_tween(); tw.tween_property(txt, "modulate:a", 0.0, 0.5)

func _unhandled_input(e: InputEvent) -> void:
	if over or t0 == 0.0: return
	for i in 4:
		if not e.is_action_pressed("lane%d" % i): continue
		var pad: Control = lanes[i].get_meta("pad"); pad.modulate = Color(1.6, 1.6, 1.6); create_tween().tween_property(pad, "modulate", Color.WHITE, 0.15)
		var b := {}
		for q: Dictionary in notes: if not q.d and q.l == i and absf(q.t - now()) < 0.17 and (b.is_empty() or q.t < b.t): b = q
		if b.is_empty(): mood_v = maxf(0.0, mood_v - 1.0); return
		b.d = true; if b.n: b.n.queue_free()
		hits += 1; streak += 1; best = maxi(best, streak); mood_v = minf(100.0, mood_v + 2.2); Snd.sfx("blip", -6.0, 1.0 + i * 0.12); if streak % 6 == 0: _pop(GOOD.pick_random(), Style.GOLD)
		return

func _finish(w: bool) -> void:
	if over: return
	over = true; Snd.sfx("applause" if w else "boo"); _pop("THE PEOPLE ARE MOVED" if w else "CANCELLED", Style.GOLD if w else Style.RED); await get_tree().create_timer(1.8 if not G.test else 0.05).timeout; done.emit(w)
