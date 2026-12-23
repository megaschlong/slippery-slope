extends Node
## Plays the synthesized audio in /audio. Voices are strings of nonsense syllables whose
## pitch belongs to the speaker, so every line in the script is "acted" without recordings.
var pool: Array[AudioStreamPlayer] = []
var mus: Array[AudioStreamPlayer] = []
var amb := {}
var cur := 0
var track := ""
var cache := {}
var vp: AudioStreamPlayer
var vq: Array = []
var vt := 0.0
var vgap := 0.1
var vmode := "n"
var vpitch := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Sfx", "Voice"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in 20: pool.append(_p("Sfx"))
	for i in 2: mus.append(_p("Music"))
	vp = _p("Voice")
	for k in ["rain", "ocean", "wind", "fire"]:
		amb[k] = _p("Sfx"); amb[k].stream = _load("sfx/" + k, true); amb[k].volume_db = -60; amb[k].play()
	volumes()

func _p(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.bus = bus; add_child(p); return p

func _load(k: String, loop := false) -> AudioStream:
	if not cache.has(k):
		var path := "res://audio/%s.ogg" % k
		var s: AudioStream = load(path) if ResourceLoader.exists(path) else null
		if s == null: push_warning("missing sound " + k)
		elif loop: s = s.duplicate(); (s as AudioStreamOggVorbis).loop = true
		cache[k] = s
	return cache[k]

func volumes() -> void:
	for q in [["Music", G.vol.music], ["Sfx", G.vol.sfx], ["Voice", G.vol.voice]]:
		var i := AudioServer.get_bus_index(q[0]); AudioServer.set_bus_volume_db(i, linear_to_db(maxf(q[1], 0.0001))); AudioServer.set_bus_mute(i, q[1] < 0.01)

func sfx(k: String, db := 0.0, pitch := 1.0) -> void:
	var s := _load("sfx/" + k)
	if s == null: return
	for p in pool:
		if not p.playing:
			p.stream = s; p.volume_db = db; p.pitch_scale = pitch; p.play(); return

## Distance-attenuated effect for things out in the world.
func at(k: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	var cam := get_viewport().get_camera_3d()
	var d := cam.global_position.distance_to(pos) if cam else 0.0
	var v := db - maxf(0.0, d - 12.0) * 0.16
	if v > -40.0: sfx(k, v, pitch)

func jingle(k: String) -> void: sfx("j_" + k, -3.0)

func music(k: String) -> void:
	if k == track: return
	track = k
	var old := mus[cur]; cur = 1 - cur; var nw := mus[cur]
	var tw := create_tween().set_parallel(true)
	tw.tween_property(old, "volume_db", -50.0, 1.2)
	if k != "":
		nw.stream = _load("music/" + k, true); nw.volume_db = -30.0; nw.play()
		tw.tween_property(nw, "volume_db", -7.0, 1.2)
	tw.chain().tween_callback(func(): if mus[1 - cur] == old: old.stop())

func music_pos() -> float: return mus[cur].get_playback_position() + AudioServer.get_time_since_last_mix()

func voice(who: String, text: String) -> void:
	var c: Dictionary = Cast.P.get(who, {})
	vq.clear()
	if c.is_empty() or c.pitch <= 0.0: return
	vmode = "w" if c.get("whisper", false) else ("r" if c.get("robot", false) else "n")
	vpitch = c.pitch
	if c.get("honk", false): sfx("honk", -4.0, randf_range(0.9, 1.15)); return
	var h := absi(hash(text))
	var n := clampi(int(text.length() / 4.2), 2, 26)
	for i in n: vq.append([(h / (i * i + 1) + i * 7) % 16, 1.0 + 0.16 * sin(i * 1.7 + h % 7) + (0.18 if text.ends_with("?") and i > n - 3 else 0.0)])
	vgap = 0.105; vt = 0.0

func hush() -> void: vq.clear()

func _process(dt: float) -> void:
	vt -= dt
	if vt <= 0.0 and vq.size() > 0:
		var q: Array = vq.pop_front(); vt = vgap / clampf(vpitch, 0.75, 1.3)
		vp.stream = _load("voice/%s%d" % [vmode, q[0]]); vp.pitch_scale = clampf(vpitch * q[1], 0.3, 2.5); vp.volume_db = -5.0; vp.play()

func ambience(rain: float, sea: float, wind: float, fire := 0.0) -> void:
	for q in [["rain", rain], ["ocean", sea], ["wind", wind], ["fire", fire]]: amb[q[0]].volume_db = lerpf(amb[q[0]].volume_db, linear_to_db(maxf(q[1], 0.001)) - 6.0, 0.05)
