class_name Npc
extends Node3D
## A talker (named) or a passer-by (folk). No physics; feet follow the ground.
var id := ""
var actor: Actor
var land: Land
var folk := ""
var goal := Vector3.ZERO
var wait := 0.0
var home := Vector3.ZERO
var mark: Label3D
var tag: Label3D
var bark_cd := 0.0
var rest_yaw := 0.0
var busy := false

static func make(who: String, l: Land, pos: Vector3, yaw := 0.0, folk_kind := "", sd := 0) -> Npc:
	var n := Npc.new(); n.id = who; n.land = l; n.folk = folk_kind; n.home = pos; n.goal = pos; n.rest_yaw = yaw
	n.actor = Actor.make(Cast.look(who) if folk_kind == "" else Cast.random_look(folk_kind, sd)); n.add_child(n.actor)
	l.add_child(n); n.global_position = pos; n.rotation.y = yaw
	if folk_kind == "":
		n.actor.hold(Cast.P[who].get("hold", ""))
		var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var cy := CylinderShape3D.new(); cy.radius = 0.4; cy.height = 1.8; cs.shape = cy; cs.position.y = 0.9; sb.add_child(cs); n.add_child(sb)
		n.mark = Label3D.new(); n.mark.font = Mats.title_font(); n.mark.font_size = 190; n.mark.pixel_size = 0.0055; n.mark.outline_size = 44; n.mark.outline_modulate = Style.INK; n.mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.mark.position.y = n.actor.h + 0.85; n.add_child(n.mark)
		n.tag = Label3D.new(); n.tag.text = Cast.nm(who); n.tag.font = Style.bold(); n.tag.font_size = 44; n.tag.pixel_size = 0.0045; n.tag.outline_size = 14; n.tag.outline_modulate = Style.INK; n.tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.tag.position.y = n.actor.h + 0.32; n.add_child(n.tag)
	return n

func refresh() -> void:
	if mark == null: return
	mark.text = ""
	for q: Array in Q.here(land.id):
		if q[1].t == "talk" and q[1].who == id: mark.text = "?"; mark.modulate = Color("5ad8ff") if not Q.def(q[0]).get("main", false) else Color("ffd23c"); return
	if Q.offers(id) != "": mark.text = "!"; mark.modulate = Color("7af07a")

func _process(dt: float) -> void:
	bark_cd -= dt
	var p := land.player
	if p == null: return
	var d := global_position.distance_to(p.global_position)
	visible = d < 130.0
	if mark: mark.position.y = actor.h + 0.85 + sin(Ocean.time * 3.0) * 0.09; tag.visible = d < 9.0 and not land.frozen
	if folk == "":
		if d < 6.0: var a := atan2(p.global_position.x - global_position.x, p.global_position.z - global_position.z); rotation.y = lerp_angle(rotation.y, a, minf(1.0, dt * 4.0))
		else: rotation.y = lerp_angle(rotation.y, rest_yaw, minf(1.0, dt * 2.0))
		return
	if d < 5.0 and bark_cd < 0.0 and not land.frozen and p.in_combat <= 0.0:
		bark_cd = randf_range(18, 40); land.bubble(self, Jokes.BARK.get(folk, Jokes.BARK.none).pick_random(), actor.h + 0.4, 3.6); actor.say(1.4)
	var g := goal - global_position; g.y = 0
	if p.in_combat > 0.0 and d < 14.0 and folk not in ["pirate", "ninja"]: # sensible people run
		var away := (global_position - p.global_position).normalized() * 5.0; _step(away, dt); return
	if wait > 0.0: wait -= dt; actor.speed = 0.0; return
	if g.length() < 0.6:
		wait = randf_range(1.5, 8.0)
		for i in 8:
			var c := home + Vector3(randf_range(-14, 14), 0, randf_range(-14, 14))
			if land.isl.free_spot(Vector2(c.x, c.z), -1.5) and land.isl.ground(c.x, c.z) > 1.4: goal = c; break
	else: _step(g.normalized() * 1.7, dt)

func _step(v: Vector3, dt: float) -> void:
	var np := global_position + v * dt
	if land.isl.is_deck and absf(np.x) > (land.isl.def.deck as Vector2).x - 1.5: goal = home; return
	if not land.isl.free_spot(Vector2(np.x, np.z), -3.0): goal = home if global_position.distance_to(home) > 1.0 else global_position; wait = 1.0; if v.length() < 3.0: return
	np.y = maxf(land.isl.ground(np.x, np.z), -0.7); global_position = np; rotation.y = lerp_angle(rotation.y, atan2(v.x, v.z), dt * 7.0); actor.speed = v.length()
