class_name Cast
extends RefCounted
## Every named character: how they look, how they sound, where they stand, what they mutter.
## pitch/speed feed the gibberish voice; isl/at place them on an island by point-of-interest name.
static var P := {
	# --- the party ---
	moss = {n = "Moss", pitch = 1.25, col = "e8b53a", look = {h = 1.36, skull = "bean", skin = Color("a86f4a"), hair = "curls", hair_col = Color("3a1f45"), glasses = true, glass_col = Color("e8b53a"), body = "stick", top = Color("e0a92e"), bottom = Color("5a2f5e"), trim = Color("d13a7a"), shoe = Color("3b2030"), extras = ["tie", "buttons"], nose = "wedge", eye = 1.05, head = 0.44}},
	barb = {n = "Barb", pitch = 1.05, col = "b77be0", look = {h = 1.2, skull = "pear", skin = Color("f6cdb6"), hair = "beehive", hair_col = Color("f3e6b0"), body = "wedge", top = Color("a566d6"), bottom = Color("6d3a96"), trim = Color("ffd86b"), shoe = Color("40205c"), extras = ["shoulders", "buttons"], nose = "button", lid = Color("5cc9d6"), lid_rest = 0.35, smile = -0.1, girth = 0.95, limb = 0.85}},
	lucky = {n = "Lucky", pitch = 1.5, col = "35c4b5", look = {h = 1.14, skull = "melon", skin = Color("ffdcc2"), hat = "helmet", hat_col = Color("22b5a6"), hat_trim = Color("ffe14d"), body = "barrel", top = Color("f8f8f0"), bottom = Color("2c7fb8"), trim = Color("35a7d8"), shoe = Color("d8402f"), extras = ["stripes"], nose = "bulb", smile = 0.85, eye = 1.2, brow = Color("d8a23c"), nose_red = 0.5}},
	gravy = {n = "Gravy", pitch = 0.7, col = "f29f38", look = {kind = "pelican", h = 0.95}},
	# --- Slippery Slope ---
	mayor = {n = "Mayor Ottoline Fudge", pitch = 1.0, col = "ff8a5c", isl = "slope", at = "hall", look = {h = 1.7, skull = "onion", skin = Color("f0c0a0"), hair = "bun", hair_col = Color("c2482a"), body = "bell", top = Color("e86a4a"), bottom = Color("b33d2a"), trim = Color("ffd23c"), extras = ["sash", "buttons"], hat = "tophat", hat_col = Color("7a2230"), hat_trim = Color("ffd23c"), nose = "long"}},
	gladys = {n = "Gladys Thornbush, HOA", pitch = 0.9, col = "7fb069", isl = "slope", at = "gate", hold = "clipboard", look = {h = 1.55, skull = "brick", skin = Color("f2cdb8"), hair = "bob", hair_col = Color("a9b4c8"), body = "bell", top = Color("88b36a"), bottom = Color("5d8a48"), trim = Color("fff1c2"), glasses = true, glass_col = Color("c2387a"), nose = "wedge", lid_rest = 0.25, smile = -0.6}},
	odalys = {n = "Odalys Grubb", pitch = 0.85, col = "ffc83c", isl = "slope", at = "fondue", look = {h = 1.6, skull = "pear", skin = Color("8a5638"), hair = "bun", hair_col = Color("2b1a22"), body = "barrel", girth = 1.3, top = Color("fff4d8"), bottom = Color("c24a38"), trim = Color("ffc83c"), extras = ["apron"], nose = "bulb"}},
	fennimore = {n = "Mr. Fennimore", pitch = 0.75, col = "9aa7b8", isl = "slope", at = "school", hold = "mug", look = {h = 1.85, skull = "bean", skin = Color("e6c4a4"), hair = "comb", hair_col = Color("8a7a6a"), body = "stick", top = Color("8c9a86"), bottom = Color("6a5f52"), trim = Color("6a4a3a"), extras = ["tie"], nose = "long", lid_rest = 0.6, smile = -0.4}},
	dennis = {n = "Constable Dennis Plume", pitch = 0.95, col = "5c8ae0", isl = "slope", at = "booth", look = {h = 1.75, skull = "peanut", skin = Color("f4c6a8"), hat = "cap", hat_col = Color("2f4f9e"), hat_trim = Color("22356e"), body = "gourd", top = Color("4a74c9"), bottom = Color("2c3f78"), trim = Color("ffd23c"), extras = ["badge", "bag"], beard = "stache", hair_col = Color("8a5a2c"), nose = "bulb", eye = 1.15}},
	bolt = {n = "Bolt McGurk", pitch = 0.65, col = "9ad0ff", isl = "slope", at = "peak", look = {h = 1.8, skull = "brick", skin = Color("c98a62"), body = "barrel", girth = 1.2, top = Color("d8423c"), bottom = Color("3a4256"), trim = Color("f5f5ee"), hat = "sprout", beard = "full", hair_col = Color("b5652c"), extras = ["scarf"], nose = "bulb", nose_red = 0.7}},
	carl = {n = "Carl Abernathy (Dad)", pitch = 0.8, col = "c9a86a", isl = "slope", at = "home", look = {h = 1.75, skull = "pear", skin = Color("a06a46"), hair = "none", body = "gourd", girth = 1.25, top = Color("c9d86a"), bottom = Color("8a7a5a"), trim = Color("6a8a3a"), glasses = true, beard = "stache", hair_col = Color("3a1f45"), long = false}},
	judge = {n = "Judge Abernathy (Mum)", pitch = 0.95, col = "b05a8a", isl = "slope", at = "court", look = {h = 1.8, skull = "egg", skin = Color("8a5638"), hair = "curls", hair_col = Color("d8d0e0"), body = "bell", top = Color("2b2340"), bottom = Color("1f1930"), trim = Color("fffaf0"), extras = ["scarf"], nose = "wedge", lid_rest = 0.2, smile = -0.2}},
	crumb = {n = "Old Crumb", pitch = 0.55, col = "b06a3a", isl = "slope", at = "beach", look = {kind = "cake", h = 0.95}},
	parker = {n = "P.A.R.K.E.R.", pitch = 0.6, robot = true, col = "8fd0c0", isl = "slope", at = "square", look = {kind = "robot", h = 1.7}},
	goose = {n = "Harbourmaster Goose", pitch = 1.1, honk = true, col = "cfe0ff", isl = "slope", at = "dock", look = {kind = "goose", h = 1.0}},
	watts = {n = "Anton Watts, Lord of the Lycra Horde", pitch = 0.9, col = "ff4f8a", isl = "slope", at = "camp", hold = "pump", look = {h = 1.85, skull = "bean", skin = Color("e8a884"), hat = "bike", hat_col = Color("ff2f7a"), hat_trim = Color("28e0d0"), body = "wedge", top = Color("ff2f7a"), bottom = Color("1d1626"), trim = Color("28e0d0"), extras = ["stripes"], limb = 0.8, leg = 0.27, long = false, nose = "wedge", smile = 0.5}},
	# --- pirates ---
	blythe = {n = "Capt. Marge 'Overtime' Blythe", pitch = 0.75, col = "d9483b", isl = "cove", at = "hall", hold = "mug", look = {h = 1.75, skull = "brick", skin = Color("d99a72"), hair = "long", hair_col = Color("b8372a"), hat = "tricorn", hat_col = Color("3a2430"), hat_trim = Color("ffd23c"), body = "barrel", girth = 1.25, top = Color("b8372a"), bottom = Color("3a2f3c"), trim = Color("ffd23c"), extras = ["sash", "badge"], nose = "bulb", nose_red = 0.6}},
	stubs = {n = "Stubs, Treasurer", pitch = 1.1, col = "e08a4a", isl = "cove", at = "tavern", hold = "clipboard", look = {h = 1.4, skull = "onion", skin = Color("f0c8a4"), hat = "bandana", hat_col = Color("e08a2a"), body = "gourd", top = Color("5aa0a8"), bottom = Color("5a4636"), trim = Color("f4ead0"), glasses = true, extras = ["stripes"], beard = "braids", hair_col = Color("6a4426"), patch = true}},
	grievance = {n = "Peg, Grievance Officer", pitch = 0.95, col = "c8705a", isl = "cove", at = "dock", look = {h = 1.65, skull = "peanut", skin = Color("7a4a32"), hat = "bandana", hat_col = Color("d9483b"), body = "stick", top = Color("f2e6c8"), bottom = Color("7a3a3a"), trim = Color("d9483b"), extras = ["stripes", "sash"], nose = "long"}},
	# --- ninjas ---
	hush = {n = "Managing Partner Hush", pitch = 0.6, whisper = true, col = "8a7ae8", isl = "quarterly", at = "hall", look = {h = 1.9, skull = "egg", skin = Color("e0b090"), mask = true, body = "wedge", top = Color("2a2450"), bottom = Color("1b1836"), trim = Color("8a7ae8"), extras = ["tie", "shoulders"], glove = Color("1b1836"), lid_rest = 0.4}},
	whisper = {n = "Whisper, Senior Associate", pitch = 1.0, whisper = true, col = "a59af0", isl = "quarterly", at = "dock", hold = "clipboard", look = {h = 1.65, skull = "bean", skin = Color("8a5a40"), mask = true, body = "stick", top = Color("3a3470"), bottom = Color("26224a"), trim = Color("ff9ad0"), extras = ["scarf"], glove = Color("26224a")}},
	sam = {n = "Soft-Skills Sam, HR", pitch = 1.15, whisper = true, col = "c8b0ff", isl = "quarterly", at = "tavern", look = {h = 1.55, skull = "pear", skin = Color("f2cbb0"), mask = true, body = "gourd", top = Color("6a5fb0"), bottom = Color("4a4288"), trim = Color("ffe070"), extras = ["scarf", "bag"], glove = Color("4a4288")}},
	# --- elsewhere ---
	delphine = {n = "Delphine Dazzle", pitch = 1.2, col = "ff6ad0", isl = "yacht", at = "bow", hold = "mic", look = {h = 1.75, skull = "egg", skin = Color("d8a07a"), hair = "long", hair_col = Color("ff9ad8"), body = "bell", top = Color("f7e04a"), bottom = Color("ff6ad0"), trim = Color("ffffff"), extras = ["shoulders", "sash"], glasses = true, glass_col = Color("ffffff"), eye = 1.1, smile = 0.4, nose = "button"}},
	brock = {n = "Brock Harbinger", pitch = 0.55, col = "7a90a8", isl = "yacht", at = "stern", hold = "mug", look = {h = 1.95, skull = "brick", skin = Color("dca888"), hair = "slick", hair_col = Color("2a1a18"), body = "wedge", girth = 1.15, top = Color("4a5a6a"), bottom = Color("2a3038"), trim = Color("8a98a8"), extras = ["scarf"], nose = "wedge", lid_rest = 0.55, smile = -0.7, beard = "stache"}},
	carousel = {n = "King Carousel the Third", pitch = 0.7, col = "e0b050", isl = "luggage", at = "hall", look = {h = 1.7, skull = "melon", skin = Color("c88a60"), hat = "crown", hair_col = Color("5a3a2a"), beard = "full", body = "bell", top = Color("8a2f4a"), bottom = Color("6a2038"), trim = Color("e8c86a"), extras = ["cape", "bag"]}},
	sage = {n = "Sage Moonwater", pitch = 1.1, col = "9ae0b0", isl = "retreat", at = "hall", look = {h = 1.72, skull = "bean", skin = Color("f0c4a4"), hair = "long", hair_col = Color("e8d8a8"), body = "bell", top = Color("dff0e0"), bottom = Color("a8d8b8"), trim = Color("d8b8e8"), extras = ["scarf", "sash"], lid_rest = 0.5, smile = 0.7, eye = 1.1}},
	norm = {n = "Norm, Skull Rock Guest Services", pitch = 0.9, col = "c0c080", isl = "skull", at = "hall", hold = "clipboard", look = {h = 1.65, skull = "peanut", skin = Color("f2c8a8"), hat = "tricorn", hat_col = Color("5a5a6a"), hat_trim = Color("ffffff"), hair_col = Color("a08050"), body = "gourd", girth = 1.1, top = Color("c8c088"), bottom = Color("7a7458"), trim = Color("7a3030"), extras = ["tie", "badge"], glasses = true, smile = -0.3}},
	ethel = {n = "Postmistress Ethel", pitch = 1.0, col = "6ab0e0", isl = "replyall", at = "hall", look = {h = 1.5, skull = "onion", skin = Color("6a4230"), hair = "beehive", hair_col = Color("e0e0ea"), body = "barrel", top = Color("3a78b8"), bottom = Color("28507a"), trim = Color("ffd23c"), extras = ["bag", "buttons"], glasses = true}},
	major = {n = "Major Fine", pitch = 0.8, col = "b0a890", isl = "fort", at = "hall", look = {h = 1.8, skull = "brick", skin = Color("e8b898"), hat = "captain", hat_trim = Color("ffd23c"), body = "wedge", top = Color("7a8a5a"), bottom = Color("5a6640"), trim = Color("ffd23c"), extras = ["buttons", "sash", "badge"], beard = "stache", hair_col = Color("c8c0b8"), smile = -0.8}},
	fineprint = {n = "Mortimer Fineprint, Claims", pitch = 0.5, col = "a8b0c0", isl = "deduct", at = "hall", hold = "clipboard", look = {h = 2.25, skull = "bean", skin = Color("b8c4c0"), hair = "comb", hair_col = Color("5a606a"), body = "stick", top = Color("4a505e"), bottom = Color("343844"), trim = Color("8ad0a0"), extras = ["tie", "cape"], glasses = true, glass_col = Color("20242c"), nose = "long", lid_rest = 0.75, smile = -0.2}},
	skip = {n = "Cruise Director Skip Merriweather", pitch = 1.15, col = "ff7ab8", isl = "cruise", at = "bridge", hold = "mic", look = {h = 1.9, skull = "brick", skin = Color("f0a880"), hair = "slick", hair_col = Color("ffe08a"), hat = "", body = "wedge", top = Color("ffffff"), bottom = Color("ff7ab8"), trim = Color("28c8e0"), extras = ["shoulders", "scarf", "buttons"], smile = 1.0, eye = 1.15, mouth = 1.35}},
	deborah = {n = "Deborah (Kraken)", pitch = 0.35, col = "e07a9a", look = {h = 1.6, skull = "melon", skin = Color("d8688a"), body = "bell", top = Color("d8688a"), bottom = Color("a84868"), glasses = true}},
	news = {n = "The Daily Slope", pitch = 1.0, col = "ffffff", look = {h = 1.4}},
	horde = {n = "Lycra Horde", pitch = 1.1, col = "ff4f8a", look = {h = 1.7}},
	narrator = {n = "", pitch = 0.0, col = "ffffff", look = {h = 1.4}},
}

const SKINS := ["ffdcc2", "f2c8a8", "d99a72", "a86f4a", "7a4a32", "5e3826"]
const HAIRS := ["3b2417", "8a5a2c", "c2482a", "e8d8a8", "2b1a22", "5a606a", "2f7a8a", "a84a9a"]

static func nm(id: String) -> String: return P[id].n if P.has(id) else id.capitalize()

static func look(id: String) -> Dictionary: return P[id].look if P.has(id) else P.moss.look

## Background people, seeded so the same villager looks the same each visit.
static func random_look(kind: String, sd: int) -> Dictionary:
	var r := RandomNumberGenerator.new(); r.seed = sd * 7919 + hash(kind)
	var pick := func(a: Array): return a[r.randi() % a.size()]
	var l := {h = r.randf_range(1.45, 1.9), skull = pick.call(["pear", "egg", "peanut", "brick", "bean", "onion", "melon"]), skin = Color(pick.call(SKINS)),
		hair = pick.call(["tuft", "bob", "curls", "slick", "spikes", "long", "bun", "comb", "none"]), hair_col = Color(pick.call(HAIRS)),
		body = pick.call(["gourd", "barrel", "stick", "bell", "wedge"]), girth = r.randf_range(0.85, 1.35), nose = pick.call(["bulb", "long", "wedge", "button"]),
		eye = r.randf_range(0.9, 1.2), lid_rest = r.randf_range(-0.1, 0.5), smile = r.randf_range(-0.6, 0.7), glasses = r.randf() < 0.2}
	match kind:
		"pirate":
			l.merge({top = Color(pick.call(["f2e6c8", "d9483b", "5aa0a8", "e0a040"])), bottom = Color(pick.call(["5a4636", "3a2f3c", "7a3a3a"])), trim = Color("d9483b"),
				hat = pick.call(["bandana", "bandana", "tricorn"]), hat_col = Color(pick.call(["d9483b", "3a2430", "e08a2a"])), hat_trim = Color("ffd23c"),
				extras = pick.call([["stripes"], ["sash"], ["stripes", "sash"], ["badge", "sash"]]), beard = pick.call(["", "full", "stache", "braids"]), patch = r.randf() < 0.3, hair = "none"}, true)
		"ninja":
			var c := Color(pick.call(["2a2450", "33305e", "26304e"]))
			l.merge({top = c, bottom = c.darkened(0.3), trim = Color(pick.call(["8a7ae8", "ff9ad0", "70e0d0"])), mask = true, hair = "none", hat = "", glasses = false, glove = c.darkened(0.3),
				extras = pick.call([["tie"], ["scarf"], ["tie", "bag"]]), body = pick.call(["stick", "wedge", "gourd"]), girth = r.randf_range(0.8, 1.05)}, true)
		"horde":
			var c := Color(pick.call(["ff2f7a", "28e0d0", "ffe030", "7aff4a"]))
			l.merge({top = c, bottom = Color("1d1626"), trim = Color(pick.call(["ffffff", "ff7a2a", "3a6aff"])), hat = "bike", hat_col = c, hat_trim = Color.WHITE, hair = "none",
				extras = ["stripes"], limb = 0.8, leg = 0.26, long = false, girth = r.randf_range(0.8, 1.2)}, true)
		"jolly":
			l.merge({top = Color.WHITE, bottom = Color(pick.call(["ff7ab8", "28c8e0", "ffd23c"])), trim = Color("ff7ab8"), hat = pick.call(["captain", "visor"]), hat_col = Color("ff7ab8"), hat_trim = Color("28c8e0"),
				extras = ["buttons", "scarf"], smile = 1.0, eye = 1.25, mouth = 1.3, lid_rest = -0.3}, true)
		"guru":
			l.merge({top = Color("eaf4e6"), bottom = Color("b8d8c0"), trim = Color("d8b8e8"), hair = "long", extras = ["scarf"], lid_rest = 0.6, smile = 0.6}, true)
		_:
			l.merge({top = Color.from_hsv(r.randf(), r.randf_range(0.35, 0.7), r.randf_range(0.7, 0.95)), bottom = Color.from_hsv(r.randf(), 0.35, 0.45), trim = Color.from_hsv(r.randf(), 0.6, 0.95),
				extras = pick.call([[], ["buttons"], ["scarf"], ["tie"], ["bag"], ["apron"]]), hat = pick.call(["", "", "", "straw", "cap", "visor"]), hat_col = Color.from_hsv(r.randf(), 0.6, 0.8), long = r.randf() < 0.5}, true)
	return l
