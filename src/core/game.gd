extends Node
## Global game state: money, reputation, party, islands, clock, saving.
signal changed
signal toast(msg: String, kind: String)
signal rep_changed(who: String, delta: int)

const SAVE := "user://save_%d.json"
const CFG := "user://settings.json"
var FACTIONS := {
	pirate = {name = "Amalgamated Pirates, Local 404", short = "Local 404", col = Color("d9483b")},
	ninja = {name = "Silent Partners LLP", short = "Silent Partners", col = Color("6a5acd")},
	town = {name = "Town of Slippery Slope", short = "Slippery Slope", col = Color("2fae8f")},
	jolly = {name = "Jollity Cruise Lines", short = "Jollity", col = Color("ff7ab8")},
}
const GOODS := {
	sand = {name = "Pre-Owned Sand", base = 8},
	fondue = {name = "Fondue Concentrate", base = 22},
	staples = {name = "Staples (Load-Bearing)", base = 35},
	lava = {name = "Artisanal Lava", base = 60},
	lanyards = {name = "Lanyards", base = 14},
	regret = {name = "Bottled Regret", base = 95},
}

var gold := 60
var day := 1
var hour := 8.0
var weather := "clear"
var wind := Vector2(0.8, 0.6)
var flags := {}
var items := {}
var rep := {pirate = 0, ninja = 0, town = 10}
var susp := {pirate = 0.0, ninja = 0.0}
var party: Array = ["moss"]
var islands := {}
var cargo := {}
var prices := {}
var ship := {}
var flag := "town"
var hp := 100.0
var hp_max := 100.0
var power := 1.0
var deaths := 0
var death_log: Array = []
var loc := "slope"
var at_sea := false
var sea_pos := Vector2(0, 175)
var sea_yaw := 0.0
var maps_found: Array = []
var maps_done: Array = []
var news: Array = []
var playtime := 0.0
var stats := {sunk = 0, boarded = 0, duels = 0, captured = 0, lies = 0, objections = 0}
var weather_t := 120.0
var slot := 0
var lucky_gone := false # chapter four: the one time the joke stops
var clock_on := false
var main: Main

# settings (separate file)
var quality := 2
var vol := {music = 0.7, sfx = 0.85, voice = 0.8}
var invert_y := false
var sens := 1.0
var fullscreen := true
var text_speed := 1.0
var easy := false
var test := false # set by the automated test driver

const ACTIONS := {
	fwd = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT],
	jump = [KEY_SPACE], run = [KEY_SHIFT], dodge = [KEY_C, KEY_CTRL], use = [KEY_E, KEY_ENTER], attack = [], heavy = [],
	p1 = [KEY_1], p2 = [KEY_2], p3 = [KEY_3], p4 = [KEY_4],
	journal = [KEY_J, KEY_TAB], map = [KEY_M], pause = [KEY_ESCAPE], board = [KEY_F], ammo = [KEY_R], flag = [KEY_G],
	hi = [KEY_W, KEY_UP], lo = [KEY_S, KEY_DOWN], mid = [KEY_D, KEY_RIGHT],
	lane0 = [KEY_A, KEY_LEFT], lane1 = [KEY_S, KEY_DOWN], lane2 = [KEY_W, KEY_UP], lane3 = [KEY_D, KEY_RIGHT],
}
const PAD := {
	jump = JOY_BUTTON_A, use = JOY_BUTTON_X, dodge = JOY_BUTTON_B, attack = JOY_BUTTON_RIGHT_SHOULDER, heavy = JOY_BUTTON_LEFT_SHOULDER,
	p1 = JOY_BUTTON_DPAD_UP, p2 = JOY_BUTTON_DPAD_RIGHT, p3 = JOY_BUTTON_DPAD_DOWN, p4 = JOY_BUTTON_DPAD_LEFT,
	journal = JOY_BUTTON_BACK, pause = JOY_BUTTON_START, map = JOY_BUTTON_Y, board = JOY_BUTTON_Y, run = JOY_BUTTON_LEFT_STICK, ammo = JOY_BUTTON_RIGHT_STICK,
	hi = JOY_BUTTON_DPAD_UP, lo = JOY_BUTTON_DPAD_DOWN, mid = JOY_BUTTON_DPAD_RIGHT,
	lane0 = JOY_BUTTON_DPAD_LEFT, lane1 = JOY_BUTTON_DPAD_DOWN, lane2 = JOY_BUTTON_DPAD_UP, lane3 = JOY_BUTTON_DPAD_RIGHT,
}

func _enter_tree() -> void:
	for a: String in ACTIONS:
		if not InputMap.has_action(a): InputMap.add_action(a, 0.3)
		for k: int in ACTIONS[a]:
			var e := InputEventKey.new(); e.physical_keycode = k as Key
			InputMap.action_add_event(a, e)
		if PAD.has(a):
			var j := InputEventJoypadButton.new(); j.button_index = PAD[a]
			InputMap.action_add_event(a, j)
	for q: Array in [["attack", MOUSE_BUTTON_LEFT], ["heavy", MOUSE_BUTTON_RIGHT]]:
		var m := InputEventMouseButton.new(); m.button_index = q[1]
		InputMap.action_add_event(q[0], m)
	for q: Array in [["left", JOY_AXIS_LEFT_X, -1.0], ["right", JOY_AXIS_LEFT_X, 1.0], ["fwd", JOY_AXIS_LEFT_Y, -1.0], ["back", JOY_AXIS_LEFT_Y, 1.0]]:
		var m := InputEventJoypadMotion.new(); m.axis = q[1]; m.axis_value = q[2]
		InputMap.action_add_event(q[0], m)
	load_cfg()
	new_game()

func new_game() -> void:
	gold = 60; day = 1; hour = 8.0; weather = "clear"; wind = Vector2(0.8, 0.6)
	flags = {}; items = {}; rep = {pirate = 0, ninja = 0, town = 10}; susp = {pirate = 0.0, ninja = 0.0}
	party = ["moss"]; cargo = {}; prices = {}; flag = "town"; hp = 100.0; hp_max = 100.0; power = 1.0
	deaths = 0; death_log = []; loc = "slope"; at_sea = false; sea_pos = Vector2(0, 175); sea_yaw = 0.0
	maps_found = []; maps_done = []; news = []; playtime = 0.0; lucky_gone = false
	stats = {sunk = 0, boarded = 0, duels = 0, captured = 0, lies = 0, objections = 0}
	ship = {hull = 100.0, hull_max = 100.0, sail = 1, guns = 3, crew = 12, crew_max = 20, hold = 12, ammo = 0}
	islands = {}
	for id: String in World.ISLANDS:
		var w: Dictionary = World.ISLANDS[id]
		islands[id] = {owner = w.owner, garrison = w.get("garrison", 0), seen = id == "slope"}
	roll_prices()
	Q.reset()

func _process(dt: float) -> void:
	if not clock_on: return
	playtime += dt
	hour += dt / 32.0
	if hour >= 24.0:
		hour -= 24.0; day += 1
		new_day()
	weather_t -= dt
	if weather_t < 0.0: roll_weather()
	for k in susp: susp[k] = maxf(0.0, susp[k] - dt * 0.02)

func roll_weather() -> void:
	weather_t = randf_range(110, 220)
	wind = Vector2.from_angle(wind.angle() + randf_range(-0.9, 0.9))
	var pool := ["clear", "clear", "clear", "breeze", "breeze", "overcast", "rain", "rain", "storm", "fog"]
	weather = pool.pick_random()
	changed.emit()

func new_day() -> void:
	var inc := 0
	for id: String in islands:
		if islands[id].owner == "town": inc += 25 if id == "slope" else 45
	if inc > 0 and at_least("m08"):
		gold += inc
		say("Island dues collected: +%d gold" % inc, "gold")
	roll_prices()
	war_tick()
	changed.emit()

func at_least(q: String) -> bool: return Q.done.has(q) or Q.active.has(q)

func war_tick() -> void:
	if not at_least("m08"): return
	var ids := []
	for id: String in islands:
		if World.ISLANDS[id].get("war", false): ids.append(id)
	ids.shuffle()
	for id: String in ids:
		var o: String = islands[id].owner
		islands[id].garrison = mini(islands[id].garrison + 1, 9)
		if randf() < 0.22:
			var foe := "ninja" if o == "pirate" else "pirate"
			if o == "town": foe = ["pirate", "ninja"].pick_random()
			if randi() % 10 > islands[id].garrison:
				islands[id].owner = foe; islands[id].garrison = 4
				post_news(Jokes.takeover(World.ISLANDS[id].name, FACTIONS[foe].short, FACTIONS[o].short))
			else: islands[id].garrison = maxi(1, islands[id].garrison - 2)
			return

func post_news(s: String) -> void:
	news.push_front("Day %d — %s" % [day, s])
	if news.size() > 14: news.pop_back()
	say("THE DAILY SLOPE: " + s, "news")

func roll_prices() -> void:
	for id: String in World.ISLANDS:
		var r := RandomNumberGenerator.new()
		r.seed = hash(id) + day / 2
		prices[id] = {}
		for g: String in GOODS:
			var bias: float = World.ISLANDS[id].get("goods", {}).get(g, 1.0)
			prices[id][g] = maxi(2, int(GOODS[g].base * bias * r.randf_range(0.8, 1.25)))

# ---- vocabulary used by dialogue scripts and quest rewards ----
func say(msg: String, kind := "info") -> void: toast.emit(msg, kind)
func flag_on(k: String) -> bool: return flags.get(k, false) == true
func num(k: String) -> int: return int(flags.get(k, 0))
func set_flag(k: String, v = true) -> void: flags[k] = v; changed.emit()
func bump(k: String, n := 1) -> void: flags[k] = int(flags.get(k, 0)) + n; changed.emit()
func has(k: String, n := 1) -> bool: return int(items.get(k, 0)) >= n
func give(k: String, n := 1) -> void:
	items[k] = int(items.get(k, 0)) + n
	if n > 0: say("Got %s%s" % [Items.nm(k), " x%d" % n if n > 1 else ""], "item"); Snd.sfx("pickup")
	if items[k] <= 0: items.erase(k)
	changed.emit()
func take(k: String, n := 1) -> void: give(k, -n)
func pay(n: int) -> void:
	gold = maxi(0, gold + n)
	say(("+%d gold" if n > 0 else "%d gold") % n, "gold"); Snd.sfx("coin")
	changed.emit()
func like(who: String, n: int) -> void:
	rep[who] = clampi(rep[who] + n, -100, 100)
	rep_changed.emit(who, n); changed.emit()
func suspect(who: String, n: float) -> void:
	susp[who] = clampf(susp[who] + n, 0.0, 100.0)
	if n > 0: say("%s suspicion +%d" % [FACTIONS[who].short, int(n)], "bad")
	changed.emit()
func join(who: String) -> void:
	if who not in party: party.append(who)
	Snd.jingle("join"); say("%s joined the party" % Cast.nm(who), "item"); changed.emit()
func leave(who: String) -> void: party.erase(who); changed.emit()
func heal(n: float) -> void: hp = clampf(hp + n, 0.0, hp_max); changed.emit()
func incident(cause: String) -> void:
	deaths += 1
	death_log.append(cause)
	changed.emit()
func owned(who: String) -> int:
	var n := 0
	for id: String in islands:
		if islands[id].owner == who: n += 1
	return n
func rank(who: String) -> String:
	var r: int = rep[who]
	var t: Array = {pirate = ["Scab", "Applicant", "Dues-Payer", "Shop Steward", "Commodore of Grievances"],
		ninja = ["Known Quantity", "Unpaid Intern", "Associate", "Senior Associate", "Equity Shadow"],
		town = ["Trespasser", "Tenant", "Resident", "Pillar", "Load-Bearing Pillar"]}[who]
	return t[0 if r < 0 else (1 if r < 15 else (2 if r < 40 else (3 if r < 70 else 4)))]

func start(q: String) -> void: Q.start(q)
func q_done(q: String) -> bool: return Q.done.has(q)
func q_on(q: String) -> bool: return Q.active.has(q)
func q_stage(q: String) -> int: return Q.active.get(q, -1)
func event(t: String, who := "") -> void: Q.event(t, {who = who} if who != "" else {})
func own(isl: String, who: String) -> void: islands[isl].owner = who; islands[isl].garrison = 5; changed.emit()
func boost(k: String, n: float) -> void:
	if k == "hp": hp_max += n; hp = hp_max
	elif k == "power": power += n
	else: ship[k] = ship.get(k, 0) + n
	changed.emit()
func set_gone(v: bool) -> void: # Lucky's one real absence (chapter four)
	lucky_gone = v
	if main and main.land: main.land.refresh_party()
	changed.emit()
func main_kraken(how: String) -> void:
	if main and main.sea: main.sea.kraken_done.call_deferred(how)
func show_cruise() -> void: set_flag("cruise_shown")
func event_chapter(n: int) -> void:
	var t: Array = [["", ""], ["CHAPTER ONE", "Extracurricular Activities"], ["CHAPTER TWO", "Conflict of Interest"], ["CHAPTER THREE", "Hostile Takeover"], ["CHAPTER FOUR", "The Deductible"], ["CHAPTER FIVE", "Mandatory Fun"]][n]
	if main: main.ui.banner(t[0], t[1]); Snd.jingle("chapter")
	if n == 3: post_news("Pirates and ninjas declare war; both cite 'the other one'")
func ending(who: String) -> void:
	set_flag("ending", who)
	for id: String in World.ISLANDS: if World.ISLANDS[id].get("war", false): islands[id].owner = {pirates = "pirate", ninjas = "ninja", both = ["pirate", "ninja"].pick_random()}.get(who, "town")
	if main: set_meta("then", main.credits)
func stat(k: String, n := 1) -> void: stats[k] = int(stats.get(k, 0)) + n
func jingle(k: String) -> void: Snd.jingle(k)
func sfx(k: String) -> void: Snd.sfx(k)
func tune(k: String) -> void: Snd.music(k)

# ---- persistence ----
const KEYS := ["gold", "day", "hour", "weather", "flags", "items", "rep", "susp", "party", "islands", "cargo", "ship", "flag", "hp", "hp_max", "power",
	"deaths", "death_log", "loc", "at_sea", "sea_yaw", "maps_found", "maps_done", "news", "playtime", "stats", "lucky_gone"]

func save_game() -> void:
	var d := {ver = 1, q_active = Q.active, q_done = Q.done, q_n = Q.counts, sx = sea_pos.x, sy = sea_pos.y}
	for k: String in KEYS: d[k] = get(k)
	var path := SAVE % slot
	var f := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if f == null: say("Could not save!", "bad"); return
	f.store_string(JSON.stringify(d)); f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))

func has_save(s := 0) -> bool: return FileAccess.file_exists(SAVE % s)

func load_game(s := 0) -> bool:
	slot = s
	if not has_save(s): return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE % s))
	if typeof(d) != TYPE_DICTIONARY: return false
	new_game()
	for k: String in KEYS:
		if not d.has(k): continue
		var cur = get(k)
		match typeof(cur):
			TYPE_INT: set(k, int(d[k]))
			TYPE_DICTIONARY:
				var m: Dictionary = cur
				m.merge(_ints(d[k]), true)
			_: set(k, d[k])
	sea_pos = Vector2(d.sx, d.sy)
	Q.active = _ints(d.q_active); Q.done = d.q_done; Q.counts = _ints(d.q_n)
	roll_prices(); changed.emit()
	return true

func _ints(v): # JSON turns every number into a float; undo that for whole numbers
	if typeof(v) == TYPE_DICTIONARY:
		for k in v: v[k] = _ints(v[k])
	elif typeof(v) == TYPE_FLOAT and v == floorf(v): return int(v)
	return v

func save_cfg() -> void:
	if "--window" in OS.get_cmdline_user_args(): return # test runs leave the settings alone
	var f := FileAccess.open(CFG, FileAccess.WRITE)
	if f: f.store_string(JSON.stringify({quality = quality, vol = vol, invert_y = invert_y, sens = sens, fullscreen = fullscreen, text_speed = text_speed, easy = easy}))

func load_cfg() -> void:
	if not FileAccess.file_exists(CFG): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(CFG))
	if typeof(d) != TYPE_DICTIONARY: return
	quality = int(d.get("quality", 2)); vol.merge(d.get("vol", {}), true); invert_y = d.get("invert_y", false)
	sens = d.get("sens", 1.0); fullscreen = d.get("fullscreen", true); text_speed = d.get("text_speed", 1.0); easy = d.get("easy", false)
