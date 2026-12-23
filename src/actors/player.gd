class_name Player
extends Walker
## Moss, plus the camera, the combo, and the orders to the rest of the party.
var cam_rig := Node3D.new()
var arm := SpringArm3D.new()
var cam := Camera3D.new()
var yaw := 0.0
var pitch := -0.28
var control := true
var combo := 0
var combo_t := 0.0
var atk := 0.0
var dodge_t := 0.0
var inv := 0.0
var shake := 0.0
var cd := {moss = 0.0, barb = 0.0, lucky = 0.0, gravy = 0.0}
const CD := {moss = 9.0, barb = 14.0, lucky = 26.0, gravy = 24.0}
var step_t := 0.0
var sled := false
var focus: Node3D = null # dialogue partner for the two-shot
var in_combat := 0.0
var air := 0.0
var held := 0.0

func spawn(l: Land, pos: Vector3) -> void:
	setup(Cast.look("moss"), l, 2, 1 | 4)
	actor.hold("case"); team = "town"
	l.add_child(self); global_position = pos
	cam_rig.top_level = true; add_child(cam_rig); cam_rig.add_child(arm)
	cam_rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	arm.spring_length = 6.0; arm.collision_mask = 1; arm.margin = 0.3
	var sp := SphereShape3D.new(); sp.radius = 0.25; arm.shape = sp; arm.add_excluded_object(get_rid())
	arm.add_child(cam); cam.fov = 66; cam.far = 7000; cam.current = true
	cam_rig.global_position = pos + Vector3(0, 1.5, 0)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= e.relative.x * 0.0026 * G.sens; pitch = clampf(pitch - e.relative.y * 0.0022 * G.sens * (-1.0 if G.invert_y else 1.0), -1.25, 0.55)
	if not control or dead: return
	if e.is_action_pressed("attack"): swing()
	elif e.is_action_pressed("heavy"): heavy()
	elif e.is_action_pressed("dodge"): roll()
	elif e.is_action_pressed("p1"): objection()
	elif e.is_action_pressed("p2"): invoice()
	elif e.is_action_pressed("p3"): volunteer()
	elif e.is_action_pressed("p4"): notarise()

func _process(dt: float) -> void:
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if r.length() > 0.2: yaw -= r.x * dt * 2.8 * G.sens; pitch = clampf(pitch - r.y * dt * 2.0 * G.sens * (-1.0 if G.invert_y else 1.0), -1.25, 0.55)
	var tgt := get_global_transform_interpolated().origin + Vector3(0, 1.45, 0)
	var ln := 5.2; var fv := 66.0
	if focus and is_instance_valid(focus):
		var mid := (tgt + focus.global_position + Vector3(0, 1.35, 0)) * 0.5
		var d := focus.global_position - global_position; var a := atan2(d.x, d.z) + PI * 0.5 + 0.55
		cam_rig.global_position = cam_rig.global_position.lerp(mid, minf(1.0, dt * 5.0))
		yaw = lerp_angle(yaw, a, minf(1.0, dt * 4.0)); pitch = lerpf(pitch, -0.1, minf(1.0, dt * 4.0)); ln = 4.0; fv = 48.0
	else:
		cam_rig.global_position = cam_rig.global_position.lerp(tgt, minf(1.0, dt * 16.0))
		if sled: ln = 7.0; fv = 82.0
	arm.spring_length = lerpf(arm.spring_length, ln, minf(1.0, dt * 4.0)); cam.fov = lerpf(cam.fov, fv, minf(1.0, dt * 4.0))
	cam_rig.rotation = Vector3(pitch, yaw, 0)
	shake = maxf(0.0, shake - dt * 2.4)
	cam.h_offset = sin(Time.get_ticks_msec() * 0.071) * shake * 0.22; cam.v_offset = cos(Time.get_ticks_msec() * 0.083) * shake * 0.22

func aim() -> Vector3: return Vector3(-sin(yaw), 0, -cos(yaw))

func _physics_process(dt: float) -> void:
	for k in cd: cd[k] = maxf(0.0, cd[k] - dt)
	inv = maxf(0.0, inv - dt); combo_t -= dt; atk -= dt; dodge_t -= dt; in_combat -= dt; stun = maxf(0.0, stun - dt)
	if combo_t < 0.0: combo = 0
	var want := Vector3.ZERO
	if control and not dead and stun <= 0.0:
		var i := Input.get_vector("left", "right", "fwd", "back")
		var f := aim(); var rt := Vector3(-f.z, 0, f.x)
		var sp := 8.6 if Input.is_action_pressed("run") else 5.6
		if sled:
			var slope := Vector3(land.isl.ground(global_position.x - 1, global_position.z) - land.isl.ground(global_position.x + 1, global_position.z), 0, land.isl.ground(global_position.x, global_position.z - 1) - land.isl.ground(global_position.x, global_position.z + 1)) * 0.5
			# the tray points where the camera points: A/D turn it, W pushes, S drags a heel
			yaw -= i.x * dt * 2.5; f = aim()
			var v := Vector3(velocity.x, 0, velocity.z); var spd := v.length(); var goal := 9.5 - i.y * 3.0
			spd = clampf(spd + (slope.dot(f) * 22.0 + (goal - spd) * 1.4) * dt, 3.0, 18.0)
			want = v.normalized().lerp(f, minf(1.0, dt * 6.0)).normalized() * spd if v.length() > 0.5 else f * 3.0
			actor.act = "guard"; actor.act_len = 0.2; actor.act_t = 0
		else: want = (rt * i.x - f * i.y) * sp
		if dodge_t > 0.0: want = Vector3(sin(rotation.y), 0, cos(rotation.y)) * 12.5
		elif atk > 0.0: want *= 0.35
		if Input.is_action_just_pressed("jump") and (is_on_floor() or global_position.y < -0.5): velocity.y = 9.2; Snd.sfx("jump", -8.0)
	var was := is_on_floor()
	move(want, dt)
	if is_on_floor() and not was and air > 0.5: Fx.puff(land, global_position, Color("f0e0c0"), 7, 0.45, 2.0); Snd.sfx("step", -2.0)
	air = 0.0 if is_on_floor() else air + dt
	if actor.speed > 1.0 and is_on_floor():
		step_t -= dt * actor.speed
		if step_t < 0.0: step_t = 2.3; Snd.sfx("stepwood" if land.isl.is_deck or global_position.distance_to(land.isl.dock_at) < 14.0 else "step", -10.0, randf_range(0.85, 1.15))
		if sled and Engine.get_physics_frames() % 5 == 0: Fx.puff(land, global_position, Color("eaf4ff"), 3, 0.6, 2.0, 0.5)
	if in_combat < 0.0 and G.hp < G.hp_max: G.hp = minf(G.hp_max, G.hp + dt * 5.0)
	var rr := Vector2(global_position.x, global_position.z)
	if not land.isl.is_deck and rr.length() > land.isl.R * 1.3:
		rr = rr.limit_length(land.isl.R * 1.3); global_position.x = rr.x; global_position.z = rr.y

func soft_lock(rng: float) -> Foe:
	var best: Foe = null; var bs := 999.0
	for f: Foe in land.foes:
		if f.dead or f.team == team: continue
		var d := f.global_position - global_position; var l := d.length()
		if l > rng: continue
		var s := l - 2.2 * d.normalized().dot(aim())
		if s < bs: bs = s; best = f
	return best

func swing() -> void:
	if atk > 0.0 or dodge_t > 0.0 or stun > 0.0 or land.near_prompt_only(): return
	combo = combo % 3 + 1; combo_t = 0.85; atk = 0.34 if combo < 3 else 0.52
	var f := soft_lock(4.2)
	if f: face(f.global_position); knock = (f.global_position - global_position).normalized() * 4.5
	else: rotation.y = atan2(aim().x, aim().z)
	actor.play(["slash2", "slash", "stab"][combo - 1], atk); Snd.sfx("whoosh", -4.0, randf_range(0.9, 1.15))
	await get_tree().create_timer(0.12).timeout
	_hit(2.5 if combo < 3 else 3.0, 0.15, (11.0 if combo < 3 else 20.0), 4.0 if combo < 3 else 9.0)

func heavy() -> void:
	if atk > 0.0 or stun > 0.0: return
	atk = 0.75; actor.play("roll", 0.5); Snd.sfx("whoosh", 0.0, 0.7)
	await get_tree().create_timer(0.38).timeout
	Fx.ring(land, global_position + Vector3(0, 0.3, 0), 3.8, Color("e8b53a")); Snd.sfx("bonk"); shake = 0.5
	_hit(3.8, -1.0, 17.0, 12.0)

func _hit(rng: float, cone: float, dmg: float, push: float) -> void:
	if dead: return
	var any := false
	var fw := Vector3(sin(rotation.y), 0, cos(rotation.y))
	for f: Foe in land.foes.duplicate():
		if f.dead or f.team == team: continue
		var d := f.global_position - global_position; d.y = 0
		if d.length() < rng + f.radius and (cone < 0.0 or fw.dot(d.normalized()) > cone):
			f.hurt(dmg * G.power, d.normalized() * push, self); any = true
	if any: shake = maxf(shake, 0.25); in_combat = 6.0; land.hitstop()

func roll() -> void:
	if dodge_t > -0.25 or stun > 0.0: return
	dodge_t = 0.36; inv = 0.42; actor.play("roll", 0.36); Snd.sfx("dodge", -4.0)
	var i := Input.get_vector("left", "right", "fwd", "back")
	if i.length() > 0.2: var f := aim(); var d := Vector3(-f.z, 0, f.x) * i.x - f * i.y; rotation.y = atan2(d.x, d.z)

func hurt(dmg: float, push: Vector3, _by = null) -> void:
	if inv > 0.0 or dead or not control: return
	if G.easy: dmg *= 0.5
	dmg *= 1.0 - 0.13 * mini(3, G.num("ko_row")) # each knock-out in a row softens the next try
	G.hp -= dmg; inv = 0.5; knock = push; in_combat = 7.0; shake = 0.6; combo = 0
	actor.flash(); actor.play("hit", 0.3); Snd.sfx("hit"); Snd.sfx("y_oof", -4.0, 1.3)
	Fx.word(land, global_position + Vector3(0, 1.7, 0), ["OW", "OOF", "RUDE", "HEY"].pick_random(), Color("ff6a5a"), 0.7)
	G.changed.emit()
	if G.hp <= 0.0: land.knocked_out()

func _ready_to(k: String) -> bool:
	if k not in G.party or cd[k] > 0.0 or dead: Snd.sfx("error", -14.0); return false
	if k == "lucky" and land.lucky_state != "with": Snd.sfx("error", -14.0); return false
	cd[k] = CD[k] * (0.7 if k == "lucky" and G.has("whistle") else 1.0); in_combat = maxf(in_combat, 2.0)
	return true

func objection() -> void:
	if not _ready_to("moss"): return
	rotation.y = atan2(aim().x, aim().z); actor.play("shout", 0.7); Snd.sfx("y_object", 0.0, randf_range(0.95, 1.05)); shake = 0.4; G.stat("objections")
	Fx.word(land, global_position + Vector3(0, 2.3, 0) + aim(), "OBJECTION!", Color("ff5a4a"), 1.7, 1.0)
	for i in 3: get_tree().create_timer(i * 0.09).timeout.connect(func(): Fx.ring(land, global_position + aim() * (1.5 + i * 1.6) + Vector3(0, 1.1, 0), 1.4 + i, Color("ffd23c")))
	var cone := 0.35 if not G.has("megaphone") else 0.05
	for f: Foe in land.foes:
		var d := f.global_position - global_position; d.y = 0
		if not f.dead and f.team != team and d.length() < 9.5 and aim().dot(d.normalized()) > cone: f.stagger(3.0 if not f.boss else 1.2); f.hurt(5.0 * G.power, d.normalized() * 6.0, self)
	Q.event("objection")

func invoice() -> void:
	if not _ready_to("barb"): return
	var b: Follower = land.follower("barb"); if b: b.actor.play("throw", 0.4); b.bark(["That'll be forty dollars.", "I bill in fifteen-minute violences.", "Consider yourself upsold.", "Net thirty. Seconds."].pick_random())
	var n := 0
	for f: Foe in land.foes:
		if not f.dead and f.team != team and f.global_position.distance_to(global_position) < 14.0 and n < 5:
			n += 1; f.debt = 6.0; Fx.word(land, f.global_position + Vector3(0, 2.1, 0), "PAST DUE", Color("c890ff"), 0.9); G.gold += 3
	Snd.sfx("paper"); Snd.sfx("coin", -4.0); G.changed.emit()

func volunteer() -> void:
	if not _ready_to("lucky"): return
	var f := soft_lock(18.0); var l: Follower = land.follower("lucky")
	if l == null: return
	var tgt := f.global_position if f else global_position + aim() * 7.0
	l.volunteer(tgt)

func notarise() -> void:
	if not _ready_to("gravy"): return
	var g: Follower = land.follower("gravy"); if g: g.actor.play("cheer", 0.6); g.bark("HRONK. (Notarised.)")
	Snd.sfx("stamp"); Fx.ring(land, global_position + Vector3(0, 0.3, 0), 3.0, Color("7af0c0")); Fx.word(land, global_position + Vector3(0, 2.0, 0), "APPROVED", Color("7af0c0"), 1.1)
	G.heal(35.0 * (2.0 if G.has("stamp") else 1.0))
