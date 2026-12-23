class_name Sea
extends Node3D
## The open map: sailing, weather, faction traffic, naval combat, flotsam, landfall.
var sky: SkyRig
var player: Ship
var ships: Array[Ship] = []
var cam := Camera3D.new()
var cyaw := 0.0
var cpitch := -0.32
var czoom := 24.0
var shake := 0.0
var ui: UI
var paused := false
var spawn_t := 2.0
var balls: Array = []
var floats: Array = []
var near := ""
var board_t: Ship
var cruise_shown := false
var isles := {}
var grace := 8.0
var kraken: Node3D
var qspawn := {}
var spy_t := 0.0
var event_t := 50.0
var marker: Node3D

func _ready() -> void:
	name = "Sea"; ui = G.main.ui
	sky = SkyRig.new(); add_child(sky); add_child(Ocean.new())
	sky.sun.directional_shadow_max_distance = 260.0
	for id: String in World.ISLANDS:
		var i := Island.make(id, false)
		add_child(i); i.position = World.pos3(id); isles[id] = i
		var l := Label3D.new()
		l.text = World.ISLANDS[id].name; l.font = Mats.title_font(); l.font_size = 200; l.pixel_size = 0.07; l.outline_size = 50; l.outline_modulate = Style.INK
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position = Vector3(0, 36 if id == "yacht" else 66, 0)
		i.add_child(l); i.set_meta("label", l)
	player = Ship.new(); player.is_player = true; player.setup("player", G.flag, self); add_child(player)
	cam.fov = 64; cam.far = 7000; add_child(cam)
	marker = Node3D.new()
	var k := MK.new()
	k.lathe([Vector2(0, -3), Vector2(2.4, 1.4), Vector2(0, 2.6)], Vector3(0, 22, 0), MK.glow(Color("ffd23c")), 4, Vector3.ZERO, Vector3.ONE, true)
	k.lathe([Vector2(4.6, 0), Vector2(5.0, 0.5), Vector2(4.6, 0.5)], Vector3(0, 0.6, 0), MK.glow(Color("ffd23c")), 24)
	marker.add_child(k.inst()); add_child(marker)
	Q.updated.connect(func(): if is_inside_tree() and not paused: sync_quests())
	enter()

## Called whenever the party puts to sea.
func enter() -> void:
	paused = false; grace = 7.0
	cruise_shown = G.flag_on("cruise_shown"); isles.cruise.visible = cruise_shown
	player.position = Vector3(G.sea_pos.x, 0, G.sea_pos.y); player.yaw = G.sea_yaw; player.spd = 3.0; player.sail_set = 0.5
	player.sinking = -1.0; player.rotation = Vector3.ZERO
	sync_ship()
	cyaw = player.yaw; cam.current = true
	sky.set_weather(G.weather, true); player.reset_physics_interpolation()
	Snd.music("sea"); sync_quests()

func sync_ship() -> void:
	player.hull = G.ship.hull; player.hull_max = G.ship.hull_max; player.guns = int(G.ship.guns); player.crew = int(G.ship.crew)
	player.max_spd = 12.5 + 1.7 * G.ship.sail; player.sails = 100.0; player.paint_flag(G.flag)

func safe() -> bool: return grace > 0.0 or paused

func _unhandled_input(e: InputEvent) -> void:
	if paused or ui.busy(): return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		cyaw -= e.relative.x * 0.0026 * G.sens
		cpitch = clampf(cpitch - e.relative.y * 0.002 * G.sens * (-1.0 if G.invert_y else 1.0), -1.1, 0.02)
	elif e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		czoom = clampf(czoom + (-3.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 3.0), 14.0, 60.0)
	if e.is_action_pressed("fwd"): player.sail_set = minf(1.0, player.sail_set + 0.5); Snd.sfx("sail")
	elif e.is_action_pressed("back"): player.sail_set = maxf(0.0, player.sail_set - 0.5); Snd.sfx("sail", 0.0, 0.8)
	elif e.is_action_pressed("attack") or e.is_action_pressed("jump"): broadside()
	elif e.is_action_pressed("ammo"):
		G.ship.ammo = (int(G.ship.ammo) + 1) % 3; Snd.sfx("select")
		ui.toast("Loaded: " + ["Bowling balls (hull)", "Extension cords (sails)", "Glitter (crew)"][int(G.ship.ammo)], "info")
	elif e.is_action_pressed("flag"): cycle_flag()
	elif e.is_action_pressed("board") and board_t: G.main.board(board_t)
	elif e.is_action_pressed("use") and near != "": G.main.land_menu(near)

func cycle_flag() -> void:
	var o := ["town", "pirate", "ninja"]
	var was := G.flag
	G.flag = o[(o.find(G.flag) + 1) % 3]
	player.paint_flag(G.flag); Snd.sfx("sail"); ui.toast("Now flying: " + G.FACTIONS[G.flag].name, "info")
	for s: Ship in ships:
		if s.team in ["pirate", "ninja"] and s.team in [was, G.flag] and s.p2().distance_to(player.p2()) < 95.0:
			G.suspect(s.team, 9.0); ui.toast("%s saw you change flags." % G.FACTIONS[s.team].short, "bad"); break
	G.changed.emit()

func broadside() -> void:
	var look := Vector2(-sin(cam.rotation.y), -cos(cam.rotation.y))
	var side := "l" if player.left().dot(look) > 0 else "r"
	var out := player.left() * (1.0 if side == "l" else -1.0)
	var at := Vector2.INF
	var best := 74.0
	for s: Ship in ships:
		if s.sinking >= 0.0: continue
		var d := s.p2() - player.p2()
		if d.length() < best and d.normalized().dot(out) > 0.6: best = d.length(); at = s.p2() + s.fwd() * s.spd * d.length() / 36.0
	if kraken and at == Vector2.INF:
		var kp := Vector2(kraken.position.x, kraken.position.z)
		if kp.distance_to(player.p2()) < 80 and (kp - player.p2()).normalized().dot(out) > 0.5: at = kp
	if player.fire(side, at): shake = maxf(shake, 0.4)
	else: Snd.sfx("error", -18.0)

func shot(from: Ship, p: Vector3, dir: Vector2, dist: float, ammo: int) -> void:
	Snd.at("cannon" if randf() < 0.5 else "cannon2", p, -3.0, randf_range(0.9, 1.15))
	Fx.puff(self, p + Vector3(dir.x, 0, dir.y) * 0.8, Color("fbf6ea"), 9, 1.1, 5.0, 0.8, 0.6)
	var m := MeshInstance3D.new()
	var s := SphereMesh.new(); s.radius = 0.32; s.height = 0.64
	s.material = Mats.flat([Color("20142e"), Color("ff8a3a"), Color("ff7af0")][ammo], true)
	m.mesh = s; add_child(m); m.global_position = p
	var hs := 36.0
	var t := maxf(dist / hs, 0.2)
	# aim to pass one metre above the water at the target
	balls.append({n = m, v = Vector3(dir.x * hs, 5.5 * t - (p.y - 1.0) / t, dir.y * hs), from = from, ammo = ammo, life = 3.0})

func _physics_process(dt: float) -> void:
	if paused: return
	for b: Dictionary in balls.duplicate():
		var n: MeshInstance3D = b.n
		b.v.y -= 11.0 * dt
		n.global_position += b.v * dt
		b.life -= dt
		var hit := _ball_hits(b, n.global_position)
		var p := n.global_position
		if hit or b.life < 0.0 or p.y < Ocean.height(p.x, p.z) - 0.2:
			if not hit: Snd.at("splash", p, -8.0, randf_range(0.8, 1.2)); Fx.puff(self, p, Color("e8fbff"), 9, 0.9, 6.0, 0.6, -6.0)
			n.queue_free(); balls.erase(b)

func _ball_hits(b: Dictionary, p: Vector3) -> bool:
	var from: Ship = b.from if is_instance_valid(b.from) else null
	for s: Ship in ships + ([player] as Array[Ship]):
		if not is_instance_valid(s) or s == from or s.sinking >= 0.0: continue
		var d := Vector2(p.x, p.z) - s.p2()
		if absf(d.dot(s.fwd())) > s.length * 0.55 or absf(d.dot(s.left())) > s.length * 0.24 or p.y > s.position.y + s.length * 0.5 or p.y < -1.0: continue
		s.damage(randf_range(5.5, 8.0), from, b.ammo)
		Snd.at("woodhit", p, 0.0, randf_range(0.85, 1.2))
		Fx.chunks(self, p, [Color("a8764a"), Color("fff3d6"), Color("ff7af0")][b.ammo], 9, 0.25, 7.0)
		Fx.puff(self, p, Color("ffcf7a"), 6, 0.9, 4.0, 0.4)
		return true
	if kraken and p.distance_to(kraken.position + Vector3(0, 4, 0)) < 9.0:
		var hp := float(kraken.get_meta("hp")) - 6.0
		kraken.set_meta("hp", hp)
		Fx.word(self, p, ["OW.", "RUDE.", "WE'RE TALKING ABOUT THIS LATER."].pick_random(), Color("ffb0c8"), 4.0)
		if hp <= 0.0: kraken_done("fight")
		return true
	return false

func _process(dt: float) -> void:
	if player == null: return
	var live := not paused and not ui.busy()
	player.steer = lerpf(player.steer, Input.get_axis("right", "left") if live else 0.0, minf(1.0, dt * 5.0))
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if r.length() > 0.2 and live: cyaw -= r.x * dt * 2.6; cpitch = clampf(cpitch - r.y * dt * 1.6, -1.1, 0.02)
	var b := Basis.from_euler(Vector3(cpitch, cyaw + PI, 0))
	var cp := player.get_global_transform_interpolated().origin + Vector3(0, 5.5, 0) + b.z * czoom
	cp.y = maxf(cp.y, Ocean.height(cp.x, cp.z) + 1.8)
	cam.position = cp; cam.rotation = Vector3(cpitch, cyaw + PI, 0)
	shake = maxf(0.0, shake - dt * 2.0)
	cam.h_offset = sin(Ocean.time * 60) * shake * 0.5; cam.v_offset = cos(Ocean.time * 71) * shake * 0.5
	Snd.ambience(sky.cur.rain, 0.6, clampf(sky.cur.wind * 0.6, 0, 1))
	if G.weather != get_meta("w", ""): set_meta("w", G.weather); sky.set_weather(G.weather)
	ships = ships.filter(func(s): return is_instance_valid(s) and s.sinking < 0.0)
	G.sea_pos = player.p2(); G.sea_yaw = player.yaw
	if paused: return
	grace -= dt
	_traffic(dt); _near(); _flotsam(dt); _spies(dt); _quest_tick(); _events(dt)
	if kraken: _kraken(dt)
	Snd.music("battle" if ships.any(func(s): return s.target == player and s.p2().distance_to(player.p2()) < 120.0) else "sea")
	for id: String in isles:
		var l: Label3D = isles[id].get_meta("label")
		var d: float = isles[id].position.distance_to(player.position)
		l.visible = d < 1500.0; l.scale = Vector3.ONE * clampf(d / 420.0, 0.45, 2.2)
		var o: String = G.islands[id].owner
		l.modulate = (G.FACTIONS[o].col as Color).lightened(0.45) if G.FACTIONS.has(o) else Color("fffaf0")
	var m := objective()
	marker.visible = m != Vector2.INF and m.distance_to(player.p2()) > 30.0
	if marker.visible: marker.position = Vector3(m.x, 0, m.y); marker.rotation.y += dt
	ui.hud_sea(self)

func _near() -> void:
	near = ""; board_t = null
	for id: String in World.ISLANDS:
		if id == "cruise" and not cruise_shown: continue
		var w: Dictionary = World.ISLANDS[id]
		if player.p2().distance_to(w.pos) < w.r + 48.0: near = id
	for s: Ship in ships:
		if s.p2().distance_to(player.p2()) > 17.0 + s.length * 0.3: continue
		if s.hull < s.hull_max * 0.5 or s.crew < 7 or s.sails < 45.0 or s.crew < player.crew - 4: board_t = s
	if board_t: ui.prompt("Board %s" % (board_t.cap if board_t.cap != "" else "them"), "F")
	elif near != "": ui.prompt("Land at " + World.ISLANDS[near].name)
	else: ui.prompt("")

func spawn(kind: String, team: String, p: Vector2, o := {}) -> Ship:
	var s := Ship.new()
	s.setup(kind, team, self)
	s.cap = o.get("cap", ""); s.qid = o.get("qid", ""); s.level = o.get("level", 1.0)
	add_child(s)
	s.position = Vector3(p.x, 0, p.y); s.yaw = randf() * TAU
	if o.has("hull"): s.hull = o.hull; s.hull_max = o.hull
	ships.append(s); s.reset_physics_interpolation()
	return s

func _open(p: Vector2) -> bool:
	for id: String in World.ISLANDS:
		if p.distance_to(World.ISLANDS[id].pos) < World.ISLANDS[id].r + 70.0: return false
	return p.length() < 2050.0

func _traffic(dt: float) -> void:
	spawn_t -= dt
	for s: Ship in ships:
		if s.cap == "" and s.p2().distance_to(player.p2()) > 900.0: s.queue_free(); ships.erase(s); break
	if spawn_t > 0.0: return
	spawn_t = randf_range(5.0, 11.0)
	if ships.filter(func(s): return s.cap == "").size() >= 7: return
	var p := player.p2() + Vector2.from_angle(randf() * TAU) * randf_range(260, 420)
	if not _open(p): return
	var war: bool = G.at_least("m08")
	var big: bool = war and randf() < 0.24
	var x := randf()
	if x < 0.34: spawn("pirate_big" if big else "pirate", "pirate", p)
	elif x < 0.68: spawn("ninja_big" if big else "ninja", "ninja", p)
	elif x < 0.9 or not G.at_least("m12"): spawn("merchant", "town", p)
	else: spawn("jolly", "jolly", p)
	if war and x < 0.68 and randf() < 0.35 and _open(p + Vector2(50, 30)):
		var t := "ninja" if x < 0.34 else "pirate"
		spawn(t, t, p + Vector2(50, 30))

func attacked(s: Ship) -> void: # false-flag diplomacy happens here
	var foe := "ninja" if s.team == "pirate" else "pirate"
	if G.flag == foe:
		G.like(s.team, -1); G.bump("framed_" + foe); G.stat("lies")
		ui.toast("They think %s did this." % G.FACTIONS[foe].short, "item")
		if randf() < 0.3: G.suspect(s.team, 5.0)
	elif G.flag == s.team: G.suspect(s.team, 25.0); G.like(s.team, -5); ui.toast("You opened fire under THEIR flag. Bold.", "bad")
	else: G.like(s.team, -4)

func ship_sunk(s: Ship, by: Ship) -> void:
	ships.erase(s)
	if by == null or not is_instance_valid(by) or not by.is_player: return
	G.stat("sunk")
	var foe := "ninja" if s.team == "pirate" else "pirate"
	match s.team:
		"pirate", "ninja":
			if G.flag == foe and randf() < 0.5: var i := _random_isle(s.team); if i != "": G.islands[i].garrison = maxi(0, int(G.islands[i].garrison) - 1)
			G.like(s.team, -3); G.like(foe, 4)
		"town": G.like("town", -6)
		"jolly": G.like("town", 3)
	for i in 2 + int(s.length / 6.0): drop(s.p2() + Vector2(randf_range(-9, 9), randf_range(-9, 9)))
	Q.event("sink", {foe = s.team, cap = s.cap if s.cap != "" else "-"})

func _random_isle(o: String) -> String:
	var l := G.islands.keys().filter(func(i): return G.islands[i].owner == o and World.ISLANDS[i].get("war", false))
	return l.pick_random() if l.size() > 0 else ""

func drop(p: Vector2, kind := "") -> void:
	var k := MK.new()
	if kind == "": kind = ["crate", "crate", "barrel", "crew"].pick_random()
	match kind:
		"crate": k.box(Vector3.ONE * 1.5, Vector3.ZERO, Color("b8824e"), Vector3(8, 20, 5), 0.08); k.box(Vector3(1.6, 0.2, 1.6), Vector3(0, 0.5, 0), Color("8a5a36"), Vector3(8, 20, 5))
		"barrel": k.lathe([Vector2(0.55, -0.9), Vector2(0.75, 0), Vector2(0.55, 0.9), Vector2(0, 0.9)], Vector3.ZERO, Color("d9483b"), 12, Vector3(80, 30, 0))
		"crew": k.ball(Vector3(0.9, 0.35, 0.9), Vector3.ZERO, Color("ff8a3a"), 14, 6); k.ball(Vector3.ONE * 0.5, Vector3(0, 0.5, 0), Color("e8b48c"), 10, 8)
		"bottle": k.lathe([Vector2(0.4, -0.8), Vector2(0.4, 0.3), Vector2(0.14, 0.7), Vector2(0.14, 1.1), Vector2(0, 1.1)], Vector3.ZERO, Color("6ad8a0"), 10, Vector3(50, 0, 20))
	k.lathe([Vector2(1.6, 0), Vector2(1.8, 0.1), Vector2(1.6, 0.1)], Vector3.ZERO, MK.glow(Color("ffd23c")), 16)
	var n := k.inst(); add_child(n); n.position = Vector3(p.x, 0, p.y)
	floats.append({n = n, k = kind, t = 150.0})

func _flotsam(dt: float) -> void:
	for f: Dictionary in floats.duplicate():
		f.t -= dt
		var n: Node3D = f.n
		n.position.y = Ocean.height(n.position.x, n.position.z) + 0.1; n.rotation.y += dt * 0.3
		if Vector2(n.position.x, n.position.z).distance_to(player.p2()) < 6.5: _collect(f.k); f.t = -1.0
		if f.t < 0.0: n.queue_free(); floats.erase(f)

func _collect(k: String) -> void:
	match k:
		"crate":
			if hold_used() < int(G.ship.hold):
				var g: String = G.GOODS.keys().pick_random()
				G.cargo[g] = int(G.cargo.get(g, 0)) + 1; ui.toast("Salvaged: " + G.GOODS[g].name, "item"); Snd.sfx("pickup")
			else: G.pay(12)
		"barrel": G.pay(randi_range(10, 28))
		"crew":
			if int(G.ship.crew) < int(G.ship.crew_max):
				G.ship.crew += 1; player.crew = int(G.ship.crew); Snd.sfx("pickup")
				ui.toast(["A swimmer joins your crew. No references.", "New crew member! He says he was 'just swimming'.", "Hired: one damp person."].pick_random(), "item")
			else: G.pay(8)
		"bottle": G.main.find_map()
	G.changed.emit()

static func hold_used() -> int:
	var n := 0
	for g in G.cargo.values(): n += int(g)
	return n

func _spies(dt: float) -> void:
	spy_t -= dt
	if spy_t > 0.0 or G.flag == "town": return
	spy_t = 7.0
	for s: Ship in ships:
		if s.team == G.flag and s.p2().distance_to(player.p2()) < 40.0 and G.rep[s.team] < 30 and randf() < 0.4:
			G.suspect(s.team, 4.0)
			Fx.word(self, s.global_position + Vector3(0, 9, 0), ["DO WE KNOW YOU?", "NICE FLAG.", "SECRET HANDSHAKE?"].pick_random(), Color("ffd23c"), 5.0, 1.6)
			if G.susp[s.team] >= 75.0: ui.toast("%s has worked it out. RUN." % G.FACTIONS[s.team].short, "bad")
			return

func _events(dt: float) -> void:
	event_t -= dt
	if event_t > 0.0: return
	event_t = randf_range(70, 130)
	var p := player.p2() + player.fwd() * 170.0 + Vector2.from_angle(randf() * TAU) * 40.0
	if not _open(p): return
	var x := randf()
	if x < 0.45 and G.maps_found.size() < QuestData.MAPS.size(): drop(p, "bottle"); ui.toast("Gravy spots a bottle bobbing ahead.", "info")
	elif x < 0.7:
		for i in 5: drop(p + Vector2(randf_range(-16, 16), randf_range(-16, 16)))
	else: G.post_news(Jokes.HEADLINES.pick_random())

func sync_quests() -> void:
	cruise_shown = G.flag_on("cruise_shown"); isles.cruise.visible = cruise_shown
	for id: String in Q.active:
		var s := Q.stage(id)
		if s.is_empty(): continue
		var key := "%s:%d" % [id, Q.active[id]]
		if s.t in ["board", "sink"] and s.has("cap"):
			if qspawn.has(key) and is_instance_valid(qspawn[key]) and qspawn[key].sinking < 0.0: continue
			var c: Vector2 = s.pos
			qspawn[key] = spawn(s.ship, s.foe, c, {cap = s.cap, qid = id, hull = s.get("hull", 120.0), level = 1.3})
			for i in int(s.get("escort", 0)): spawn(s.ship.trim_suffix("_big"), s.foe, c + Vector2(30 + i * 25, 25))
		if s.t == "kraken" and kraken == null: _make_kraken(s.pos)

func objective() -> Vector2:
	var s := Q.stage(Q.tracked)
	if s.is_empty(): return Vector2.INF
	if s.t in ["board", "sink"] and s.has("cap"):
		var q = qspawn.get("%s:%d" % [Q.tracked, Q.active[Q.tracked]])
		return q.p2() if q and is_instance_valid(q) else s.pos
	if s.has("pos"): return s.pos
	if s.has("isl"): return World.ISLANDS[s.isl].pos
	if s.t != "sink": return Vector2.INF
	var n: Ship = null
	for x: Ship in ships:
		if x.team == s.foe and (n == null or x.p2().distance_to(player.p2()) < n.p2().distance_to(player.p2())): n = x
	return n.p2() if n else Vector2.INF

func _quest_tick() -> void:
	for id: String in Q.active.keys():
		var s := Q.stage(id)
		if s.get("t", "") == "sail" and player.p2().distance_to(s.pos) < s.get("r", 60.0): Q.event("sail", {qid = id}); return

func _make_kraken(p: Vector2) -> void:
	kraken = Node3D.new(); kraken.set_meta("hp", 160.0); add_child(kraken); kraken.position = Vector3(p.x, 0, p.y)
	var k := MK.new()
	var c := Color("d8688a")
	k.ball(Vector3(7, 9, 7), Vector3(0, 3, 0), c, 20, 14)
	for x: float in [-1.0, 1.0]:
		k.ball(Vector3(1.9, 2.3, 1.2), Vector3(x * 2.8, 5.5, 5.4), Color.WHITE, 14, 9)
		k.ball(Vector3(0.8, 1.0, 0.5), Vector3(x * 2.6, 5.3, 6.5), Style.INK, 10, 7)
		var ring: Array = [] # reading glasses
		for i in 17: ring.append(Vector3(x * 2.8 + cos(TAU * i / 16) * 2.5, 5.5 + sin(TAU * i / 16) * 2.6, 6.8))
		k.tube(ring, [0.22], Color("ffd23c"), 6)
	k.tube([Vector3(-0.4, 5.6, 7.1), Vector3(0.4, 5.6, 7.1)], [0.2], Color("ffd23c"))
	kraken.add_child(k.inst())
	for i in 8:
		var t := MK.new()
		var pts: Array = []
		for q in 9:
			var f := q / 8.0
			pts.append(Vector3(sin(f * 3.0) * 1.8, -2 + f * 11.0, cos(f * 2.4) * 1.4 - 1.4))
		t.tube(pts, [1.3, 1.25, 1.1, 1.0, 0.85, 0.7, 0.5, 0.32, 0.1], c.darkened(0.06), 9)
		for q in 5: t.ball(Vector3.ONE * (0.36 - q * 0.04), (pts[q + 2] as Vector3) + Vector3(0, 0, 0.95 - q * 0.12), Color("ffd0dc"), 8, 5)
		var n := t.inst(); kraken.add_child(n)
		n.position = Vector3(cos(TAU * i / 8), 0, sin(TAU * i / 8)) * 14.0; n.set_meta("i", i); n.add_to_group("tent")

func _kraken(dt: float) -> void:
	kraken.position.y = Ocean.height(kraken.position.x, kraken.position.z) - 1.0
	var d := player.position - kraken.position
	kraken.rotation.y = lerp_angle(kraken.rotation.y, atan2(d.x, d.z), dt)
	for n: Node3D in get_tree().get_nodes_in_group("tent"):
		var i: int = n.get_meta("i")
		n.rotation = Vector3(sin(Ocean.time * 1.3 + i) * 0.3, i, cos(Ocean.time + i * 2.0) * 0.3)
	if d.length() < 60.0 and not kraken.has_meta("met"): kraken.set_meta("met", true); G.main.talk("kraken_meet")
	elif d.length() < 34.0 and kraken and G.flag_on("kraken_angry"):
		var cd := float(kraken.get_meta("cd", 2.0)) - dt
		if cd < 0.0: cd = 3.2; player.damage(9.0, null); Snd.sfx("splash", 2.0, 0.7); Fx.puff(self, player.global_position, Color("e8fbff"), 26, 2.0, 9.0, 0.9, -5.0); shake = 1.0
		kraken.set_meta("cd", cd)

func kraken_done(how: String) -> void:
	if kraken == null: return
	Fx.puff(self, kraken.position, Color("e8fbff"), 40, 3.0, 12.0, 1.4, -4.0)
	kraken.queue_free(); kraken = null; G.set_flag("kraken_" + how); Q.event("kraken")

func player_sunk() -> void:
	if paused: return
	paused = true; Snd.sfx("explode"); Snd.jingle("fail"); Fx.puff(self, player.global_position, Color("ffb04a"), 40, 3.0, 12.0)
	await ui.fade(1.0, 1.0)
	var fee := int(G.gold * 0.15)
	G.gold -= fee; G.ship.hull = G.ship.hull_max * 0.6; G.cargo.clear()
	G.sea_pos = Vector2(0, 215); G.sea_yaw = 0.0
	ui.banner("THE DEPRECIATING ASSET", "...has depreciated. Towed home for %d gold. The cargo now belongs to fish." % fee)
	for s: Ship in ships.duplicate():
		if s.cap == "": s.queue_free(); ships.erase(s)
	enter(); await ui.fade(0.0, 0.8)
