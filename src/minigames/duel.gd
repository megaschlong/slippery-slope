class_name Duel
extends Node3D
## Deck duel: one key per line (high / middle / low). Red icon = parry that line before the
## ring closes. Gold icon = attack that line now. Loser is pushed off the plank.
signal done(won: bool)
const LINES := ["hi", "mid", "lo"]
const LN := ["HIGH", "MIDDLE", "LOW"]
var me: Actor
var foe: Actor
var pos := 0.0 # -1 = we are off the plank, +1 = they are
var obj := 0.0 # objection meter 0..1
var state := "intro"
var line := 0
var t := 0.0
var dur := 1.0
var skill := 1.0
var o := {}
var cam := Camera3D.new()
var sky: SkyRig
var ui: CanvasLayer
var icons: Array = []
var bar: ProgressBar
var obar: ProgressBar
var say_l: Label
var ring: Control
var deck: Node3D
var over := false
var combo := 0
const JAB := ["Your sword is as blunt as your cover letter!", "I've had tougher fights with a jar lid!", "I put the 'liability' in 'reliability'!", "You fence like a man returning a sofa!", "My grandmother parries better, and she's a hat!", "I'll be brief. You'll be briefer!", "Have at thee, pending approval!", "I was told there would be no children!"]
const REPLY := ["Then you'll love the cross-examination!", "Leading the witness!", "Asked, and answered!", "I'm eleven and three quarters!", "Strike that from the record!", "That's hearsay AND rude!", "Let the record show: ow!", "Counsel is out of his depth!"]

func play(opts: Dictionary) -> bool:
	o = opts; skill = float(o.get("skill", 1.0)) * (0.75 if G.easy else 1.0)
	sky = SkyRig.new(); add_child(sky); add_child(Ocean.new())
	deck = Node3D.new(); add_child(deck)
	var k := MK.new(); var dk := Color("d8a86a")
	for i in 22: k.box(Vector3(0.62, 0.3, 6.0), Vector3(-6.8 + i * 0.65, 0, 0), dk.darkened(0.05 * (i % 3)), Vector3.ZERO, 0.03)
	for x: float in [-1.0, 1.0]:
		k.box(Vector3(3.2, 0.2, 1.1), Vector3(x * 8.6, 0, 0), Color("a8764a"), Vector3.ZERO, 0.04)
		for z: float in [-3.0]: for i in 8: k.cyl(0.08, 0.08, 1.0, Vector3(x * (0.6 + i * 0.9), 0.6, z), Color("8a4b2a"), 6)
	for z: float in [-3.0]: k.box(Vector3(14.6, 0.14, 0.2), Vector3(0, 1.15, z), Color("ffd23c"), Vector3.ZERO, 0.04)
	k.cyl(0.35, 0.28, 14, Vector3(0, 7, -2.2), Color("6a4632"), 12)
	for i in 3: k.lathe([Vector2(0.4, 0), Vector2(0.52, 0.5), Vector2(0.4, 1.1), Vector2(0, 1.1)], Vector3(-4.5 + i * 1.1, 0.15, -2.2), Color("a86a3a"), 12)
	k.box(Vector3(14, 3.0, 6.2), Vector3(0, -1.7, 0), Color("6a3322"), Vector3.ZERO, 0.2)
	deck.add_child(k.inst())
	var sl := MK.new()
	for i in 8: sl.box(Vector3(1.0, 5, 0.1), Vector3(-3.5 + i, 9, -1.8), Color(o.get("sail", "f4e6c8")) if i % 2 else Color("fffaf0"), Vector3(8, 0, 0))
	deck.add_child(sl.inst())
	me = Actor.make(Cast.look("moss")); deck.add_child(me); me.rotation.y = PI / 2; me.hold("sword")
	var who: String = o.get("who", "")
	foe = Actor.make(Cast.look(who) if who != "" else Cast.random_look(o.get("kind", "pirate"), randi() % 999)); deck.add_child(foe); foe.rotation.y = -PI / 2; foe.mood = "angry"; foe.hold("katana" if o.get("kind", "") == "ninja" else ("foam" if o.get("kind", "") == "jolly" else "cutlass"))
	cam.fov = 44; add_child(cam); cam.current = true
	_ui(o.get("name", Cast.nm(who) if who != "" else "Captain Nobody"))
	Snd.music("battle"); _place(1.0)
	await _say("PARRY the red line. STRIKE the gold line.   W/↑ high   D/→ middle   S/↓ low", 0.1)
	await get_tree().create_timer(1.6 if not G.test else 0.05).timeout
	_next()
	if G.test: _bot()
	var w: bool = await done
	return w

func _ui(nm: String) -> void:
	ui = CanvasLayer.new(); ui.layer = 5; add_child(ui); var r := Control.new(); Style.full(r); ui.add_child(r)
	var top := Style.vbox(6); r.add_child(top); top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); top.offset_left = -520; top.offset_right = 520; top.offset_top = 40
	var h := Style.hbox(0); top.add_child(h); var a := Style.label("MOSS ABERNATHY, ESQ.", 34, Style.GOLD, true, 12); a.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(a); h.add_child(Style.label(nm.to_upper(), 34, Color("ff8a7a"), true, 12))
	bar = Style.bar(Style.TEAL, 1040, 34); bar.min_value = -1; bar.max_value = 1; bar.step = 0.01; top.add_child(bar); (bar.get_theme_stylebox("background") as StyleBoxFlat).bg_color = Style.RED
	obar = Style.bar(Style.GOLD, 420, 20); obar.max_value = 1; obar.step = 0.01; obar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; top.add_child(obar); top.add_child(Style.wrap(Style.label("OBJECTION METER  -  when full, press Space", 18, Color.WHITE, false, 8), 0)); (top.get_child(3) as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; (top.get_child(3) as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	var v := Style.vbox(16); r.add_child(v); v.set_anchors_and_offsets_preset(Control.PRESET_CENTER); v.offset_left = -75; v.offset_top = -330
	for i in 3:
		var p := Style.panel(Color("fffaf0"), 10); p.custom_minimum_size = Vector2(150, 62); var l := Style.label(["W  HIGH", "D  MID", "S  LOW"][i], 28, Style.INK, true); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(l); v.add_child(p); p.pivot_offset = Vector2(75, 31); icons.append(p)
	say_l = Style.label("", 32, Color("fffaf0"), false, 12); r.add_child(say_l); say_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM); say_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; say_l.offset_top = -130; say_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _say(s: String, _w := 0.0) -> void: say_l.text = s

func _place(dt: float) -> void:
	var x := pos * 5.6
	me.position = me.position.lerp(Vector3(x - 0.95, 0.15, 0), dt); foe.position = foe.position.lerp(Vector3(x + 0.95, 0.15, 0), dt)
	cam.position = cam.position.lerp(Vector3(x * 0.8, 2.2, 6.2), dt); cam.look_at(Vector3(x * 0.85, 1.55, 0))

func _light(i: int, c: Color) -> void:
	for q in 3:
		(icons[q].get_theme_stylebox("panel") as StyleBoxFlat).bg_color = c if q == i else Color("fffaf0"); icons[q].scale = Vector2.ONE * (1.25 if q == i else 0.9); icons[q].modulate.a = 1.0 if q == i or i < 0 else 0.45

func _next() -> void:
	if over: return
	line = randi() % 3
	if randf() < 0.62: # they attack
		state = "parry"; dur = clampf(1.15 - 0.16 * skill - absf(pos) * 0.1, 0.52, 1.3); foe.play("guard", dur); foe.talk = 0.4; _light(line, Color("ff5a4a")); if randf() < 0.45: _say("\"" + JAB.pick_random() + "\""); Snd.voice("grievance", "a sharp remark")
	else: state = "open"; dur = clampf(1.05 - 0.13 * skill, 0.5, 1.2); _light(line, Style.GOLD)
	t = dur

func _process(dt: float) -> void:
	if cam == null or me == null: return
	deck.position.y = 2.2 + Ocean.height(0, 0) * 0.4; deck.rotation.z = sin(Ocean.time * 0.9) * 0.02; cam.v_offset = deck.position.y - 0.2; _place(minf(1.0, dt * 7.0))
	bar.value = lerpf(bar.value, pos, dt * 8.0); obar.value = obj
	if over or state in ["intro", "wait"]: return
	t -= dt; icons[line].rotation = sin(t * 30.0) * 0.04 * (1.0 - t / dur)
	if t <= 0.0:
		if state == "parry": _struck()
		else: _pause(0.25)

func _unhandled_input(e: InputEvent) -> void:
	if over or state in ["intro", "wait"]: return
	if e.is_action_pressed("jump") and obj >= 1.0: _objection(); return
	for i in 3: if e.is_action_pressed(LINES[i]): _press(i); return

func _press(i: int) -> void:
	if i == line:
		if state == "parry":
			var crisp := t < dur * 0.45; me.play("guard", 0.25); foe.play("slash", 0.3); Snd.sfx("clang%d" % (randi() % 3)); Fx.puff(deck, (me.global_position + foe.global_position) * 0.5 + Vector3(0, 1.4 - line * 0.35, 0), Color("ffe88a"), 6, 0.25, 4.0, 0.3)
			obj = minf(1.0, obj + (0.16 if crisp else 0.09)); _shift(0.035 if crisp else 0.012); combo += 1; if randf() < 0.4: _say("\"" + REPLY.pick_random() + "\""); me.say(0.7); Snd.voice("moss", "a sharp retort")
			if crisp: Fx.word(deck, me.global_position + Vector3(0, 2, 0), "CRISP!", Style.GOLD, 0.7)
		else: me.play(["slash", "stab", "slash2"][i], 0.3); foe.play("hit", 0.3); foe.flash(); Snd.sfx("hit"); Snd.sfx("whoosh", -4.0); combo += 1; obj = minf(1.0, obj + 0.1); _shift(0.095 + 0.012 * minf(combo, 5)); Fx.word(deck, foe.global_position + Vector3(0, 2, 0), ["HAH!", "POINT!", "NOTED!"].pick_random(), Style.GOLD, 0.8)
		_pause(0.22)
	elif state == "parry": _struck()
	else: me.play("slash", 0.3); foe.play("guard", 0.3); Snd.sfx("clang0", -4.0); combo = 0; _shift(-0.05); _pause(0.3)

func _struck() -> void: foe.play(["slash", "stab", "slash2"][line], 0.3); me.play("hit", 0.35); me.flash(); Snd.sfx("hit"); Snd.sfx("y_oof", -4.0, 1.3); combo = 0; _shift(-0.13 - 0.03 * skill); _pause(0.4)

func _objection() -> void:
	obj = 0.0; Snd.sfx("y_object", 2.0); me.play("shout", 0.8); foe.play("cower", 0.8); Fx.word(deck, me.global_position + Vector3(0.6, 2.4, 0), "OBJECTION!", Color("ff5a4a"), 1.5, 1.0); G.stat("objections"); _shift(0.28); _pause(0.8)

func _pause(s: float) -> void:
	state = "wait"; _light(-1, Color.WHITE)
	await get_tree().create_timer(s).timeout
	if is_inside_tree(): _next()

func _shift(d: float) -> void:
	pos = clampf(pos + d, -1.0, 1.0)
	if absf(pos) >= 1.0 and not over: _end(pos > 0.0)

func _end(w: bool) -> void:
	over = true; _light(-1, Color.WHITE); var l := foe if w else me; Snd.sfx("fall"); l.airborne = true; var tw := l.create_tween()
	tw.tween_property(l, "position", l.position + Vector3(3.2 if w else -3.2, 1.2, 0), 0.35); tw.tween_property(l, "position", l.position + Vector3(5.0 if w else -5.0, -7, 0), 0.6).set_ease(Tween.EASE_IN)
	_say("\"I'll see you in court!\"  *splash*" if w else "Moss has been removed from the premises."); await tw.finished; Snd.sfx("splash", 3.0)
	if w: me.play("cheer", 1.6); G.stat("duels")
	Snd.jingle("win" if w else "fail"); await get_tree().create_timer(1.5 if not G.test else 0.05).timeout; done.emit(w)

func _bot() -> void:
	while not over and is_inside_tree():
		await get_tree().process_frame
		if state in ["parry", "open"]: _press(line)
