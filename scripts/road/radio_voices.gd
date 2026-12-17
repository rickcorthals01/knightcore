class_name RadioVoices
extends RefCounted
## Made by tools/install_radio_voices.py: what's said -> [recording, when every line starts (seconds)].

const VOICES := {
	"I've been awake for three days. / I can see sounds. This next song looks beautiful.": ["awake", [0.0, 1.67]],
	"The studio is my bathroom. / Great echo. ECHO!": ["bathroom", [0.0, 1.85]],
	"The giant boar is dead! / Somebody out there smells like a hero. Or boar.": ["boar", [0.0, 1.99]],
	"News! The King opened a bridge today. / Then he forgot why. Now, no one knows.": ["bridge", [0.0, 2.21]],
	"First caller! Hello? / It's me. Great show, me.": ["caller", [0.0, 1.58]],
	"Second caller! Hello? / It's me again. I had a follow-up.": ["caller_2", [0.0, 1.82]],
	"My rookie survived a night out with me! / Doctors are confused. I had to pay for it all.": ["club", [0.0, 2.23]],
	"Cooking with EnergyKnight! / Step one: open can. Dinner's ready.": ["cooking", [0.0, 1.82]],
	"Dating tip of the day. / Never compare her to a horse. Long story.": ["dating_1", [0.0, 1.32]],
	"Dating tip number two. / Beat up her ex-boyfriend and his goons. / Girls love it when you do that.": ["dating_2", [0.0, 1.67, 3.79]],
	"Good night, Isekailand! / Just kidding. I don't sleep.": ["good_night", [0.0, 1.72]],
	"Granny Smalltowne called in to say hello. / She called me thin. ME!": ["granny", [0.0, 2.46]],
	"Greta, if you're listening: / I left my helmet at your place.": ["greta_1", [0.0, 1.64]],
	"Greta, if you're still listening: / Also my pants.": ["greta_2", [0.0, 2.24]],
	"Fact: the human heart CAN beat faster. / I checked.": ["heart", [0.0, 2.39]],
	"My rookie is a real KNIGHT now! / I taught them everything. Except the good bits. / Who's got the time?": ["knight", [0.0, 2.08, 4.75]],
	"Lost and found: one sword. / If it's on fire, it's mine.": ["lost", [0.0, 2.13]],
	"Motivation! Get up! Go! / Unless you're driving. Then stay seated.": ["motivation", [0.0, 2.76]],
	"You're listening to Energy FM. / I'm EnergyKnight. Nobody stopped me.": ["nobody", [0.0, 1.91]],
	"I just learned radios have an off button. / Don't.": ["off_button", [0.0, 3.76]],
	"Up next: one hour of push-ups. / You'll have to imagine them. One.": ["pushups", [0.0, 2.02]],
	"Quiz time! Who's the best knight? / Correct.": ["quiz", [0.0, 3.73]],
	"Big sports news! The snail made it across! / I cried. Then I ran a lap.": ["snail", [0.0, 3.19]],
	"This hour is brought to you by energy drinks. / Whether they like it or not.": ["sponsor_drinks", [0.0, 2.59]],
	"A quick word from our sponsor. / We have no sponsor. Please sponsor us.": ["sponsor_none", [0.0, 1.71]],
	"Sports! I ran here. / I won.": ["sports", [0.0, 2.68]],
	"Last week my rookie and I beat four Templars! / Of course, it was mostly me. / Okay. Mostly the rookie.": ["tavern", [0.0, 2.64, 5.69]],
	"Two goblins called in, crying. / Somebody drove through their toll. / Which was also their bed!": ["toll_broke", [0.0, 1.73, 4.03]],
	"Someone paid a goblin toll on the forest road! / There's a toll? Since when?": ["toll_paid", [0.0, 2.62]],
	"A listener asks: how much energy is too much? / Security, remove this listener. Security?": ["too_much", [0.0, 3.16]],
	"Traffic report! / There are cars. On the road. Neeext!": ["traffic", [0.0, 1.18]],
	"And now the weather. / Haven't been outside today, so I wouldn't know. / Next!": ["weather", [0.0, 1.1, 3.52]],
	"My rookie joined the wizards. / I'm not crying. It's an energy leak.": ["wizard", [0.0, 1.66]],
	"No, really. My rookie left the Knights / to go join those dirty old men who cast spells. / Can you conjure gold yet? If so, call me.": ["wizard_2", [0.0, 2.35, 6.6]],
}


## The recording of these lines, or an empty list.
static func of(lines: Array) -> Array:
	return VOICES.get(" / ".join(PackedStringArray(lines)), [])
