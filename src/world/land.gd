class_name Land
extends Node3D
## On-foot scene for one island: people, quests, brawls, sneaking, raids, digging, and the
## steady attrition of Lucky.
var id := ""
var mode := "visit"
var isl: Island
var sky: SkyRig
var player: Player
var followers: Array[Follower] = []
var npcs := {}
var foes: Array[Foe] = []
var inter: Array = [] # {pos|node, r, text, cb, key}
var spawned := {} # "quest:stage" -> Array of nodes
var frozen := false
var detect := 0.0
var cover := 1.0
var alarm_on := false
var tokens: Array = []
var lucky_state := "none" # none | with | dying | away
var lucky_t := 0.0
var lucky_at := Vector3.ZERO
var hazard_t := 95.0
var raid := {}
var cur: Dictionary = {}
var boat: Node3D
var race := {}
var ui: UI
var mini: Node = null

const SPOTS := {
	slope = [["chairlift", "lift", Vector3(3, 0, 5)], ["statue", "square", Vector3(-12, 0, 4)], ["vending", "school", Vector3(6, 0, 9)], ["cannon", "peak", Vector3(8, 0, 3)]],
	cove = [["cannon", "cave", Vector3(2, 0, 4)], ["crab", "beach", Vector3.ZERO], ["anvil", "tavern", Vector3(-5, 0, 6)]],
	quarterly = [["stapler", "server", Vector3(0, 0, 8)], ["vending", "tavern", Vector3(4, 0, 6)], ["piano", "hall", Vector3(6, 0, 9)]],
	replyall = [["anvil", "beach", Vector3.ZERO], ["coconut", "square", Vector3(6, 0, 2)]],
	luggage = [["piano", "east", Vector3.ZERO], ["vending", "square", Vector3(-7, 0, 4)]],
	skull = [["statue", "cave", Vector3(-10, 0, 14)], ["mascot", "square", Vector3(4, 0, 0)]],
	fort = [["cannon", "tavern", Vector3(-4, 0, 9)], ["shark", "beach", Vector3.ZERO]],
	retreat = [["toaster", "tavern", Vector3(-6, 0, 8)], ["geyser", "cave", Vector3.ZERO]],
	deduct = [["volcano", "peak", Vector3(0, 0, 16)], ["geyser", "east", Vector3.ZERO]],
	yacht = [["piano", "square", Vector3(-6, 0, 0)]],
	cruise = [["mascot", "square", Vector3(12, 0, 8)], ["shark", "stern", Vector3(4, 0, -4)]],
}

func setup(island: String, how := "visit") -> void:
	id = island; mode = how; ui = G.main.ui
	name = "Land"
	sky = SkyRig.new(); add_child(sky); add_child(Ocean.new())
	if id == "slope": sky.set_weather(G.weather, true)
	isl = Island.make(id, true); add_child(isl)
	player = Player.new()
	var start := isl.dock_at + isl.dock_dir * 16.0 + Vector3(0, 1.2, 0)
	if isl.is_deck: start = isl.dock_at + Vector3(-1.5, 0.8, 0)
	if G.has_meta("spawn"): start = isl.poi(G.get_meta("spawn")) + Vector3(0, 0.6, 7); G.remove_meta("spawn")
	player.spawn(self, start)
	player.yaw = atan2(isl.dock_dir.x, isl.dock_dir.z); player.rotation.y = player.yaw + PI
	G.hp = G.hp_max
	_moor()
	refresh_party()
	if mode == "raid": _start_raid()
	else:
		for who: String in Cast.P:
			var c: Dictionary = Cast.P[who]
			if c.get("isl", "") == id and _present(who): _npc(who, c.at)
		var fk: String = isl.def.folk
		var ow: String = G.islands[id].owner
		if fk != "none":
			for i in (9 if not isl.is_deck else 8):
				var c := isl.poi("square") + Vector3(randf_range(-22, 22), 0, randf_range(-22, 22))
				if isl.is_deck: c = Vector3(randf_range(-0.7, 0.7) * isl.def.deck.x, isl.def.deck_h, randf_range(-0.4, 0.7) * isl.def.deck.y)
				if not isl.free_spot(Vector2(c.x, c.z), -1.0) or isl.ground(c.x, c.z) < 1.4: continue
				c.y = isl.ground(c.x, c.z)
				var kind := fk if fk != "luggage" else "town"
				if ow in ["pirate", "ninja"] and i % 3 == 0: kind = ow
				var n := Npc.make("", self, c, randf() * TAU, kind, i + hash(id) % 50)
				if fk == "luggage" and kind == "town": n.folk = "luggage"
				inter.append({node = n, r = 2.2, text = "Chat", cb = _folk_chat.bind(n), key = "folk"})
	_static_spots()
	Q.updated.connect(sync_quests); G.changed.connect(_marks)
	sync_quests()
	_tune()
	if not isl.is_deck and sky: sky.thunder.connect(_on_bolt)

func _exit_tree() -> void:
	if Q.updated.is_connected(sync_quests): Q.updated.disconnect(sync_quests)
	if G.changed.is_connected(_marks): G.changed.disconnect(_marks)

func _present(who: String) -> bool:
	match who:
		"watts": return true
		"parker": return G.at_least("m03")
		"crumb": return G.at_least("m02")
		"skip": return false
	return true

func _tune() -> void:
	var o: String = G.islands[id].owner
	Snd.music({slope = "town", retreat = "weird", deduct = "weird", yacht = "rhythm", cruise = "boss", quarterly = "ninja", cove = "pirate"}.get(id, {pirate = "pirate", ninja = "ninja", town = "town"}.get(o, "town")))

func _npc(who: String, at: String) -> Npc:
	var p := _stand(at)
	var hub := isl.poi("square"); var yaw := atan2(hub.x - p.x, hub.z - p.z)
	var n := Npc.make(who, self, p, yaw); npcs[who] = n
	inter.append({node = n, r = 3.0, text = "Talk to " + Cast.nm(who).get_slice(",", 0), cb = talk_to.bind(who), key = "npc"})
	n.refresh()
	return n

## A clear standing place by a point of interest (in front of buildings, not inside them).
func _stand(at: String) -> Vector3:
	var p := isl.poi(at)
	if at == "dock" and not isl.is_deck: return isl.dock_at + Vector3(-isl.dock_dir.z, 0, isl.dock_dir.x) * 1.4 + Vector3(0, 0.25, 0)
	if at == "hall":
		for b: Array in isl.def.b:
			if absf(b[1]) < 9 and absf(b[2] - p.z) < 26 and b[0] in ["hall", "office", "keep", "claims", "casefort", "yurt", "cabin"]:
				var dz: float = {hall = 9.0, office = 9.5, keep = 12.0, claims = 8.0, casefort = 8.0, yurt = 9.5, cabin = 14.0 if id == "yacht" else 21.0}[b[0]]
				p = Vector3(b[1] + 1.5, 0, b[2] + dz)
	for r in range(0, 14):
		for a in 8:
			var q := p + Vector3(cos(a * PI / 4), 0, sin(a * PI / 4)) * r * 0.9
			if _clear(q): q.y = isl.ground(q.x, q.z); return q
	p.y = isl.ground(p.x, p.z); return p

func _clear(q: Vector3) -> bool:
	if isl.ground(q.x, q.z) < 1.3: return false
	var s := PhysicsShapeQueryParameters3D.new(); var sp := SphereShape3D.new(); sp.radius = 0.7; s.shape = sp
	s.transform = Transform3D(Basis(), Vector3(q.x, isl.ground(q.x, q.z) + 1.3, q.z)); s.collision_mask = 1
	if is_inside_tree() and get_world_3d(): return get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty()
	return true

func _moor() -> void:
	boat = ShipModel.build("player"); add_child(boat)
	var s := Vector3(-isl.dock_dir.z, 0, isl.dock_dir.x)
	if isl.is_deck: boat.position = Vector3(isl.def.deck.x + 6.0, 0, isl.dock_at.z)
	else: boat.position = isl.pier_end - isl.dock_dir * 5.0 + s * 5.6
	boat.rotation.y = atan2(-isl.dock_dir.x, -isl.dock_dir.z) if not isl.is_deck else 0.0
	var ex := isl.pier_end - isl.dock_dir * 3.5 if not isl.is_deck else isl.dock_at
	inter.append({pos = ex, r = 3.2, text = "Set sail", cb = _depart, key = "sail"})

func _static_spots() -> void:
	if mode == "raid": return
	var p := isl.dock_at - isl.dock_dir * 5.0 + Vector3(-isl.dock_dir.z, 0, isl.dock_dir.x) * -3.6
	if isl.is_deck or id == "deduct": return
	p.y = isl.ground(p.x, p.z)
	var k := MK.new()
	k.box(Vector3(0.2, 2.4, 0.2), Vector3(-1.1, 1.2, 0), Color("5a3a2a")); k.box(Vector3(0.2, 2.4, 0.2), Vector3(1.1, 1.2, 0), Color("5a3a2a")); k.box(Vector3(2.6, 1.4, 0.16), Vector3(0, 1.7, 0), Color("a8764a"), Vector3.ZERO, 0.04)
	for i in 6: k.box(Vector3(0.5, 0.36, 0.03), Vector3(-0.8 + (i % 3) * 0.8, 1.98 - (i / 3) * 0.55, 0.1), Color("fffaf0"), Vector3(0, 0, i * 7 % 11 - 5))
	var b := k.inst(); add_child(b); b.global_position = p; b.rotation.y = atan2(isl.dock_dir.x, isl.dock_dir.z) + PI
	inter.append({pos = p, r = 3.0, text = "Harbour services", cb = func(): ui.open_port(id), key = "port"})

func refresh_party() -> void:
	for f in followers: if is_instance_valid(f): f.queue_free()
	followers.clear()
	var i := 0
	for who: String in G.party:
		if who == "moss": continue
		if who == "lucky": lucky_state = "with" if not G.lucky_gone else "gone"; if G.lucky_gone: continue
		_add_follower(who, player.global_position - Vector3(sin(player.rotation.y), 0, cos(player.rotation.y)) * (1.5 + i) + Vector3(0, 0.2, 0), i); i += 1

func _add_follower(who: String, p: Vector3, i: int) -> Follower:
	var f := Follower.new(); f.spawn(who, self, p, i); followers.append(f); return f

func follower(who: String) -> Follower:
	for f in followers: if is_instance_valid(f) and f.id == who: return f
	return null

## Height of whatever is underfoot, piers and decks included.
func _floor(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.0, 0), p - Vector3(0, 8.0, 0), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return h.position.y if h else maxf(isl.ground(p.x, p.z), 0.0)

func behind_camera(d: float) -> Vector3:
	var b := -player.aim()
	for k in [1.0, 0.7, 0.4, 0.2]:
		var q: Vector3 = player.global_position + b * d * k
		if _clear(q): return Vector3(q.x, isl.ground(q.x, q.z) + 0.2, q.z)
	return player.global_position + Vector3(0, 0.4, 0)

# ---------------------------------------------------------------- frame
func _process(dt: float) -> void:
	if player == null: return
	if boat: boat.position.y = Ocean.height(boat.position.x, boat.position.z) * 0.6; boat.rotation.z = sin(Ocean.time * 1.1) * 0.03
	var near_sea := clampf(player.global_position.distance_to(Vector3.ZERO) / isl.R, 0.2, 1.0)
	Snd.ambience(sky.cur.rain, 0.35 * near_sea, sky.cur.wind * 0.35)
	if G.weather != get_meta("w", ""): set_meta("w", G.weather); sky.set_weather("snow" if _snowy() else G.weather)
	if id == "slope" and Engine.get_process_frames() % 60 == 0: sky.set_weather("snow" if _snowy() else G.weather)
	_prompt()
	if not frozen: _lucky(dt); _raid_tick(dt); _race_tick(dt); _pickups()
	if not alarm_on: detect = maxf(0.0, detect - dt * 0.28)
	ui.hud_land(self)

func _snowy() -> bool: return id == "slope" and player.global_position.y > 20.0

func _ipos(d: Dictionary) -> Vector3: return (d.node as Node3D).global_position if d.has("node") else d.pos

func _prompt() -> void:
	cur = {}
	if frozen or player.dead or player.sled or ui.busy(): ui.prompt(""); return
	var best := 99.0
	for d: Dictionary in inter:
		if d.has("node") and not is_instance_valid(d.node): continue
		var l := _ipos(d).distance_to(player.global_position)
		var pr := l + (1.4 if d.key == "folk" else 0.0) - (1.5 if d.key == "quest" else 0.0)
		if l < d.r and pr < best and (player.in_combat <= 0.0 or d.get("fight", false)): best = pr; cur = d
	if cur.is_empty() and _map_here() != "" and player.is_on_floor() and player.in_combat <= 0.0 and player.global_position.y > 1.0: cur = {pos = player.global_position, r = 1, text = "Dig here", cb = _dig, key = "dig"}
	ui.prompt(cur.text if not cur.is_empty() else "")

func near_prompt_only() -> bool: return false

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("use") and not cur.is_empty() and not frozen and not ui.busy():
		get_viewport().set_input_as_handled(); Snd.sfx("select"); (cur.cb as Callable).call()

func freeze(v: bool) -> void:
	frozen = v; player.control = not v
	if not v: player.focus = null

func hitstop() -> void:
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.045, true, false, true).timeout
	Engine.time_scale = 1.0

func bubble(on: Node3D, t: String, y: float, secs: float) -> Label3D:
	var l := Label3D.new(); l.text = t; l.font = Style.bold(); l.font_size = 50; l.pixel_size = 0.0052; l.outline_size = 18; l.outline_modulate = Style.INK; l.modulate = Color("fffaf0"); l.width = 560; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.render_priority = 8; l.outline_render_priority = 7; l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	on.add_child(l); l.position.y = y; get_tree().create_timer(secs).timeout.connect(func(): if is_instance_valid(l): l.queue_free()); return l

# ---------------------------------------------------------------- talking
func talk_to(who: String) -> void:
	var n: Npc = npcs.get(who)
	var node := ""; var qid := ""
	for q: Array in Q.here(id):
		if q[1].t == "talk" and q[1].who == who: 
			if qid == "" or q[0] == Q.tracked or (Q.def(q[0]).get("main", false) and qid != Q.tracked): qid = q[0]; node = q[1].node
	if node == "":
		var of := Q.offers(who)
		if of != "": node = Q.def(of).offer
	if node == "": node = "idle_" + who
	if not Dlg.has(node): if n: bubble(n, Jokes.BARK.town.pick_random(), n.actor.h + 0.4, 3.0); return
	if n and n.global_position.distance_to(player.global_position) < 9.0: player.focus = n
	if n: player.face(n.global_position)
	await G.main.talk(node)
	if qid != "": Q.event("talk", {who = who, qid = qid})
	for x: Npc in npcs.values(): x.refresh()

func _folk_chat(n: Npc) -> void:
	n.bark_cd = 12.0; var pool: Array = Jokes.BARK.get(n.folk, Jokes.BARK.none)
	bubble(n, pool.pick_random(), n.actor.h + 0.4, 4.0); n.actor.say(1.6); n.wait = 3.0; n.rotation.y = atan2(player.global_position.x - n.global_position.x, player.global_position.z - n.global_position.z); Snd.voice(["stubs", "judge", "ethel", "norm", "gladys"].pick_random(), "some words here")

func _depart() -> void:
	if not G.flag_on("can_sail"): G.main.talk("cant_sail"); return
	G.main.go_sea()

## Someone who joins mid-visit walks over from where they were standing.
func _sync_party() -> void:
	for who: String in G.party:
		if who == "moss" or follower(who) or (who == "lucky" and (lucky_state != "none" or G.lucky_gone)): continue
		if who == "lucky": lucky_state = "with"; lucky_t = 0.0
		var n: Npc = npcs.get(who); _add_follower(who, n.global_position + Vector3(0, 0.1, 0) if n and is_instance_valid(n) else behind_camera(6.0), followers.size())

func _marks() -> void:
	_sync_party()
	for x: Npc in npcs.values(): if is_instance_valid(x): x.refresh()

# ---------------------------------------------------------------- quests
func sync_quests() -> void:
	if mode == "raid" or not is_inside_tree(): return
	var live := {}
	for q: Array in Q.here(id):
		var key := "%s:%d" % [q[0], Q.active[q[0]]]
		live[key] = true
		if not spawned.has(key): spawned[key] = []; _spawn_stage(q[0], q[1], spawned[key])
	for key: String in spawned.keys():
		if live.has(key): continue
		for n in spawned[key]:
			if n is Dictionary: inter.erase(n)
			elif is_instance_valid(n) and not (n is Foe and n.dead):
				if n is Npc: npcs.erase(n.id); inter = inter.filter(func(d): return d.get("node") != n)
				if n is Foe: foes.erase(n)
				n.queue_free()
		spawned.erase(key)
	_marks()

func _beacon(p: Vector3, col := Color("ffd23c")) -> Node3D:
	var k := MK.new(); k.lathe([Vector2(0.9, 0), Vector2(1.0, 0.12), Vector2(0.86, 0.12)], Vector3(0, 0.1, 0), MK.glow(col), 20)
	k.lathe([Vector2(0, -0.5), Vector2(0.42, 0.25), Vector2(0, 0.45)], Vector3(0, 2.6, 0), MK.glow(col), 4, Vector3.ZERO, Vector3.ONE, true)
	var b := k.inst(); b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(b); b.global_position = p
	var tw := b.create_tween().set_loops(); tw.tween_property(b, "rotation:y", TAU, 3.0).from(0.0)
	return b

func _spawn_stage(qid: String, s: Dictionary, out: Array) -> void:
	var at := _stand(s.get("at", "square")) + s.get("off", Vector3.ZERO) as Vector3
	if not isl.is_deck: at.y = isl.ground(at.x, at.z)
	match s.t:
		"talk":
			if not npcs.has(s.who): out.append(_npc(s.who, s.get("at", "square")))
		"reach": var b := _beacon(at); b.set_meta("reach", [qid, float(s.get("r", 3.0))]); b.add_to_group("reach"); out.append(b)
		"use", "mini":
			out.append(_beacon(at, Color("5ad8ff")))
			var d := {pos = at, r = 3.2, text = s.get("prompt", "Investigate"), key = "quest", cb = _use.bind(qid, s)}
			inter.append(d); out.append(d)
		"collect":
			var r := RandomNumberGenerator.new(); r.seed = hash(qid + id); var n := 0; var tries := 0
			var want: int = int(s.get("n", 1)) - Q.count(qid)
			while n < want and tries < 600:
				tries += 1
				var p := Vector2(at.x, at.z) + Vector2.from_angle(r.randf() * TAU) * r.randf_range(3.0, s.get("spread", 60.0))
				var y := isl.ground(p.x, p.y)
				if y < 1.0 or y > 26.0 or not isl.free_spot(p, 0.0): continue
				var it := _item(s.item, Vector3(p.x, y, p.y)); it.set_meta("item", [qid, s.item]); it.add_to_group("qitem"); out.append(it); n += 1
		"fight":
			out.append(_beacon(at, Color("ff5a4a")))
			for i in int(s.count): out.append(_foe(s.foe, at + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / s.count) * 3.5, {qid = qid, team = s.foe}))
			for i in int(s.get("vs_n", 0)): out.append(_foe(s.vs, at + Vector3(9, 0, 0) + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / s.vs_n) * 3.0, {qid = "", team = s.vs}))
			if s.has("boss"): out.append(_foe(s.foe, at, {qid = qid, team = s.foe, boss = true, who = s.boss, hp = s.get("hp", 260.0)}))
		"stealth":
			alarm_on = false; detect = 0.0; cover = 0.55 if G.has({pirate = "badge_union", ninja = "badge_corp"}.get(s.foe, "")) else 1.0
			out.append(_beacon(at, Color("5ad8ff")))
			for i in int(s.count):
				var a: float = TAU * i / s.count; var c := at + Vector3(cos(a), 0, sin(a)) * (5.0 + 5.0 * (i % 3))
				var f := _foe(s.foe, c, {qid = "", team = s.foe, guard = true})
				if i % 2 == 0: f.patrol = [f.global_position, _dry(at + Vector3(cos(a + 1.5), 0, sin(a + 1.5)) * (7.0 + i % 3)), _dry(at + Vector3(cos(a + 2.6), 0, sin(a + 2.6)) * 9.0)]
				out.append(f)
			var d := {pos = at, r = 2.6, text = s.get("prompt", "Take it"), key = "quest", fight = true, cb = _use.bind(qid, s)}
			inter.append(d); out.append(d); ui.tip("Stay out of the yellow cones. If they spot you, fight or run.")

func _dry(p: Vector3) -> Vector3: return Vector3(p.x, maxf(isl.ground(p.x, p.z), 1.0), p.z)

func _use(qid: String, s: Dictionary) -> void:
	if s.t == "mini":
		if s.has("node"): await G.main.talk(s.node)
		var ok: bool = await run_mini(s.game, s)
		if ok: Q.event("mini", {game = s.game, qid = qid})
		else: # after two defeats there is always a way past
			var k := "lost_%s_%d" % [qid, Q.active.get(qid, 0)]; G.bump(k); ui.toast("Try again whenever your dignity recovers.", "bad")
			if G.num(k) >= 2 and "barb" in G.party and not G.test:
				if await ui.choice("BARB HAS AN IDEA", "\"I know the referee. I AM the referee. Sixty dollars and history will say you won.\"", ["Pay Barb (up to $60)", "No. I want to earn it."]) == 0: G.pay(-mini(60, G.gold)); Q.event("mini", {game = s.game, qid = qid})
		return
	if s.has("node"): await G.main.talk(s.node)
	Snd.sfx("pickup"); Q.event(s.t, {qid = qid})

func run_mini(game: String, s := {}) -> bool:
	match game:
		"siege":
			var g := Siege.new(); mini = g; add_child(g); var r: bool = await g.play(self, int(s.get("waves", 3))); g.queue_free(); mini = null; player.cam.current = true; _tune(); return r
		"rhythm": freeze(true); var r: bool = await G.main.rhythm(s); freeze(false); _tune(); return r
		"duel": freeze(true); var r: bool = await G.main.duel(s); freeze(false); _tune(); return r
		"race": return await _race(s)
	return true

func _item(k: String, p: Vector3) -> Node3D:
	var m := MK.new(); var r := RandomNumberGenerator.new(); r.randomize()
	match k:
		"suitcase": Buildings._case(m, Vector3(0, 0.5, 0), r)
		"parrot": m.ball(Vector3(0.2, 0.28, 0.2), Vector3(0, 0.5, 0), Color.from_hsv(r.randf(), 0.8, 0.95)); m.cone(0.09, 0.2, Vector3(0, 0.55, 0.18), Color("ffd23c"), 6, Vector3(100, 0, 0)); m.box(Vector3(0.14, 0.03, 0.4), Vector3(0, 0.35, -0.3), Color.from_hsv(r.randf(), 0.8, 0.95), Vector3(20, 0, 0))
		"kevin": Buildings.bush(m, r); m.sway = 0; m.ball(Vector3(0.12, 0.15, 0.06), Vector3(-0.16, 0.9, 0.95), Color.WHITE); m.ball(Vector3(0.12, 0.15, 0.06), Vector3(0.16, 0.9, 0.95), Color.WHITE); m.ball(Vector3.ONE * 0.06, Vector3(-0.16, 0.9, 1.01), Style.INK); m.ball(Vector3.ONE * 0.06, Vector3(0.16, 0.9, 1.01), Style.INK)
		"crystal": m.lathe([Vector2(0.2, 0), Vector2(0.24, 0.5), Vector2(0, 0.9)], Vector3.ZERO, MK.glow(Color("d8a0ff")), 5, Vector3(0, 0, 14), Vector3.ONE, true)
		"parsley": m.box(Vector3(0.5, 0.6, 0.2), Vector3(0, 0.4, 0), Color("e8f4e8"), Vector3.ZERO, 0.05); m.ball(Vector3(0.2, 0.2, 0.11), Vector3(0, 0.35, 0.05), Color("5aa84a"), 8, 6)
		"snowpart": m.cyl(0.3, 0.3, 0.16, Vector3(0, 0.4, 0), Color("3a8ad8"), 8, Vector3(70, 0, 0)); m.cyl(0.14, 0.14, 0.18, Vector3(0, 0.4, 0), Color.WHITE, 8, Vector3(70, 0, 0))
		_: m.box(Vector3(0.45, 0.6, 0.04), Vector3(0, 0.5, 0), Color("fffaf0"), Vector3(-8, 20, 0), 0.01); m.box(Vector3(0.3, 0.05, 0.05), Vector3(0, 0.62, 0), Style.RED, Vector3(-8, 20, 0)); m.box(Vector3(0.3, 0.04, 0.05), Vector3(0, 0.5, 0), Color("8a90a8"), Vector3(-8, 20, 0))
	m.lathe([Vector2(0.55, 0.06), Vector2(0.62, 0.1), Vector2(0.52, 0.1)], Vector3.ZERO, MK.glow(Color("ffd23c")), 16)
	var i := m.inst(); add_child(i); i.global_position = p; return i

func _pickups() -> void:
	for n: Node3D in get_tree().get_nodes_in_group("qitem"):
		if n.global_position.distance_to(player.global_position) < 1.9:
			var a: Array = n.get_meta("item"); n.remove_from_group("qitem"); Fx.puff(self, n.global_position + Vector3(0, 0.5, 0), Color("ffe88a"), 9, 0.4, 3.0); n.queue_free()
			G.give(a[1]); Q.event("collect", {qid = a[0]}); return
	for n: Node3D in get_tree().get_nodes_in_group("reach"):
		var a: Array = n.get_meta("reach")
		if n.global_position.distance_to(player.global_position) < a[1]: n.remove_from_group("reach"); Q.event("reach", {qid = a[0]}); return

# ---------------------------------------------------------------- fighting
func _foe(kind: String, p: Vector3, o := {}) -> Foe:
	var f := Foe.new(); foes.append(f); f.spawn(kind, self, _dry(p) + Vector3(0, 0.3, 0), o); return f

func take_token(f: Foe) -> bool:
	tokens = tokens.filter(func(x): return is_instance_valid(x) and not x.dead and x.target == f.target)
	if f in tokens: return true
	if tokens.size() < (2 if G.easy else 3): tokens.append(f); return true
	return false
func free_token(f: Foe) -> void: tokens.erase(f)

func foe_down(f: Foe) -> void:
	foes.erase(f); tokens.erase(f)
	if f.qid != "":
		var left := foes.filter(func(x): return x.qid == f.qid and not x.dead).size()
		if left == 0: get_tree().create_timer(0.8).timeout.connect(func(): Q.event("fight", {qid = f.qid}))
	if randf() < 0.4: G.gold += randi_range(2, 7); Snd.sfx("coin", -8.0); G.changed.emit()
	if randf() < 0.16: G.heal(12.0); Fx.word(self, f.global_position + Vector3(0, 1, 0), "SNACK", Color("7af07a"), 0.7)

func alarm(by: Foe) -> void:
	if alarm_on: return
	alarm_on = true; detect = 1.0; Snd.sfx("whistleblow"); Fx.word(self, by.global_position + Vector3(0, 2.4, 0), "HEY! THAT'S A CHILD!", Color("ff5a4a"), 1.0)
	if by.team in ["pirate", "ninja"]: G.suspect(by.team, 12.0)
	for f: Foe in foes: if f.guard: f.alarmed = true; f.target = player; if f.cone: f.cone.visible = false

func throw_note(f: Foe, t: Node3D) -> void:
	var k := MK.new()
	if f.kind == "ninja": k.box(Vector3(0.42, 0.42, 0.03), Vector3.ZERO, Color("ffe95a")); k.box(Vector3(0.26, 0.04, 0.05), Vector3(0, 0.06, 0), Style.INK)
	elif f.kind == "jolly": k.ball(Vector3.ONE * 0.28, Vector3.ZERO, Color("ff7ab8")); k.ball(Vector3.ONE * 0.2, Vector3(0, 0.1, 0.12), Color.WHITE)
	else: k.ball(Vector3.ONE * 0.2, Vector3.ZERO, Color("a0f0c0"))
	var m := k.inst(); add_child(m); m.global_position = f.global_position + Vector3(0, 1.3, 0); Snd.at("throw", m.global_position)
	var aim := t.global_position + Vector3(0, 0.9, 0); var dir := (aim - m.global_position).normalized(); var tw := m.create_tween()
	tw.tween_method(func(q: float):
		m.global_position += dir * 15.0 * get_process_delta_time(); m.rotation.z += 0.4; m.rotation.y += 0.2
		if is_instance_valid(t) and m.visible and m.global_position.distance_to(t.global_position + Vector3(0, 0.9, 0)) < 0.8:
			m.visible = false; if t.has_method("hurt"): t.hurt(6.0, dir * 3.0, f); Fx.puff(self, m.global_position, Color("ffe95a"), 6, 0.3), 0.0, 1.0, 1.4)
	tw.tween_callback(m.queue_free)

func telegraph(p: Vector3, r: float, t: float) -> void:
	var mi := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = r; c.bottom_radius = r; c.height = 0.05; c.material = Mats.flat(Color(1, 0.2, 0.1, 0.35), true); mi.mesh = c; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); mi.global_position = p + Vector3(0, 0.25, 0); mi.scale = Vector3(0.1, 1, 0.1)
	var tw := mi.create_tween(); tw.tween_property(mi, "scale", Vector3.ONE, t); tw.tween_callback(mi.queue_free)

func knocked_out() -> void:
	G.bump("ko_row"); player.dead = true; player.actor.ko = true; frozen = true; Snd.jingle("fail"); if mini: return
	var fee := int(G.gold * 0.1); G.gold -= fee
	await get_tree().create_timer(1.6).timeout
	await ui.fade(1.0, 0.5)
	ui.banner("KNOCKED OUT", ["Gravy billed you %d gold for the witness statement." % fee, "Your lawyer (also you) advises rest. Fee: %d gold." % fee, "The ground has filed a counterclaim. Settled for %d gold." % fee].pick_random())
	player.dead = false; player.actor.ko = false; G.hp = G.hp_max; alarm_on = false; detect = 0.0
	player.global_position = isl.dock_at + Vector3(0, 1.0, 0) - isl.dock_dir * 2.0; player.velocity = Vector3.ZERO; player.reset_physics_interpolation()
	for f in followers: if is_instance_valid(f): f._catch_up()
	if mode == "raid": await ui.fade(0.0, 0.5); freeze(false); raid.clear(); G.main.go_sea(); return
	for key: String in spawned.keys(): # reset quest brawls in progress
		var qid := key.get_slice(":", 0); var s := Q.stage(qid)
		if s.get("t", "") in ["fight", "stealth"]:
			for n in spawned[key]:
				if n is Dictionary: inter.erase(n)
				elif is_instance_valid(n):
					if n is Foe: foes.erase(n)
					n.queue_free()
			spawned.erase(key)
	sync_quests(); await ui.fade(0.0, 0.5); freeze(false)

# ---------------------------------------------------------------- Lucky
func _lucky(dt: float) -> void:
	if "lucky" not in G.party or G.lucky_gone: return
	lucky_t += dt
	match lucky_state:
		"away": # slip back in, off camera, without a word about it
			if lucky_t > 7.0 and player.global_position.distance_to(lucky_at) > 9.0 and player.actor.speed > 1.0:
				_add_follower("lucky", behind_camera(9.0), 2); lucky_state = "with"; lucky_t = 0.0
		"with":
			var l := follower("lucky")
			if l == null or player.in_combat > 0.0 or l.mission != Vector3.INF: return
			for s: Array in SPOTS.get(id, []):
				var key := "spot_%s_%s" % [id, s[0]]
				if G.flag_on(key): continue
				var p := isl.poi(s[1]) + s[2] as Vector3
				if Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length() < 7.5: G.flags[key] = true; kill_lucky(s[0]); return
			if player.actor.speed > 1.0: hazard_t -= dt
			if hazard_t < 0.0 and mode != "raid": hazard_t = randf_range(150, 260); kill_lucky(["coconut", "piano", "anvil", "crab", "vending"].pick_random())

func _on_bolt() -> void:
	if lucky_state == "with" and not frozen and player.in_combat <= 0.0 and randf() < 0.35 and not ui.busy(): kill_lucky("lightning")

func kill_lucky(cause: String) -> void:
	var l := follower("lucky")
	if l == null or lucky_state != "with" or frozen: return
	lucky_state = "dying"; freeze(true); player.focus = l; player.actor.mood = "normal"
	var q: Array = Jokes.DEATHS[cause]
	if l.global_position.distance_to(player.global_position) < 2.4: l.global_position = player.global_position + player.aim() * 3.4; l.global_position.y = _floor(l.global_position) + 0.1; l.reset_physics_interpolation()
	l.dead = true; l.face(player.global_position); player.face(l.global_position)
	l.bark(q[1], 2.0); await get_tree().create_timer(1.5).timeout
	if not is_instance_valid(l): freeze(false); return
	var p := l.global_position
	match cause:
		"coconut", "piano", "anvil", "chairlift", "stapler":
			var h := _hazard(cause); h.global_position = p + Vector3(0, 16, 0); Snd.sfx("fall")
			var tw := h.create_tween(); tw.tween_property(h, "global_position", p + Vector3(0, 0.35, 0), 0.62).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); await tw.finished
			_squash(l); Snd.sfx("piano" if cause == "piano" else "bonk", 2.0); get_tree().create_timer(5.0).timeout.connect(func(): if is_instance_valid(h): Fx.puff(self, h.global_position, Color.WHITE, 10); h.queue_free())
		"vending", "statue":
			var h := _hazard(cause); h.global_position = p + Vector3(0, 0, -1.7).rotated(Vector3.UP, player.yaw); h.rotation.y = player.yaw
			var tw := h.create_tween(); tw.tween_property(h, "rotation:x", 0.25, 0.25); tw.tween_property(h, "rotation:x", -0.1, 0.2); tw.tween_property(h, "rotation:x", PI * 0.5, 0.35).set_ease(Tween.EASE_IN); await tw.finished
			_squash(l); Snd.sfx("explode", -4.0, 1.5); get_tree().create_timer(5.0).timeout.connect(func(): if is_instance_valid(h): Fx.puff(self, h.global_position, Color.WHITE, 10); h.queue_free())
		"lightning", "toaster": sky.flash = 1.0; Snd.sfx("zap", 3.0); l.actor.flash(); l.actor.set_tint(Color(0.15, 0.13, 0.18)); Fx.puff(self, p + Vector3(0, 1, 0), Color("4a4454"), 14, 0.8); l.actor.ko = true
		"crab": Snd.sfx("bonk", 0.0, 1.8); Fx.word(self, p + Vector3(0, 1.4, 0), "snip.", Color("ff6a4a"), 0.8); await get_tree().create_timer(0.6).timeout; l.actor.ko = true
		"mascot": Fx.word(self, p + Vector3(0, 1.6, 0), "SQUEEEEZE", Color("ff7ab8"), 1.3); Snd.sfx("boing"); var tw := l.actor.create_tween(); tw.tween_property(l.actor, "scale", Vector3(0.35, 1.5, 0.35), 0.7); await tw.finished; Snd.sfx("splat"); l.actor.ko = true
		"shark": Snd.sfx("splash", 2.0); Fx.puff(self, p, Color("bff0ff"), 24, 1.2, 7.0); Fx.word(self, p + Vector3(0, 1.6, 0), "CHOMP", Color("8ad0ff"), 1.4); l.visible = false
		_: Snd.sfx("explode"); Fx.puff(self, p + Vector3(0, 0.6, 0), Color("ffb04a"), 26, 1.5, 8.0); Fx.chunks(self, p, Color("22b5a6"), 14); var tw := l.actor.create_tween(); tw.tween_property(l.actor, "position", Vector3(6, 34, -10), 1.0); tw.parallel().tween_property(l.actor, "rotation", Vector3(18, 9, 4), 1.0)
	Fx.puff(self, p, Color("f0e0c0"), 14, 0.9, 5.0); player.shake = 0.9
	_mourn(q[0], l, true)

func _hazard(c: String) -> Node3D:
	var k := MK.new()
	match c:
		"coconut": k.ball(Vector3.ONE * 0.55, Vector3(0, 0.5, 0), Color("7a4a2a"), 12, 8); for i in 3: k.ball(Vector3.ONE * 0.09, Vector3(cos(i * 2.1) * 0.16, 0.6 + sin(i * 2.1) * 0.16, 0.5), Color("3a2414"))
		"piano": k.box(Vector3(2.6, 0.7, 1.7), Vector3(0, 1.0, 0), Color("2a1f38"), Vector3.ZERO, 0.08); k.box(Vector3(2.4, 0.1, 0.5), Vector3(0, 0.9, 1.0), Color.WHITE); for i in 9: k.box(Vector3(0.1, 0.08, 0.3), Vector3(-1.05 + i * 0.26, 0.97, 0.92), Color("1a1424")); if i < 2: k.cyl(0.08, 0.06, 0.7, Vector3(-1.1 + i * 2.2, 0.35, 0), Color("2a1f38"), 8)
		"anvil": k.box(Vector3(0.9, 0.35, 0.6), Vector3(0, 0.18, 0), Color("4a4a5a"), Vector3.ZERO, 0.05); k.box(Vector3(0.5, 0.4, 0.4), Vector3(0, 0.5, 0), Color("4a4a5a"), Vector3.ZERO, 0.05); k.box(Vector3(1.4, 0.35, 0.6), Vector3(0, 0.85, 0), Color("5a5a6c"), Vector3.ZERO, 0.06)
		"chairlift": k.box(Vector3(2.0, 0.15, 0.8), Vector3(0, 0.3, 0), Color("ffd23c"), Vector3.ZERO, 0.04); k.box(Vector3(2.0, 1.0, 0.12), Vector3(0, 0.8, -0.4), Color("ffd23c"), Vector3.ZERO, 0.04); k.tube([Vector3(0, 0.8, -0.4), Vector3(0, 2.6, 0)], [0.07], Color("3a3a46"))
		"stapler": k.box(Vector3(0.9, 0.3, 3.0), Vector3(0, 0.2, 0), Color("2a2a36"), Vector3.ZERO, 0.08); k.box(Vector3(0.8, 0.4, 2.8), Vector3(0, 0.8, 0), Color("e2483d"), Vector3(-9, 0, 0), 0.1)
		"vending": k.box(Vector3(1.5, 2.6, 1.0), Vector3(0, 1.3, 0), Color("e2483d"), Vector3.ZERO, 0.08); k.box(Vector3(0.95, 1.7, 0.06), Vector3(-0.18, 1.6, 0.52), MK.glow(Color("bfe8ff"))); for i in 9: k.box(Vector3(0.2, 0.26, 0.05), Vector3(-0.48 + (i % 3) * 0.3, 1.15 + (i / 3) * 0.5, 0.56), Color.from_hsv(i / 9.0, 0.7, 1.0))
		_: k.box(Vector3(1.4, 0.6, 1.4), Vector3(0, 0.3, 0), Color("9a96a8"), Vector3.ZERO, 0.08); k.lathe([Vector2(0.6, 0.6), Vector2(0.65, 1.4), Vector2(0.3, 2.1)], Vector3.ZERO, Color("6ab09a"), 14); k.ball(Vector3.ONE * 0.5, Vector3(0, 2.5, 0), Color("6ab09a"), 14, 9)
	var m := k.inst(); add_child(m); return m

func _squash(l: Follower) -> void: l.actor.scale = Vector3(1.6, 0.12, 1.6); l.actor.ko = false

func _mourn(cause: String, l: Follower, slow: bool) -> void:
	G.incident(cause); lucky_at = l.global_position
	if slow:
		await get_tree().create_timer(0.35).timeout
		player.actor.mood = "shock"; player.actor.play("shout", 1.3); Snd.sfx("y_lucky", 3.0, randf_range(0.96, 1.04)); Fx.word(self, player.global_position + Vector3(0, 2.4, 0), "LUCKYYYYY!!", Color("ff5a4a"), 0.95, 1.3)
		await get_tree().create_timer(0.9).timeout
		await ui.stamp(cause)
		var b := follower("barb"); var g := follower("gravy")
		if b and randf() < 0.55: b.bark(["Can I have his lunch?", "I had him insured. Lightly.", "Statistically, he was due.", "Oh no. Anyway, my slides.", "Dibs on the helmet.", "I told him: diversify."].pick_random(), 3.2)
		elif g and randf() < 0.6: g.bark(["Hronk. (Witnessed.)", "HRONK. (Time of death: again.)", "Hronk? (Do I invoice him?)"].pick_random(), 3.0)
		else: bubble(player, ["I am going to sue that object.", "He had a dentist appointment!", "I have SO many forms.", "Not again. I just printed new forms."].pick_random(), 2.1, 3.0)
	else: Snd.sfx("y_lucky", 0.0, 1.05); Fx.word(self, player.global_position + Vector3(0, 2.4, 0), "LUCKYYY!", Color("ff5a4a"), 1.2); ui.toast("Incident report #%d filed: %s" % [G.deaths, cause], "bad")
	player.actor.mood = "normal"; followers.erase(l)
	if slow: freeze(false)
	lucky_state = "away"; lucky_t = 0.0
	get_tree().create_timer(3.0).timeout.connect(func(): if is_instance_valid(l): Fx.puff(self, l.global_position, Color.WHITE, 8, 0.6); l.queue_free())

func lucky_blast(l: Follower) -> void:
	lucky_state = "dying"; l.dead = true; var p := l.global_position
	Snd.sfx("explode", 0.0, 1.2); Fx.puff(self, p + Vector3(0, 0.6, 0), Color("ffb04a"), 28, 1.7, 9.0); Fx.puff(self, p + Vector3(0, 0.6, 0), Color("4a4454"), 14, 1.4, 5.0, 1.1); Fx.chunks(self, p, Color("22b5a6"), 16); Fx.ring(self, p + Vector3(0, 0.4, 0), 6.0, Color("ff8a3a")); player.shake = 1.0; hitstop()
	for f: Foe in foes.duplicate(): var d := f.global_position - p; if d.length() < 6.0 and not f.dead: f.hurt(46.0 * G.power, d.normalized() * 12.0 + Vector3(0, 2, 0), player); f.stagger(1.5)
	l.actor.set_tint(Color(0.2, 0.17, 0.22)); l.actor.ko = true
	_mourn(Jokes.DEATHS.blast[0], l, false)

# ---------------------------------------------------------------- raids
func _start_raid() -> void:
	var ow: String = G.islands[id].owner; var g: int = G.islands[id].garrison
	raid = {owner = ow, poles = [], taken = 0, t = 0.0}
	var i := 0
	for at: String in ["square", "east", "woods"]:
		var p := _stand(at); var k := MK.new(); k.cyl(0.12, 0.09, 6.5, Vector3(0, 3.2, 0), Color("e8e8f0"), 8); k.cyl(0.8, 0.9, 0.3, Vector3(0, 0.15, 0), Color("9a96a8"), 12)
		var m := k.inst(); add_child(m); m.global_position = p
		var c := MK.new(); c.box(Vector3(2.4, 1.4, 0.06), Vector3(1.25, 5.6, 0), Color.WHITE); var fl := c.inst(); m.add_child(fl); fl.set_instance_shader_parameter("tint", G.FACTIONS.get(ow, {col = Color.GRAY}).col)
		var q := {pos = p, node = m, flag = fl, prog = 0.0, done = false}; raid.poles.append(q)
		for j in clampi(2 + g / 2 + (i if i < 2 else 1), 3, 7): _foe(ow if ow in ["pirate", "ninja"] else "horde", p + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)), {qid = "", boss = i == 2 and j == 0 and g > 5, hp = 170.0 if i == 2 and j == 0 and g > 5 else Foe.KIND.pirate.hp})
		i += 1
	var foe := "ninja" if ow == "pirate" else "pirate"
	if G.rep[foe] >= 20: for j in 3: _foe(foe, player.global_position + Vector3(j * 1.5 - 1.5, 0, 0) - isl.dock_dir * 3.0, {team = "town"})
	G.main.ui.banner("RAID: " + isl.def.name.to_upper(), "Clear the guards. Stand at each pole to change the flag."); Snd.music("battle")

func _raid_tick(dt: float) -> void:
	if raid.is_empty(): return
	for q: Dictionary in raid.poles:
		if q.done: continue
		var near: bool = (q.pos as Vector3).distance_to(player.global_position) < 4.0
		var contested := foes.any(func(f): return not f.dead and f.team != "town" and f.global_position.distance_to(q.pos) < 7.0)
		if near and not contested: q.prog += dt / 2.6
		elif not near: q.prog = maxf(0.0, q.prog - dt * 0.2)
		(q.flag as Node3D).position.y = -4.2 * sin(clampf(q.prog, 0.0, 1.0) * PI)
		if q.prog > 0.5: (q.flag as MeshInstance3D).set_instance_shader_parameter("tint", G.FACTIONS.town.col)
		if q.prog >= 1.0:
			q.done = true; raid.taken += 1; Snd.jingle("join"); Fx.puff(self, q.pos + Vector3(0, 5, 0), Color("ffe88a"), 14, 0.6, 5.0); ui.toast("Flag raised (%d/3)" % raid.taken, "item")
			if raid.taken == 3: _raid_won(); return

func _raid_won() -> void:
	var ow: String = raid.owner; raid.clear(); G.stat("captured"); Snd.jingle("island")
	for f: Foe in foes.duplicate(): if f.team != "town": f.hp = 0; f._down()
	await get_tree().create_timer(1.4).timeout
	freeze(true); var who: String = await ui.choose_owner(isl.def.name, ow); freeze(false)
	G.own(id, who); G.like(ow, -12)
	if who == "town": G.like("town", 8); G.pay(120)
	else: G.like(who, 16); G.pay(220)
	G.post_news(Jokes.takeover(isl.def.name, G.FACTIONS[who].short, G.FACTIONS[ow].short))
	Q.event("capture", {isl = id}); mode = "visit"; G.save_game()
	await ui.fade(1.0, 0.5); G.main.go_land(id, "visit")

# ---------------------------------------------------------------- treasure
func _map_here() -> String:
	for m: String in G.maps_found: if QuestData.MAPS[m].isl == id and m not in G.maps_done: return m
	return ""

func _dig() -> void:
	var m := _map_here(); var t := isl.poi(QuestData.MAPS[m].near) + Vector3(QuestData.MAPS[m].off.x, 0, QuestData.MAPS[m].off.y)
	freeze(true); player.actor.play("slash", 0.5); Snd.sfx("dig"); Fx.chunks(self, player.global_position, Color("c8a86a"), 10); await get_tree().create_timer(0.5).timeout; player.actor.play("slash", 0.5); Snd.sfx("dig", 0.0, 0.9); Fx.chunks(self, player.global_position, Color("c8a86a"), 10); await get_tree().create_timer(0.5).timeout; freeze(false)
	var d := Vector2(t.x - player.global_position.x, t.z - player.global_position.z).length()
	if d < 4.5:
		G.maps_done.append(m); var k := MK.new(); k.box(Vector3(1.3, 0.7, 0.8), Vector3(0, 0.35, 0), Color("8a5a36"), Vector3.ZERO, 0.06); k.box(Vector3(1.36, 0.3, 0.86), Vector3(0, 0.82, -0.1), Color("a86a3a"), Vector3(-30, 0, 0), 0.08); k.ball(Vector3(0.5, 0.2, 0.3), Vector3(0, 0.72, 0), MK.glow(Color("ffd23c"))); var c := k.inst(); add_child(c); c.global_position = Vector3(player.global_position.x, player.global_position.y, player.global_position.z) + player.aim() * 1.4
		Snd.jingle("win"); Fx.puff(self, c.global_position + Vector3(0, 1, 0), Color("ffe88a"), 20, 0.5, 6.0); G.pay(QuestData.MAPS[m].gold); await G.main.talk(QuestData.MAPS[m].node); Q.event("dig")
	else: ui.toast("Gravy: Hronk. (%s)" % ("Boiling. You're nearly on it." if d < 10 else ("Warm." if d < 22 else ("Tepid." if d < 45 else "Ice cold. Different postcode."))), "info")

# ---------------------------------------------------------------- tray racing
func _race(s: Dictionary) -> bool:
	var pts: Array = []
	for k: String in s.gates: pts.append(_dry(isl.poi(k)))
	await ui.fade(1.0, 0.3)
	player.global_position = (pts[0] as Vector3) + Vector3(0, 0.6, 0); player.velocity = Vector3.ZERO; player.face(pts[1]); player.yaw = player.rotation.y + PI; player.reset_physics_interpolation(); player.sled = true
	race = {pts = pts, i = 1, t = float(s.time), nodes = [], res = 0}
	for i in range(1, pts.size()):
		var k := MK.new(); for x: float in [-3.4, 3.4]: k.cyl(0.14, 0.14, 4.6, Vector3(x, 2.3, 0), Color("d8423c") if i % 2 else Color("3a8ad8"), 8)
		k.box(Vector3(6.8, 0.8, 0.12), Vector3(0, 4.4, 0), Color("fffaf0")); var m := k.inst(); add_child(m); m.global_position = pts[i]; var d: Vector3 = pts[i] - pts[i - 1]; m.rotation.y = atan2(d.x, d.z); race.nodes.append(m)
	Snd.music("battle"); await ui.fade(0.0, 0.3); ui.banner("CAFETERIA TRAY DOWNHILL", "A and D steer, W pushes, S brakes. Hit every gate.")
	while race.res == 0: await get_tree().process_frame
	var won: bool = race.res > 0
	for n in race.nodes: n.queue_free()
	race.clear(); player.sled = false; Snd.jingle("win" if won else "fail"); _tune(); return won

func _race_tick(dt: float) -> void:
	if race.is_empty() or race.res != 0: return
	race.t -= dt
	if Vector2(player.global_position.x - race.pts[race.i].x, player.global_position.z - race.pts[race.i].z).length() < 6.0:
		Snd.sfx("bikebell"); race.i += 1
		if race.i >= race.pts.size(): race.res = 1; return
	if race.t < 0.0: race.res = -1

func objective_pos() -> Vector3:
	if not race.is_empty() and race.res == 0: return race.pts[race.i]
	if not raid.is_empty():
		for q: Dictionary in raid.poles: if not q.done: return q.pos
	var s := Q.stage(Q.tracked)
	if s.is_empty(): return Vector3.INF
	if s.get("isl", "") != id: return isl.pier_end - isl.dock_dir * 3.5 if not isl.is_deck else isl.dock_at
	if s.t == "talk" and npcs.has(s.who) and is_instance_valid(npcs[s.who]): return npcs[s.who].global_position
	if s.t == "collect":
		var best := Vector3.INF
		for n: Node3D in get_tree().get_nodes_in_group("qitem"):
			if n.get_meta("item")[0] == Q.tracked and (best == Vector3.INF or n.global_position.distance_to(player.global_position) < best.distance_to(player.global_position)): best = n.global_position
		return best
	return _stand(s.get("at", "square"))
