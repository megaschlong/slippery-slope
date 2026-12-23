extends Node3D
# Art check: godot --path . res://tools/viewer.tscn -- mode=cast|island id=slope cam=x,y,z,tx,ty,tz hour=10 weather=clear out=file.png
var a := {mode = "cast", id = "slope", cam = "", hour = "10", weather = "clear", out = "/tmp/x.png", q = "2"}
func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var p := s.split("=", true, 1)
		if p.size() == 2: a[p[0]] = p[1]
	G.hour = float(a.hour); G.weather = a.weather; G.quality = int(a.q)
	add_child(SkyRig.new()); add_child(Ocean.new())
	var cam := Camera3D.new(); cam.fov = 60; cam.far = 6000; add_child(cam); cam.current = true
	var t0 := Time.get_ticks_msec()
	if a.mode == "cast":
		var k := MK.new(); k.box(Vector3(60, 1, 30), Vector3(0, 0.6, 0), Color("e8d8a8")); add_child(k.inst())
		var i := 0
		var row: Array = Cast.P.keys().filter(func(x): return x not in ["news", "horde", "narrator"])
		var kinds := ["pirate", "pirate", "ninja", "horde", "jolly", "guru", "town", "town", "town"]
		for id in row + kinds.map(func(x): return "#" + x):
			var lk: Dictionary = Cast.look(id) if not id.begins_with("#") else Cast.random_look(id.substr(1), i)
			var ac := Actor.make(lk); add_child(ac)
			ac.position = Vector3((i % 11 - 5) * 1.75, 1.1, -(i / 11) * 2.6 + 2)
			if Cast.P.has(id) and Cast.P[id].has("hold"): ac.hold(Cast.P[id].hold)
			if i % 5 == 1: ac.say(9.0)
			i += 1
		cam.position = Vector3(0, 4.6, 11); cam.look_at(Vector3(0, 1.4, -0.5))
	else:
		var isl := Island.make(a.id, true); add_child(isl)
		print("build ms ", Time.get_ticks_msec() - t0)
		var d := isl.poi("square")
		cam.position = isl.pier_end + Vector3(6, 9, 0) + isl.dock_dir * 12; cam.look_at(d + Vector3(0, 4, 0))
	if a.cam != "":
		var c: PackedStringArray = a.cam.split(",")
		cam.position = Vector3(float(c[0]), float(c[1]), float(c[2])); cam.look_at(Vector3(float(c[3]), float(c[4]), float(c[5])))
	for i in 50: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a.out)
	print("fps ", Engine.get_frames_per_second(), " draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
