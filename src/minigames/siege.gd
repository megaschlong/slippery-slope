class_name Siege
extends Node3D
## Defend the town wall: lob fondue at cyclists before they lean their bikes on it.
signal done(won: bool)
var land: Land
var cam := Camera3D.new()
var riders: Array = []
var pots: Array = []
var wall := 100.0
var wave := 0
var waves := 3
var left := 0
var spawn_t := 0.0
var cool := 0.0
var heat := 0.0
var at := Vector3.ZERO
var ret: MeshInstance3D
var ly := CanvasLayer.new()
var bar: ProgressBar
var hbar: ProgressBar
var lab: Label
var over := false
var base := Vector3.ZERO
var gap := 3.0
var stick := Vector2.ZERO

func play(l: Land, n: int) -> bool:
	land = l; waves = n; l.freeze(true); l.ui.hide_hud(true); base = l.isl.poi("gate"); add_child(cam); cam.fov = 62; cam.current = true
	cam.global_position = base + Vector3(5.0, 10.5, 0); cam.look_at(base + Vector3(24, 0, 0)); at = base + Vector3(16, 0, 0)
	ret = MeshInstance3D.new(); var t := TorusMesh.new(); t.inner_radius = 1.9; t.outer_radius = 2.3; t.material = Mats.flat(Color("ffd23c"), true); ret.mesh = t; ret.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ret)
	add_child(ly); ly.layer = 4; var r := Control.new(); Style.full(r); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; ly.add_child(r); var v := Style.vbox(6); r.add_child(v); v.position = Vector2(60, 40)
	v.add_child(Style.label("WALL INTEGRITY (AND PROPERTY VALUES)", 26, Color.WHITE, true, 10)); bar = Style.bar(Color("88b36a"), 460, 32); v.add_child(bar); v.add_child(Style.label("CHEESE TEMPERATURE", 22, Color.WHITE, true, 10)); hbar = Style.bar(Color("ff8a3a"), 460, 22); hbar.max_value = 1; hbar.step = 0.01; v.add_child(hbar); lab = Style.label("", 30, Style.GOLD, true, 12); v.add_child(lab); v.add_child(Style.label("Mouse to aim, click to lob. Too fast and the pot boils over.", 22, Color.WHITE, false, 8))
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; Snd.music("battle"); _wave()
	if G.test: get_tree().create_timer(0.3).timeout.connect(func(): _finish(true))
	var w: bool = await done; l.ui.hide_hud(false); l.freeze(false); return w

func _wave() -> void: wave += 1; left = 7 + wave * 5; gap = 1.5 - wave * 0.22; spawn_t = 1.2; land.ui.banner("WAVE %d" % wave, ["They want water. And the whole road.", "They have formed an echelon.", "Anton Watts has engaged his core."][mini(wave - 1, 2)]); Snd.sfx("horn")

func _unhandled_input(e: InputEvent) -> void:
	if over: return
	if e is InputEventMouseMotion: at += Vector3(-e.relative.y * 0.05, 0, e.relative.x * 0.05) * G.sens
	elif e.is_action_pressed("attack") or e.is_action_pressed("jump"): _lob()

func _lob() -> void:
	if cool > 0.0 or heat >= 1.0: Snd.sfx("error", -14.0); return
	cool = 0.32; heat += 0.21; Snd.sfx("throw"); var k := MK.new(); k.lathe([Vector2(0, 0), Vector2(0.5, 0.05), Vector2(0.6, 0.5), Vector2(0, 0.5)], Vector3.ZERO, Color("d8423c"), 12); k.ball(Vector3(0.55, 0.2, 0.55), Vector3(0, 0.5, 0), Color("ffd84a")); var m := k.inst(); add_child(m); m.global_position = base + Vector3(0, 7.5, clampf(at.z - base.z, -4, 4)); pots.append({n = m, a = m.global_position, b = at, t = 0.0})
	if heat >= 1.0: land.ui.toast("The cheese has boiled over! Let it settle.", "bad"); Snd.sfx("splat")

func _process(dt: float) -> void:
	if land == null or over: return
	var st := Input.get_vector("left", "right", "fwd", "back"); at += Vector3(-st.y, 0, st.x) * dt * 22.0
	at.x = clampf(at.x, base.x + 4.0, base.x + 40.0); at.z = clampf(at.z, base.z - 24.0, base.z + 24.0); at.y = land.isl.ground(at.x, at.z); ret.global_position = at + Vector3(0, 0.3, 0); ret.rotation.y += dt * 2.0; cool -= dt; heat = maxf(0.0, heat - dt * (0.34 if heat < 1.0 else 0.6)); bar.value = lerpf(bar.value, wall, 0.1); hbar.value = heat; lab.text = "WAVE %d / %d   RIDERS LEFT: %d" % [wave, waves, left + riders.size()]
	spawn_t -= dt
	if left > 0 and spawn_t < 0.0: spawn_t = gap * randf_range(0.6, 1.3); left -= 1; _rider()
	for p: Dictionary in pots.duplicate():
		p.t += dt / 0.55; var q: float = p.t; p.n.global_position = (p.a as Vector3).lerp(p.b, q) + Vector3(0, sin(q * PI) * 4.0, 0); p.n.rotation.x += dt * 8.0
		if q >= 1.0:
			Snd.at("splat", p.b, 2.0); Fx.puff(self, p.b + Vector3(0, 0.4, 0), Color("ffd84a"), 16, 1.2, 6.0, 0.7, -5.0); p.n.queue_free(); pots.erase(p)
			for r: Dictionary in riders.duplicate(): if Vector2(r.n.global_position.x - p.b.x, r.n.global_position.z - p.b.z).length() < 2.9: r.hp -= 1; r.slow = 2.2; if r.hp <= 0: _down(r)
	for r: Dictionary in riders.duplicate():
		var n: Node3D = r.n; r.slow -= dt; var sp: float = r.s * (0.4 if r.slow > 0.0 else 1.0); var tz: float = base.z + (r.z as float)
		if n.global_position.x > base.x + 2.4: n.global_position.x -= sp * dt; n.global_position.z = lerpf(n.global_position.z, tz + sin(Ocean.time * 2.0 + r.z) * 1.4, dt); n.global_position.y = land.isl.ground(n.global_position.x, n.global_position.z)
		else: wall -= dt * 3.4 * (0.6 if G.easy else 1.0); if randf() < dt: Snd.at("bikebell", n.global_position); Fx.word(self, n.global_position + Vector3(0, 2.4, 0), ["LEAN!", "SHARE IT!", "WATTS!"].pick_random(), Color("ff4f8a"), 0.9)
	if wall <= 0.0: _finish(false)
	elif left <= 0 and riders.is_empty():
		if wave >= waves: _finish(true)
		else: _wave()

func _rider() -> void:
	var n := Node3D.new(); add_child(n); var big := wave >= 2 and randf() < 0.18; var a := Actor.make(Cast.random_look("horde", randi() % 40)); n.add_child(a); a.position.y = 0.55; a.speed = 6.0; a.phase = randf() * 6.0; if big: a.scale = Vector3.ONE * 1.4
	var k := MK.new(); var c := Color.from_hsv(randf(), 0.8, 1.0)
	for wz: float in [-0.75, 0.75]:
		var ring: Array = []
		for q in 17: ring.append(Vector3(0, 0.5 + sin(TAU * q / 16) * 0.48, wz + cos(TAU * q / 16) * 0.48))
		k.tube(ring, [0.055], Style.INK, 5)
	k.tube([Vector3(0, 0.5, -0.75), Vector3(0, 1.1, -0.25), Vector3(0, 0.45, 0.05), Vector3(0, 1.15, 0.55), Vector3(0, 0.5, 0.75)], [0.06], c, 6); k.tube([Vector3(-0.35, 1.3, 0.6), Vector3(0.35, 1.3, 0.6)], [0.05], Style.INK, 5); n.add_child(k.inst()); n.rotation.y = -PI / 2
	var z := randf_range(-20, 20); n.global_position = base + Vector3(44, 0, z); riders.append({n = n, hp = 3 if big else 1, s = randf_range(4.2, 6.0) + wave * 0.5 - (1.6 if big else 0.0), z = z, slow = 0.0}); Snd.at("bikebell", n.global_position, 4.0)

func _down(r: Dictionary) -> void: riders.erase(r); var n: Node3D = r.n; Fx.word(self, n.global_position + Vector3(0, 2, 0), ["FONDUED", "DNF", "LACTOSE!", "SOGGY"].pick_random(), Color("ffd84a"), 1.1); (n.get_child(0) as Actor).ko = true; var tw := n.create_tween(); tw.tween_property(n, "rotation:z", 1.4, 0.3); tw.tween_interval(0.8); tw.tween_callback(n.queue_free)

func _finish(w: bool) -> void:
	if over: return
	over = true; Snd.jingle("win" if w else "fail"); land.ui.banner("THE WALL HOLDS" if w else "THE WALL HAS BEEN LEANED ON", "Gladys is already drafting the thank-you fines." if w else "There are now eleven bicycles in the lobby."); await get_tree().create_timer(2.0 if not G.test else 0.05).timeout; done.emit(w)
