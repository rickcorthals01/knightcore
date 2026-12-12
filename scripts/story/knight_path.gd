class_name KnightPath
extends Node
## The Knight's path (Phase 23 on, GDD §14.1): beat 14 joins you up at the Knight Hall (Tessa at the
## bar, Pym in the courtyard, EnergyKnight's first lesson), beat 15 is the rest of his lessons. A child
## of the StoryDirector, which runs these beats for Knights and lends its helpers.
## Once you've joined, the three of them stay at the Hall (in the City node, so they come and go with it).

## EnergyKnight's drills: what Pym makes you do, how many, and the tracker's hint.
const DRILLS := {
	"block": ["Block Pym's swings", 3, "Hold right click"],
	"parry": ["Parry Pym's swings", 3, "Block just before he hits"],
	"dodge": ["Dodge Pym's swings", 3, "Left Alt and a direction"],
	"heavy": ["Land heavy blows on Pym", 3, "Hold left click, let go"],
}
## Spots in the Hall's building space ([position, facing: 0 the door side, PI the back]).
const SPOTS := {
	"ek_door": [Vector3(2.0, 0, 15.0), 0.0],
	"ek_yard": [Vector3(0.0, 0, -35.0), 0.0],
	"tessa_bar": [Vector3(-12.6, 0, 1.0), PI * 0.5],
	"tessa_yard": [Vector3(-5.0, 0, -28.5), PI],
	"pym_yard": [Vector3(4.0, 0, -31.0), PI],
}

var director: StoryDirector
var tessa: NPC
var pym: NPC
## A lesson is on (Tessa watches from the courtyard).
var in_lesson := false
var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if GameState.player_class == GameState.PlayerClass.KNIGHT and GameState.get_flag("knight_hall_open"):
		ensure_people()


func hall() -> Node3D:
	return director._city_building("KnightHall")


## A spot in the Hall as a world position and facing.
func spot(id: String) -> Array:
	var h := hall()
	var s: Array = SPOTS[id]
	return [h.to_global(s[0] + Vector3(0, City.WALK_TOP, 0)), h.global_rotation.y + float(s[1])]


## EnergyKnight, Tessa and Pym in the Hall (made again when the City comes back).
func ensure_people() -> void:
	var h := hall()
	if h == null:
		return
	var city := h.get_parent()
	if tessa == null or not is_instance_valid(tessa) or tessa.get_parent() != city:
		tessa = People.tessa()
		city.add_child(tessa)
	if pym == null or not is_instance_valid(pym) or pym.get_parent() != city:
		pym = People.pym()
		city.add_child(pym)
	var ek := director._city_ek()
	var met_both: bool = GameState.get_flag("met_tessa") and GameState.get_flag("pym_introduced")
	_put(ek, "ek_yard" if GameState.get_flag("kh_joined") and (met_both or GameState.get_flag("kh_after_block")) else "ek_door")
	_put(tessa, "tessa_yard" if in_lesson else "tessa_bar")
	if not pym.sparring:
		_put(pym, "pym_yard")
	if ek.get_meta("cue_set", "") != _ek_cue():
		ek.set_meta("cue_set", _ek_cue())
		ek.dialogue_cue = _ek_cue()


func _ek_cue() -> String:
	if not GameState.get_flag("kh_joined"):
		return "kh_welcome"
	if not GameState.get_flag("kh_after_block"):
		return "kh_go_say_hi"
	return "kh_idle"


## Puts someone on a spot (once; they walk there if they're close, e.g. out to the courtyard).
func _put(n: NPC, id: String) -> void:
	if n.get_meta("spot", "") == id or not n.state in [NPC.State.IDLE, NPC.State.WALK_HOME]:
		return
	var s := spot(id)
	if n.get_meta("spot", "") != "" and n.global_position.distance_to(s[0]) < 45.0:
		n.walk_to(s[0], s[1])
	else:
		n.place_at(s[0], s[1])
	n.set_meta("spot", id)


# --- Beats ---------------------------------------------------------------------------------------

func run_beat(b: int) -> void:
	match b:
		14: await _beat_joining()
		15: await _beat_squire()


## Beat 14: the morning after you text EnergyKnight back, join up at the Knight Hall.
func _beat_joining() -> void:
	var d := director
	if int(GameState.get_flag("kh_day", 0)) == 0:
		GameState.set_flag("kh_day", Clock.day + 1)
	if not GameState.get_flag("knight_hall_open"):
		d._objective("Go to the Knight Hall", "Tomorrow morning")
		d._track_point(City.to_world(City.place("Knight Hall")))
		if not await d._until(func() -> bool: return Clock.day >= int(GameState.get_flag("kh_day", 0))):
			return
		GameState.set_flag("knight_hall_open")
	if not GameState.get_flag("kh_joined"):
		if not await d._until(func() -> bool:
				if hall() == null or d.ek == null or not is_instance_valid(d.ek) or d.ek.get_parent() != hall().get_parent():
					d._objective("Go to the Knight Hall", "")
					d._track_point(City.to_world(City.place("Knight Hall")))
					return false
				d._objective("Talk to EnergyKnight", "")
				d._track(d.ek)
				if not GameState.get_flag("kh_joined"):
					d._talk_when_close(d.ek, "kh_welcome", 4.0)
				return GameState.get_flag("kh_joined") and not _busy()):
			return
	_joined()
	if not (GameState.get_flag("met_tessa") and GameState.get_flag("pym_introduced")):
		if not await d._until(func() -> bool:
				if _busy():
					return false  # finish talking (or sparring) first
				var met_t: bool = GameState.get_flag("met_tessa")
				var met_p: bool = GameState.get_flag("pym_introduced")
				if met_t and met_p:
					return true
				d._objective("Meet Tessa and Pym", "Tessa: the bar\nPym: the courtyard" if not met_t and not met_p
					else ("Tessa: the bar" if not met_t else "Pym: the courtyard"))
				if is_instance_valid(tessa) and is_instance_valid(pym):
					d._track(tessa if not met_t and (met_p or _nearer(tessa, pym)) else pym)
				return false):
			return
	await d._step_pause()
	if not GameState.get_flag("kh_block_given"):
		if not await _lesson("block"):
			return
		GameState.set_flag("kh_block_given")
		GameState.set_flag("kh_after_block")
	d._next_beat()


## Beat 15: EnergyKnight's other three lessons, one a day. All four: Squire.
func _beat_squire() -> void:
	var d := director
	_joined()
	while not Training.mentor_finished("energyknight"):
		var done := Training.lessons_done("energyknight")
		if not Training.lesson_ready("energyknight"):
			d._objective("EnergyKnight's lessons", "%d/4, next one tomorrow" % done)
			d._clear_track()
			if not await d._until(func() -> bool: return Training.lesson_ready("energyknight")):
				return
			continue
		if not await _lesson(Training.next_lesson("energyknight")):
			return
	if not GameState.get_flag("kh_squire_said"):
		await d._talk(d.ek, "kh_squire")
		GameState.set_flag("kh_squire_said")
	d._next_beat()


## The joining gift and EnergyKnight's lessons, once you've joined (safe to call again).
func _joined() -> void:
	Training.open("energyknight")
	var hat := Training.give_joining_gift()
	if hat != "":
		director.player.get_node("HUD").notify("Got %s" % Database.get_item(hat).display_name)


## Mid-conversation, or sparring with Pym: the story waits (no new objective, no lesson).
func _busy() -> bool:
	return director.player.get_node("TalkUI").is_talking() or (is_instance_valid(pym) and pym.sparring)


func _nearer(a: Node3D, b: Node3D) -> bool:
	var p := director.player.global_position
	return p.distance_to(a.global_position) < p.distance_to(b.global_position)


# --- A lesson ------------------------------------------------------------------------------------

## Out to the courtyard, EnergyKnight shows you the move, you practise on Pym, and that's the lesson.
## False if the scene went away.
func lesson(kind: String) -> bool:
	return await _lesson(kind)


func _lesson(kind: String) -> bool:
	var d := director
	# To EnergyKnight in the courtyard.
	if not await d._until(func() -> bool:
			if hall() == null or d.ek == null or not is_instance_valid(d.ek):
				d._objective("Go to the Knight Hall", "")
				d._track_point(City.to_world(City.place("Knight Hall")))
				return false
			d._objective("Lesson: %s" % _lesson_name(kind), "The courtyard")
			d._track(d.ek)
			return d.player.global_position.distance_to(d.ek.global_position) < 4.0 and not _busy()):
		return false
	in_lesson = true
	ensure_people()
	await d._talk(d.ek, "lesson_" + kind)
	if kind == "block" and not Inventory.has("knight_sword") and not "knight_sword" in Equipment.slots.values():
		Inventory.add("knight_sword")
		Equipment.equip("knight_sword")
		d.player.combat.set_weapon("sword")
		d.player.get_node("HUD").notify("Got Knight Sword")
	if not await drill(kind):
		in_lesson = false
		return false
	await d._step_pause()
	await d._talk(d.ek, "lesson_done")
	Training.complete("energyknight", kind)
	in_lesson = false
	return true


func _lesson_name(kind: String) -> String:
	return {"block": "Blocking", "parry": "Parrying", "dodge": "Dodging", "heavy": "Heavy blows"}[kind]


## Practise on Pym until you've done the move enough times. False if the scene went away.
func drill(kind: String) -> bool:
	var d := director
	var drill_info: Array = DRILLS[kind]
	var need: int = drill_info[1]
	var count := [0]
	var combat: PlayerCombat = d.player.combat
	combat.practising = kind
	var count_it := func(who: Node) -> void:
		if who == pym:
			count[0] += 1
	var sig: Signal = {"block": combat.blocked, "parry": combat.parried, "dodge": combat.dodged, "heavy": combat.heavy_landed}[kind]
	sig.connect(count_it)
	d._bark(pym, {"block": "Here I come bro!", "parry": "Bro. Bro. Watch this.", "dodge": "Can't touch this, bro!", "heavy": "Hit me bro. HIT ME."}[kind])
	d._bark(tessa, {"block": "Try not to cry.", "parry": "Don't mess it up.", "dodge": "Hmp. Show-off.", "heavy": "Finally, something useful."}[kind])
	var ok := await d._until(func() -> bool:
		if not is_instance_valid(pym):
			return false
		if not pym.sparring and pym.state == NPC.State.IDLE:
			pym.start_spar()
		d._objective(drill_info[0], "%s, %d/%d" % [drill_info[2], mini(count[0], need), need])
		d._track(pym)
		return count[0] >= need)
	if sig.is_connected(count_it):
		sig.disconnect(count_it)
	combat.practising = ""
	if is_instance_valid(pym):
		pym.stop_spar()
		pym.set_meta("spot", "")
	return ok and is_instance_valid(pym)
