class_name Jokes
extends RefCounted
## Loose lines: newspaper headlines, barks, death causes, loading tips.
static func takeover(isl: String, who: String, from: String) -> String:
	return ([
		"%s seizes %s from %s; residents asked to update their address books",
		"%s now owns %s after %s 'forgot to renew'",
		"%s captures %s. %s calls it 'a learning'",
		"BREAKING: %s takes %s; %s insists it was going to redecorate anyway",
	].pick_random() as String) % [who, isl, from]

const TIPS := [
	"Fly the enemy's flag, sink someone, and let the insurance companies sort it out.",
	"Lucky has been declared legally dead in nine jurisdictions and employee of the month in two.",
	"Every island pays dues to its owner. Owning islands is like owning a boat, but heavier.",
	"Press G at sea to change your flag. Press G near someone who knows you and it gets awkward.",
	"Sail with the wind behind you. Sailing into the wind is called 'Tuesday'.",
	"Moss's Objection stuns everyone in front of him. It has never once been sustained.",
	"Glitter shot does no hull damage. It simply never comes out.",
	"The town of Slippery Slope is 4 feet above sea level and 9,000 feet above its budget.",
	"If a ninja schedules a meeting with you, you are already in it.",
	"Pirates are entitled to a fifteen-minute break every four plunders.",
	"Buy low, sell high. If you buy high, tell Barb it was 'a position'.",
	"Suspicion fades with time, like all friendships.",
	"The harbourmaster is a goose. This was a landslide election.",
	"Snow still falls on the peak because the snow contract runs until 2061.",
	"To take an island, raise your flag on all three poles. Flags are most of international law.",
]
const BARK := {
	town = ["I moved here for the skiing.", "They said 'waterfront'. They didn't say which water.", "My mortgage is on a different continent now.", "The goose raised harbour fees again.", "I voted for the goose.",
		"If you see a cyclist, do not make eye contact. Or wattage contact.", "My chalet has a tide.", "I'm not lost, I'm zoned.", "Snow on the peak, sharks in the car park. Property values are up.",
		"The school trip left without the school again.", "Nobody here has read the bylaws. That's bylaw one."],
	pirate = ["Is this plunder on the clock?", "I'm on my fifteen.", "You'll need form 9-B to be threatened by me.", "We don't say 'arr'. We say 'as per my contract'.", "Dental covers the gold ones.", "I walked off the plank in solidarity.",
		"Solidarity forever, or until lunch.", "My parrot's in arbitration.", "The hook is ergonomic."],
	ninja = ["You didn't see me. Please confirm by email.", "Let's take this offline. And underground.", "I have a hard stop at midnight. For someone else.", "Per my last smoke bomb.", "We're a flat organisation. Mostly lying down.",
		"I'm billing you for this conversation.", "Synergy is silent.", "I've been in this plant since Q2."],
	jolly = ["Fun is not optional!", "Smile! It's in the waiver!", "Have you attended Mandatory Limbo?", "We're all family here! Legally!", "The buffet is watching!"],
	horde = ["ON YOUR LEFT!", "What's your resting heart rate?", "We do not stop. The app would pause.", "Ask me about my cadence!", "Breach the wall! There's a segment behind it!"],
	guru = ["I'm fasting from adjectives.", "This water has met a dolphin.", "I sold my house to afford having less.", "My aura is gluten-adjacent.", "Breathe out. That'll be twelve dollars."],
	luggage = ["I've been unattended for years.", "They said 'arrivals'. They never said when.", "All my shampoo is under a hundred millilitres.", "I was carry-on once."],
	none = ["Nice weather. Suspiciously."],
}
const HEADLINES := [
	"Snow cannon contract 'ironclad', says lawyer trapped in snow",
	"Local child declared dead, late for school, in that order",
	"HOA fines ocean for unapproved blue",
	"Goose approval rating climbs to 91%; remaining 9% bitten",
	"Fondue levels 'critical but bubbling'",
	"Pirates and ninjas both deny war, cite 'aggressive networking'",
	"Mayor confirms town is 'temporarily tropical' for ninth year",
	"Cyclists at gate request water, respect, entire road",
]
# shout, cause (for the incident report)
const DEATHS := {
	coconut = ["Coconut, gravity (alleged)", "See? You just need to look UP before you—"],
	chairlift = ["Chairlift, enthusiasm", "I inspected this chairlift MYSELF!"],
	shark = ["Shark, misread as 'friendly log'", "It's fine, they can smell confidence!"],
	anvil = ["Anvil, source under review", "Weird place for a shadow this size!"],
	cannon = ["Cannon, wrong end", "I'll just check whether it's loaded!"],
	vending = ["Vending machine, B7", "It ate my coin. I'll give it a little shake!"],
	volcano = ["Volcano, by appointment", "It's a dormant volcano! Dormant means nice!"],
	lightning = ["Lightning, holding the metal thing", "I'll hold the metal thing!"],
	statue = ["Commemorative statue, of himself", "They made a statue of me? Aw, it's leaning in for a hug!"],
	piano = ["Grand piano, C sharp", "Do you hear music?"],
	crab = ["Crab, one, regular", "Aw, he wants to shake hands!"],
	mascot = ["Mascot hug, 40 minutes", "Hugs are always safe!"],
	stapler = ["Industrial stapler", "Is this a load-bearing staple? I'll check."],
	duel = ["Workplace violence (nautical)", "Violence is never the ans—"],
	blast = ["Voluntary combustion", "I read that you're supposed to jump ON it!"],
	geyser = ["Geyser, punctual", "Ooh, a footrest!"],
	toaster = ["Bath toaster, both wellness-branded", "It says the toast bath is DETOXIFYING!"],
}
