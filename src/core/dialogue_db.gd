extends Node
## Loads src/content/*.dlg. See docs/WRITING.md for the script format.
var nodes := {}
var errors: Array = []

func _ready() -> void:
	for f in DirAccess.get_files_at("res://src/content"):
		if f.ends_with(".dlg"): _parse(f, FileAccess.get_file_as_string("res://src/content/" + f))

func has(id: String) -> bool: return nodes.has(id)

func _parse(file: String, txt: String) -> void:
	var cur: Array = []
	var n := 0
	for raw: String in txt.split("\n"):
		n += 1
		var l := raw.strip_edges()
		if l == "" or l.begins_with("#"): continue
		if l.begins_with("=== "):
			var id := l.substr(4).strip_edges()
			if nodes.has(id): errors.append("%s:%d duplicate node %s" % [file, n, id])
			cur = []; nodes[id] = cur
		elif l.begins_with("-> "): cur.append({t = "go", to = l.substr(3).strip_edges()})
		elif l.begins_with(">> "): cur.append({t = "do", x = l.substr(3).strip_edges()})
		elif l.begins_with("if "):
			var i := l.rfind("->"); cur.append({t = "if", x = l.substr(3, i - 3).strip_edges(), to = l.substr(i + 2).strip_edges()})
		elif l.begins_with("? "):
			var q := l.substr(2); var cond := ""
			var b := q.rfind("| ")
			if b > 0: cond = q.substr(b + 2).strip_edges(); q = q.substr(0, b)
			var i := q.rfind("->"); var o := {text = q.substr(0, i).strip_edges(), to = q.substr(i + 2).strip_edges(), cond = cond}
			if cur.size() > 0 and cur[-1].t == "ask": cur[-1].opts.append(o)
			else: cur.append({t = "ask", opts = [o]})
		else:
			var i := l.find(": ")
			if i < 0: errors.append("%s:%d no speaker: %s" % [file, n, l]); continue
			var who := l.substr(0, i); var mood := "normal"
			if who.contains("("): mood = who.get_slice("(", 1).trim_suffix(")"); who = who.get_slice("(", 0)
			if not Cast.P.has(who): errors.append("%s:%d unknown speaker %s" % [file, n, who])
			cur.append({t = "say", who = who, mood = mood, text = l.substr(i + 2)})

func eval(x: String):
	var e := Expression.new()
	if e.parse(x) != OK: push_error("dialogue expr: %s: %s" % [x, e.get_error_text()]); errors.append(x); return false
	var r = e.execute([], G)
	if e.has_execute_failed(): push_error("dialogue expr failed: %s: %s" % [x, e.get_error_text()]); errors.append(x); return false
	return r

func fill(s: String) -> String:
	if not s.contains("{"): return s
	for k: String in ["deaths", "gold", "day"]: s = s.replace("{%s}" % k, str(G.get(k)))
	s = s.replace("{sunk}", str(G.stats.sunk)).replace("{lastdeath}", G.death_log[-1] if G.death_log.size() > 0 else "Nothing, yet")
	return s

## Every goto target, condition and command must resolve; used by the test driver.
func validate() -> Array:
	var bad := errors.duplicate()
	for id: String in nodes:
		for s: Dictionary in nodes[id]:
			for o: Dictionary in s.get("opts", [s]):
				if o.has("to") and o.to != "end" and not nodes.has(o.to): bad.append("%s -> missing %s" % [id, o.to])
				for x: String in [o.get("cond", ""), o.get("x", "")]:
					if x != "" and Expression.new().parse(x) != OK: bad.append("%s: bad expression %s" % [id, x])
	return bad
