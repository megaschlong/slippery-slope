extends Node
## Quest engine. Quests live in src/content/quest_data.gd; each is a list of stages and the
## world scenes ask here what to spawn. Stage types are listed in docs/WRITING.md.
signal updated
var active := {}
var done: Array = []
var counts := {}
var tracked := ""

func reset() -> void: active = {}; done = []; counts = {}; tracked = ""
func def(id: String) -> Dictionary: return QuestData.ALL[id]
func stage(id: String) -> Dictionary:
	if not active.has(id): return {}
	var st: Array = def(id).stages
	return st[active[id]] if active[id] < st.size() else {}
func is_done(id: String) -> bool: return done.has(id)
func count(id: String) -> int: return int(counts.get(id, 0))

func can_start(id: String) -> bool:
	if done.has(id) or active.has(id): return false
	var d := def(id)
	for r: String in d.get("needs", []): if not done.has(r): return false
	if d.has("cond") and not Dlg.eval(d.cond): return false
	return true

func start(id: String) -> void:
	if active.has(id) or done.has(id): return
	active[id] = 0; counts[id] = 0
	var d := def(id)
	if d.get("main", false) or tracked == "" or not active.has(tracked): tracked = id
	Snd.jingle("quest")
	if G.main: G.main.ui.quest_card(d.title, "NEW " + ("CHAPTER BUSINESS" if d.get("main", false) else "SIDE HUSTLE"))
	_enter(id); updated.emit()

func _enter(id: String) -> void:
	counts[id] = 0
	var s := stage(id)
	if s.has("do"): Dlg.eval(s.do)
	# an island the player already took does not need taking twice
	if s.get("t", "") == "capture" and s.has("isl") and G.islands[s.isl].owner == "town": advance.call_deferred(id)

func advance(id: String) -> void:
	if not active.has(id): return
	active[id] += 1; G.flags.erase("ko_row")
	if active[id] >= def(id).stages.size(): finish(id)
	else: _enter(id); Snd.sfx("select"); updated.emit()

func finish(id: String) -> void:
	active.erase(id); counts.erase(id); done.append(id)
	var d := def(id); var r: Dictionary = d.get("reward", {})
	if G.main: G.main.ui.quest_card(d.title, "DONE")
	Snd.jingle("win")
	if r.has("gold"): G.pay(r.gold)
	for k: String in r.get("rep", {}): G.like(k, r.rep[k])
	for k: String in r.get("items", {}): G.give(k, r.items[k])
	if r.has("do"): Dlg.eval(r.do)
	for n: String in d.get("next", []): start(n)
	if tracked == id or tracked == "":
		tracked = ""
		for a: String in active: if def(a).get("main", false): tracked = a
		if tracked == "" and active.size() > 0: tracked = active.keys()[0]
	updated.emit(); G.save_game()

## The world reports something happened; matching stages move on.
func event(type: String, a := {}) -> void:
	for id: String in active.keys():
		var s := stage(id)
		if s.is_empty() or s.t != type: continue
		var ok := true
		for k: String in ["who", "isl", "at", "item", "foe", "cap", "game"]:
			if s.has(k) and a.has(k) and str(s[k]) != str(a[k]): ok = false
		if a.has("qid") and a.qid != id: ok = false
		if not ok: continue
		counts[id] = count(id) + int(a.get("n", 1))
		if counts[id] >= int(s.get("n", 1)):
			if s.has("after") and G.main: G.main.queue_talk(s.after)
			advance(id)
		else: Snd.sfx("blip"); updated.emit()

func here(isl: String) -> Array: # [[quest id, stage]...] for this island
	var out: Array = []
	for id: String in active:
		var s := stage(id)
		if s.get("isl", "") == isl: out.append([id, s])
	return out

func offers(who: String) -> String:
	for id: String in QuestData.ALL:
		if QuestData.ALL[id].get("giver", "") == who and can_start(id): return id
	return ""

func text(id: String) -> String:
	var s := stage(id)
	if s.is_empty(): return ""
	var x: String = s.text
	if int(s.get("n", 1)) > 1: x += "  (%d/%d)" % [count(id), s.n]
	return x
