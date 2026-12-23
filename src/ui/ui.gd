class_name UI
extends CanvasLayer
## Everything drawn over the world: HUDs, toasts, banners, menus, map, port, title.
var root := Control.new()
var hud := Control.new()
var land_h := Control.new()
var sea_h := Control.new()
var dlg: DialogueBox
var toasts: VBoxContainer
var fader: ColorRect
var banner_b: Control
var prompt_p: PanelContainer
var prompt_l: Label
var prompt_k: Label
var hp_bar: ProgressBar
var gold_l: Label
var q_title: Label
var q_text: Label
var clock_l: Label
var ab := {}
var hull_bar: ProgressBar
var sea_l: Label
var wind_dial: Control
var compass: Control
var detect_b: ProgressBar
var tip_l: Label
var arrow: Control
var modal: Control = null
var stamp_c: Control
var timer_l: Label
var _obj := Vector3.INF
var _obj_t := 0.0
var letter: Array = []

func _ready() -> void:
	layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(root); Style.full(root); root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hud); Style.full(hud); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c: Control in [land_h, sea_h]: hud.add_child(c); Style.full(c); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.visible = false
	_build_common(); _build_land(); _build_sea()
	for i in 2: var b := ColorRect.new(); b.color = Color("120a1c"); b.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(b); b.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); letter.append(b)
	dlg = DialogueBox.new(); root.add_child(dlg)
	stamp_c = Control.new(); root.add_child(stamp_c); Style.full(stamp_c); stamp_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner_b = Control.new(); root.add_child(banner_b); Style.full(banner_b); banner_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fader = ColorRect.new(); fader.color = Color("120a1c"); Style.full(fader); fader.modulate.a = 0.0; fader.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(fader)
	toasts = Style.vbox(8); root.add_child(toasts); toasts.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); toasts.offset_left = -590; toasts.offset_right = -36; toasts.offset_top = 210; toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	G.toast.connect(toast); G.changed.connect(_stats); Q.updated.connect(_stats); _stats()

func busy() -> bool: return dlg.running or modal != null
func hide_hud(v: bool) -> void:
	hud.visible = not v
	if v: tip_l.text = ""; prompt("")

func _process(dt: float) -> void:
	var tgt := 78.0 if dlg.running else 0.0
	letter[0].offset_bottom = lerpf(letter[0].offset_bottom, tgt, dt * 8.0); letter[1].offset_top = lerpf(letter[1].offset_top, -tgt * 0.4, dt * 8.0)
	hud.modulate.a = lerpf(hud.modulate.a, 0.0 if dlg.running else 1.0, dt * 9.0)
	clock_l.text = "Day %d   %02d:%02d   %s" % [G.day, int(G.hour), int(fmod(G.hour, 1.0) * 60), {clear = "Clear", breeze = "Breezy", overcast = "Overcast", rain = "Rain", storm = "STORM", fog = "Fog"}.get(G.weather, "")]

func _build_common() -> void:
	var tl := Style.vbox(8); hud.add_child(tl); tl.position = Vector2(36, 30)
	var g := Style.panel(Style.PAPER, 10); var h := Style.hbox(14); g.add_child(h); gold_l = Style.label("0", 34, Color("b8801a"), true); h.add_child(gold_l); clock_l = Style.label("", 21); h.add_child(clock_l); tl.add_child(g)
	var q := Style.panel(Color("fffaf0"), 14); hud.add_child(q); q.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); q.offset_left = -590; q.offset_right = -36; q.offset_top = 30; var v := Style.vbox(2); q.add_child(v); q_title = Style.label("", 28, Style.RED, true); v.add_child(q_title); q_text = Style.wrap(Style.label("", 22), 510); v.add_child(q_text)
	prompt_p = Style.panel(Style.PAPER, 10); root.add_child(prompt_p); prompt_p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); prompt_p.grow_horizontal = Control.GROW_DIRECTION_BOTH; prompt_p.offset_top = -210; prompt_p.offset_bottom = -150; var ph := Style.hbox(12); prompt_p.add_child(ph); prompt_k = Style.label("E", 30, Style.RED, true); ph.add_child(prompt_k); prompt_l = Style.label("", 26); ph.add_child(prompt_l); prompt_p.visible = false
	tip_l = Style.label("", 25, Color.WHITE, false, 10); root.add_child(tip_l); tip_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); tip_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; tip_l.offset_top = -120; tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	arrow = Control.new(); hud.add_child(arrow); arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE; arrow.draw.connect(func():
		arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, -20), Vector2(15, 0), Vector2(0, 20), Vector2(-15, 0)]), Style.INK); arrow.draw_colored_polygon(PackedVector2Array([Vector2(0, -14), Vector2(10, 0), Vector2(0, 14), Vector2(-10, 0)]), Style.GOLD))
	var dl := Style.label("", 20, Color.WHITE, false, 8); dl.position = Vector2(-22, 20); arrow.add_child(dl); arrow.set_meta("l", dl)

func _build_land() -> void:
	var v := Style.vbox(8); land_h.add_child(v); v.position = Vector2(36, 116)
	hp_bar = Style.bar(Style.TEAL, 340, 30); v.add_child(hp_bar)
	var h := Style.hbox(8); v.add_child(h)
	for q in [["moss", "1", "Object", "e8b53a"], ["barb", "2", "Invoice", "b77be0"], ["lucky", "3", "Volunteer", "35c4b5"], ["gravy", "4", "Notarise", "f29f38"]]:
		var p := Style.panel(Color(q[3]), 6); p.custom_minimum_size = Vector2(96, 74); var vv := Style.vbox(0); p.add_child(vv); var a := Style.label(q[1], 28, Color.WHITE, true, 8); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vv.add_child(a); var b := Style.label(q[2], 16, Color.WHITE, false, 6); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; vv.add_child(b); h.add_child(p); ab[q[0]] = p
	detect_b = Style.bar(Color("ff5a4a"), 380, 24); detect_b.max_value = 1; detect_b.step = 0.01; land_h.add_child(detect_b); detect_b.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); detect_b.offset_left = -190; detect_b.offset_right = 190; detect_b.offset_top = 130; detect_b.offset_bottom = 154
	timer_l = Style.label("", 54, Style.GOLD, true, 16); land_h.add_child(timer_l); timer_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); timer_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; timer_l.offset_top = 40

func _build_sea() -> void:
	var v := Style.vbox(8); sea_h.add_child(v); v.position = Vector2(36, 116); hull_bar = Style.bar(Color("c8703a"), 340, 30); v.add_child(hull_bar); sea_l = Style.label("", 21); var sp := Style.panel(Color("fffaf0"), 12); sp.add_child(sea_l); v.add_child(sp)
	wind_dial = Control.new(); sea_h.add_child(wind_dial); wind_dial.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); wind_dial.offset_left = 140; wind_dial.offset_top = -170; wind_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE; wind_dial.draw.connect(_draw_dial)
	compass = Control.new(); sea_h.add_child(compass); compass.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); compass.offset_left = -160; compass.offset_top = -160; compass.mouse_filter = Control.MOUSE_FILTER_IGNORE; compass.draw.connect(_draw_map)

func _draw_dial() -> void:
	var s := G.main.sea
	if s == null or not is_instance_valid(s.player): return
	wind_dial.draw_circle(Vector2.ZERO, 92, Style.INK); wind_dial.draw_circle(Vector2.ZERO, 85, Style.PAPER)
	var rel := G.wind.angle_to(Vector2(-sin(s.cam.rotation.y), -cos(s.cam.rotation.y))) # wind relative to where the camera looks
	var up := Vector2(0, -1).rotated(-rel); var side := up.orthogonal()
	wind_dial.draw_colored_polygon(PackedVector2Array([up * 68, side * 22 - up * 40, -up * 18, -side * 22 - up * 40]), Style.RED)
	var hd := s.player.fwd().angle_to(Vector2(-sin(s.cam.rotation.y), -cos(s.cam.rotation.y))); var b := Vector2(0, -1).rotated(-hd); wind_dial.draw_line(Vector2.ZERO, b * 80, Style.TEAL, 7); wind_dial.draw_circle(b * 80, 8, Style.TEAL)
	wind_dial.draw_string(Mats.title_font(), Vector2(-28, 122), "WIND", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Color.WHITE)

func _draw_map() -> void:
	var s := G.main.sea
	if s == null or not is_instance_valid(s.player): return
	compass.draw_circle(Vector2.ZERO, 122, Style.INK); compass.draw_circle(Vector2.ZERO, 115, Color("2f8fb0")); var c := s.player.p2(); var sc := 115.0 / 620.0; var a := s.cam.rotation.y
	var tr := func(p: Vector2) -> Vector2: return ((p - c) * sc).rotated(a)
	for id: String in World.ISLANDS:
		if World.ISLANDS[id].get("hidden", false) and not s.cruise_shown: continue
		var p: Vector2 = tr.call(World.ISLANDS[id].pos); var o: String = G.islands[id].owner
		if p.length() < 108: compass.draw_circle(p, maxf(6.0, World.ISLANDS[id].r * sc), Style.INK); compass.draw_circle(p, maxf(4.0, World.ISLANDS[id].r * sc - 3), G.FACTIONS[o].col if G.FACTIONS.has(o) else Color("e8d8a8"))
	for x: Ship in s.ships: if is_instance_valid(x): var p: Vector2 = tr.call(x.p2()); if p.length() < 110: compass.draw_circle(p, 6, Style.INK); compass.draw_circle(p, 4, Color("ff4a3a") if x.hostile_to_player() else Color.WHITE)
	var m := s.objective(); if m != Vector2.INF: var p: Vector2 = (tr.call(m) as Vector2).limit_length(108); compass.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -13), p + Vector2(10, 0), p + Vector2(0, 13), p + Vector2(-10, 0)]), Style.INK); compass.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -9), p + Vector2(7, 0), p + Vector2(0, 9), p + Vector2(-7, 0)]), Style.GOLD)
	var f := s.player.fwd().rotated(a); var q := f.orthogonal(); compass.draw_colored_polygon(PackedVector2Array([f * 13, q * 7 - f * 8, -q * 7 - f * 8]), Style.GOLD)

func _stats() -> void:
	gold_l.text = "$ %d" % G.gold; hp_bar.max_value = G.hp_max; hp_bar.value = G.hp
	var s := Q.stage(Q.tracked); q_title.text = Q.def(Q.tracked).title if not s.is_empty() else "At large"; q_text.text = Q.text(Q.tracked) if not s.is_empty() else "Nothing tracked. Press J for the journal, or go and bother someone."
	for k: String in ab: ab[k].visible = k in G.party

func hud_land(l: Land) -> void:
	land_h.visible = true; sea_h.visible = false; hp_bar.max_value = G.hp_max; hp_bar.value = lerpf(hp_bar.value, G.hp, 0.2)
	for k: String in ab: var r: float = l.player.cd[k]; ab[k].modulate = Color(0.45, 0.42, 0.5) if r > 0.0 or (k == "lucky" and l.lucky_state != "with") else Color.WHITE
	detect_b.visible = l.detect > 0.02 and not l.alarm_on; detect_b.value = l.detect
	timer_l.text = "%0.1f" % l.race.t if not l.race.is_empty() else ""
	_obj_t -= get_process_delta_time(); if _obj_t < 0.0: _obj_t = 0.25; _obj = l.objective_pos()
	_point(l.player.cam, _obj, l.player.global_position)

func hud_sea(s: Sea) -> void:
	land_h.visible = false; sea_h.visible = true; hull_bar.max_value = s.player.hull_max; hull_bar.value = s.player.hull
	sea_l.text = "Sails %s   %d kn\nCrew %d/%d   Hold %d/%d\nShot: %s\nFlag: %s" % [["furled", "half", "full"][int(round(s.player.sail_set * 2))], int(s.player.spd * 1.6), G.ship.crew, G.ship.crew_max, Sea.hold_used(), G.ship.hold, ["bowling balls", "extension cords", "glitter"][int(G.ship.ammo)], G.FACTIONS[G.flag].short]
	if G.susp[G.flag if G.flag != "town" else "pirate"] > 1.0 and G.flag != "town": sea_l.text += "\nSuspicion: %d%%" % int(G.susp[G.flag])
	wind_dial.queue_redraw(); compass.queue_redraw(); var o := s.objective(); _point(s.cam, Vector3(o.x, 12, o.y) if o != Vector2.INF else Vector3.INF, s.player.position)

func _point(cam: Camera3D, p: Vector3, from: Vector3) -> void:
	arrow.visible = p != Vector3.INF and not busy() and from.distance_to(p) > 5.0
	if not arrow.visible: return
	var sz := root.size; var q := p + Vector3(0, 2.6, 0); var at := cam.unproject_position(q)
	if cam.is_position_behind(q): at = Vector2(sz.x - at.x, sz.y - 90.0)
	arrow.position = arrow.position.lerp(at.clamp(Vector2(70, 230), sz - Vector2(70, 270)), 0.35); (arrow.get_meta("l") as Label).text = "%d m" % int(from.distance_to(p))

func prompt(t: String, key := "E") -> void: prompt_p.visible = t != "" and not busy() and not G.main.locked and hud.visible; prompt_l.text = t; prompt_k.text = key; prompt_p.reset_size()

func tip(t: String, secs := 7.0) -> void: tip_l.text = t; tip_l.modulate.a = 1.0; var tw := create_tween(); tw.tween_interval(secs); tw.tween_property(tip_l, "modulate:a", 0.0, 0.5)

func toast(msg: String, kind := "info") -> void:
	if toasts.get_child_count() > 4: toasts.get_child(0).free()
	var c: Color = {info = Color("fffaf0"), item = Color("d8f5e0"), gold = Color("ffe9a8"), bad = Color("ffd0c8"), news = Color("e4e0ff")}.get(kind, Color("fffaf0"))
	var p := Style.panel(c, 10); var l := Style.wrap(Style.label(msg, 22), 510); p.add_child(l); toasts.add_child(p); p.modulate.a = 0.0
	var tw := p.create_tween(); tw.tween_property(p, "modulate:a", 1.0, 0.15); tw.tween_interval(3.2 + msg.length() * 0.03); tw.tween_property(p, "modulate:a", 0.0, 0.4); tw.tween_callback(p.queue_free)

func banner(title: String, sub := "") -> void:
	for c in banner_b.get_children(): c.queue_free()
	var v := Style.vbox(0); banner_b.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.grow_horizontal = Control.GROW_DIRECTION_BOTH; v.offset_top = -270; v.alignment = BoxContainer.ALIGNMENT_CENTER
	var a := Style.label(title, 88, Style.GOLD, true, 28); a.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(a); var b := Style.label(sub, 32, Color.WHITE, false, 14); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; v.add_child(b)
	v.modulate.a = 0.0; var tw := v.create_tween(); tw.tween_property(v, "modulate:a", 1.0, 0.25); tw.tween_interval(3.0 + sub.length() * 0.02); tw.tween_property(v, "modulate:a", 0.0, 0.6); tw.tween_callback(v.queue_free)

func quest_card(title: String, tag: String) -> void: toast("%s:  %s" % [tag, title], "gold")

func fade(to: float, secs: float) -> void:
	if G.test: fader.modulate.a = to; return
	var tw := create_tween(); tw.tween_property(fader, "modulate:a", to, secs); await tw.finished

func stamp(cause: String) -> void:
	var p := Style.panel(Color("fffdf2"), 30); p.custom_minimum_size = Vector2(640, 330); stamp_c.add_child(p); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.offset_left = -320; p.offset_top = -180; p.pivot_offset = Vector2(320, 165); p.rotation = -0.05; var v := Style.vbox(8); p.add_child(v)
	for q in [["TOWN OF SLIPPERY SLOPE", 24], ["INCIDENT REPORT  No. %03d" % G.deaths, 44], ["DECEASED:  Lindqvist, Lucky (again)", 26], ["CAUSE:  " + cause, 26], ["WITNESS:  Abernathy, M.   DEDUCTIBLE:  not met", 22]]: var l := Style.wrap(Style.label(q[0], q[1], Style.INK), 580); l.add_theme_font_override("font", Mats.mono_font()); v.add_child(l)
	p.scale = Vector2.ONE * 0.5; var tw := p.create_tween(); tw.tween_property(p, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK); Snd.sfx("paper"); await get_tree().create_timer(0.55 if not G.test else 0.01).timeout
	var s := Style.label("DENIED", 104, Color("d8322f"), true); s.rotation = -0.22; s.position = Vector2(230, 170); s.pivot_offset = Vector2(150, 50); s.scale = Vector2.ONE * 2.4; stamp_c.add_child(s); s.set_anchors_and_offsets_preset(Control.PRESET_CENTER); s.offset_left = -60; s.offset_top = -20
	var t2 := s.create_tween(); t2.tween_property(s, "scale", Vector2.ONE, 0.1); await get_tree().create_timer(0.1).timeout; Snd.sfx("stamp", 3.0); await get_tree().create_timer(1.25 if not G.test else 0.01).timeout
	for n in [p, s]: var tw3: Tween = n.create_tween(); tw3.tween_property(n, "modulate:a", 0.0, 0.25); tw3.tween_callback(n.queue_free)

# ---------------------------------------------------------------- modal menus
func open(title: String, w := 1100.0, h := 760.0, col := Style.PAPER) -> VBoxContainer:
	close(); modal = Control.new(); Style.full(modal); root.add_child(modal); root.move_child(modal, fader.get_index()); var d := ColorRect.new(); d.color = Color(0.07, 0.04, 0.12, 0.62); Style.full(d); modal.add_child(d)
	var p := Style.panel(col, 28); modal.add_child(p); p.custom_minimum_size = Vector2(w, h); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER); p.offset_left = -w / 2; p.offset_top = -h / 2; p.offset_right = w / 2; p.offset_bottom = h / 2
	var v := Style.vbox(12); p.add_child(v); if title != "": v.add_child(Style.label(title, 56, Style.RED, true))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; prompt(""); return v

func close() -> void:
	if modal: modal.queue_free(); modal = null; if G.main and G.main.captures(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func scroller(v: Control) -> VBoxContainer: var s := ScrollContainer.new(); s.size_flags_vertical = Control.SIZE_EXPAND_FILL; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; s.follow_focus = true; v.add_child(s); var i := Style.vbox(10); i.size_flags_horizontal = Control.SIZE_EXPAND_FILL; s.add_child(i); return i

func first(v: Node) -> void:
	for b in v.find_children("*", "Button", true, false): if not (b as Button).disabled: (b as Button).grab_focus.call_deferred(); return

func title_menu() -> void:
	hud.visible = false; var v := open("", 560, 560, Color("fff3d6")); (modal.get_child(0) as ColorRect).color = Color(0, 0, 0, 0); var p: Control = modal.get_child(1); p.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT); p.offset_left = 120; p.offset_right = 680; p.offset_top = -110; p.offset_bottom = 420
	var t := Style.label("SLIPPERY SLOPE", 168, Style.GOLD, true, 46); modal.add_child(t); t.position = Vector2(110, 90); t.rotation = -0.03; var s := Style.label("Ninjas vs Pirates vs Paperwork", 46, Color.WHITE, true, 18); modal.add_child(s); s.position = Vector2(126, 292)
	if G.has_save(): v.add_child(Style.button("Continue", func(): close(); G.main.begin(false), 32))
	v.add_child(Style.button("New Game", func(): close(); G.main.begin(true), 32)); v.add_child(Style.button("Settings", func(): settings(title_menu), 32)); v.add_child(Style.button("Controls", func(): controls(title_menu), 32)); v.add_child(Style.button("Quit", func(): get_tree().quit(), 32)); first(v)

func pause_menu() -> void:
	get_tree().paused = true; var v := open("PAUSED", 620, 640); var back := func(): get_tree().paused = false; close()
	v.add_child(Style.button("Resume", back)); v.add_child(Style.button("Journal", func(): journal())); v.add_child(Style.button("Settings", func(): settings(pause_menu))); v.add_child(Style.button("Controls", func(): controls(pause_menu)))
	v.add_child(Style.button("Save", func(): G.save_game(); toast("Saved.", "item"))); v.add_child(Style.button("Save and quit to title", func(): G.save_game(); get_tree().paused = false; close(); G.main.to_title())); v.add_child(Style.button("Save and quit game", func(): G.save_game(); get_tree().quit())); v.add_child(Style.wrap(Style.label(Jokes.TIPS.pick_random(), 20, Color("7a6a7a")), 540)); first(v)

func controls(back: Callable) -> void:
	var v := open("CONTROLS", 1180, 820); var g := GridContainer.new(); g.columns = 2; g.add_theme_constant_override("h_separation", 40); g.add_theme_constant_override("v_separation", 5); v.add_child(g)
	for q in [["ON FOOT", ""], ["WASD / Shift / Space", "Move, run, jump"], ["Left click, right click", "Briefcase combo, spin"], ["C or Ctrl", "Dodge roll"], ["1  2  3  4", "Objection, Invoice, Volunteer Lucky, Notarise"], ["E", "Talk, use, dig, dock"], ["AT SEA", ""], ["W / S, A / D", "Raise or lower sail, steer"], ["Left click or Space", "Broadside, on the side you are looking at"], ["R / G / F", "Change shot, change flag, board"], ["DUELS", ""], ["W, D, S (or arrows)", "High, middle, low. Parry red, strike gold"], ["Space", "Objection, when the meter is full"], ["ANYWHERE", ""], ["J or Tab, M, Esc", "Journal, map, pause"], ["Gamepad", "Works throughout: sticks, A X B Y, shoulders, d-pad"]]:
		var hd: bool = q[1] == ""; g.add_child(Style.label(q[0], 26 if hd else 22, Style.RED if hd else Style.INK, hd)); g.add_child(Style.label(q[1], 22))
	v.add_child(Style.button("Back", back)); first(v)

func settings(back: Callable) -> void:
	var v := open("SETTINGS", 900, 860)
	for q in [["Music", "music"], ["Effects", "sfx"], ["Voices", "voice"]]:
		var h := Style.hbox(20); var l := Style.label(q[0], 25); l.custom_minimum_size.x = 260; h.add_child(l); var s := HSlider.new(); s.max_value = 1.0; s.step = 0.05; s.value = G.vol[q[1]]; s.custom_minimum_size = Vector2(500, 36); s.value_changed.connect(func(x): G.vol[q[1]] = x; Snd.volumes(); Snd.sfx("blip")); h.add_child(s); v.add_child(h)
	var hs := Style.hbox(20); var ls := Style.label("Look speed", 25); ls.custom_minimum_size.x = 260; hs.add_child(ls); var ss := HSlider.new(); ss.min_value = 0.3; ss.max_value = 2.5; ss.step = 0.1; ss.value = G.sens; ss.custom_minimum_size = Vector2(500, 36); ss.value_changed.connect(func(x): G.sens = x); hs.add_child(ss); v.add_child(hs)
	var again := func(): settings(back)
	v.add_child(Style.button("Graphics: " + ["Potato", "Nice", "Lavish"][G.quality], func(): G.quality = (G.quality + 1) % 3; G.main.apply_cfg(); again.call())); v.add_child(Style.button("Display: " + ("Fullscreen" if G.fullscreen else "Window"), func(): G.fullscreen = not G.fullscreen; G.main.apply_cfg(); again.call())); v.add_child(Style.button("Difficulty: " + ("Gentle" if G.easy else "Standard"), func(): G.easy = not G.easy; again.call())); v.add_child(Style.button("Invert look: " + ("Yes" if G.invert_y else "No"), func(): G.invert_y = not G.invert_y; again.call())); v.add_child(Style.button("Text speed: " + {0.6: "Slow", 1.0: "Normal", 2.0: "Fast"}.get(G.text_speed, "Normal"), func(): G.text_speed = {0.6: 1.0, 1.0: 2.0, 2.0: 0.6}.get(G.text_speed, 1.0); again.call()))
	v.add_child(Style.button("Back", func(): G.save_cfg(); back.call())); first(v)

func journal() -> void:
	var v := open("JOURNAL", 1240, 860); var s := scroller(v)
	for main: bool in [true, false]:
		var ids := Q.active.keys().filter(func(i): return Q.def(i).get("main", false) == main); if ids.is_empty(): continue
		s.add_child(Style.label("THE FIELD TRIP" if main else "SIDE HUSTLES", 34, Style.TEAL, true))
		for id: String in ids: var b := Style.button(("▶ " if id == Q.tracked else "") + Q.def(id).title + "\n" + Q.text(id), func(): Q.tracked = id; Q.updated.emit(); journal(), 22); s.add_child(b)
	s.add_child(Style.label("STANDING", 34, Style.TEAL, true)); for f in ["town", "pirate", "ninja"]: s.add_child(Style.label("%s: %s (%+d)%s" % [G.FACTIONS[f].name, G.rank(f), G.rep[f], "   suspicion %d%%" % int(G.susp[f]) if f != "town" else ""], 23))
	s.add_child(Style.label("POCKETS", 34, Style.TEAL, true)); for k: String in G.items: s.add_child(Style.wrap(Style.label("%s%s - %s" % [Items.nm(k), " x%d" % G.items[k] if G.items[k] > 1 else "", Items.desc(k)], 21), 1120))
	for m: String in G.maps_found: if m not in G.maps_done: s.add_child(Style.button("Treasure map: " + QuestData.MAPS[m].name, func(): show_map(m), 22))
	s.add_child(Style.label("LUCKY: %d INCIDENTS" % G.deaths, 34, Style.TEAL, true)); for i in mini(G.death_log.size(), 12): s.add_child(Style.label("#%d  %s" % [G.death_log.size() - i, G.death_log[-1 - i]], 20))
	if G.news.size() > 0: s.add_child(Style.label("THE DAILY SLOPE", 34, Style.TEAL, true)); for n in G.news: s.add_child(Style.wrap(Style.label(n, 20), 1120))
	s.add_child(Style.label("Ships sunk %d   Duels won %d   Islands taken %d   Lies told %d   Objections %d   Time %dh %02dm" % [G.stats.sunk, G.stats.duels, G.stats.captured, G.stats.lies, G.stats.objections, int(G.playtime / 3600), int(G.playtime / 60) % 60], 20))
	v.add_child(Style.button("Close", func(): get_tree().paused = false; close())); first(v)

func world_map() -> void:
	var v := open("THE CHART", 1300, 940); var c := Control.new(); c.custom_minimum_size = Vector2(1240, 740); v.add_child(c); c.draw.connect(func():
		c.draw_rect(Rect2(0, 0, 1240, 740), Color("7fc8d0")); for i in 13: c.draw_line(Vector2(i * 103, 0), Vector2(i * 103, 740), Color("6ab6c0"), 2); if i < 8: c.draw_line(Vector2(0, i * 103), Vector2(1240, i * 103), Color("6ab6c0"), 2)
		var t := func(p: Vector2) -> Vector2: return Vector2(620, 370) + p * Vector2(0.345, 0.25)
		for id: String in World.ISLANDS:
			if World.ISLANDS[id].get("hidden", false) and not G.flag_on("cruise_shown"): continue
			var p: Vector2 = t.call(World.ISLANDS[id].pos); var o: String = G.islands[id].owner; var r: float = World.ISLANDS[id].r * 0.24; c.draw_circle(p, r + 5, Style.INK); c.draw_circle(p, r, G.FACTIONS[o].col if G.FACTIONS.has(o) else Color("e8d8a8")); c.draw_circle(p, r * 0.55, Color("8fce6a"))
			c.draw_string_outline(Mats.title_font(), p + Vector2(-150, r + 28), World.ISLANDS[id].name, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, 9, Style.INK); c.draw_string(Mats.title_font(), p + Vector2(-150, r + 28), World.ISLANDS[id].name, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, Color.WHITE)
		var me: Vector2 = t.call(G.sea_pos); c.draw_circle(me, 12, Style.INK); c.draw_circle(me, 8, Style.GOLD); var s := Q.stage(Q.tracked); var ob := Vector2.INF
		if s.has("pos"): ob = s.pos
		elif s.has("isl"): ob = World.ISLANDS[s.isl].pos
		if ob != Vector2.INF: var q: Vector2 = t.call(ob); c.draw_arc(q, 44, 0, TAU, 32, Style.RED, 6))
	v.add_child(Style.label("Colours show who owns each island. Red ring: where your tracked business is.", 21)); v.add_child(Style.button("Close", func(): get_tree().paused = false; close())); first(v)

func show_map(m: String) -> void:
	var d: Dictionary = QuestData.MAPS[m]; var v := open(d.name.to_upper(), 860, 960); var i := Island.new(); i.id = d.isl; i.def = World.ISLANDS[d.isl]; i.R = i.def.r; i.noise.seed = i.def.seed; i.noise.frequency = 0.012; i.noise.fractal_octaves = 3
	var im := Image.create_empty(200, 200, false, Image.FORMAT_RGB8); var R: float = i.R * 1.25
	for y in 200: for x in 200:
		var h := i.raw((x / 100.0 - 1.0) * R, (y / 100.0 - 1.0) * R)
		im.set_pixel(x, y, Color("5a3a2a") if absf(h) < 0.6 else (Color("9c7a48") if h > 14 else (Color("bb975c") if h > 6 else (Color("d2b478") if h > 0.5 else Color("e8d3a0")))))
	i.free(); var tr := TextureRect.new(); tr.texture = ImageTexture.create_from_image(im); tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.custom_minimum_size = Vector2(700, 700); tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(tr)
	var ov := Control.new(); tr.add_child(ov); Style.full(ov); ov.draw.connect(func():
		var t := func(p: Vector2) -> Vector2: return (p / R + Vector2.ONE) * 350.0
		for b: Array in World.ISLANDS[d.isl].b: ov.draw_rect(Rect2(t.call(Vector2(b[1], b[2])) - Vector2(9, 9), Vector2(18, 18)), Color("7a4a2a"))
		var p: Vector2 = World.ISLANDS[d.isl].pois[d.near] + d.off; var q: Vector2 = t.call(p); for s: float in [-1.0, 1.0]: ov.draw_line(q + Vector2(-20 * s, -20), q + Vector2(20 * s, 20), Style.RED, 9))
	v.add_child(Style.wrap(Style.label("%s.  \"%s\"  Squares are buildings. North is up. Press E to dig." % [World.ISLANDS[d.isl].name, d.hint], 21), 780)); v.add_child(Style.button("Close", func(): get_tree().paused = false; close())); first(v)

func credits() -> void:
	var v := open("SLIPPERY SLOPE", 1100, 900); var done := [false]; var s := scroller(v); var e: String = str(G.flags.get("ending", "town"))
	for q in [["THE END, PENDING", 40], [{pirates = "The islands unionised.", ninjas = "The islands went very quiet.", town = "The islands govern themselves, badly and happily.", both = "The islands merged. There is a gong AND a bonfire.", goose = "Honk.", barb = "The islands turned a profit. Nobody knows how."}.get(e, ""), 28],
		["Incident reports filed: %d.  Reports closed: 0." % G.deaths, 25], ["Ships sunk: %d.  Duels won: %d.  Islands taken: %d." % [G.stats.sunk, G.stats.duels, G.stats.captured], 25], ["Lies told on the record: %d.  Objections raised: %d.  Sustained: 0." % [G.stats.lies, G.stats.objections], 25],
		["Time at sea and in litigation: %dh %02dm." % [int(G.playtime / 3600), int(G.playtime / 60) % 60], 25], ["Field trip grade: participated.", 25], ["Any islands, side hustles, treasure and unresolved feelings are still out there. You can keep playing.", 24], ["No pelicans were paid during the making of this game.", 20]]:
		var l := Style.wrap(Style.label(q[0], q[1], Style.RED if q[1] == 40 else Style.INK, q[1] == 40), 980); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; s.add_child(l)
	v.add_child(Style.button("Keep playing", func(): done[0] = true)); first(v)
	while not done[0] and not G.test: await get_tree().process_frame
	close(); G.save_game()

func choose_owner(nm: String, was: String) -> String:
	var v := open("WHO GETS IT?", 900, 520); v.add_child(Style.wrap(Style.label("%s is yours to give away. Everyone is watching, and someone is taking minutes." % nm, 25), 820)); var res := [""]
	for f in ["town", "pirate", "ninja"]: if f != was: v.add_child(Style.button({town = "Slippery Slope. Pays you dues every day.", pirate = "Local 404. They will remember this. Bigger bribe.", ninja = "Silent Partners. They already knew. Bigger bribe."}[f], func(): res[0] = f))
	first(v); if G.test: res[0] = "town"
	while res[0] == "": await get_tree().process_frame
	close(); return res[0]

func choice(title: String, body: String, opts: Array) -> int:
	var v := open(title, 900, 300 + opts.size() * 84); v.add_child(Style.wrap(Style.label(body, 25), 820)); var res := [-1]
	for i in opts.size(): v.add_child(Style.button(opts[i], func(): res[0] = i))
	first(v); while res[0] < 0: await get_tree().process_frame
	close(); return res[0]

func open_port(id: String) -> void:
	var v := open("HARBOUR SERVICES", 1240, 900); v.add_child(Style.label("$ %d      Hull %d/%d      Crew %d/%d      Hold %d/%d" % [G.gold, G.ship.hull, G.ship.hull_max, G.ship.crew, G.ship.crew_max, Sea.hold_used(), G.ship.hold], 26, Style.TEAL)); var s := scroller(v); var re := func(): G.changed.emit(); open_port(id)
	var buy := func(lbl: String, cost: int, cb: Callable, ok := true): var b := Style.button("%s   -   $%d" % [lbl, cost], func(): G.pay(-cost); cb.call(); re.call(), 22); b.disabled = G.gold < cost or not ok; s.add_child(b)
	s.add_child(Style.label("SHIPYARD (A MAN WITH TAPE)", 30, Style.RED, true)); var miss := int(G.ship.hull_max - G.ship.hull); buy.call("Repair hull", maxi(5, int(miss * 0.6)), func(): G.ship.hull = G.ship.hull_max, miss > 0); buy.call("Hire 4 crew (no questions, some smell)", 36, func(): G.ship.crew = mini(int(G.ship.crew) + 4, int(G.ship.crew_max)), G.ship.crew < G.ship.crew_max)
	var hl := int((G.ship.hull_max - 100) / 35); var gl := int(G.ship.guns) - 3; var sl := int(G.ship.sail) - 1; var cl := int((G.ship.hold - 12) / 8); var ml := int((G.ship.crew_max - 20) / 10)
	buy.call("Thicker hull (level %d/6)" % hl, 140 + hl * 150, func(): G.ship.hull_max += 35; G.ship.hull = G.ship.hull_max, hl < 6); buy.call("Another cannon (level %d/5)" % gl, 180 + gl * 190, func(): G.ship.guns += 1, gl < 5); buy.call("Bigger sails, formerly curtains (level %d/4)" % sl, 160 + sl * 170, func(): G.ship.sail += 1, sl < 4); buy.call("Larger hold (level %d/4)" % cl, 110 + cl * 110, func(): G.ship.hold += 8, cl < 4); buy.call("More bunks (level %d/4)" % ml, 100 + ml * 110, func(): G.ship.crew_max += 10, ml < 4)
	s.add_child(Style.label("OUTFITTER (CHILDREN'S SIZES)", 30, Style.RED, true)); buy.call("Protein: max health +15", 120 + int(G.hp_max - 100) * 6, func(): G.boost("hp", 15.0), G.hp_max < 190); buy.call("Weight in the briefcase: damage +12%", 140 + int((G.power - 1.0) * 1300), func(): G.boost("power", 0.12), G.power < 1.7)
	for q in [["megaphone", 260], ["whistle", 220], ["stamp", 300], ["lawbook", 420]]: buy.call("%s: %s" % [Items.nm(q[0]), Items.desc(q[0])], q[1], func(): G.give(q[0]), not G.has(q[0]))
	s.add_child(Style.label("MARKET", 30, Style.RED, true))
	for g: String in G.GOODS:
		var pr: int = G.prices[id][g]; var h := Style.hbox(12); var n := int(G.cargo.get(g, 0)); var l := Style.label("%s   $%d   %s   (have %d)" % [G.GOODS[g].name, pr, "cheap" if pr < G.GOODS[g].base * 0.8 else ("dear" if pr > G.GOODS[g].base * 1.2 else ""), n], 22); l.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(l)
		var b := Style.button("Buy", func(): G.pay(-pr); G.cargo[g] = n + 1; re.call(), 20); b.disabled = G.gold < pr or Sea.hold_used() >= G.ship.hold; h.add_child(b); var x := Style.button("Sell", func(): G.pay(int(pr * 0.94)); G.cargo[g] = n - 1; re.call(), 20); x.disabled = n <= 0; h.add_child(x); var xa := Style.button("Sell all", func(): G.pay(int(pr * 0.94) * n); G.cargo[g] = 0; re.call(), 20); xa.disabled = n <= 0; h.add_child(xa); s.add_child(h)
	v.add_child(Style.button("Leave", close)); first(v)

func _unhandled_input(e: InputEvent) -> void:
	if G.main == null or G.main.mode == "title" or dlg.running or (G.main.locked and modal == null): return
	if e.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if modal: get_tree().paused = false; close()
		else: pause_menu()
	elif e.is_action_pressed("journal") or e.is_action_pressed("map"):
		get_viewport().set_input_as_handled()
		if modal: get_tree().paused = false; close()
		else:
			get_tree().paused = true
			if e.is_action_pressed("journal"): journal()
			else: world_map()
