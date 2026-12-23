extends SceneTree
## Writes the licence notices of the Godot engine and its libraries, which must travel with
## every packaged build. Usage: godot --headless --path . --script tools/notices.gd -- FILE
func _init() -> void:
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line("Slippery Slope is built with the Godot Engine (https://godotengine.org).\n\n" + Engine.get_license_text())
	f.store_line("\n---- Libraries inside the engine ----")
	for c: Dictionary in Engine.get_copyright_info():
		f.store_line("\n" + c.name)
		for p: Dictionary in c.parts: f.store_line("  (c) %s\n  Licence: %s" % ["\n  (c) ".join(p.copyright), p.license])
	f.store_line("\n---- Licence texts ----")
	var t := Engine.get_license_info()
	for k: String in t: f.store_line("\n== %s ==\n%s" % [k, t[k]])
	f.close(); quit()
