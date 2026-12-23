class_name Main
extends Node
## Owns the current mode (title, land, sea) and every transition between them.
var mode := "title"
var ui: UI
var land: Land
var sea: Sea
var locked := false
var queued: Array = []
var title_scene: Node3D
var title_t := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	G.main = self; ui = UI.new(); add_child(ui); apply_cfg()
	for a in OS.get_cmdline_user_args(): if a.begins_with("test"): var d: Node = load("res://tools/driver.gd").new(); d.arg = a; add_child(d); return
	to_title()

## Runs on every way out of the game. The sailing scene waits outside the tree while the party
## is ashore, so nothing else would free it, and the renderer must outlive every mesh.
func _exit_tree() -> void:
	if is_instance_valid(sea) and not sea.is_inside_tree(): sea.free()
	sea = null; G.main = null
	Actor._cache.clear(); Mats._c.clear()

func captures() -> bool: return mode in ["land", "sea"] and not ui.busy()

func apply_cfg() -> void:
	if G.test or "--window" in OS.get_cmdline_user_args(): pass
	else: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if G.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	var v := get_viewport(); v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][G.quality]; v.scaling_3d_scale = [0.67, 1.0, 1.0][G.quality]
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192][G.quality], true); G.save_cfg()

func _world(n: Node) -> void: n.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(n); move_child(n, 0)

func _clear() -> void:
	if land: land.queue_free(); land = null
	if title_scene: title_scene.queue_free(); title_scene = null
	if sea and sea.is_inside_tree(): remove_child(sea)
	ui.prompt(""); ui.land_h.visible = false; ui.sea_h.visible = false; ui.detect_b.visible = false; Snd.ambience(0, 0, 0)

func to_title() -> void:
	mode = "title"; G.clock_on = false; _clear(); if sea: sea.queue_free(); sea = null
	G.hour = 17.4; G.weather = "clear"; title_scene = Node3D.new(); _world(title_scene); title_scene.add_child(SkyRig.new()); title_scene.add_child(Ocean.new()); var i := Island.make("slope", true); title_scene.add_child(i); var b := ShipModel.build("player"); title_scene.add_child(b); b.name = "Boat"
	for q in [["moss", Vector3(0, 0, 2.4)], ["barb", Vector3(-0.8, 0, 0.6)], ["lucky", Vector3(0.7, 0, 3.4)], ["gravy", Vector3(0.6, 0, 1.0)]]: var a := Actor.make(Cast.look(q[0])); b.add_child(a); a.position = q[1] + Vector3(0, 1.25, 0); a.rotation.y = 0.5
	var c := Camera3D.new(); c.name = "Cam"; c.fov = 50; c.far = 7000; title_scene.add_child(c); c.current = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Snd.music("title"); ui.fader.modulate.a = 1.0; ui.fade(0.0, 1.2); ui.title_menu()

func _process(dt: float) -> void:
	if title_scene:
		title_t += dt; var b: Node3D = title_scene.get_node("Boat"); b.position = Vector3(34, Ocean.height(34, 212) - 0.1, 212); b.rotation = Vector3(sin(title_t) * 0.03, 0.9, sin(title_t * 0.8) * 0.05); var c: Camera3D = title_scene.get_node("Cam"); c.position = Vector3(24 + sin(title_t * 0.12) * 2.0, 5.2, 228); c.look_at(Vector3(12, 9.5, 170))
	if queued.size() > 0 and not ui.busy() and not locked and mode in ["land", "sea"]: talk(queued.pop_front())
	if mode in ["land", "sea"] and not ui.busy() and not get_tree().paused and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.window_is_focused() and not G.test: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func begin(fresh: bool) -> void:
	await ui.fade(1.0, 0.6)
	if fresh: G.new_game()
	else: G.load_game()
	ui.hud.visible = true; G.clock_on = true
	if fresh:
		G.set_meta("spawn", "home"); await go_land("slope"); ui.banner("CHAPTER ONE", "Extracurricular Activities"); Snd.jingle("chapter"); await get_tree().create_timer(2.4 if not G.test else 0.01).timeout; await talk("intro"); Q.start("m01")
	elif G.at_sea: await go_sea(false)
	else: await go_land(G.loc)

func go_land(id: String, how := "visit") -> void:
	locked = true; await ui.fade(1.0, 0.45); ui.tip(Jokes.TIPS.pick_random(), 5.0); await get_tree().process_frame
	_clear(); mode = "land"; G.loc = id; G.at_sea = false; G.islands[id].seen = true
	land = Land.new(); _world(land); land.setup(id, how); await get_tree().process_frame; await get_tree().process_frame
	if how != "raid": ui.banner(World.ISLANDS[id].name.to_upper(), World.ISLANDS[id].sub); Snd.jingle("island"); G.save_game()
	locked = false; Q.event("land", {isl = id}); ui.fade(0.0, 0.6)

func go_sea(place := true) -> void:
	locked = true; await ui.fade(1.0, 0.45); var id := G.loc
	if place: var w: Dictionary = World.ISLANDS[id]; var d: Vector2 = (w.dock as Vector2).normalized(); var r: float = w.r * 1.32 + 16.0 if w.style != "deck" else (w.deck as Vector2).y + 30.0; G.sea_pos = w.pos + d * r; G.sea_yaw = atan2(d.x, d.y)
	_clear(); mode = "sea"; G.at_sea = true
	if sea == null: sea = Sea.new(); _world(sea)
	else: _world(sea); sea.enter()
	await get_tree().process_frame; G.save_game(); locked = false; ui.fade(0.0, 0.6)
	if not G.flag_on("sea_tut"): G.set_flag("sea_tut"); ui.tip("W/S sails   A/D steer   Click fires the side you're looking at   G changes flag   M chart", 14.0)

func queue_talk(id: String) -> void: queued.append(id)

func talk(id: String) -> void:
	while ui.dlg.running: await get_tree().process_frame
	var was := sea.paused if sea else false
	if land: land.freeze(true)
	if sea: sea.paused = true
	await ui.dlg.run(id)
	if land and is_instance_valid(land): land.freeze(false)
	if sea and is_instance_valid(sea): sea.paused = was
	if G.has_meta("then"): var c: Callable = G.get_meta("then"); G.remove_meta("then"); await c.call()

func duel(s: Dictionary) -> bool:
	locked = true; await ui.fade(1.0, 0.3); var host: Node3D = land if land else sea; host.visible = false; host.process_mode = Node.PROCESS_MODE_DISABLED; ui.hide_hud(true)
	for w in host.find_children("*", "WorldEnvironment", true, false): (w as WorldEnvironment).environment = null
	var d := Duel.new(); _world(d); ui.fade(0.0, 0.3); var w: bool = await d.play(s); await ui.fade(1.0, 0.3); d.queue_free(); await get_tree().process_frame
	host.process_mode = Node.PROCESS_MODE_PAUSABLE; host.visible = true; var rig: SkyRig = land.sky if land else sea.sky; rig.we.environment = rig.env; if land: land.player.cam.current = true
	else: sea.cam.current = true
	ui.hide_hud(false); locked = false; ui.fade(0.0, 0.3); return w

func rhythm(s: Dictionary) -> bool: locked = true; ui.hide_hud(true); var r := Rhythm.new(); add_child(r); var w: bool = await r.play(s); r.queue_free(); ui.hide_hud(false); locked = false; return w

func land_menu(id: String) -> void:
	if locked: return
	var o: String = G.islands[id].owner; var w: Dictionary = World.ISLANDS[id]; var foe: bool = o in ["pirate", "ninja"] and (G.rep[o] < -20 or G.susp[o] >= 75.0) and G.flag != o
	if id == "cruise" and not Q.active.has("m15"): ui.toast("The gangway is up. A recording is laughing.", "bad"); return
	if not w.get("war", false) or not G.at_least("m08"): await go_land(id); return
	sea.paused = true; var opts := ["Land quietly (flying %s)" % G.FACTIONS[G.flag].short, "RAID IT (garrison %d)" % G.islands[id].garrison, "Stay at sea"] if o != "town" else ["Land", "Stay at sea"]
	var c := await ui.choice(w.name.to_upper(), ("Owned by %s. %s" % [G.FACTIONS[o].name, "They are not pleased with you." if foe else "They have not noticed you yet."]) if o != "town" else "Yours. Dues are paid daily, in theory.", opts); sea.paused = false
	if c == 0:
		if foe and randf() < 0.6: ui.toast("Spotted at the dock! No quiet landing here.", "bad"); await go_land(id, "raid")
		else: await go_land(id)
	elif c == 1 and o != "town": await go_land(id, "raid")

func board(s: Ship) -> void:
	if locked or sea.paused: return
	sea.paused = true; sea.board_t = null; var cap := s.cap; var ratio := float(s.crew) / maxf(1.0, float(G.ship.crew)); var q := Q.stage(s.qid) if s.qid != "" else {}
	if q.has("node"): await talk(q.node); sea.paused = true
	var who: String = q.get("who", ""); var w := await duel({kind = s.team if s.team != "town" else "town", who = who, name = cap if cap != "" else Cast.nm(who) if who != "" else {pirate = "Dues Collector Ron", ninja = "Associate Shush", town = "A Merchant", jolly = "Activities Coordinator"}.get(s.team, "Someone"), skill = clampf(0.6 + 0.3 * ratio + Q.done.size() * 0.045, 0.6, 2.4)}); sea.paused = false; sea.grace = 5.0
	if not is_instance_valid(s): return
	if w:
		G.stat("boarded"); var loot := randi_range(35, 80) + int(s.hull_max * 0.5); G.pay(loot)
		if s.team in ["pirate", "ninja"]: G.like(s.team, -4); G.like("ninja" if s.team == "pirate" else "pirate", 5)
		if s.crew > 4 and G.ship.crew < G.ship.crew_max: var n := mini(3, int(G.ship.crew_max) - int(G.ship.crew)); G.ship.crew += n; ui.toast("%d of them defected. Better snacks." % n, "item")
		if randf() < 0.35: find_map()
		if cap != "": Q.event("board", {cap = cap, foe = s.team})
		else: Q.event("board", {foe = s.team, cap = "-"})
		sea.ships.erase(s); s.hostile_t = 0; s.sinking = 0.0; if s.bar: s.bar.visible = false
	else: G.ship.crew = maxi(3, int(G.ship.crew) - 3); sea.player.hull = maxf(8.0, sea.player.hull - 15.0); G.ship.hull = sea.player.hull; ui.toast("You were thrown back. Three crew have 'gone to get milk'.", "bad"); s.p2()
	sea.player.crew = int(G.ship.crew); G.save_game()

func find_map() -> void:
	for m: String in QuestData.MAPS: if m not in G.maps_found: G.maps_found.append(m); ui.toast("Treasure map found: %s. See the journal (J)." % QuestData.MAPS[m].name, "item"); Snd.sfx("pickup"); return
	G.pay(40)

## After the final choice: home for the epilogue, credits, then free play.
func credits() -> void:
	Q.event("use", {qid = "m15"}); G.set_meta("spawn", "school"); await go_land("slope"); await talk("epilogue"); Snd.music("title"); await ui.credits(); land._tune()
