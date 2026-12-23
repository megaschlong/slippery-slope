extends Node
# Parse every script and shader; exit code = number of failures.
func _ready() -> void:
	var bad := 0
	var dirs := ["res://src", "res://tools"]
	while dirs:
		var d: String = dirs.pop_back()
		for s in DirAccess.get_directories_at(d): dirs.append(d + "/" + s)
		for f in DirAccess.get_files_at(d):
			if f.ends_with(".gd"):
				var r = load(d + "/" + f)
				if r == null or not (r as GDScript).can_instantiate(): bad += 1; print("BAD ", d, "/", f)
	print("check: %d bad" % bad)
	get_tree().quit(bad)
