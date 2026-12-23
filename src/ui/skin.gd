class_name Style
extends RefCounted
## Paper-and-ink look shared by every panel.
const INK := Color("20142e")
const PAPER := Color("fff3d6")
const RED := Color("d9483b")
const GOLD := Color("ffc83c")
const TEAL := Color("1fa79a")

static func box(bg := PAPER, border := INK, w := 5, rad := 14, pad := 18, shadow := true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = bg; s.border_color = border
	s.set_border_width_all(w); s.set_corner_radius_all(rad); s.set_content_margin_all(pad); s.anti_aliasing = true
	if shadow: s.shadow_color = Color(0, 0, 0, 0.35); s.shadow_size = 3; s.shadow_offset = Vector2(6, 7)
	return s

static func panel(bg := PAPER, pad := 18, border := INK) -> PanelContainer:
	var p := PanelContainer.new(); p.add_theme_stylebox_override("panel", box(bg, border, 5, 14, pad)); return p

static func label(t: String, size := 24, col := INK, title := false, outline := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_size_override("font_size", size); l.add_theme_color_override("font_color", col)
	if title: l.add_theme_font_override("font", Mats.title_font())
	else: l.add_theme_font_override("font", bold())
	if outline > 0: l.add_theme_constant_override("outline_size", outline); l.add_theme_color_override("font_outline_color", INK)
	return l

static var _b: FontVariation
static func bold(w := 750) -> Font:
	if _b == null: _b = FontVariation.new(); _b.base_font = load("res://fonts/Nunito.ttf"); _b.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return _b

static func button(t: String, cb: Callable, size := 26) -> Button:
	var b := Button.new(); b.text = t; b.add_theme_font_override("font", bold()); b.add_theme_font_size_override("font_size", size); b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for q in [["normal", Color("fffaf0"), INK], ["hover", GOLD, INK], ["focus", GOLD, INK], ["pressed", Color("ffad2c"), INK], ["disabled", Color("d8ccb4"), Color("8a7f8a")]]:
		b.add_theme_stylebox_override(q[0], box(q[1], q[2], 4, 10, 12, false))
	for c in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]: b.add_theme_color_override(c, INK)
	b.add_theme_color_override("font_disabled_color", Color("8a7f8a"))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(func(): Snd.sfx("select"); cb.call())
	b.focus_entered.connect(func(): Snd.sfx("blip", -10.0))
	b.mouse_entered.connect(func(): if not b.disabled: b.grab_focus())
	return b

static func bar(col: Color, w := 260.0, h := 24.0) -> ProgressBar:
	var p := ProgressBar.new(); p.show_percentage = false; p.custom_minimum_size = Vector2(w, h); p.max_value = 100
	p.add_theme_stylebox_override("background", box(Color("4a3a58"), INK, 4, 8, 0, false))
	var f := box(col, INK, 4, 8, 0, false); p.add_theme_stylebox_override("fill", f)
	return p

static func vbox(sep := 10) -> VBoxContainer: var v := VBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func hbox(sep := 10) -> HBoxContainer: var v := HBoxContainer.new(); v.add_theme_constant_override("separation", sep); return v
static func full(c: Control) -> Control: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); return c
static func wrap(l: Label, w: float) -> Label: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = w; return l
