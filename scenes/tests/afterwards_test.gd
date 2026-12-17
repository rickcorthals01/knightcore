extends Node
## Once a quest is done, nobody keeps talking about it: goes through what people say (every random line and
## every choice) at different points in the story.

const D := "res://data/dialogue/%s.dialogue"

var _fails := 0
var _talk: Node


func _ready() -> void:
	_talk = load("res://ui/talk_ui.gd").new()
	# [who, cue, words that belong to the quest, the moment it's on, the moment it's over]
	var potions := func() -> void: StoryDirector.setup_beat(8)
	var paid := func() -> void: StoryDirector.setup_beat(9)
	await _pair("globby", "start", ["Hospital! City! Go!"], potions, paid)
	var night := func() -> void: StoryDirector.setup_beat(4)
	await _pair("wench", "start", ["Asleep"], night, paid)
	await _pair("energy_knight", "kh_idle", ["next lesson"], _lessons.bind([]), _lessons.bind(["energyknight"]))
	await _pair("pym", "start", ["next combat lessons"], _lessons.bind([]), _lessons.bind(["energyknight"]))
	await _pair("lance", "idle", ["Tomorrow"], _lessons.bind(["energyknight"]), _lessons.bind(["energyknight", "steve", "lance"]))
	await _pair("rollo", "idle", ["Tomorrow"], _lessons.bind(["energyknight"]), _lessons.bind(["energyknight", "steve", "lance", "rollo"]))
	await _pair("wizard", "guild_idle", ["tomorrow", "lesson a day"], _wizard.bind([]), _wizard.bind(["archibald"]))
	await _pair("roberto", "start", ["balls talk"], _wizard.bind([]), _wizard.bind(["archibald"]))
	await _pair("morwen", "coven_idle", ["Speak to Esmerelda"], _witch.bind([]), _witch.bind(["esmerelda"]))
	# Pym's menu.
	_lessons([])
	var said := await _all("pym", "start")
	_check("Pym: you've introduced yourself already, so just Spar", said.has("Spar") and not said.has("Introduce yourself"))
	GameState.flags.erase("pym_introduced")
	said = await _all("pym", "menu")
	_check("  before that: Introduce yourself", said.has("Introduce yourself") and not said.has("Spar"))
	# Globby's own lines.
	paid.call()
	said = await _all("globby", "start")
	_check("Globby: burgers, the engine and Subadoo", ["car burgers", "upgrade your engine", "racecars in Subadoo"].all(func(w: String) -> bool: return _says(said, w)))
	_talk.free()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _lessons(done: Array) -> void:
	StoryDirector.setup_beat(15, GameState.PlayerClass.KNIGHT)
	GameState.player_class = GameState.PlayerClass.KNIGHT
	for f: String in ["tessa_after_block", "pym_after_block"]:
		GameState.set_flag(f)
	_teach(done)


func _wizard(done: Array) -> void:
	StoryDirector.setup_beat(15, GameState.PlayerClass.WIZARD)
	GameState.player_class = GameState.PlayerClass.WIZARD
	_teach(done)


func _witch(done: Array) -> void:
	StoryDirector.setup_beat(17, GameState.PlayerClass.WITCH)
	GameState.player_class = GameState.PlayerClass.WITCH
	_teach(done)


func _teach(done: Array) -> void:
	Training.reset()
	for m: Dictionary in Training.mentors():
		if m.id in done:
			for l: String in m.lessons:
				Training.complete(m.id, l)


func _pair(who: String, cue: String, words: Array, during: Callable, after: Callable) -> void:
	during.call()
	var a := await _all(who, cue)
	after.call()
	var b := await _all(who, cue)
	_check("%s: about the quest while it's on, not after" % who, words.all(func(w: String) -> bool: return _says(a, w)) and not words.any(func(w: String) -> bool: return _says(b, w)) and not b.is_empty())


func _says(all: Array[String], words: String) -> bool:
	return all.any(func(l: String) -> bool: return words in l)


## Everything that can be said from here (the first few lines and choices, many times over).
func _all(who: String, cue: String) -> Array[String]:
	var out: Array[String] = []
	var res: DialogueResource = load(D % who)
	for i in 60:
		var flags := GameState.flags.duplicate(true)
		var line: DialogueLine = await DialogueManager.get_next_dialogue_line(res, cue, [_talk, self])
		for step in 4:
			if line == null:
				break
			if not line.text in out:
				out.append(line.text)
			var next := line.next_id
			if not line.responses.is_empty():
				var open: Array = line.responses.filter(func(r: DialogueResponse) -> bool: return r.is_allowed)
				for r: DialogueResponse in open:
					if not r.text in out:
						out.append(r.text)
				open = open.filter(func(r: DialogueResponse) -> bool: return r.text != "Spar")  # (there's nobody here to fight)
				next = (open.pick_random() as DialogueResponse).next_id
			line = await DialogueManager.get_next_dialogue_line(res, next, [_talk, self])
		GameState.flags = flags
	return out


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
