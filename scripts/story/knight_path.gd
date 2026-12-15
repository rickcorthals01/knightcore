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
	"steve_yard": [Vector3(13.0, 0, -30.0), -PI * 0.5],
	"bob_desk": [Vector3(12.0, 0, -23.9), 0.0],
}

var director: StoryDirector
var tessa: NPC
var pym: NPC
var steve: NPC
var lance: NPC
var rollo: NPC
var bob: NPC
var king: NPC
## The King's guards, the battle's Templars and Knights, and the feast guests (made by the beats).
var _guards: Array[NPC] = []
var _templars: Array[NPC] = []
var _battle_knights: Array[NPC] = []
var _guests: Array[NPC] = []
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
	return [h.to_global(s[0] + Vector3(0, City.WALK_TOP, 0)), h.global_rotation.y + PI + float(s[1])]  # the table is written as 0 = towards the front door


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
	if GameState.get_flag("kh_joined"):
		_ensure_mentors(city)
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
		16: await _mentor_beat("steve")
		17: await _mentor_beat("lance")
		18: await _mentor_beat("rollo")
		19: await _beat_knighted()
		20: await _beat_battle()
		21: await _beat_feast()
		22: _beat_the_end()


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
		d._track(pym, "")
		return count[0] >= need)
	if sig.is_connected(count_it):
		sig.disconnect(count_it)
	combat.practising = ""
	if is_instance_valid(pym):
		pym.stop_spar()
		pym.set_meta("spot", "")
	return ok and is_instance_valid(pym)


# --- Phase 24: Bossman Steve, Lance and Rollo ------------------------------------------------------

## Rollo waits out front, by where the Knight Subaru is parked (City space, before K).
const ROLLO_SPOT := Vector3(-131, 0.3, -140)
## How close to Rollo the Subaru counts as "back at the Hall", metres.
const SUBARU_HOME := 15.0


func _ensure_mentors(city: Node) -> void:
	if steve == null or not is_instance_valid(steve) or steve.get_parent() != city:
		steve = People.steve()
		city.add_child(steve)
		steve.set_meta("spot", "")
	_put(steve, "steve_yard")
	if lance == null or not is_instance_valid(lance) or lance.get_parent() != city:
		lance = People.lance()
		city.add_child(lance)
		var lc := car("CityLanceCar")
		if lc:
			# By his car's driver door, looking at it.
			var at := lc.global_position - lc.global_basis.x * 2.2
			lance.place_at(at, _facing(at, lc.global_position))
	if rollo == null or not is_instance_valid(rollo) or rollo.get_parent() != city:
		rollo = People.rollo()
		city.add_child(rollo)
		var at := rollo_spot()
		rollo.place_at(at, _facing(at, City.to_world(City.at3(City.KNIGHT_CARS[1][1]))))
	if Training.mentor_finished("rollo"):
		if bob == null or not is_instance_valid(bob) or bob.get_parent() != city:
			bob = People.bob()
			city.add_child(bob)
			bob.set_meta("spot", "")
		_put(bob, "bob_desk")
		if bob.dialogue_cue != "idle":
			bob.dialogue_cue = "idle"
	if int(GameState.get_flag("beat", 0)) >= 19:
		_ensure_king(city)
	for n: NPC in [steve, lance, rollo]:
		if n.dialogue_cue != "idle":
			n.dialogue_cue = "idle"


static func rollo_spot() -> Vector3:
	return City.to_world(City.at3(ROLLO_SPOT))


func _facing(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)  # people face -Z


## A car in the level by name (the Knight cars live in the level, not the City node).
func car(car_name: String) -> Car:
	for c: Car in get_tree().get_nodes_in_group("cars"):
		if c.name == car_name:
			return c
	return null


func _mentor_npc(id: String) -> NPC:
	return {"steve": steve, "lance": lance, "rollo": rollo}[id]


## Beats 16-18: one mentor's lessons, one a day. All done: the next rank, and the next beat.
func _mentor_beat(id: String) -> void:
	var d := director
	_joined()
	Training.open(id)
	var m: Dictionary = Training.mentor(id)
	while not Training.mentor_finished(id):
		if not Training.lesson_ready(id):
			d._objective("%s's lessons" % m.name, "%d/%d, next one tomorrow" % [Training.lessons_done(id), m.lessons.size()])
			d._clear_track()
			if not await d._until(func() -> bool: return Training.lesson_ready(id)):
				return
			continue
		if not await _mentor_lesson(id, Training.next_lesson(id)):
			return
	d._next_beat()


const LESSON_NAMES := {"guns": "Guns", "ammo": "Ammo", "lancing": "Lancing", "courting": "Courting", "drive": "The drive"}
const LESSON_WHERE := {"steve": "The courtyard", "lance": "The sparring field", "rollo": "Out front of the Knight Hall"}


## To the mentor, his talk, the practice, and "done". False if the scene went away.
func _mentor_lesson(id: String, kind: String) -> bool:
	var d := director
	if not await d._until(func() -> bool:
			var n := _mentor_npc(id)
			if hall() == null or n == null or not is_instance_valid(n):
				d._objective("Go to the Knight Hall", "")
				d._track_point(City.to_world(City.place("Knight Hall")))
				return false
			d._objective("Lesson: %s" % LESSON_NAMES[kind], LESSON_WHERE[id])
			d._track(n)
			return d.player.global_position.distance_to(n.global_position) < 4.0 and d.player.get("car") == null and not _busy()):
		return false
	await d._talk(_mentor_npc(id), "lesson_" + kind)
	var ok: bool = await call("_practise_" + kind)
	if not ok:
		return false
	await d._step_pause()
	await d._talk(_mentor_npc(id), kind + "_done")
	Training.complete(id, kind)
	return true


## Guns: shoot each of the three courtyard dummies.
func _practise_guns() -> bool:
	var d := director
	var shot := {}
	var dummies: Array[Node] = []
	for i in 3:
		var dm := hall().get_node_or_null("TrainingDummy%d" % i)
		if dm:
			dummies.append(dm)
	var on_hit := func(kind: String, dm: Node) -> void:
		if kind == "gun":
			shot[dm] = true
	for dm in dummies:
		dm.hit_by.connect(on_hit.bind(dm))
	var ok := await d._until(func() -> bool:
		d._objective("Shoot the 3 dummies", "With your revolver, %d/3" % shot.size())
		for dm in dummies:
			if is_instance_valid(dm) and not shot.has(dm):
				d._track(dm)
				break
		return shot.size() >= dummies.size() and not _busy())
	for dm in dummies:
		if is_instance_valid(dm):
			for c: Dictionary in dm.hit_by.get_connections():
				dm.hit_by.disconnect(c.callable)
	return ok and hall() != null


## Ammo: buy a Mana Potion and bring it to Steve (he drinks it).
func _practise_ammo() -> bool:
	var d := director
	var ok := await d._until(func() -> bool:
		if not is_instance_valid(steve):
			return false
		if not Inventory.has("mana_potion"):
			d._objective("Buy a Mana Potion", "The Potion Seller")
			d._track_point(City.to_world(City.place("Potion Seller")))
			return false
		d._objective("Bring it to Bossman Steve", "The courtyard")
		d._track(steve, "done")
		return d.player.global_position.distance_to(steve.global_position) < 4.0 and d.player.get("car") == null and not _busy())
	if ok:
		Inventory.remove("mana_potion")
	return ok


## Lancing: knock 3 jousting dummies off their posts in a Knight car.
func _practise_lancing() -> bool:
	var d := director
	var count := [0]
	var on_knock := func() -> void: count[0] += 1
	var dummies := get_tree().get_nodes_in_group("joust_dummies")
	for jd: Variant in dummies:
		jd.knocked.connect(on_knock)
	var ok := await d._until(func() -> bool:
		d._objective("Knock 3 dummies off their posts", "In Lance's Knight car, %d/3" % mini(count[0], 3))
		var lc := car("CityLanceCar")
		if d.player.get("car") == null and lc:
			d._track(lc)
		else:
			for jd: Variant in dummies:
				if is_instance_valid(jd) and not jd.down:
					d._track(jd)
					break
		return count[0] >= 3)
	for jd: Variant in dummies:
		if is_instance_valid(jd) and jd.knocked.is_connected(on_knock):
			jd.knocked.disconnect(on_knock)
	if not ok:
		return false
	# Back to Lance, out of the car.
	return await d._until(func() -> bool:
		if not is_instance_valid(lance):
			return false
		d._objective("Back to Lance", "Out of the car")
		d._track(lance, "done")
		return d.player.global_position.distance_to(lance.global_position) < 4.0 and d.player.get("car") == null and not _busy())


## Courting: court a girl (pick Court her when you flirt), then back to Lance.
func _practise_courting() -> bool:
	var d := director
	GameState.set_flag("kh_courting")
	var count := [0]
	var on_court := func(_npc_id: String) -> void: count[0] += 1
	Relationships.courted.connect(on_court)
	var ok := await d._until(func() -> bool:
		d._objective("Court a girl", "Flirt, then pick Court her")
		if is_instance_valid(tessa):
			d._track(tessa, "")
		return count[0] >= 1 and not _busy())
	Relationships.courted.disconnect(on_court)
	if ok:
		ok = await d._until(func() -> bool:
			if not is_instance_valid(lance):
				return false
			d._objective("Back to Lance", "The sparring field")
			d._track(lance, "done")
			return d.player.global_position.distance_to(lance.global_position) < 4.0 and d.player.get("car") == null and not _busy())
	GameState.set_flag("kh_courting", false)
	return ok


## The drive: fill up the Knight Subaru, get it repaired, drive it back to Rollo.
func _practise_drive() -> bool:
	var d := director
	var s := car("CityKnightSubaru")
	if s and not GameState.get_flag("kh_subaru_set"):
		GameState.set_flag("kh_subaru_set")
		s.fuel = 0.1
		s.health = 25.0
	return await d._until(func() -> bool:
		var sub := car("CityKnightSubaru")
		if sub == null or not is_instance_valid(rollo):
			return false
		if sub.fuel >= 0.95:
			GameState.set_flag("kh_subaru_filled")
		if sub.health >= 100.0:
			GameState.set_flag("kh_subaru_fixed")
		var home := sub.global_position.distance_to(rollo.global_position) < SUBARU_HOME
		if not GameState.get_flag("kh_subaru_filled"):
			d._objective("Fill up the Knight Subaru", "The gas station")
			d._track_point(City.to_world(City.place("City gas station")))
		elif not GameState.get_flag("kh_subaru_fixed"):
			d._objective("Get the Knight Subaru repaired", "The Workshop")
			d._track_point(City.to_world(City.place("Workshop")))
		elif not home:
			d._objective("Drive it back to Rollo", "Out front of the Knight Hall")
			d._track(rollo, "done")
		else:
			d._objective("Talk to Rollo", "")
			d._track(rollo, "done")
			return d.player.global_position.distance_to(rollo.global_position) < 4.0 and d.player.get("car") == null and not _busy()
		return false)


# --- Phase 25: knighted, the battle, the feast -------------------------------------------------------

## Where the King's Keep will be (the King and his guards stand there until it's built from your
## reference photos), and where the Templar camp will be. City space, before K.
const KEEP_SPOT := Vector3(200, 0.3, -280)
const CAMP_SPOT := Vector3(-525, 0.3, 215)  # outside the west gate, by the road in
## How many Templars at the camp, and how close you have to be for the brawl to start (m).
const CAMP_TEMPLARS := 20
const CAMP_RANGE := 45.0


static func keep_point() -> Vector3:
	return City.to_world(City.at3(KEEP_SPOT))


static func camp_point() -> Vector3:
	return City.to_world(City.at3(CAMP_SPOT))


## The King and two guards at the Keep's spot (made again when the City comes back).
func _ensure_king(city: Node) -> void:
	if king != null and is_instance_valid(king) and king.get_parent() == city:
		return
	king = People.king()
	city.add_child(king)
	var at := keep_point()
	var face := _facing(at, City.to_world(City.at3(KEEP_SPOT + Vector3(0, 0, 30))))  # looking down the road
	king.place_at(at, face)
	king.dialogue_cue = "idle"
	_guards.clear()
	for s: float in [-1.0, 1.0]:
		var g := People.kings_guard()
		city.add_child(g)
		g.place_at(at + Vector3(s * 2.5, 0, 0).rotated(Vector3.UP, face), face)
		_guards.append(g)


## Beat 19: Bob's letter, up to the King, and kneel: you're a Knight.
func _beat_knighted() -> void:
	var d := director
	_joined()
	if not GameState.get_flag("knighted"):
		if not GameState.get_flag("kh_letter"):
			if not await _go_talk(func() -> NPC: return bob, "Talk to Bob", "His desk, at the back of the Knight Hall"):
				return
			await d._talk(bob, "letter")
			Inventory.add("bobs_letter")
			GameState.set_flag("kh_letter")
			d.player.get_node("HUD").notify("Got Bob's Letter")
		if not await _go_talk(func() -> NPC: return king, "Take Bob's letter to the King", "The King's Keep, up the north-east road", keep_point()):
			return
		await d._talk(king, "knighting")
		GameState.set_flag("knighted")  # in case the talk was cut short
		Inventory.remove("bobs_letter")
	d._next_beat()


## Beat 20: the brawl at the Templar camp, you and all the Knights against the Templars.
func _beat_battle() -> void:
	var d := director
	if not await d._until(func() -> bool:
			d._objective("Beat the Templars at their camp", "Outside the City, by the west road")
			d._track_point(camp_point())
			return _flat(d.player.global_position, camp_point()) < CAMP_RANGE):
		return
	_start_battle()
	var ok := await d._until(func() -> bool:
		var left := _templars_left()
		d._objective("Beat the Templars", "%d left" % left.size())
		if not left.is_empty():
			d._track(_nearest(left))
		return left.is_empty())
	if not ok:
		return
	if StoryDirector.fight_pause > 0.0:
		await d._wait(StoryDirector.fight_pause)
	for k: Variant in _battle_knights:
		if is_instance_valid(k):
			d._bark(k, ["Victory!", "Bro! BRO!", "Hmp. Too easy.", "Stay energized!", "Splendid!", "Vroom!", "Back to work."][_battle_knights.find(k) % 7])
	GameState.set_flag("templars_beaten")
	await d._step_pause()
	_end_battle()
	d._next_beat()


## Beat 21: back to the King for the feast, the title and the sword.
func _beat_feast() -> void:
	var d := director
	if not await _go_talk(func() -> NPC:
			if is_instance_valid(king) and _guests.is_empty() and _flat(d.player.global_position, king.global_position) < 60.0:
				_seat_guests()
			return king, "Back to the King", "The King's Keep, for the feast", keep_point()):
		return
	await d._talk(king, "feast")
	GameState.set_flag("templar_bane")
	d.player.get_node("TalkUI").give_kings_sword()
	d._next_beat()


## Beat 22: the end of the Knight path. The world stays open.
func _beat_the_end() -> void:
	director._objective("The End", "The Knight path is done")
	director._clear_track()


## Goes up to someone (out of the car, not busy) for a talk. `who` is called each frame (people
## come and go with the City). False if the scene went away.
func _go_talk(who: Callable, title: String, hint: String, fallback: Vector3 = Vector3.INF) -> bool:
	var d := director
	return await d._until(func() -> bool:
		var n: NPC = who.call()
		d._objective(title, hint)
		if n == null or not is_instance_valid(n) or not n.is_inside_tree():
			if fallback != Vector3.INF:
				d._track_point(fallback)
			elif hall() == null:
				d._track_point(City.to_world(City.place("Knight Hall")))
			return false
		d._track(n)
		return d.player.global_position.distance_to(n.global_position) < 4.0 and d.player.get("car") == null and not _busy())


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _nearest(list: Array[NPC]) -> NPC:
	var best: NPC = list[0]
	for n: NPC in list:
		if director.player.global_position.distance_to(n.global_position) < director.player.global_position.distance_to(best.global_position):
			best = n
	return best


func _templars_left() -> Array[NPC]:
	var out: Array[NPC] = []
	for t: Variant in _templars:
		if is_instance_valid(t) and t.state != NPC.State.DEAD:
			out.append(t)
	return out


## The Templars round the camp, and the Knights with you (all fight; the Knights can't die).
func _start_battle() -> void:
	var world := director.player.get_parent()
	var c := camp_point()
	_templars.clear()
	for i in CAMP_TEMPLARS:
		var t := People.templar()
		world.add_child(t)
		var a := TAU * float(i) / CAMP_TEMPLARS
		t.global_position = c + Vector3(cos(a), 0, sin(a)) * (4.0 + float(i % 3) * 3.0) + Vector3.UP * 0.3
		_templars.append(t)
	_battle_knights.clear()
	var p := director.player
	var side := p.global_basis.x
	for i in KNIGHTS.size():
		var k: NPC = _make_knight(KNIGHTS[i])
		k.name = "Battle" + String(k.name)
		k.team = "allies"
		k.aggressive = true
		k.can_die = false
		k.max_health = maxf(k.max_health, 200.0)
		k.attack_damage = maxf(k.attack_damage, 10.0)
		world.add_child(k)
		k.global_position = p.global_position + side * (float(i) - 3.0) * 1.6 + Vector3.UP * 0.3
		_battle_knights.append(k)


func _end_battle() -> void:
	for k: Variant in _battle_knights:
		if is_instance_valid(k):
			k.queue_free()
	_battle_knights.clear()
	_templars.clear()


## The Knights stand round the King for the feast (no tables until the Keep is built).
func _seat_guests() -> void:
	var city := king.get_parent()
	for i in KNIGHTS.size():
		var g: NPC = _make_knight(KNIGHTS[i])
		g.name = "Feast" + String(g.name)
		g.aggressive = false
		city.add_child(g)
		var a := PI * (0.25 + 0.5 * float(i) / (KNIGHTS.size() - 1))
		var at := king.global_position + Vector3(cos(a), 0, sin(a)).rotated(Vector3.UP, king.global_rotation.y + PI) * 4.0
		g.place_at(at, _facing(at, king.global_position))
		_guests.append(g)


## The Knights who come to the battle and the feast.
const KNIGHTS := ["energyknight", "steve", "lance", "rollo", "tessa", "pym", "bob"]


func _make_knight(id: String) -> NPC:
	match id:
		"energyknight": return People.energy_knight()
		"steve": return People.steve()
		"lance": return People.lance()
		"rollo": return People.rollo()
		"tessa": return People.tessa()
		"pym": return People.pym()
	return People.bob()
