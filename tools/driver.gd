extends Node
## Automated play-through. Run through tools/run.sh:
##   -- test=main | side0 | side1 | side2 | misc    parts of the full play-through; tools/test.sh runs them side by side
##   -- testshot=NAME   set up one situation, save tools/out/NAME.png and quit
var arg := ""
var seen := {}
var out := OS.get_environment("SLOPE_OUT") if OS.has_environment("SLOPE_OUT") else ProjectSettings.globalize_path("res://tools/out")

func _ready() -> void:
	G.test = true; G.slot = 9; process_mode = Node.PROCESS_MODE_ALWAYS; Engine.max_fps = 0
	DirAccess.make_dir_recursive_absolute(out)
	await get_tree().process_frame
	if arg.begins_with("testwatch"): await _watch(); return
	if arg.begins_with("testbot="): await _bot(arg.get_slice("=", 1)); get_tree().quit(); return
	if arg.begins_with("testshot="): await _shot(arg.get_slice("=", 1)); get_tree().quit(); return
	var bad := Dlg.validate()
	for b in bad: print("BAD dialogue: ", b)
	G.main.ui.dlg.auto_pick = _pick
	await _play()
	get_tree().quit()

## Prefer options not taken before, so repeated visits cover more branches.
func _pick(o: Array) -> int:
	var best := 0; var n := 999
	for i in o.size(): var c: int = seen.get(o[i].to, 0); if c < n: n = c; best = i
	seen[o[best].to] = int(seen.get(o[best].to, 0)) + 1
	return best

func _wait(s: float) -> void: await get_tree().create_timer(s).timeout
func _idle() -> void:
	for i in 900:
		await get_tree().process_frame
		if not G.main.ui.busy() and not G.main.locked and G.main.queued.is_empty(): return
	print("BAD stuck: busy=%s locked=%s modal=%s" % [G.main.ui.dlg.running, G.main.locked, G.main.ui.modal])

func _goto(isl: String) -> void:
	if G.at_sea or G.loc != isl or G.main.land == null: await G.main.go_sea(); await _idle(); await G.main.go_land(isl); await _idle()

func _play() -> void:
	var part := arg.get_slice("=", 1) if "=" in arg else "main1"
	G.slot = {main1 = 9, main2 = 4, main3 = 3, side0 = 8, side1 = 7, side2 = 6, misc = 5}.get(part, 9)
	var all: Array = QuestData.ALL.keys(); var side: Array = []
	if part == "main1": await G.main.begin(true)
	else:
		G.new_game(); G.main.ui.hud.visible = true; G.party = ["moss", "barb", "lucky", "gravy"]; G.set_flag("can_sail"); G.set_flag("sea_tut"); G.clock_on = true
		Q.done = all.filter(func(k): return k.begins_with("m") and k != "m15"); G.loc = "slope"
		if part == "main2": Q.done = ["m01", "m02", "m03", "m04", "m05", "m06", "m07"]; await G.main.go_land("slope"); Q.start("m08")
		if part == "main3": Q.done = ["m01", "m02", "m03", "m04", "m05", "m06", "m07", "m08", "m09"]; await G.main.go_land("slope"); Q.start("m10")
	await _idle()
	if part == "misc": await _misc(); print("test %s: complete" % part); return
	if not part.begins_with("main"): side = all.filter(func(k): return k.begins_with("s_")); side = side.filter(func(k): return side.find(k) % 3 == int(part.right(1))); if "s_bounty" in side: Q.done.append("s_parrots")
	var steps := 0; var t0 := Time.get_ticks_msec(); var want: Array = side
	if part == "main1": want = ["m01", "m02", "m03", "m04", "m05", "m06", "m07"]
	if part == "main2": want = ["m08", "m09"]
	if part == "main3": want = ["m10", "m11", "m12", "m13", "m14", "m15"]
	while steps < 200:
		steps += 1
		for id: String in side:
			if not Q.can_start(id): continue
			var g: String = QuestData.ALL[id].giver; await _goto(Cast.P[g].isl); await G.main.land.talk_to(g); await _idle()
			for again in 2: if not Q.active.has(id) and not Q.done.has(id): await G.main.land.talk_to(g); await _idle()
			if not Q.active.has(id) and not Q.done.has(id): print("BAD offer did not start ", id); Q.start(id)
			break
		if Q.active.is_empty() or (part in ["main1", "main2"] and Q.is_done(want[-1])): break
		var id: String = Q.active.keys()[0]; var at: int = Q.active[id]; var s := Q.stage(id); Q.tracked = id
		if OS.has_environment("STEPS"): print("step %s:%d %s  %.1fs" % [id, at, s.t, (Time.get_ticks_msec() - t0) / 1000.0])
		await _stage(id, s); await _idle(); await _wait(0.05)
		if Q.active.get(id, -1) == at and not Q.done.has(id): print("BAD no progress: %s stage %d (%s)" % [id, at, s.t]); Q.advance(id); await _idle()
	for id: String in want: if not Q.done.has(id): print("BAD never finished ", id)
	print("test %s: complete, %d quests in %d steps, %.0fs, deaths %d, gold %d, ending %s, nodes %d" % [part, want.size(), steps, (Time.get_ticks_msec() - t0) / 1000.0, G.deaths, G.gold, G.flags.get("ending", "none"), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])

## Idle lines, treasure, endings, being knocked out or sunk, saving.
func _misc() -> void:
	for who: String in Cast.P: if Dlg.has("idle_" + who): await G.main.talk("idle_" + who)
	for m: String in QuestData.MAPS:
		G.maps_found.append(m); await _goto(QuestData.MAPS[m].isl)
		var l: Land = G.main.land; var o: Vector2 = QuestData.MAPS[m].off; var p := l.isl.poi(QuestData.MAPS[m].near) + Vector3(o.x, 0, o.y); p.y = l.isl.ground(p.x, p.z) + 0.3
		if p.y < 1.3: print("BAD treasure under water ", m)
		if not l._clear(p): print("BAD treasure inside something ", m)
		l.player.global_position = p; await l._dig(); await _idle()
		if m not in G.maps_done: print("BAD could not dig ", m)
	var land: Land = G.main.land; land.knocked_out(); await _wait(2.5); await _idle()
	if land.frozen: print("BAD frozen after knock-out")
	await G.main.go_sea(); await _idle(); G.main.sea.grace = 0.0; G.main.sea.player.damage(9999, null); await _wait(2.0)
	if G.main.sea.paused or G.main.sea.player.hull <= 0: print("BAD not towed home")
	var g := G.gold; var d := Q.done.size(); G.save_game(); G.gold = -5; Q.done = []
	print("save/load: ", "ok" if G.load_game(G.slot) and G.gold == g and Q.done.size() == d else "BAD")
	for e in ["pirates", "ninjas", "town", "both", "goose", "barb"]: G.ending(e); G.remove_meta("then"); G.main.ui.credits()

func _stage(id: String, s: Dictionary) -> void:
	var m := G.main
	if s.t in ["sink", "board", "sail", "kraken"]:
		if not G.at_sea: await m.go_sea(); await _idle()
		var sea := m.sea; sea.grace = 9.0
		if s.has("pos"): sea.player.position = Vector3(s.pos.x + 25, 0, s.pos.y)
		await _wait(0.2)
		if s.t == "sail": await _wait(0.3); return
		if s.t == "kraken":
			await _wait(0.4); await _idle()
			if sea.kraken: sea.kraken_done("fight")
			return
		if s.has("cap"):
			var q = sea.qspawn.get("%s:%d" % [id, Q.active[id]])
			if q == null or not is_instance_valid(q): print("BAD no named ship for ", id); return
			if s.t == "board": await m.board(q)
			else: q.damage(9999, sea.player, 0)
		else:
			for i in int(s.get("n", 1)): var x := sea.spawn(s.foe if s.foe != "town" else "merchant", s.foe, sea.player.p2() + Vector2(40, 40)); await _wait(0.05); x.damage(9999, sea.player, 0); await _wait(0.05)
		return
	if s.t == "capture":
		if not G.at_sea: await m.go_sea(); await _idle()
		await m.go_land(s.isl, "raid"); await _idle(); var l := m.land
		for i in 3:
			for f: Foe in l.foes.duplicate(): if f.team != "town": f.hurt(9999, Vector3.ZERO, l.player)
			l.player.global_position = l.raid.poles[i].pos + Vector3(1, 0.5, 0); l.player.velocity = Vector3.ZERO
			for k in 200: await _wait(0.05); G.hp = G.hp_max; if l.raid.is_empty() or l.raid.poles[i].done: break
			if l.raid.is_empty(): break
		await _wait(2.5); await _idle(); return
	if s.t == "land": await m.go_sea(); await m.go_land(s.isl); return
	if s.has("isl"): await _goto(s.isl)
	var l := m.land; G.hp = G.hp_max
	match s.t:
		"talk":
			if not l.npcs.has(s.who): print("BAD missing person %s on %s for %s" % [s.who, s.isl, id]); return
			await l.talk_to(s.who)
		"reach": l.player.global_position = l._stand(s.at) + Vector3(0.3, 0.4, 0); await _wait(0.5)
		"use" when id == "m15" and s.at == "bow": l._use(id, s); await _wait(1.0); await _idle() # the ending replaces this scene
		"use", "mini": await l._use(id, s) if s.get("game", "") != "race" else await _race(l, id, s)
		"stealth": await l._use(id, s)
		"collect":
			var items := get_tree().get_nodes_in_group("qitem").filter(func(n): return n.get_meta("item")[0] == id)
			if items.size() < s.n: print("BAD only %d/%d %s placed" % [items.size(), s.n, s.item])
			for n in items: if is_instance_valid(n): l.player.global_position = n.global_position + Vector3(0.2, 0.4, 0); l.player.velocity = Vector3.ZERO; await _wait(0.08)
		"fight":
			var fs := l.foes.filter(func(f): return f.qid == id)
			if fs.is_empty(): print("BAD no foes for ", id)
			for f: Foe in fs: f.hurt(99999, Vector3.ZERO, l.player)
			await _wait(1.2)

func _race(l: Land, id: String, s: Dictionary) -> void:
	l._use(id, s); await _wait(0.4)
	while not l.race.is_empty() and l.race.res == 0: l.player.global_position = l.race.pts[l.race.i] + Vector3(0, 0.5, 0); await get_tree().process_frame
	await _wait(0.3)

# ---------------------------------------------------------------- screenshots
func _shot(n: String) -> void:
	var m := G.main; var a := n.split("-"); G.test = false; Engine.max_fps = 60
	G.fullscreen = false; G.party = ["moss", "barb", "lucky", "gravy"]; G.set_flag("can_sail"); G.set_flag("cruise_shown"); G.set_flag("sea_tut"); G.gold = 640; G.hour = float(a[2]) if a.size() > 2 else 10.0; G.weather = a[3] if a.size() > 3 else "clear"
	for k in Land.SPOTS: for q in Land.SPOTS[k]: G.flags["spot_%s_%s" % [k, q[0]]] = true
	Q.active = {"m03": 3}; Q.tracked = "m03"; Q.updated.emit.call_deferred()
	match a[0]:
		"title": m.to_title(); await _wait(2.5)
		"land": m.ui.hud.visible = true; await m.go_land(a[1]); await _wait(2.5)
		"talk": m.ui.hud.visible = true; await m.go_land(Cast.P.get(a[1], {isl = "slope"}).get("isl", "slope")); var who: Npc = m.land.npcs[a[1]]; m.land.player.global_position = who.global_position + Vector3(sin(who.rotation.y), 0.2, cos(who.rotation.y)) * 2.2; await _wait(3.6); m.land.talk_to(a[1]); await _wait(2.4)
		"fight": m.ui.hud.visible = true; Q.active = {"m03": 2}; await m.go_land("cove"); m.land.player.global_position = m.land._stand("square") + Vector3(0, 0.4, 6); await _wait(1.4); m.land.player.actor.play("slash", 0.3); await _wait(0.1)
		"raid": m.ui.hud.visible = true; await m.go_land(a[1], "raid"); await _wait(1.5)
		"death": m.ui.hud.visible = true; await m.go_land("slope"); await _wait(1.0); m.land.kill_lucky(a[1]); await _wait(float(a[4]) if a.size() > 4 else 2.9)
		"sea": m.ui.hud.visible = true; G.sea_pos = Vector2(120, 330); await m.go_sea(false); var s := m.sea; s.spawn("pirate", "pirate", Vector2(150, 372)); s.spawn("ninja", "ninja", Vector2(95, 385)); await _wait(2.5); s.broadside(); await _wait(0.35)
		"kraken": m.ui.hud.visible = true; Q.active = {"s_kraken": 0}; Q.tracked = "s_kraken"; G.sea_pos = Vector2(-330, 575); await m.go_sea(false); m.sea.kraken.set_meta("met", true); await _wait(2.0)
		"duel": m.go_land("cove"); await _wait(2.0); m.duel({kind = "pirate", who = a[1], name = Cast.nm(a[1])}); await _wait(3.6)
		"rhythm": m.go_land("yacht"); await _wait(2.0); m.rhythm({}); await _wait(6.0)
		"siege": m.go_land("slope"); await _wait(2.5); m.land.run_mini("siege", {waves = 2}); await _wait(8.0); m.land.mini.at = m.land.mini.base + Vector3(14, 0, 0); m.land.mini._lob(); await _wait(0.5)
		"race": m.ui.hud.visible = true; m.go_land("slope"); await _wait(2.0); m.land._race(QuestData.ALL.s_snow.stages[2]); await _wait(2.2)
		"menu":
			m.ui.hud.visible = true; await m.go_land("slope"); await _wait(0.8); Q.active = {"m03": 3, "s_dennis": 0, "s_crumb": 1}; G.maps_found = ["a"]; G.items = {cheese = 2, parsley = 3}
			match a[1]:
				"port": m.ui.open_port("slope")
				"journal": m.ui.journal()
				"map": m.ui.world_map()
				"treasure": m.ui.show_map("a")
				"settings": m.ui.settings(func(): pass)
				"pause": m.ui.pause_menu()
				"controls": m.ui.controls(func(): pass)
				"credits": m.ui.credits()
			await _wait(0.8)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("shot ", n, " fps ", Engine.get_frames_per_second())

# ---------------------------------------------------------------- bots that use only the normal controls
func _tap(a: String) -> void: var e := InputEventAction.new(); e.action = a; e.pressed = true; Input.parse_input_event(e); await get_tree().process_frame; e = InputEventAction.new(); e.action = a; Input.parse_input_event(e)
func _hold(a: String, on: bool) -> void:
	if on: Input.action_press(a)
	else: Input.action_release(a)

func _bot(kind: String) -> void:
	var m := G.main; G.test = false; G.new_game(); G.party = ["moss", "barb", "lucky", "gravy"]; G.set_flag("can_sail"); G.set_flag("sea_tut"); m.ui.hud.visible = true; Engine.max_fps = 120
	for k in Land.SPOTS: for q in Land.SPOTS[k]: G.flags["spot_%s_%s" % [k, q[0]]] = true
	var t := 0.0; var frames := 0; var worst := 0.0
	match kind.get_slice("-", 0):
		"fight":
			Q.done = ["m01"]; Q.active = {"m02": 1}; Q.tracked = "m02"; await m.go_land("slope"); await _wait(1.0)
			var l := m.land; l.player.global_position = l._stand("camp") + Vector3(-8, 0.4, 14); await _wait(0.3)
			while Q.active.get("m02", 9) == 1 and t < 45.0:
				var p := l.player; var f: Foe = null
				for x: Foe in l.foes: if not x.dead and (f == null or x.global_position.distance_to(p.global_position) < f.global_position.distance_to(p.global_position)): f = x
				if f:
					var d := f.global_position - p.global_position; p.yaw = atan2(-d.x, -d.z); _hold("fwd", d.length() > 2.0)
					if d.length() < 2.6 and randf() < 0.12: _tap("attack")
					if d.length() < 6.0 and randf() < 0.01: _tap(["p1", "p2", "p3", "p4"].pick_random())
					if randf() < 0.006: _tap("dodge")
				await get_tree().process_frame; t += get_process_delta_time()
			_hold("fwd", false); print("bot fight: %s in %.1fs, health left %d, Lucky down %d" % ["won" if Q.active.get("m02", 9) != 1 else "BAD not finished", t, G.hp, G.deaths])
		"sea":
			G.flag = "town"; G.sea_pos = Vector2(120, 330); await m.go_sea(false); var s := m.sea; await _wait(1.0); var e := s.spawn("ninja", "ninja", s.player.p2() + Vector2(90, 60)); e.hostile_t = 60; _tap("fwd"); s.grace = 0.0
			while is_instance_valid(e) and e.sinking < 0.0 and t < 55.0:
				var d := e.p2() - s.player.p2(); var want := d if d.length() > 42.0 else Vector2(d.y, -d.x) * (1.0 if Vector2(d.y, -d.x).dot(s.player.fwd()) > 0 else -1.0)
				var k := wrapf(atan2(want.x, want.y) - s.player.yaw, -PI, PI); _hold("left", k > 0.12); _hold("right", k < -0.12); s.cyaw = atan2(d.x, d.y)
				if d.length() < 60.0 and absf(s.player.left().dot(d.normalized())) > 0.75 and randf() < 0.1: _tap("attack")
				await get_tree().process_frame; t += get_process_delta_time()
			print("bot sea: %s in %.1fs, our hull %d/100" % ["sank them" if t < 55.0 else "BAD still afloat", t, s.player.hull])
		"duel":
			for sk: float in [1.0, 2.0]:
				Q.active = {}; if m.land == null: await m.go_land("cove"); await _wait(0.5)
				var out := [null]; (func(): out[0] = await m.duel({kind = "pirate", skill = sk})).call(); await _wait(2.6); var t1 := Time.get_ticks_msec()
				while out[0] == null and Time.get_ticks_msec() - t1 < 26000:
					await get_tree().process_frame
					var ds := m.get_children().filter(func(c): return c is Duel)
					if ds.is_empty(): continue
					var d: Duel = ds[0]
					if d.obj >= 1.0: await _tap("jump")
					elif d.state in ["parry", "open"] and d.t < d.dur - 0.34: await _tap(Duel.LINES[d.line if randf() > 0.12 else randi() % 3]); await _wait(0.1)
				print("bot duel at skill %.1f: %s after %.1fs" % [sk, {true: "won", false: "lost"}.get(out[0], "BAD unfinished"), (Time.get_ticks_msec() - t1) / 1000.0])
		"raid", "boss": # walks up to each group from ten metres and fights with the normal controls
			var boss := kind == "boss"; Q.done = ["m01", "m02", "m03", "m04", "m05", "m06", "m07"] if not boss else QuestData.ALL.keys().filter(func(k): return k.begins_with("m") and k != "m15")
			if boss: Q.active = {"m15": 5}; Q.tracked = "m15"; G.hp_max = 135.0; G.power = 1.24; G.flags.ko_row = randi() % 3; G.items = {lawbook = 1, megaphone = 1} # what the story and a few purchases give
			await m.go_land("cruise" if boss else "fort", "visit" if boss else "raid"); await _wait(0.6); var l := m.land; var kos := 0; var spots: Array = [l._stand("bridge") + Vector3(0, 0, 14)] if boss else l.raid.poles.map(func(x): return x.pos)
			for at: Vector3 in spots:
				l.player.global_position = at + Vector3(0, 0.6, 10); await _wait(0.2); var t2 := 0.0
				while t2 < 60.0 and is_instance_valid(l) and l.foes.any(func(x): return not x.dead and x.team != "town" and x.global_position.distance_to(at) < 26.0):
					var p := l.player; var f: Foe = null
					if p.dead: kos += 1; await _wait(3.0); break
					for x: Foe in l.foes: if not x.dead and x.team != "town" and (f == null or x.global_position.distance_to(p.global_position) < f.global_position.distance_to(p.global_position)): f = x
					var d := f.global_position - p.global_position; p.yaw = atan2(-d.x, -d.z); _hold("fwd", d.length() > 2.0)
					if d.length() < 2.6 and randf() < 0.06: _tap("attack")
					if d.length() < 6.0 and randf() < 0.008: _tap(["p1", "p2", "p3", "p4"].pick_random())
					if d.length() < 5.0 and f.state == "wind" and randf() < 0.05: _tap("dodge") # sees most wind-ups, reacts late
					await get_tree().process_frame; t2 += get_process_delta_time(); t += get_process_delta_time()
				_hold("fwd", false); print("  %s group cleared in %.0fs, health %d" % [kind, t2, G.hp])
				if kos > 0: break
			print("bot %s: %s after %.0fs of fighting, Lucky down %d" % [kind, "won" if kos == 0 and t < 170.0 else "BAD knocked out", t, G.deaths])
		"race":
			for c: Array in [["m04", 2], ["m09", 1], ["s_parker", 2], ["s_snow", 2]]:
				if c[0] != kind.get_slice("-", 1): continue
				var st: Dictionary = QuestData.ALL[c[0]].stages[c[1]]; await m.go_land(st.isl); await _wait(0.4); var l := m.land; var out := [null]; (func(): out[0] = await l.run_mini("race", st)).call(); await _wait(0.8); var left := 0.0
				while out[0] == null:
					if not l.race.is_empty() and l.race.i < l.race.pts.size():
						left = l.race.t; var d: Vector3 = l.race.pts[l.race.i] - l.player.global_position; var k := wrapf(atan2(-d.x, -d.z) - l.player.yaw, -PI, PI); _hold("left", k > 0.1); _hold("right", k < -0.1); _hold("fwd", true)
					await get_tree().process_frame
				for a in ["left", "right", "fwd"]: _hold(a, false)
				print("bot race %s: %s with %.0fs of %.0fs left" % [c[0], "won" if out[0] else "BAD lost", left, st.time])
		"siege":
			await m.go_land("slope"); await _wait(0.5); var l := m.land; var out := [null]; (func(): out[0] = await l.run_mini("siege", {waves = 2})).call(); await _wait(0.5); var wall := 0.0; var aim_t := 0.0
			while out[0] == null and t < 75.0:
				var g: Siege = l.mini; aim_t -= get_process_delta_time()
				if g and not g.over and aim_t < 0.0 and g.riders.size() > 0 and g.heat < 0.75:
					var r: Dictionary = g.riders[0]; for q: Dictionary in g.riders: if q.n.global_position.x < r.n.global_position.x: r = q
					g.at = r.n.global_position + Vector3(-3.0 if r.n.global_position.x > g.base.x + 6 else 0.0, 0, randf_range(-1.6, 1.6)); wall = g.wall; _tap("attack"); aim_t = randf_range(0.5, 0.9)
				await get_tree().process_frame; t += get_process_delta_time()
			print("bot siege: %s after %.0fs, wall at %d%%" % ["held" if out[0] else "BAD lost", t, wall])
		"rhythm":
			await m.go_land("yacht"); var out := [null]; (func(): out[0] = await m.rhythm({dens = 0.62, beats = 92, seed = 9})).call(); await _wait(0.6); var r: Rhythm = m.get_children().filter(func(c): return c is Rhythm)[0]; var hit := 0; var tot := 0
			while out[0] == null and t < 70.0:
				if is_instance_valid(r):
					hit = r.hits; tot = r.total
					for q: Dictionary in r.notes: if not q.d and not q.has("p") and q.t - r.now() < 0.06: q.p = true; if randf() < 0.78: get_tree().create_timer(randf_range(0.0, 0.12)).timeout.connect(_tap.bind("lane%d" % q.l))
				await get_tree().process_frame; t += get_process_delta_time()
			print("bot rhythm: %s after %.0fs with %d of %d notes" % ["won" if out[0] else "BAD lost", t, hit, tot])
		"fps":
			Engine.max_fps = 0; DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
			for c: Array in [["slope", "clear"], ["quarterly", "storm"], ["", "storm"]]:
				G.weather = c[1]
				if c[0] == "": await m.go_sea(false)
				else: await m.go_land(c[0]); m.land.player.global_position = m.land._stand("square") + Vector3(0, 0.4, 4)
				await _wait(2.5); t = 0.0; frames = 0; worst = 0.0; var last := Time.get_ticks_usec()
				while t < 5.0: await get_tree().process_frame; var now := Time.get_ticks_usec(); var dt := (now - last) / 1e6; last = now; t += dt; frames += 1; worst = maxf(worst, dt); if m.land: m.land.player.yaw += dt * 0.6
				print("fps %s/%s: mean %.0f, slowest frame %.1f ms at %s, 3D scale %.2f" % [c[0] if c[0] != "" else "sea", c[1], frames / t, worst * 1000.0, get_viewport().get_visible_rect().size, get_viewport().scaling_3d_scale])

## Only takes pictures; tools/real_input.py presses the keys.
func _watch() -> void:
	G.test = false; G.slot = 2; DirAccess.remove_absolute(ProjectSettings.globalize_path(G.SAVE % 2)); G.main.to_title()
	for i in 60:
		await _wait(1.0); await RenderingServer.frame_post_draw
		var l: Land = G.main.land
		print("watch %d mode=%s talking=%s quest=%s stage=%d pos=%s" % [i, G.main.mode, G.main.ui.dlg.running, Q.tracked, Q.active.get(Q.tracked, -1), l.player.global_position.snapped(Vector3.ONE * 0.1) if l and l.player else Vector3.ZERO])
		if i % 4 == 3: get_viewport().get_texture().get_image().save_png("%s/watch_%02d.png" % [out, i])
