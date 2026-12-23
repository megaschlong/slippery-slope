class_name Follower
extends Walker
## A party member trailing Moss. Lucky's comings and goings are run by Land.
var id := ""
var slot := 0
var stuck := 0.0
var mission := Vector3.INF
var fuse := 0.0
var chat := 8.0
var atk := 0.0
var bubble: Label3D

func spawn(who: String, l: Land, pos: Vector3, i: int) -> void:
	id = who; slot = i
	setup(Cast.look(who), l, 0, 1)
	l.add_child(self); global_position = pos
	if who == "barb": actor.hold("clipboard")

func bark(t: String, secs := 2.6) -> void:
	if bubble and is_instance_valid(bubble): bubble.queue_free()
	bubble = land.bubble(self, t, actor.h + 0.5, secs); Snd.voice(id, t); actor.say(minf(secs * 0.6, 1.6))

func volunteer(p: Vector3) -> void: mission = p; fuse = 1.7; bark(["I'll go first!", "This looks safe!", "Volunteering!", "I have a helmet!"].pick_random())

func _physics_process(dt: float) -> void:
	if dead: actor.speed = 0.0; return
	var p := land.player
	if p == null: return
	if mission != Vector3.INF:
		fuse -= dt; var d := mission - global_position; d.y = 0
		move(d.normalized() * 11.0 if d.length() > 0.8 else Vector3.ZERO, dt)
		actor.set_tint(Color(2, 1.2, 1.0) if int(fuse * 10.0) % 2 == 0 else Color.WHITE)
		if fuse <= 0.0 or d.length() < 0.9: mission = Vector3.INF; actor.set_tint(Color.WHITE); land.lucky_blast(self)
		return
	var back := Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)); var side := Vector3(back.z, 0, -back.x)
	var off: Vector3 = [-back * 1.8 + side * 1.1, -back * 1.9 - side * 1.1, -back * 3.1, -back * 3.4 + side * 1.6][slot % 4]
	var tgt := p.global_position + off
	var foe: Foe = null
	if p.in_combat > 0.0 and id != "lucky":
		for f: Foe in land.foes: if not f.dead and f.team != "town" and f.global_position.distance_to(global_position) < 7.0: foe = f; break
	if foe:
		tgt = foe.global_position + (global_position - foe.global_position).normalized() * 1.5
		atk -= dt
		if atk < 0.0 and global_position.distance_to(foe.global_position) < 2.2: atk = 1.5; face(foe.global_position); actor.play("slash", 0.4); foe.hurt(5.0 * G.power, (foe.global_position - global_position).normalized() * 3.0, self)
	var d := tgt - global_position; d.y = 0
	var l := d.length()
	var sp := 0.0 if l < 0.7 else clampf(l * 2.6, 2.0, 10.0)
	if p.sled and l > 2.0: sp = clampf(l * 3.0, 4.0, 22.0)
	move(d.normalized() * sp, dt)
	if l < 1.6 and p.actor.speed < 0.3 and not foe: rotation.y = lerp_angle(rotation.y, atan2(p.global_position.x - global_position.x, p.global_position.z - global_position.z), dt * 3.0)
	if sp > 2.0 and actor.speed < 1.0 and is_on_floor():
		stuck += dt
		if stuck > 0.35: velocity.y = 8.0
		if stuck > 1.6: _catch_up()
	else: stuck = 0.0
	if l > 26.0: _catch_up()

func _catch_up() -> void:
	stuck = 0.0
	global_position = land.behind_camera(7.0); velocity = Vector3.ZERO; reset_physics_interpolation()
