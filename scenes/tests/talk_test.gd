extends Node
## Test of talking, conversations and flirting (Phase 5). Runs headless:
##   godot --headless --path . res://scenes/tests/talk_test.tscn

var _failures: int = 0
var _room: Node3D
var _player: CharacterBody3D
var _talk: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Buffs.process_mode = Node.PROCESS_MODE_DISABLED
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	_room.process_mode = Node.PROCESS_MODE_PAUSABLE  # Pauses like the real game.
	add_child(_room)
	_player = _room.get_node("Player")
	_talk = _player.get_node("TalkUI")
	await _frames(3)
	_flirt_rules()
	await _one_liner()
	await _rosie_flirt()
	await _tessa()
	await _pym()
	_save_load()
	print("ALL PASSED" if _failures == 0 else "FAILED", ": %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- The rules, without any UI ----------------------------------------------------------------

func _flirt_rules() -> void:
	var tsun: GirlType = load("res://data/girl_types/tsundere.tres")
	var sweet: GirlType = load("res://data/girl_types/sweetheart.tres")
	_reset()
	# Tsundere likes smoke and flex, needs Strength 3. You have Strength 0.
	var r: Dictionary = Relationships.flirt("t1", tsun, "compliment")
	_check("wrong approach fails", not r.success)
	_check("wrong approach teaches a like", r.learned == "Likes smokers")
	_check("failed flirt gives Rejected", Buffs.has("failed_flirt"))
	_check("Rejected: -1 Charisma", is_equal_approx(PlayerStats.get_stat("charisma"), -1.0))
	_check("a fail ends flirting with her for today", not Relationships.can_flirt_today("t1"))
	_check("other girls still fine today", Relationships.can_flirt_today("t2"))
	_check("no affection from a fail", Relationships.get_affection("t1") == 0)
	r = Relationships.flirt("t2", tsun, "flex")
	_check("liked approach, unmet need: fails", not r.success)
	_check("...and teaches the need", r.learned == "Needs Strength 3+")
	r = Relationships.flirt("t2", tsun, "compliment")
	_check("second wrong pick teaches the next like", r.learned == "Likes smokers")
	r = Relationships.flirt("t2", tsun, "magic")
	_check("third wrong pick teaches the other like", r.learned == "Likes muscles")
	_check("known hints listed", Array(Relationships.known_text("t2", tsun)) == ["Likes muscles", "Likes smokers", "Needs Strength 3+"] \
		or Relationships.known_text("t2", tsun).size() == 3)
	# Next day you can flirt again.
	Clock.day += 1
	_check("next day: flirt again", Relationships.can_flirt_today("t1"))
	# Smoke approach needs a smoke, and uses it.
	_check("no smoke: approach blocked", Relationships.why_cant_use("smoke") != "")
	Inventory.add("silk_road_smokes", 2)
	_check("with a smoke: approach open", Relationships.why_cant_use("smoke") == "")
	Relationships.flirt("t1", tsun, "smoke")
	_check("smoke approach uses a smoke", Inventory.count("silk_road_smokes") == 1)
	# Success: sweetheart likes compliments, needs Charisma 2. The leather jacket gives +2.
	Buffs.clear()
	Inventory.add("debug_leather_jacket")
	Equipment.equip("debug_leather_jacket")
	_check("jacket: Charisma 2", is_equal_approx(PlayerStats.get_stat("charisma"), 2.0))
	r = Relationships.flirt("s1", sweet, "compliment")
	_check("liked approach + needs met: success", r.success)
	_check("success: +10 affection", Relationships.get_affection("s1") == Relationships.AFFECTION_PER_FLIRT)
	_check("success: no Rejected buff", not Buffs.has("failed_flirt"))
	_check("success: keep flirting", Relationships.can_flirt_today("s1"))
	Relationships.flirt("s1", sweet, "compliment")
	_check("  a second success the same day: +10 more", Relationships.get_affection("s1") == Relationships.AFFECTION_PER_FLIRT * 2)
	_check("success: her yes line", r.line == sweet.reaction("compliment", true))
	_check("specific reaction used when written", sweet.reaction("magic", true).begins_with("Wait, you can"))
	_check("fallback reaction otherwise", sweet.reaction("compliment", true) == sweet.reactions["yes"])
	Equipment.unequip(ItemData.Slot.CHEST)


# --- In the room --------------------------------------------------------------------------------

func _one_liner() -> void:
	_reset()
	var gerald: NPC = _room.get_node("OldGerald")
	gerald.interact(_player)
	_check("plain NPC: text box, not a conversation", not _talk.is_talking() and not get_tree().paused)
	_check("text box shows his line", _talk.bubble_text().begins_with("Old Gerald:  Back in my day"))
	gerald.interact(_player)
	_check("next time: his next line", _talk.bubble_text().contains("Speak up"))
	_player.global_position = gerald.global_position + Vector3(0, 0, 6)
	await _frames(2)
	_check("walking away hides the text box", _talk.bubble_text() == "")
	_player.global_position = Vector3(0, 0.05, 14)


func _rosie_flirt() -> void:
	_reset()
	var rosie: NPC = _room.get_node("Rosie")
	rosie.interact(_player)
	await _frames(2)
	_check("girl: conversation opens and pauses", _talk.is_talking() and get_tree().paused)
	await _until_choosing()
	_check("girl: Talk / Flirt / Leave", _choice_texts() == ["1.  Talk", "2.  Flirt", "3.  Leave"])
	_pick(1)  # Flirt
	await _until_choosing()
	_check("flirt menu: 4 approaches + never mind", _choice_texts().size() == 5)
	_check("no smoke: smoke button disabled", (_talk._choices.get_child(2) as Button).disabled)
	_pick(3)  # Talk about magic: she likes it, but you have Charisma 0 < 2.
	await _until_waiting()
	_check("her answer waits for you before the verdict", not _talk._text.text.contains("Rejected"))
	_advance()
	await _frames(2)
	await _until_waiting()
	_check("fail note shows what you learned", _talk._text.text.contains("Needs Charisma 2+"))
	_advance()
	await _until_choosing()
	_pick(1)  # Flirt again, same day.
	await _until_waiting()
	_check("same day: she says no more", _talk._text.text.contains("tomorrow"))
	_advance()
	await _until_choosing()
	_pick(2)  # Leave
	await _frames(3)
	_check("leaving closes the conversation", not _talk.is_talking() and not get_tree().paused)


func _tessa() -> void:
	_reset()
	Inventory.add("silk_road_smokes", 1)
	var tessa: NPC = _room.get_node("Tessa")
	tessa.interact(_player)
	await _until_waiting_or_choosing()
	_check("Tessa speaks first", _talk._name_label.text == "Tessa" and _talk._text.text.begins_with("I'm Tessa"))
	await _until_choosing()
	_check("Tessa: Yes is offered when you have smokes", _choice_texts() == ["1.  Yes", "2.  No"])
	_pick(0)
	await _until_choosing()  # Her line comes with the next choices.
	_check("giving a smoke uses it", Inventory.count("silk_road_smokes") == 0)
	_check("Tessa thanks you", _talk._text.text.begins_with("Thanks. I got a feeling"))
	_check("Tessa menu", _choice_texts() == ["1.  Introduce yourself", "2.  Talk", "3.  Flirt", "4.  Leave"])
	_pick(2)  # Flirt -> the flirt menu, inside her conversation.
	await _until_choosing()
	_check("flirt menu opens inside a conversation", _choice_texts().size() == 5)
	_pick(1)  # Flex: she likes it, but you need Strength 3.
	await _until_waiting()
	_advance()  # Past her answer.
	await _frames(2)
	await _until_waiting()
	_advance()  # Past the "(Rejected...)" note.
	await _until_choosing()
	_check("conversation continues after flirting", _talk._text.text.begins_with("Thanks for the cigs"))
	_pick(0)  # Introduce yourself: once.
	await _until_choosing()
	_check("after introducing yourself: just Talk", _choice_texts() == ["1.  Talk", "2.  Flirt", "3.  Leave"])
	_pick(0)  # Talk: gives a like away.
	await _until_waiting()
	_check("talking: she gives a like away", _talk._text.text.contains("smoke"))
	_advance()
	await _frames(2)
	await _until_waiting()
	_check("  New: Likes smokers", _talk._text.text == "New: Likes smokers" and "smoke" in Relationships._known("tessa").likes)
	_advance()
	await _until_choosing()
	_pick(0)  # Talk again: just chat.
	await _until_choosing()
	_check("  only once (then just chat)", not _talk._text.text.begins_with("New:") and _talk._name_label.text == "Tessa")
	_pick(2)
	await _frames(3)
	_check("Tessa: conversation closed", not _talk.is_talking())
	# Talk again: she remembers you.
	tessa.interact(_player)
	await _until_waiting_or_choosing()
	_check("Tessa remembers you", _talk._text.text == "What do YOU want?")
	await _until_choosing()
	_escape()
	await _frames(3)
	_check("Esc walks away", not _talk.is_talking() and not get_tree().paused)


func _pym() -> void:
	_reset()
	var pym: NPC = _room.get_node("Pym")
	pym.interact(_player)
	await _until_waiting()
	_check("Pym: act quick", _talk._text.text.contains("act quick"))
	_advance()
	await _frames(3)
	_check("Pym: conversation ends and the spar starts", not _talk.is_talking() and pym.sparring)
	# Win the spar (combat_test covers the fighting itself).
	pym._end_spar(true)
	await _until_waiting()
	_check("after the spar: his victory line", _talk._text.text.begins_with("Alright bro, you're a pretty good fight"))
	_advance()
	await _until_choosing()
	_check("then: the name's Pym", _talk._text.text == "The name's Pym.")
	_check("Pym has no Flirt", not "2.  Flirt" in _choice_texts() and _choice_texts().size() == 3)
	_pick(2)
	await _frames(3)
	_check("Pym: closed", not _talk.is_talking())


func _save_load() -> void:
	var data: Dictionary = JSON.parse_string(JSON.stringify(Relationships.to_save_data()))
	var affection := Relationships.get_affection("s1")
	var day_before: Dictionary = Relationships.last_flirt_day.duplicate()
	Relationships.from_save_data({})
	Relationships.from_save_data(data)
	_check("save/load: affection", Relationships.get_affection("s1") == affection and affection > 0)
	_check("save/load: what you learned", Relationships.known.has("t2") and Relationships.known["t2"].likes.size() == 2)
	_check("save/load: last flirt day", Relationships.last_flirt_day == day_before)
	_check("save/load: you've had the talk that gave Tessa's like away", Relationships._known("tessa").get("talked", false))


# --- Helpers -------------------------------------------------------------------------------------

func _reset() -> void:
	Buffs.clear()
	if Inventory.count("silk_road_smokes") > 0:
		Inventory.remove("silk_road_smokes", Inventory.count("silk_road_smokes"))
	PlayerStats.recalculate()


func _choice_texts() -> Array:
	var out := []
	for b: Button in _talk._choices.get_children():
		if not b.is_queued_for_deletion():
			out.append(b.text)
	return out


func _pick(i: int) -> void:
	_talk._chosen.emit(i)


func _advance() -> void:
	_talk._advance.emit()


func _escape() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	_talk._input(ev)


func _until_choosing() -> void:
	await _until(func() -> bool: return _talk._choosing)


func _until_waiting() -> void:
	await _until(func() -> bool: return _talk._waiting_to_advance)


func _until_waiting_or_choosing() -> void:
	await _until(func() -> bool: return _talk._waiting_to_advance or _talk._choosing)


func _until(condition: Callable) -> void:
	# Real time, not frames: headless runs uncapped, so typing takes many tiny frames.
	var give_up := Time.get_ticks_msec() + 15000
	while Time.get_ticks_msec() < give_up:
		if condition.call():
			await _frames(1)
			return
		await _frames(1)
	_check("timed out waiting (see the next check)", false)
	print("  state: typing=%s ratio=%s waiting=%s choosing=%s text=%s" % [_talk._text.is_typing, _talk._text.visible_ratio, _talk._waiting_to_advance, _talk._choosing, _talk._text.text.left(40)])


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
