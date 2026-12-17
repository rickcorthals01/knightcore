class_name RadioLines
extends RefCounted
## What the car radio says (GDD §41.5). Energy FM: picked and rewritten by you (2026-12-17). The other
## two stations are still DRAFT lines by Claude: rewrite freely. Every item is one to
## three lines, shown one after the other; at most 10 words each, so you can read them while driving.

const LINES := {
	"energy": [
		["You're listening to Energy FM.", "I'm EnergyKnight. Nobody stopped me."],
		["First caller! Hello?", "It's me. Great show, me."],
		["Second caller! Hello?", "It's me again. I had a follow-up."],
		["And now the weather.", "Haven't been outside today, so I wouldn't know.", "Next!"],
		["This hour is brought to you by energy drinks.", "Whether they like it or not."],
		["Traffic report!", "There are cars. On the road. Neeext!"],
		["Sports! I ran here.", "I won."],
		["Dating tip of the day.", "Never compare her to a horse. Long story."],
		["Dating tip number two.", "Beat up her ex-boyfriend and his goons.", "Girls love it when you do that."],
		["A listener asks: how much energy is too much?", "Security, remove this listener. Security?"],
		["I've been awake for three days.", "I can see sounds. This next song looks beautiful."],
		["Cooking with EnergyKnight!", "Step one: open can. Dinner's ready."],
		["The studio is my bathroom.", "Great echo. ECHO!"],
		["Quiz time! Who's the best knight?", "Correct."],
		["A quick word from our sponsor.", "We have no sponsor. Please sponsor us."],
		["Greta, if you're listening:", "I left my helmet at your place."],
		["Greta, if you're still listening:", "Also my pants."],
		["Fact: the human heart CAN beat faster.", "I checked."],
		["Motivation! Get up! Go!", "Unless you're driving. Then stay seated."],
		["Lost and found: one sword.", "If it's on fire, it's mine."],
		["News! The King opened a bridge today.", "Then he forgot why. Now, no one knows."],
		["Up next: one hour of push-ups.", "You'll have to imagine them. One."],
		["I just learned radios have an off button.", "Don't."],
		["Good night, Isekailand!", "Just kidding. I don't sleep."],
	],
	"templar": [
		["This is Templar Radio.", "Please sit up straight."],
		["Reminder: one exhaust pipe is a car.", "Four is a lifestyle."],
		["Parking news.", "Someone parked. We're looking into it."],
		["Today's engine sound:", "Brrrm. Thank you."],
		["The spoiler of the month is very large.", "It has its own spoiler."],
		["Missing: one blue car.", "It was stolen by a person with no respect."],
		["A correction. We said we fear nothing.", "That excludes speed bumps."],
		["Brother Chad turns thirty today.", "He got a car. He wanted a hug."],
		["How to wash your car:", "Roof, doors, wheels, soul."],
		["Recruitment is open.", "Bring your own Subaru and your own blue shirt."],
		["Tonight's sermon: winter tyres.", "Attendance is mandatory."],
		["We do not know what love is.", "We do know what torque is."],
	],
	"coven": [
		["Coven Radio. You found us.", "We let you."],
		["Tonight: fog.", "We made it ourselves."],
		["Found: one black cat.", "It says it was never lost."],
		["Recipe of the night. Take one husband.", "No. Start smaller. Take a mushroom."],
		["The moon is full tonight.", "It ate too much."],
		["Curse exchange! Swap baldness for hiccups.", "Ask for Agatha."],
		["To the person driving past our trees:", "Nice car. Nice neck."],
		["Broom sale this Friday.", "One owner. She fell."],
		["Our listeners ask: is it black magic?", "We prefer very dark blue."],
		["The owls have filed a complaint.", "We've read it. It says hoo."],
		["Good evening to everyone who's alive.", "And to our regular listeners."],
		["This was the news.", "It hasn't happened yet."],
	],
}

## News about you, each once: [id, station, lines].
const NEWS := [
	["tavern", "energy", ["Last week my rookie and I beat four Templars!", "Of course, it was mostly me.", "Okay. Mostly the rookie."]],
	["tavern_t", "templar", ["A rookie beat four of our men.", "The men deny being there."]],
	["car", "templar", ["The stolen blue car was seen again.", "It was being driven badly."]],
	["club", "energy", ["My rookie survived a night out with me!", "Doctors are confused. I had to pay for it all."]],
	["toll_paid", "energy", ["Someone paid a goblin toll on the forest road!", "There's a toll? Since when?"]],
	["toll_broke", "energy", ["Two goblins called in, crying.", "Somebody drove through their toll.", "Which was also their bed!"]],
	["snail", "energy", ["Big sports news! The snail made it across!", "I cried. Then I ran a lap."]],
	["hitch", "coven", ["A wizard got a lift today.", "Our thoughts are with the driver."]],
	["knight", "energy", ["My rookie is a real KNIGHT now!", "I taught them everything. Except the good bits.", "Who's got the time?"]],
	["wizard", "energy", ["My rookie joined the wizards.", "I'm not crying. It's an energy leak."]],
	["wizard_2", "energy", ["No, really. My rookie left the Knights", "to go join those dirty old men who cast spells.", "Can you conjure gold yet? If so, call me."]],
	["witch", "coven", ["We have a new sister.", "She drives. We're trying to be normal about it."]],
	["boar", "energy", ["The giant boar is dead!", "Somebody out there smells like a hero. Or boar."]],
	["granny", "energy", ["Granny Smalltowne called in to say hello.", "She called me thin. ME!"]],
	["loverboy", "templar", ["The Gentleman's Club has new management.", "Our men noticed at once. For research."]],
	["bane", "templar", ["This is Templar Radio.", "There are fewer of us today."]],
]


## Did this happen yet?
static func happened(id: String) -> bool:
	match id:
		"tavern", "tavern_t":
			return _flag("b3_done")
		"car":
			return _flag("has_car_keys")
		"club":
			return _flag("b9_won")
		"toll_paid":
			return str(GameState.get_flag("toll_last", "")) == "paid"
		"toll_broke":
			return str(GameState.get_flag("toll_last", "")) == "broke"
		"snail":
			return _flag("snail_waited")
		"hitch":
			return int(GameState.get_flag("hitch_rides", 0)) > 0
		"knight":
			return _flag("knighted")
		"wizard", "wizard_2":
			return _flag("wg_joined")
		"witch":
			return GameState.player_class == GameState.PlayerClass.WITCH
		"boar":
			return _flag("boar_hunt_done")
		"granny":
			return _flag("gq_done")
		"loverboy":
			return _flag("lq_done")
		"bane":
			return _flag("templar_bane")
	return false


static func _flag(f: String) -> bool:
	return bool(GameState.get_flag(f))
