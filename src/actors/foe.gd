class_name Foe
extends Walker
## Enemy (or, in three-way brawls, somebody else's enemy). Telegraph, strike, recover.
const KIND := {
	pirate = {hp = 42.0, spd = 4.6, dmg = 9.0, reach = 1.9, hold = "cutlass", wind = 0.5, ranged = 0.0},
	ninja = {hp = 32.0, spd = 6.2, dmg = 8.0, reach = 1.9, hold = "katana", wind = 0.36, ranged = 0.35},
	horde = {hp = 30.0, spd = 7.4, dmg = 7.0, reach = 1.8, hold = "pump", wind = 0.4, ranged = 0.0},
	jolly = {hp = 48.0, spd = 5.0, dmg = 10.0, reach = 1.9, hold = "foam", wind = 0.55, ranged = 0.25},
	guru = {hp = 36.0, spd = 4.2, dmg = 7.0, reach = 1.8, hold = "", wind = 0.6, ranged = 0.4},
	luggage = {hp = 34.0, spd = 4.8, dmg = 8.0, reach = 1.8, hold = "case", wind = 0.5, ranged = 0.0},
}
var kind := "pirate"
var k := {}
var boss := false
var hp_max := 40.0
var state := "idle"
var st := 0.0
var target: Node3D
var cool := 1.0
var debt := 0.0
var home := Vector3.ZERO
var guard := false # stealth sentry
var cone: MeshInstance3D
var patrol: Array = []
var pi := 0
var qid := ""
var bar: MeshInstance3D
var wander := 0.0
var goal := Vector3.ZERO
var alarmed := false
var nm := ""
var mark: Label3D

func spawn(kd: String, l: Land, pos: Vector3, o := {}) -> Foe:
	kind = kd; k = KIND[kd]; team = o.get("team", kd); boss = o.get("boss", false); qid = o.get("qid", ""); nm = o.get("name", "")
	var lk: Dictionary = Cast.look(o.who) if o.has("who") else Cast.random_look(kd, randi() % 9999)
	if boss and not o.has("who"): lk = lk.duplicate(); lk.h = lk.h * 1.35
	radius = 0.36 if not boss else 0.55
	setup(lk, l, 4, 1 | 2 | 4)
	hp = o.get("hp", k.hp * (7.0 if boss else 2.4)) * (1.0 + 0.09 * float(Q.done.size()) * (0.5 if G.easy else 1.0)); hp_max = hp
	actor.hold(k.hold if not o.has("hold") else o.hold); actor.mood = "angry"
	l.add_child(self); global_position = pos; home = pos; goal = pos; guard = o.get("guard", false); cool = randf_range(0.4, 1.8)
	if guard: _cone(); actor.mood = "normal"
	bar = MeshInstance3D.new(); var q := QuadMesh.new(); q.size = Vector2(1.0, 0.12); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color("ff5a4a"); m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.no_depth_test = true; q.material = m
	bar.mesh = q; bar.position.y = actor.h + 0.35; bar.visible = false; bar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bar)
	mark = Label3D.new(); mark.text = "!"; mark.font = Mats.title_font(); mark.font_size = 160; mark.pixel_size = 0.006; mark.outline_size = 40; mark.modulate = Color("ff4a3a"); mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; mark.position.y = actor.h + 0.7; mark.visible = false; mark.no_depth_test = true; add_child(mark)
	return self

func _cone() -> void:
	var kt := MK.new(); var rng := 8.5
	for i in 12:
		var a := lerpf(-0.6, 0.6, i / 12.0); var b := lerpf(-0.6, 0.6, (i + 1) / 12.0)
		kt.tri(Vector3(0, 0, 0), Vector3(sin(a) * rng, 0, cos(a) * rng), Vector3(sin(b) * rng, 0, cos(b) * rng), Vector3.UP, Color.WHITE)
	var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(1, 0.85, 0.2, 0.32); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.no_depth_test = false
	cone = kt.inst(m); cone.position.y = 0.35; cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(cone)

func sees(p: Vector3) -> bool:
	var d := p - global_position; d.y = 0
	return d.length() < 8.5 and (d.length() < 1.6 or Vector3(sin(rotation.y), 0, cos(rotation.y)).dot(d.normalized()) > 0.82)

func stagger(t: float) -> void:
	if dead: return
	stun = maxf(stun, t); state = "chase"; mark.visible = false; actor.mood = "shock"

func hurt(dmg: float, push: Vector3, by = null) -> void:
	if dead: return
	if stun > 0.0: dmg *= 1.4
	if G.has("lawbook") and by == land.player: dmg *= 1.25
	hp -= dmg; knock = push * (0.25 if boss else 1.0); actor.flash(); Snd.at("hit", global_position, -3.0, randf_range(0.9, 1.2))
	Fx.word(land, global_position + Vector3(randf_range(-0.3, 0.3), actor.h + 0.1, 0), str(int(dmg)), Color("fff3c0"), 0.55, 0.5); Fx.puff(land, global_position + Vector3(0, 1, 0), Color("fff0c8"), 4, 0.35, 3.0, 0.3)
	if not boss: actor.play("hit", 0.25); if state == "wind" and randf() < 0.6: state = "chase"; mark.visible = false; cool = 0.6
	if guard and not alarmed: land.alarm(self)
	bar.visible = true; bar.scale.x = clampf(hp / hp_max, 0.02, 1.0)
	if by is Node3D and (target == null or randf() < 0.4): target = by
	if hp <= 0.0: _down()

func _down() -> void:
	dead = true; actor.ko = true; mark.visible = false; bar.visible = false; collision_layer = 0; if cone: cone.visible = false
	Snd.at("poof", global_position); land.foe_down(self)
	Fx.word(land, global_position + Vector3(0, 1.4, 0), {pirate = ["ON BREAK", "FILED A GRIEVANCE", "CLOCKED OUT"], ninja = ["OUT OF OFFICE", "CIRCLING BACK", "OFFBOARDED"], horde = ["DNF", "PUNCTURE", "RIDE PAUSED"], jolly = ["LESS JOLLY", "REFUNDED"], guru = ["UNCENTERED", "REALIGNED"], luggage = ["UNCLAIMED", "MISROUTED"]}[kind].pick_random(), Color("ffd23c"), 0.8, 1.1)
	await get_tree().create_timer(1.5).timeout
	Fx.puff(land, global_position + Vector3(0, 0.4, 0), Color.WHITE, 12, 0.8, 3.0); queue_free()

func _pick() -> void:
	var best := 999.0; target = null
	var p := land.player
	if p and not p.dead and team != "town" and (not guard or alarmed): best = p.global_position.distance_to(global_position) * 0.85; target = p
	for f: Foe in land.foes:
		if f == self or f.dead or f.team == team: continue
		var d := f.global_position.distance_to(global_position)
		if d < best: best = d; target = f
	if best > (60.0 if boss or alarmed else 24.0): target = null

func _physics_process(dt: float) -> void:
	if dead: actor.speed = 0.0; if not is_on_floor(): move(Vector3.ZERO, dt)
	if dead: return
	st -= dt; cool -= dt
	if debt > 0.0:
		debt -= dt
		if int((debt + dt) * 2.0) != int(debt * 2.0): hp -= 3.0 * G.power; bar.visible = true; bar.scale.x = clampf(hp / hp_max, 0.02, 1.0); if hp <= 0.0: _down(); return
	if land.frozen: move(Vector3.ZERO, dt); return
	if stun > 0.0: stun -= dt; actor.play("cower", 0.2); move(Vector3.ZERO, dt); if stun <= 0.0: actor.mood = "angry"
	if stun > 0.0: return
	if guard and not alarmed: _patrol(dt); return
	if target == null or not is_instance_valid(target) or (target is Walker and (target as Walker).dead) or randf() < dt * 0.5: _pick()
	if target == null:
		wander -= dt
		if wander < 0.0: wander = randf_range(2, 5); goal = home + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
		var g := goal - global_position; g.y = 0; move(g.normalized() * 1.8 if g.length() > 0.8 else Vector3.ZERO, dt); return
	if target == land.player: land.player.in_combat = maxf(land.player.in_combat, 2.5)
	var d := target.global_position - global_position; d.y = 0; var l := d.length(); var dir := d.normalized()
	match state:
		"idle", "chase":
			var want := dir * float(k.spd)
			var ready := cool <= 0.0 and land.take_token(self)
			if l < 3.4 and not ready: want = (Vector3(dir.z, 0, -dir.x) * (1.0 if get_instance_id() % 2 else -1.0) * 2.0 - dir * (1.4 if l < 2.4 else -0.4))
			elif l < k.reach * 0.85: want = Vector3.ZERO
			for f: Foe in land.foes: # spread out
				if f != self and not f.dead: var q := global_position - f.global_position; q.y = 0; if q.length() < 1.3: want += q.normalized() * 2.4
			move(want, dt); rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), dt * 10.0)
			if ready and l < k.reach + 0.5: state = "wind"; st = k.wind * (1.25 if G.easy else 1.0); mark.visible = true; actor.play("guard", st)
			elif cool <= 0.0 and l > 5.0 and l < 14.0 and randf() < k.ranged * dt * 2.0: state = "aim"; st = 0.5; mark.visible = true; actor.play("point", 0.5)
			elif boss and cool <= 0.0 and randf() < dt * 0.9: state = "slam"; st = 0.95; mark.visible = true; actor.play("cheer", 0.95); land.telegraph(global_position, 5.2, 0.95)
		"wind":
			move(dir * 1.2, dt); rotation.y = lerp_angle(rotation.y, atan2(dir.x, dir.z), dt * 8.0)
			if st <= 0.0: state = "strike"; st = 0.4; mark.visible = false; actor.play("slash", 0.35); knock = dir * (7.0 if kind != "horde" else 11.0); Snd.at("whoosh", global_position, -5.0); _strike.call_deferred(dir)
		"strike":
			move(Vector3.ZERO, dt)
			if st <= 0.0: state = "chase"; cool = randf_range(1.0, 2.3) * (0.6 if boss else 1.0) * (1.3 if G.easy else 1.0); land.free_token(self)
		"aim":
			move(Vector3.ZERO, dt); rotation.y = atan2(dir.x, dir.z)
			if st <= 0.0: state = "strike"; st = 0.4; mark.visible = false; actor.play("throw", 0.35); land.throw_note(self, target)
		"slam":
			move(Vector3.ZERO, dt)
			if st <= 0.0:
				state = "strike"; st = 0.8; mark.visible = false; Snd.at("explode", global_position, -6.0, 1.4); Fx.ring(land, global_position + Vector3(0, 0.3, 0), 5.2, Color("ff6a4a")); Fx.puff(land, global_position, Color("f0e0c0"), 16, 1.0, 6.0); if land.player: land.player.shake = 0.8
				if l < 5.4 and target.has_method("hurt"): target.hurt(k.dmg * 1.6, dir * 12.0, self)

func _strike(dir: Vector3) -> void:
	await get_tree().create_timer(0.1).timeout
	if dead or target == null or not is_instance_valid(target): return
	var d := target.global_position - global_position
	if absf(d.y) < 2.0 and Vector2(d.x, d.z).length() < k.reach + 0.55 and target.has_method("hurt"): target.hurt(k.dmg * (1.5 if boss else 1.0) * (1.0 + 0.035 * Q.done.size()), dir * 7.0, self)

func _patrol(dt: float) -> void:
	if patrol.is_empty(): move(Vector3.ZERO, dt); rotation.y += sin(Ocean.time * 0.8 + home.x) * dt * 0.9
	else:
		var g: Vector3 = patrol[pi] - global_position; g.y = 0
		if g.length() < 0.9: st = 1.4 if st < -0.1 else st; if st <= 0.05: pi = (pi + 1) % patrol.size(); st = -0.2
		move(g.normalized() * 2.0 if g.length() > 0.9 else Vector3.ZERO, dt, 5.0)
	var p := land.player
	if p and not land.frozen:
		var s := sees(p.global_position)
		(cone.get_active_material(0) as StandardMaterial3D).albedo_color = Color(1, 0.25, 0.15, 0.45) if s else Color(1, 0.85, 0.2, 0.32)
		mark.visible = s
		if s: land.detect += dt * (1.5 if global_position.distance_to(p.global_position) < 4.0 else 0.85) * land.cover; if land.detect >= 1.0: land.alarm(self)
