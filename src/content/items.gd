class_name Items
extends RefCounted
const T := {
	slip_blank = ["Unsigned Permission Slip", "Legally a napkin until someone signs it."],
	slip_pirate = ["Slip, Signed by Local 404", "Countersigned, initialled, and sneezed on."],
	slip_ninja = ["Slip, Signed by Silent Partners", "The signature is only visible if you aren't looking."],
	cheese = ["Emergency Gruyère", "Heals 40. Do not ask why it is warm."],
	juice = ["Juice Box of Uncertain Vintage", "Heals 25. Notes of cardboard."],
	usb = ["Thumb Drive Shaped Like a Thumb", "It has fingerprints on it. Its own."],
	ledger = ["Jollity Ledger", "Two columns: 'Pirates' and 'Ninjas'. Same handwriting. Same cheque book."],
	badge_union = ["Local 404 Union Card", "Entitles bearer to strike, both kinds."],
	badge_corp = ["Silent Partners Lanyard", "The photo is just a bush."],
	parsley = ["Evidence Bag of 'Drugs'", "Smells strongly of pizza."],
	ticket = ["Parking Ticket", "Violation: 'Standing, With Intent'."],
	suitcase = ["Lost Suitcase", "Contains one sock and a grudge."],
	parrot = ["Retired Parrot", "Knows too much. Says all of it."],
	kevin = ["Kevin Sighting", "He thinks he's a shrub."],
	letter = ["Celebrity Letter", "Scented. Notarised. Passive."],
	crystal = ["Healing Crystal", "It's a paperweight from a dental conference."],
	snowpart = ["Snow Cannon Gasket", "Warranty void if warm."],
	brochure = ["Pyramid Prospectus", "It is NOT a pyramid. It is a 'reverse funnel obelisk'."],
	report = ["Incident Report", "In triplicate. Cause of death: 'enthusiasm'."],
	complaint = ["Tentacle-Written Complaint", "Eight signatures. One signatory."],
	map = ["Treasure Map", "Someone has crossed out 'treasure' and written 'assets'."],
	megaphone = ["Megaphone of Standing", "Objections hit 40% wider."],
	whistle = ["Safety Whistle", "Lucky's fuse is 30% shorter. Not how whistles work."],
	stamp = ["Golden Notary Stamp", "Gravy's stamp now heals twice as much."],
	lawbook = ["The Law (Abridged)", "It's still 900 pages. Attacks hit 25% harder."],
}
static func nm(k: String) -> String: return T[k][0] if T.has(k) else k
static func desc(k: String) -> String: return T[k][1] if T.has(k) else ""
