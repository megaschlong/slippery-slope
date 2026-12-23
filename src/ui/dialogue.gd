class_name DialogueBox
extends Control
## Runs a node from Dlg: types out lines, shows a live 3D portrait, offers choices.
signal finished
signal line(who: String, mood: String, secs: float)
var running := false
var panel: PanelContainer
var name_l: Label
var text_l: RichTextLabel
var opts: VBoxContainer
var port_vp: SubViewport
var port_cam: Camera3D
var port_rect: TextureRect
var port_frame: PanelContainer
var actor: Actor
var shown_who := ""
var typing := false
var skip := false
var picked := -1
var more: Label
var auto_pick := Callable() # test driver hook

func _ready() -> void:
	Style.full(self); visible = false; mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel = Style.panel(Style.PAPER, 22); add_child(panel)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); panel.custom_minimum_size = Vector2(1240, 210)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH; panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.offset_left = -500; panel.offset_right = 740; panel.offset_bottom = -44; panel.offset_top = -254
	var v := Style.vbox(8); panel.add_child(v)
	name_l = Style.label("", 36, Style.RED, true); v.add_child(name_l)
	text_l = RichTextLabel.new(); text_l.bbcode_enabled = true; text_l.fit_content = true; text_l.scroll_active = false; text_l.custom_minimum_size = Vector2(1180, 90)
	text_l.add_theme_font_override("normal_font", Style.bold()); text_l.add_theme_font_size_override("normal_font_size", 29); text_l.add_theme_color_override("default_color", Style.INK)
	text_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(text_l)
	opts = Style.vbox(8); v.add_child(opts)
	more = Style.label("▼", 24, Style.RED); more.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); more.position = Vector2(0, 0); more.offset_left = 690; more.offset_top = -92; add_child(more)
	port_frame = PanelContainer.new(); port_frame.add_theme_stylebox_override("panel", Style.box(Color("7fd0e0"), Style.INK, 6, 18, 6)); add_child(port_frame)
	port_frame.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); port_frame.offset_left = -870; port_frame.offset_right = -526; port_frame.offset_bottom = -44; port_frame.offset_top = -388
	port_vp = SubViewport.new(); port_vp.size = Vector2i(660, 660); port_vp.own_world_3d = true; port_vp.transparent_bg = true; port_vp.msaa_3d = Viewport.MSAA_4X; port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(port_vp)
	var e := WorldEnvironment.new(); var en := Environment.new(); en.background_mode = Environment.BG_COLOR; en.background_color = Color(0, 0, 0, 0); en.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; en.ambient_light_color = Color("b8c4e0"); en.ambient_light_energy = 0.55; e.environment = en; port_vp.add_child(e)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-38, 34, 0); l.light_color = Color("fff0d8"); l.light_energy = 1.1; l.shadow_enabled = true; port_vp.add_child(l)
	port_cam = Camera3D.new(); port_cam.fov = 26; port_vp.add_child(port_cam)
	var ink := MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2.ONE; ink.mesh = q; ink.material_override = Mats.outline(); ink.extra_cull_margin = 16000; port_vp.add_child(ink)
	port_rect = TextureRect.new(); port_rect.texture = port_vp.get_texture(); port_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; port_rect.custom_minimum_size = Vector2(330, 330); port_frame.add_child(port_rect)

func portrait(who: String, mood: String) -> void:
	port_frame.visible = Cast.P.has(who) and who not in ["news", "narrator", "horde"]
	if not port_frame.visible: shown_who = ""; return
	if who != shown_who:
		if actor: actor.queue_free()
		actor = Actor.make(Cast.look(who)); port_vp.add_child(actor); shown_who = who
		actor.rotation_degrees.y = -12
		var h := actor.h; var bird: bool = Cast.look(who).get("kind", "person") != "person"
		var c := h * (0.62 if bird else 0.76); var d := h * (1.9 if bird else 1.42)
		port_cam.position = Vector3(0, c + 0.05, d); port_cam.look_at(Vector3(0, c, 0))
		port_frame.scale = Vector2(0.92, 0.92); port_frame.pivot_offset = Vector2(170, 340); create_tween().tween_property(port_frame, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK)
		(port_frame.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = Color(Cast.P[who].col).lerp(Color("cfeaf0"), 0.55)
	actor.mood = mood

func run(id: String) -> void:
	if running: return
	running = true; visible = true; port_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	panel.modulate.a = 0.0; create_tween().tween_property(panel, "modulate:a", 1.0, 0.12)
	var guard := 0
	while id != "end" and id != "" and guard < 400:
		guard += 1
		if not Dlg.has(id): push_error("no dialogue node " + id); break
		var next := "end"
		for s: Dictionary in Dlg.nodes[id]:
			match s.t:
				"say": await _say(s.who, s.mood, Dlg.fill(s.text))
				"do": Dlg.eval(s.x)
				"if":
					if Dlg.eval(s.x): next = s.to; break
				"go": next = s.to; break
				"ask":
					next = await _ask(s.opts); break
		id = next
	Snd.hush()
	visible = false; running = false; port_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	finished.emit()

func _say(who: String, mood: String, text: String) -> void:
	for c in opts.get_children(): c.queue_free()
	portrait(who, mood)
	name_l.text = Cast.nm(who); name_l.add_theme_color_override("font_color", Color(Cast.P[who].col).darkened(0.35))
	name_l.visible = name_l.text != ""
	text_l.text = text; text_l.visible_characters = 0
	Snd.voice(who, text)
	var secs := text.length() / (46.0 * G.text_speed)
	line.emit(who, mood, secs)
	if actor and port_frame.visible: actor.say(secs)
	typing = true; skip = false; more.visible = false
	var shown := 0.0
	var total := text_l.get_total_character_count()
	while shown < total and not skip and not G.test:
		await get_tree().process_frame
		shown += get_process_delta_time() * 46.0 * G.text_speed; text_l.visible_characters = int(shown)
	text_l.visible_characters = -1; typing = false; more.visible = true; skip = false
	if actor: actor.talk = 0.0
	Snd.hush()
	while not skip and not G.test: await get_tree().process_frame
	if G.test: await get_tree().process_frame
	skip = false; more.visible = false
	Snd.sfx("blip", -8.0)

func _ask(list: Array) -> String:
	var ok := list.filter(func(o): return o.cond == "" or Dlg.eval(o.cond))
	if ok.is_empty(): return "end"
	picked = -1; more.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in ok.size():
		var b := Style.button(Dlg.fill(ok[i].text), func(): picked = i, 25); b.custom_minimum_size.x = 1180; opts.add_child(b)
		if i == 0: b.grab_focus.call_deferred()
	if auto_pick.is_valid(): picked = auto_pick.call(ok)
	while picked < 0: await get_tree().process_frame
	for c in opts.get_children(): c.queue_free()
	if G.main and G.main.captures(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	return ok[picked].to

func _unhandled_input(e: InputEvent) -> void:
	if not running or picked < 0 and opts.get_child_count() > 0: return
	if e.is_action_pressed("use") or e.is_action_pressed("jump") or e.is_action_pressed("attack"):
		skip = true; get_viewport().set_input_as_handled()

func _process(_dt: float) -> void:
	if visible and more.visible: more.modulate.a = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008)
