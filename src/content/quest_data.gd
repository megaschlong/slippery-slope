class_name QuestData
extends RefCounted
## Every quest as data. Stage types and fields are documented in docs/WRITING.md.
## m01-m15 are the main story; the rest are side hustles handed out by the "giver".
static var ALL := {
# ------------------------------------------------ CHAPTER ONE: Extracurricular Activities
	m01 = {title = "Permission Slips", main = true, next = ["m02"], reward = {gold = 40}, stages = [
		{t = "talk", who = "fennimore", isl = "slope", node = "m01_fen", text = "Report to Mr. Fennimore at the school for the annual field trip."},
		{t = "talk", who = "barb", isl = "slope", at = "fondue", node = "m01_barb", text = "The trip needs a group. Barb Vandersloot is 'networking' outside the Fondue Hut."},
		{t = "talk", who = "lucky", isl = "slope", at = "lift", node = "m01_lucky", text = "Lucky Lindqvist is inspecting the chairlift. Hurry."},
		{t = "talk", who = "gravy", isl = "slope", at = "beach", node = "m01_gravy", text = "The slips need a notary. The only one in town is a pelican, down on the west beach."},
		{t = "talk", who = "goose", isl = "slope", node = "m01_goose", text = "Take the notarised slips to the Harbourmaster at the dock."}]},
	m02 = {title = "Good Fences", main = true, next = ["m03"], reward = {gold = 80, rep = {town = 10}}, stages = [
		{t = "talk", who = "gladys", isl = "slope", node = "m02_gladys", text = "Harbour clearance needs a form from the HOA. Gladys Thornbush is at her wall, east of town."},
		{t = "fight", foe = "horde", count = 4, isl = "slope", at = "camp", off = Vector3(-8, 0, 6), text = "Discourage the cyclists loitering outside the wall."},
		{t = "talk", who = "watts", isl = "slope", node = "m02_watts", text = "Negotiate with Anton Watts, Lord of the Lycra Horde, in the tents."},
		{t = "mini", game = "siege", waves = 2, isl = "slope", at = "gate", off = Vector3(-6, 0, 4), prompt = "Man the wall", node = "m02_siege", text = "Negotiations have concluded. Man the wall at the gate."},
		{t = "talk", who = "mayor", isl = "slope", node = "m02_mayor", text = "Collect your reward from Mayor Fudge at the Town Hall."},
		{t = "talk", who = "goose", isl = "slope", node = "m02_goose", text = "Claim your ship from the Harbourmaster."}]},
	m03 = {title = "Closed Shop", main = true, next = ["m04"], reward = {gold = 120, rep = {pirate = 12}, items = {badge_union = 1}}, stages = [
		{t = "talk", who = "grievance", isl = "cove", node = "m03_peg", text = "Sail south-west to Local 404 Cove and ask the pirates to sign."},
		{t = "talk", who = "blythe", isl = "cove", node = "m03_blythe", text = "Meet Captain 'Overtime' Blythe at the Union Hall."},
		{t = "fight", foe = "pirate", count = 3, isl = "cove", at = "square", text = "Pass the apprenticeship practical by the bonfire."},
		{t = "sink", foe = "ninja", n = 2, text = "Sink 2 Silent Partners ships. It's called 'picketing'."},
		{t = "talk", who = "stubs", isl = "cove", node = "m03_stubs", text = "Report to Stubs, the Treasurer, in the Break Room."},
		{t = "talk", who = "blythe", isl = "cove", node = "m03_spy", text = "Captain Blythe has a delicate task."}]},
	m04 = {title = "Unpaid Internship", main = true, next = ["m05"], reward = {gold = 120, rep = {ninja = 12}, items = {badge_corp = 1}}, stages = [
		{t = "talk", who = "whisper", isl = "quarterly", node = "m04_whisper", text = "Sail north-east to Quarterly Atoll and get hired by the ninjas."},
		{t = "talk", who = "sam", isl = "quarterly", node = "m04_interview", text = "Interview with Soft-Skills Sam in the Wellness Pod."},
		{t = "mini", game = "race", isl = "quarterly", at = "hall", gates = ["square", "east", "server", "square", "beach", "tavern", "hall"], time = 46.0, prompt = "Begin team-building exercise", text = "Complete the onboarding obstacle course outside the main office."},
		{t = "talk", who = "hush", isl = "quarterly", node = "m04_hush", text = "Meet Managing Partner Hush. Don't look for him. He'll feel looked for."},
		{t = "stealth", foe = "pirate", count = 5, isl = "cove", at = "vault", prompt = "Photocopy the dues ledger", node = "m04_vault", text = "Sneak into the Vault-ish at Local 404 Cove and copy the dues ledger."},
		{t = "talk", who = "hush", isl = "quarterly", node = "m04_spy", text = "Deliver the photocopy to Hush at Quarterly Atoll."}]},
# ------------------------------------------------ CHAPTER TWO: Conflict of Interest
	m05 = {title = "Conflict of Interest", main = true, next = ["m06"], reward = {gold = 160}, stages = [
		{t = "talk", who = "blythe", isl = "cove", node = "m05_blythe", text = "Report to Blythe about the ninjas. What you tell her is up to you.", do = "event_chapter(2)"},
		{t = "board", cap = "The Billable Hour", foe = "ninja", ship = "ninja", hull = 110.0, pos = Vector2(620, 190), who = "whisper", node = "m05_billable", text = "Blythe wants a ninja courier boarded: The Billable Hour, east of town. Wear it down, then press F."},
		{t = "talk", who = "hush", isl = "quarterly", node = "m05_hush", text = "Hush would like to know who boarded his courier. Go and be helpful."},
		{t = "board", cap = "The Collective Bargain", foe = "pirate", ship = "pirate", hull = 120.0, pos = Vector2(-520, 180), who = "grievance", node = "m05_bargain", text = "Hush wants a pirate pay-ship boarded: The Collective Bargain, west of town."},
		{t = "stealth", foe = "ninja", count = 5, isl = "quarterly", at = "server", prompt = "Unplug the thumb", node = "m05_server", text = "Two payrolls, one bank. Check the ninjas' server room on Quarterly Atoll."},
		{t = "talk", who = "judge", isl = "slope", node = "m05_judge", text = "Ask Mum about the bank account. She's at the courthouse. Do not mention the crimes."}]},
	m06 = {title = "Return to Sender", main = true, next = ["m07"], reward = {gold = 160, rep = {town = 5}}, stages = [
		{t = "talk", who = "ethel", isl = "replyall", node = "m06_ethel", text = "The account is registered to a post box on Isla Reply-All. See Postmistress Ethel."},
		{t = "collect", item = "letter", n = 6, isl = "replyall", at = "square", spread = 44.0, text = "Recover the letters that escaped the sorting room."},
		{t = "fight", foe = "pirate", count = 4, vs = "ninja", vs_n = 4, isl = "replyall", at = "beach", text = "Pirates and ninjas both came for Box 9. Referee them. Vigorously."},
		{t = "talk", who = "ethel", isl = "replyall", node = "m06_box", text = "Open Box 9 with Ethel."}]},
	m07 = {title = "The Press Junket", main = true, next = ["m08"], reward = {gold = 200, items = {megaphone = 1}}, stages = [
		{t = "talk", who = "brock", isl = "yacht", node = "m07_brock", text = "The invoices were addressed to M.Y. Irreconcilable, a yacht to the south. Speak to Brock Harbinger."},
		{t = "talk", who = "delphine", isl = "yacht", node = "m07_delphine", text = "Speak to Delphine Dazzle at the bow. Compliment something."},
		{t = "mini", game = "rhythm", dens = 0.5, beats = 84, isl = "yacht", at = "stern", prompt = "Take the podium", node = "m07_stage", text = "Get the couple through one press conference without a divorce."},
		{t = "fight", foe = "jolly", count = 5, isl = "yacht", at = "square", text = "The 'photographers' are wearing very cheerful uniforms. Remove them."},
		{t = "talk", who = "brock", isl = "yacht", node = "m07_after", text = "Ask Brock who is paying for all this."}]},
# ------------------------------------------------ CHAPTER THREE: Hostile Takeover
	m08 = {title = "Hostile Takeover", main = true, next = ["m09"], reward = {gold = 300, rep = {town = 15}}, stages = [
		{t = "talk", who = "mayor", isl = "slope", node = "m08_mayor", text = "War has broken out. Mayor Fudge has a plan, or a map with a coffee ring on it.", do = "event_chapter(3)"},
		{t = "capture", isl = "luggage", text = "Raid Lost Luggage Key and raise a flag on all three poles."},
		{t = "talk", who = "carousel", isl = "luggage", node = "m08_carousel", text = "Discuss sovereignty with King Carousel the Third."},
		{t = "capture", isl = "fort", text = "Raid Fort Passive-Aggressive. They said it's fine. It isn't."},
		{t = "talk", who = "major", isl = "fort", node = "m08_major", text = "Accept Major Fine's surrender, which he says isn't one."}]},
	m09 = {title = "Follow the Money", main = true, next = ["m10"], reward = {gold = 220, items = {ledger = 1}}, stages = [
		{t = "talk", who = "norm", isl = "skull", node = "m09_norm", text = "Both sides' cheques clear through the Skull Rock theme park. Ask Guest Services."},
		{t = "mini", game = "race", isl = "skull", at = "square", gates = ["square", "beach", "east", "hall", "woods", "tavern", "square"], time = 46.0, prompt = "Ride the 'Plank Experience'", text = "Guest Services only talks to guests. Survive the ride."},
		{t = "stealth", foe = "jolly", count = 6, isl = "skull", at = "cave", prompt = "Take the ledger", node = "m09_ledger", text = "Sneak into the counting room behind the skull."},
		{t = "board", cap = "The Complimentary Mint", foe = "jolly", ship = "jolly", hull = 170.0, pos = Vector2(-1040, -30), node = "m09_mint", text = "Stop Jollity's courier, The Complimentary Mint, before it warns head office."},
		{t = "talk", who = "crumb", isl = "slope", node = "m09_crumb", text = "Old Crumb on the west beach has seen that handwriting before."}]},
	m10 = {title = "Barb's Exit Strategy", main = true, next = ["m11"], reward = {gold = 200}, stages = [
		{t = "talk", who = "mayor", isl = "slope", node = "m10_mayor", text = "Show the ledger to the Mayor and the town."},
		{t = "talk", who = "barb", isl = "slope", at = "peak", node = "m10_barb", text = "Find Barb. She has taken the shares, the lift, and the high ground."},
		{t = "mini", game = "duel", who = "barb", kind = "town", name = "Barb Vandersloot, Founder", skill = 1.25, isl = "slope", at = "peak", prompt = "Hostile negotiation", text = "Contest the shareholder vote. On the plank she had installed for this."},
		{t = "talk", who = "barb", isl = "slope", at = "peak", node = "m10_after", text = "Talk to Barb."}]},
# ------------------------------------------------ CHAPTER FOUR: The Deductible
	m11 = {title = "Incident Report", main = true, next = ["m12"], reward = {gold = 50}, stages = [
		{t = "reach", isl = "slope", at = "beach", r = 5.0, after = "m11_death", text = "Meet everyone at the west beach. Lucky has found something.", do = "event_chapter(4)"},
		{t = "talk", who = "carl", isl = "slope", node = "m11_carl", text = "Go home. He'll turn up. He always turns up."},
		{t = "reach", isl = "slope", at = "lift", r = 4.0, after = "m11_wait", text = "Check the chairlift."},
		{t = "talk", who = "judge", isl = "slope", node = "m11_judge", text = "Ask Mum how you appeal a death."},
		{t = "talk", who = "parker", isl = "slope", node = "m11_parker", text = "P.A.R.K.E.R. holds the tow records for everything that has ever left town."}]},
	m12 = {title = "Now Serving Number Six", main = true, next = ["m13"], reward = {gold = 100, items = {lawbook = 1}}, stages = [
		{t = "talk", who = "fineprint", isl = "deduct", node = "m12_window", text = "Sail south to Mount Deductible and file an appeal at the Department of Claims."},
		{t = "collect", item = "report", n = 7, isl = "deduct", at = "square", spread = 52.0, text = "Find all seven copies of Form 9. The filing system is a volcano."},
		{t = "talk", who = "fineprint", isl = "deduct", node = "m12_trial", text = "Return to the window. Argue the case."},
		{t = "mini", game = "duel", who = "fineprint", kind = "town", name = "Mortimer Fineprint", skill = 1.55, isl = "deduct", at = "hall", prompt = "Cross-examine", text = "Closing arguments. The bar is raised, and it's a plank."},
		{t = "talk", who = "fineprint", isl = "deduct", node = "m12_verdict", text = "Hear the verdict."}]},
# ------------------------------------------------ CHAPTER FIVE: Mandatory Fun
	m13 = {title = "Union of Necessity", main = true, next = ["m14"], reward = {gold = 250}, stages = [
		{t = "talk", who = "blythe", isl = "cove", node = "m13_blythe", text = "Jollity is coming for every island. Bring the ledger to Captain Blythe.", do = "event_chapter(5)"},
		{t = "talk", who = "hush", isl = "quarterly", node = "m13_hush", text = "Bring the same ledger to Hush."},
		{t = "fight", foe = "jolly", count = 6, isl = "quarterly", at = "square", text = "Jollity's activities team has arrived to 'liven up the office'."},
		{t = "talk", who = "ethel", isl = "replyall", node = "m13_ethel", text = "Invite both sides to one meeting. Only one woman can send that email."},
		{t = "talk", who = "mayor", isl = "slope", node = "m13_summit", text = "Chair the summit at Town Hall."}]},
	m14 = {title = "Man Overboard, Morale Overboard", main = true, next = ["m15"], reward = {gold = 350}, stages = [
		{t = "sink", foe = "jolly", n = 3, text = "Thin out the Jollity fleet. They're the ones playing the steel drum."},
		{t = "board", cap = "The Upsell", foe = "jolly", ship = "jolly", hull = 220.0, escort = 2, pos = Vector2(820, -820), node = "m14_upsell", text = "Board The Upsell and take the cruise ship's course."},
		{t = "sail", pos = Vector2(980, -1060), r = 90.0, after = "m14_sight", text = "Intercept the S.S. Mandatory Fun."}]},
	m15 = {title = "Mandatory Fun", main = true, reward = {gold = 1000}, stages = [
		{t = "land", isl = "cruise", text = "Board the S.S. Mandatory Fun.", do = "show_cruise()"},
		{t = "fight", foe = "jolly", count = 6, isl = "cruise", at = "stern", text = "Opt out of the welcome drinks at the stern."},
		{t = "use", isl = "cruise", at = "square", prompt = "Take the microphone", node = "m15_pool", text = "Tell 4,000 guests they're allowed to leave."},
		{t = "mini", game = "rhythm", dens = 0.62, beats = 92, seed = 9, pair = ["skip", "delphine"], isl = "cruise", at = "tavern", prompt = "Hijack karaoke", node = "m15_karaoke", text = "Win over the crowd at Compulsory Karaoke."},
		{t = "stealth", foe = "jolly", count = 6, isl = "cruise", at = "hall", off = Vector3(0, 0, 24), prompt = "Shred the waivers", node = "m15_waivers", text = "Destroy the waivers in the purser's office."},
		{t = "fight", foe = "jolly", count = 4, boss = "skip", hp = 360.0, isl = "cruise", at = "bridge", off = Vector3(0, 0, 14), after = "m15_beaten", text = "Confront Cruise Director Skip Merriweather below the bridge."},
		{t = "use", isl = "cruise", at = "bow", prompt = "Decide", node = "m15_choice", text = "Both leaders are at the bow. So are the permission slips. Decide who gets the islands."}]},
# ------------------------------------------------ SIDE HUSTLES
	s_dennis = {title = "Just Say Oregano", giver = "dennis", offer = "s_dennis_0", needs = ["m02"], reward = {gold = 110, rep = {town = 5}}, stages = [
		{t = "collect", item = "parsley", n = 6, isl = "slope", at = "square", spread = 58.0, text = "Recover Constable Plume's 'evidence' from around town."},
		{t = "talk", who = "dennis", isl = "slope", node = "s_dennis_1", text = "Return the evidence to the D.U.D. booth."},
		{t = "talk", who = "stubs", isl = "cove", node = "s_dennis_2", text = "Deliver a 'sample' to Stubs at Local 404 Cove."},
		{t = "talk", who = "odalys", isl = "slope", node = "s_dennis_3", text = "Ask a professional what it actually is. Odalys knows herbs."},
		{t = "talk", who = "dennis", isl = "slope", node = "s_dennis_4", text = "Break it to the Constable."}]},
	s_parker = {title = "Standing, With Intent", giver = "parker", offer = "s_parker_0", needs = ["m03"], reward = {gold = 130, rep = {town = 6}}, stages = [
		{t = "collect", item = "ticket", n = 8, isl = "slope", at = "square", spread = 62.0, text = "Collect the tickets P.A.R.K.E.R. issued to trees, clouds and one wave."},
		{t = "talk", who = "judge", isl = "slope", node = "s_parker_1", text = "Contest the tickets in front of Judge Abernathy."},
		{t = "mini", game = "race", isl = "slope", at = "square", gates = ["square", "fondue", "east", "booth", "home", "school", "square"], time = 46.0, prompt = "Outrun the parking meter", text = "Race P.A.R.K.E.R.'s meter around town."},
		{t = "talk", who = "parker", isl = "slope", node = "s_parker_2", text = "Teach P.A.R.K.E.R. about mercy. Or loading zones."}]},
	s_crumb = {title = "The Gift That Keeps On", giver = "crumb", offer = "s_crumb_0", needs = ["m02"], reward = {gold = 150, items = {cheese = 2}, do = "boost('hp', 10.0)"}, stages = [
		{t = "talk", who = "gladys", isl = "slope", node = "s_crumb_1", text = "Ask Gladys who gave Old Crumb to her in 1987."},
		{t = "talk", who = "ethel", isl = "replyall", node = "s_crumb_2", text = "Follow the regift trail to Isla Reply-All."},
		{t = "talk", who = "carousel", isl = "luggage", node = "s_crumb_3", text = "Follow the regift trail to Lost Luggage Key."},
		{t = "talk", who = "hush", isl = "quarterly", node = "s_crumb_4", text = "Follow the regift trail to, regrettably, Hush."},
		{t = "talk", who = "crumb", isl = "slope", node = "s_crumb_5", text = "Tell Old Crumb who baked him."}]},
	s_wall = {title = "Tour de Force", giver = "gladys", offer = "s_wall_0", needs = ["m05"], reward = {gold = 240, rep = {town = 10}, do = "boost('power', 0.08)"}, stages = [
		{t = "talk", who = "odalys", isl = "slope", node = "s_wall_1", text = "Order industrial fondue from Odalys."},
		{t = "mini", game = "siege", waves = 3, isl = "slope", at = "gate", off = Vector3(-6, 0, 4), prompt = "Man the wall", text = "Hold the wall against the Grand Tour."},
		{t = "mini", game = "duel", who = "watts", kind = "town", name = "Anton Watts", skill = 1.2, isl = "slope", at = "camp", prompt = "Single combat (indoor rules)", text = "Watts demands single combat."},
		{t = "talk", who = "gladys", isl = "slope", node = "s_wall_2", text = "Tell Gladys it's over, and what the cyclists actually wanted."}]},
	s_luggage = {title = "Unattended Items", giver = "carousel", offer = "s_luggage_0", needs = ["m03"], reward = {gold = 170, items = {suitcase = 1}}, stages = [
		{t = "collect", item = "suitcase", n = 8, isl = "luggage", at = "square", spread = 52.0, text = "Find the King's eight missing suitcases."},
		{t = "fight", foe = "luggage", count = 5, isl = "luggage", at = "east", text = "Put down the Duty-Free Rebellion."},
		{t = "talk", who = "carousel", isl = "luggage", node = "s_luggage_1", text = "Return the royal luggage."}]},
	s_kevin = {title = "We Need to Find Kevin", giver = "sam", offer = "s_kevin_0", needs = ["m04"], reward = {gold = 160, rep = {ninja = 10}}, stages = [
		{t = "collect", item = "kevin", n = 7, isl = "quarterly", at = "square", spread = 56.0, text = "Find Kevin on Quarterly Atoll. He is very good at this. (Look for blinking shrubs.)"},
		{t = "talk", who = "sam", isl = "quarterly", node = "s_kevin_1", text = "Report the Kevins to Sam."}]},
	s_parrots = {title = "Bird Pension", giver = "stubs", offer = "s_parrots_0", needs = ["m03"], reward = {gold = 160, rep = {pirate = 10}}, stages = [
		{t = "collect", item = "parrot", n = 7, isl = "cove", at = "square", spread = 52.0, text = "Round up the retired parrots before they talk."},
		{t = "talk", who = "stubs", isl = "cove", node = "s_parrots_1", text = "Bring the parrots to their pension hearing."}]},
	s_retreat = {title = "Finding Yourself (Search Party)", giver = "carl", offer = "s_retreat_0", needs = ["m05"], reward = {gold = 200, rep = {town = 5}, do = "boost('hp', 10.0)"}, stages = [
		{t = "talk", who = "sage", isl = "retreat", node = "s_retreat_1", text = "Dad's friend Terry went to the Bayou Retreat to find himself. Find him first."},
		{t = "collect", item = "crystal", n = 6, isl = "retreat", at = "square", spread = 50.0, text = "Gather six crystals to 'balance the refund policy'."},
		{t = "fight", foe = "guru", count = 6, isl = "retreat", at = "tavern", text = "The facilitators are holding space. Aggressively."},
		{t = "talk", who = "sage", isl = "retreat", node = "s_retreat_2", text = "Demand Terry, and a refund."},
		{t = "talk", who = "carl", isl = "slope", node = "s_retreat_3", text = "Report to Dad."}]},
	s_strike = {title = "The Happiest Picket on Earth", giver = "norm", offer = "s_strike_0", needs = ["m03"], reward = {gold = 180, rep = {pirate = 8}}, stages = [
		{t = "talk", who = "grievance", isl = "cove", node = "s_strike_1", text = "Bring Skull Rock's complaints to Peg at Local 404 Cove."},
		{t = "fight", foe = "jolly", count = 6, isl = "skull", at = "square", text = "Protect the picket line from the replacement mascots."},
		{t = "talk", who = "norm", isl = "skull", node = "s_strike_2", text = "Ratify the deal with Norm."}]},
	s_snow = {title = "Snow Contract", giver = "bolt", offer = "s_snow_0", needs = ["m02"], reward = {gold = 140, rep = {town = 6}}, stages = [
		{t = "collect", item = "snowpart", n = 5, isl = "slope", at = "lift", spread = 46.0, text = "Find five snow cannon gaskets around the lift."},
		{t = "talk", who = "bolt", isl = "slope", node = "s_snow_1", text = "Bring the gaskets to Bolt on the peak."},
		{t = "mini", game = "race", isl = "slope", at = "peak", gates = ["peak", "lift", "court", "square", "booth", "home"], time = 40.0, prompt = "Test the snow (on a tray)", text = "Ride a cafeteria tray from the peak to your own front door."},
		{t = "talk", who = "bolt", isl = "slope", node = "s_snow_2", text = "Tell Bolt how the snow was."}]},
	s_kraken = {title = "Eight Arms to Hold You Accountable", giver = "goose", offer = "s_kraken_0", needs = ["m05"], reward = {gold = 300, items = {complaint = 1}}, stages = [
		{t = "kraken", pos = Vector2(-330, 640), text = "Something is hugging ships south-west of town. Investigate."},
		{t = "talk", who = "goose", isl = "slope", node = "s_kraken_1", text = "Report to the Harbourmaster."}]},
	s_fine = {title = "It's Fine", giver = "major", offer = "s_fine_0", needs = ["m05"], reward = {gold = 180}, stages = [
		{t = "talk", who = "gladys", isl = "slope", node = "s_fine_1", text = "Deliver Major Fine's strongly worded casserole to his ex-wife, Gladys."},
		{t = "talk", who = "major", isl = "fort", node = "s_fine_2", text = "Take Gladys's reply back to the Major."},
		{t = "fight", foe = "luggage", count = 5, isl = "fort", at = "beach", text = "The Major says he doesn't need help with the intruders. He does."},
		{t = "talk", who = "major", isl = "fort", node = "s_fine_3", text = "Ask the Major how he feels."}]},
	s_barb = {title = "Reverse Funnel Obelisk", giver = "odalys", offer = "s_barb_0", needs = ["m04"], reward = {gold = 250, do = "boost('hold', 4)"}, stages = [
		{t = "talk", who = "bolt", isl = "slope", node = "s_barb_1", text = "Recruit Bolt into Barb's opportunity."},
		{t = "talk", who = "dennis", isl = "slope", node = "s_barb_2", text = "Recruit Constable Plume."},
		{t = "talk", who = "sam", isl = "quarterly", node = "s_barb_3", text = "Expand the obelisk overseas. Pitch Soft-Skills Sam."},
		{t = "talk", who = "odalys", isl = "slope", node = "s_barb_4", text = "Explain to Odalys where her deposit went."}]},
	s_letters = {title = "Love Letters, Certified", giver = "delphine", offer = "s_letters_0", needs = ["m07"], reward = {gold = 260, items = {stamp = 1}}, stages = [
		{t = "talk", who = "brock", isl = "yacht", node = "s_letters_1", text = "Hand Brock the letter. He's forty metres away."},
		{t = "talk", who = "delphine", isl = "yacht", node = "s_letters_2", text = "Take Brock's reply to Delphine."},
		{t = "mini", game = "rhythm", dens = 0.58, beats = 88, seed = 21, isl = "yacht", at = "stern", prompt = "Start the vow renewal", text = "Run the vow renewal. It has a media kit."},
		{t = "talk", who = "brock", isl = "yacht", node = "s_letters_3", text = "Congratulate Brock. Gently."}]},
	s_goose = {title = "Vote Goose", giver = "mayor", offer = "s_goose_0", needs = ["m06"], reward = {gold = 200, rep = {town = 12}}, stages = [
		{t = "talk", who = "goose", isl = "slope", node = "s_goose_1", text = "Interview the Harbourmaster about its mayoral campaign."},
		{t = "talk", who = "fennimore", isl = "slope", node = "s_goose_2", text = "Find the goose's running mate."},
		{t = "mini", game = "duel", who = "mayor", kind = "town", name = "Mayor Fudge", skill = 1.1, isl = "slope", at = "square", prompt = "Moderate the debate", text = "Stand in for the goose at the televised debate."},
		{t = "talk", who = "mayor", isl = "slope", node = "s_goose_3", text = "Announce the results."}]},
	s_bounty = {title = "Outstanding Balances", giver = "stubs", offer = "s_bounty_0", needs = ["m05", "s_parrots"], reward = {gold = 420, do = "boost('guns', 1)"}, stages = [
		{t = "sink", cap = "The Late Fee", foe = "ninja", ship = "ninja_big", hull = 210.0, pos = Vector2(240, -560), text = "Sink The Late Fee, north of town."},
		{t = "sink", cap = "The Final Notice", foe = "pirate", ship = "pirate_big", hull = 230.0, pos = Vector2(-840, -240), text = "Sink The Final Notice, west of town."},
		{t = "board", cap = "The Sunk Cost", foe = "ninja", ship = "ninja_big", hull = 250.0, escort = 1, pos = Vector2(1180, 40), text = "Board The Sunk Cost, far to the east."},
		{t = "talk", who = "stubs", isl = "cove", node = "s_bounty_1", text = "Settle up with Stubs."}]},
}
## Treasure maps. near = point of interest on the island, off = metres from it.
static var MAPS := {
	a = {name = "Map to Grandpa's 'Retirement'", isl = "slope", near = "woods", off = Vector2(6, 8), gold = 180, node = "dig_a", hint = "West, past the last sensible house."},
	b = {name = "Map on a Payslip", isl = "cove", near = "east", off = Vector2(-4, 6), gold = 200, node = "dig_b", hint = "East of the break room. X marks the overtime."},
	c = {name = "Redacted Map", isl = "quarterly", near = "woods", off = Vector2(3, -4), gold = 220, node = "dig_c", hint = "Behind the wellness pod, where morale is buried."},
	d = {name = "Map Forwarded 41 Times", isl = "replyall", near = "woods", off = Vector2(-3, 5), gold = 220, node = "dig_d", hint = "FWD: FWD: FWD: east of the post office."},
	e = {name = "Baggage Claim Stub", isl = "luggage", near = "woods", off = Vector2(5, 3), gold = 240, node = "dig_e", hint = "Near the plane that landed 'early'."},
	f = {name = "Gift Shop Map (£4.99)", isl = "skull", near = "woods", off = Vector2(4, -3), gold = 240, node = "dig_f", hint = "Staff only, west side. Mind the coaster."},
	g = {name = "Passive-Aggressive Map", isl = "fort", near = "woods", off = Vector2(-4, 4), gold = 260, node = "dig_g", hint = "I'm sure you'll find it without my help."},
	h = {name = "Map to Inner Peace", isl = "retreat", near = "woods", off = Vector2(-5, 6), gold = 280, node = "dig_h", hint = "By the crystals. Peace is about four feet down."},
}
