class_name Ship
extends Node3D
## A sailing vessel: the player's or an AI's. Position is flat; Ocean supplies the bobbing.
const STATS := { # hull, guns, crew, top speed
	player = [100, 3, 12, 14.0], pirate = [70, 3, 14, 11.5], ninja = [52, 3, 11, 14.0], pirate_big = [150, 6, 30, 9.5],
	ninja_big = [125, 5, 24, 11.5], merchant = [55, 1, 8, 8.5], jolly = [110, 4, 20, 10.0], jolly_big = [420, 8, 60, 7.0]}
var sea: Sea
var kind := "pirate"
var team := "pirate" # who really owns it
var is_player := false
var model: Node3D
var hull := 60.0
var hull_max := 60.0
var sails := 100.0
var crew := 10
var guns := 3
var yaw := 0.0
var spd := 0.0
var sail_set := 0.0
var steer := 0.0
var max_spd := 13.0
var cool := {l = 0.0, r = 0.0}
var target: Ship
var think := 0.0
var goal := Vector2.ZERO
var sinking := -1.0
var cap := "" # named quest ship
var qid := ""
var wake_t := 0.0
var hostile_t := 0.0
var bar: Label3D
var length := 10.0
var level := 1.0

func setup(k: String, tm: String, s: Sea) -> Ship:
	kind = k; team = tm; sea = s
	model = ShipModel.build(k)
	add_child(model)
	length = ShipModel.SPEC[k].len
	hull = STATS[k][0]; guns = STATS[k][1]; crew = STATS[k][2]; max_spd = STATS[k][3]
	hull_max = hull
	paint_flag(tm)
	if not is_player:
		bar = Label3D.new()
		bar.font = Style.bold(); bar.font_size = 90; bar.pixel_size = 0.018; bar.outline_size = 26; bar.outline_modulate = Style.INK
		bar.billboard = BaseMaterial3D.BILLBOARD_ENABLED; bar.position.y = length * 0.95 + 3.0; bar.no_depth_test = true
		add_child(bar)
	return self

func paint_flag(tm: String) -> void:
	(model.get_node("Flag") as MeshInstance3D).set_instance_shader_parameter("tint", G.FACTIONS[tm].col if G.FACTIONS.has(tm) else Color("fffaf0"))

func p2() -> Vector2: return Vector2(position.x, position.z)
func fwd() -> Vector2: return Vector2(sin(yaw), cos(yaw))
func left() -> Vector2: return Vector2(fwd().y, -fwd().x)

func wind_factor() -> float: # best on a broad reach, poor into the wind
	var c := fwd().dot(G.wind.normalized())
	return lerpf(0.42, 1.0, smoothstep(-0.95, 0.35, c)) * lerpf(0.8, 1.28, clampf(sea.sky.cur.wind, 0.0, 1.4) / 1.4)

func hostile_to_player() -> bool:
	if is_player or sinking >= 0.0: return false
	if hostile_t > 0.0 or cap != "" or team == "jolly": return true
	if team in ["pirate", "ninja"]:
		if G.flag == team: return G.susp[team] >= 75.0
		return G.rep[team] < -8 or G.flag == ("ninja" if team == "pirate" else "pirate")
	return false

func _physics_process(dt: float) -> void:
	for k in cool: cool[k] = maxf(0.0, cool[k] - dt)
	hostile_t -= dt
	if sinking >= 0.0:
		sinking += dt; position.y -= dt * 1.3; rotation.x -= dt * 0.16; rotation.z += dt * 0.09
		if randf() < dt * 6: Fx.puff(sea, global_position + Vector3(randf_range(-3, 3), 2, randf_range(-3, 3)), Color("bff0ff"), 6, 1.2, 4.0)
		if sinking > 6.0: queue_free()
		return
	if not is_player and not sea.paused: _ai(dt)
	var top := max_spd * sail_set * wind_factor() * lerpf(0.35, 1.0, sails / 100.0)
	spd = move_toward(spd, top, dt * (2.6 if top > spd else 3.2))
	yaw += steer * dt * lerpf(0.35, 0.78, clampf(spd / 7.0, 0.0, 1.0)) * (1.15 if is_player else 1.0) * (9.0 / length + 0.25)
	var np := _shore(p2() + fwd() * spd * dt)
	var f := fwd() * length * 0.36
	var hf := Ocean.height(np.x + f.x, np.y + f.y)
	var hb := Ocean.height(np.x - f.x, np.y - f.y)
	var sd := left() * 1.6
	var roll := (Ocean.height(np.x + sd.x, np.y + sd.y) - Ocean.height(np.x - sd.x, np.y - sd.y)) * 0.18
	position = Vector3(np.x, lerpf(position.y, Ocean.height(np.x, np.y), minf(1.0, dt * 5.0)), np.y)
	rotation = Vector3(-(hf - hb) / (length * 0.72) * 0.7, yaw, clampf(-roll + steer * spd * 0.014, -0.3, 0.3))
	var sl := model.get_node("Sails") as Node3D
	sl.scale = Vector3(1, lerpf(sl.scale.y, 0.18 + 0.82 * sail_set, dt * 2.5), lerpf(0.3, 1.0, sail_set))
	sl.position.y = (1.0 - sl.scale.y) * length * 0.72
	(model.get_node("Flag") as Node3D).rotation.y = atan2(-G.wind.x, -G.wind.y) - yaw + sin(Ocean.time * 6.0) * 0.12
	wake_t -= dt * spd
	if wake_t < 0.0 and position.distance_to(sea.player.position) < 220.0:
		wake_t = 3.4
		Fx.puff(sea, global_position - Vector3(f.x, -0.2, f.y) * 1.3, Color("f4fcff"), 4, 1.0 + length * 0.07, 1.4, 1.5, 0.0)
		if spd > 6.0: Fx.puff(sea, global_position + Vector3(f.x, 0.3, f.y) * 1.35, Color("f4fcff"), 3, 0.7, 2.4, 0.6, -3.0)
	if hull < hull_max * 0.45 and randf() < dt * 3.0:
		Fx.puff(sea, global_position + Vector3(randf_range(-1, 1), 3, randf_range(-1, 1)), Color("4a4454"), 3, 1.3, 1.5, 1.6, 3.0)
	if bar:
		bar.visible = position.distance_to(sea.player.position) < 190.0
		var who: String = cap if cap != "" else {pirate = "Local 404", ninja = "Silent Partners", town = "Merchant", jolly = "Jollity"}.get(team, "Vessel")
		bar.text = "%s\n%s" % [who, "•".repeat(int(ceilf(8.0 * hull / hull_max)))]
		bar.modulate = Color("ff6a5a") if hostile_to_player() else Color("fffaf0")

func _shore(np: Vector2) -> Vector2:
	for id: String in World.ISLANDS:
		var w: Dictionary = World.ISLANDS[id]
		if w.get("hidden", false) and not sea.cruise_shown: continue
		var c: Vector2 = w.pos
		var r: float = w.r * 1.02 if w.style != "deck" else (w.deck as Vector2).y + 6.0
		if np.distance_to(c) < r:
			np = c + (np - c).normalized() * r
			spd *= 0.94
			if is_player and spd > 5.0: sea.shake = 0.3; Snd.sfx("woodhit", -8.0); spd = 2.0
	return np.limit_length(2150.0)

func _ai(dt: float) -> void:
	think -= dt
	if think < 0.0: _decide()
	var want := goal - p2()
	sail_set = 0.75
	if target and is_instance_valid(target) and target.sinking < 0.0:
		var to := target.p2() - p2()
		var d := to.length()
		sail_set = 1.0
		if team == "town": want = -to
		elif d > 48.0: want = to + target.fwd() * target.spd * 2.0
		else: # come alongside and present the guns
			var side := Vector2(to.y, -to.x)
			if side.dot(fwd()) < 0.0: side = -side
			want = side.normalized() + (to.normalized() * (0.5 if d > 30.0 else -0.45))
			sail_set = 0.7
		var rel := left().dot(to.normalized())
		if d < 62.0 and absf(rel) > 0.8 and team != "town": fire("l" if rel > 0 else "r", target.p2() + target.fwd() * target.spd * d / 34.0)
	for id: String in World.ISLANDS:
		var a: Vector2 = p2() - World.ISLANDS[id].pos
		if a.length() < World.ISLANDS[id].r + 55.0: want = want.normalized() + a.normalized() * 1.6
	for s: Ship in sea.ships:
		if s == self or not is_instance_valid(s): continue
		var a := p2() - s.p2()
		if a.length() < 18.0: want = want.normalized() + a.normalized() * 1.4
	steer = clampf(wrapf(atan2(want.x, want.y) - yaw, -PI, PI) * 1.6, -1.0, 1.0)

func _decide() -> void:
	think = randf_range(0.5, 1.1)
	target = null
	var best := 210.0
	if hostile_to_player() and not sea.safe():
		var d := p2().distance_to(sea.player.p2())
		if d < (260.0 if cap != "" else 170.0): best = d; target = sea.player
	if team in ["pirate", "ninja"]:
		for s: Ship in sea.ships:
			if s == self or s.sinking >= 0.0 or s.team == team or s.team not in ["pirate", "ninja"]: continue
			var d := p2().distance_to(s.p2())
			if d < minf(best, 130.0): best = d; target = s
	if p2().distance_to(goal) < 60.0 or goal == Vector2.ZERO:
		if cap != "": goal = p2() + Vector2.from_angle(randf() * TAU) * 120.0
		else: goal = World.ISLANDS[World.ISLANDS.keys().pick_random()].pos + Vector2.from_angle(randf() * TAU) * 210.0

func fire(side: String, at := Vector2.INF) -> bool:
	if cool[side] > 0.0 or sinking >= 0.0: return false
	cool[side] = (3.0 if is_player else randf_range(4.2, 6.0) * (1.35 if G.easy else 1.0)) * (1.0 - 0.02 * minf(crew, 20)) + 0.5
	var out := left() * (1.0 if side == "l" else -1.0)
	var dist := 46.0
	if at != Vector2.INF: dist = clampf(p2().distance_to(at), 12.0, 66.0)
	for i in guns:
		var off := fwd() * (i - (guns - 1) * 0.5) * 1.6
		var from := Vector3(position.x + off.x + out.x * 2.0, position.y + 1.9, position.z + off.y + out.y * 2.0)
		var aim := out
		if at != Vector2.INF:
			var q := (at - p2()).normalized()
			if q.dot(out) > 0.55: aim = q
		aim = aim.rotated(randf_range(-0.045, 0.045) * (1.0 if is_player else 1.9 / level))
		var reach := dist * randf_range(0.92, 1.1)
		var am := int(G.ship.ammo) if is_player else 0
		get_tree().create_timer(i * 0.07).timeout.connect(_shot.bind(from, aim, reach, am))
	return true

func _shot(from: Vector3, aim: Vector2, reach: float, am: int) -> void:
	if is_instance_valid(sea) and sea.is_inside_tree(): sea.shot(self, from, aim, reach, am)

func damage(n: float, by: Ship, ammo := 0) -> void:
	if sinking >= 0.0: return
	if is_player and G.easy: n *= 0.55
	match ammo:
		0: hull -= n
		1: hull -= n * 0.25; sails = maxf(10.0, sails - n * 2.4)
		2: hull -= n * 0.15; crew = maxi(1, crew - int(ceilf(n * 0.28)))
	if by and by.is_player and not is_player:
		if hostile_t <= 0.0 and team in ["pirate", "ninja"]: sea.attacked(self)
		hostile_t = 60.0
	if is_player: G.ship.hull = maxf(hull, 0.0); sea.shake = 0.6; G.changed.emit()
	if hull <= 0.0: sink(by)

func sink(by: Ship) -> void:
	if is_player: sea.player_sunk(); return
	sinking = 0.0
	if bar: bar.visible = false
	var p := global_position + Vector3(0, 2, 0)
	Snd.at("explode", p, 2.0)
	Fx.puff(sea, p, Color("ffb04a"), 30, 2.6, 10.0, 1.0)
	Fx.chunks(sea, p, Color("8a5a36"), 30, 0.5, 14.0, 1.8)
	sea.ship_sunk(self, by)
