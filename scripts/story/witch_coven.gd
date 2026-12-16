class_name WitchCoven
extends Node
## The Witch's path, part 2 (Phase 28, GDD §14.3): beat 16 Dancing Hill at midnight (the dance, the
## Lord's shadow: you're a Witch), beat 17 Esmerelda's Frenzy lesson with the sacrificial blade, beat
## 18 the séance. Phase 29: beat 19 spider fangs and Summon Spider, beat 20 another séance, beat 21
## Corruption, beat 22 communing with the Lord, beat 23 the end. Also where the witches are: at home in the Coven, or up on
## the hill for a gathering. A child of WitchPath.

const HILL_BEAT := 16
const FRENZY_BEAT := 17
const SEANCE_BEAT := 18
const SUMMON_BEAT := 19
const SEANCE_2_BEAT := 20
const CORRUPT_BEAT := 21
const COMMUNE_BEAT := 22
const FANGS := 5
## Where the cave's spiders wait (see Coven.cave_point), and the Broodmother.
const SPIDER_SPOTS := [Vector2(-8, -2), Vector2(7, 0), Vector2(0, 4), Vector2(-9, 8), Vector2(9, 9), Vector2(-4, 11), Vector2(4, 7)]
const BROOD_SPOT := Vector2(0, 27)
## Spots in the Coven (its building space, door at +z) and round the fire (angle in degrees).
const AT_HOME := {"esmerelda": Vector2(-3.5, 3.0), "agatha": Vector2(6.0, 2.0), "hester": Vector2(-7.5, 1.0), "wren": Vector2(2.5, 2.6), "sable": Vector2(-0.8, -2.0)}
const ROUND_FIRE := {"morwen": -90.0, "esmerelda": -140.0, "wren": 170.0, "sable": 110.0, "agatha": 60.0, "hester": 10.0}
const RING := 4.0
## Your place: the gap in the circle (degrees).
const YOUR_PLACE := -40.0

var director: StoryDirector
var path: WitchPath
var witches: Dictionary = {}
var dance: DanceGame
## Your place in the circle (in the loaded Coven).
var place: DancePlace
var _where := ""
var _timer := 0.0
var _busy := false
var _spiders: Array[NPC] = []
var _in_cave := false


func _ready() -> void:
	dance = DanceGame.new()
	dance.name = "DanceGame"
	add_child(dance)
	EventBus.woke_up.connect(_on_woke_up)


func _beat() -> int:
	return int(GameState.get_flag("beat"))


func _is_witch() -> bool:
	return GameState.player_class == GameState.PlayerClass.WITCH and GameState.get_flag("wc_awake")


## Is everyone (meant to be) up on the hill now?
func gathering() -> bool:
	match _beat():
		HILL_BEAT:
			return not GameState.get_flag("wd_danced") and (_busy or Clock.stage == Clock.Stage.MIDNIGHT)
		COMMUNE_BEAT:
			return not GameState.get_flag("wl_done") and (_busy or Clock.stage == Clock.Stage.MIDNIGHT)
		SEANCE_BEAT, SEANCE_2_BEAT:
			return not GameState.get_flag("ws_done") and (_busy or seance_time())
	return false


static func seance_time() -> bool:
	return Clock.stage >= Clock.Stage.EVENING


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	var c := path.coven()
	if c == null or not _is_witch():
		_where = ""
		return
	for id: String in AT_HOME:
		var w: NPC = witches.get(id) if is_instance_valid(witches.get(id)) else null
		if w == null or w.get_parent() != c:
			w = People.coven_witch(id)
			c.add_child(w)
			witches[id] = w
			_where = ""
	_cave_check(c)
	if _busy or not is_instance_valid(path.morwen):
		return
	var want := "hill" if gathering() else "home"
	# After a gathering they stay on the hill until you've left it.
	if want == "home" and _where == "hill" and director.player.global_position.distance_to(Coven.hill_point(Vector2.ZERO)) < 35.0:
		_your_place(c, false)
		return
	if want != _where:
		_where = want
		_place(c)
	_your_place(c, want == "hill")


## Shows your place while they're waiting for you, and lets you take it (E) when you stand on it.
func _your_place(c: Coven, waiting: bool) -> void:
	if not is_instance_valid(place) or place.get_parent() != c:
		place = DancePlace.new()
		place.name = "YourPlace"
		c.add_child(place)
		place.global_position = Coven.hill_point(Vector2.from_angle(deg_to_rad(YOUR_PLACE)) * RING) + Vector3.UP * 0.05
		place.taken.connect(_start)
	place.visible = waiting
	place.undress = _beat() != COMMUNE_BEAT
	director.player.standing_on = place if waiting and place.stood_on_by(director.player) else null


func _start() -> void:
	if _busy or not gathering() or director.player.get_node("TalkUI").is_talking():
		return
	_hold_player(true)
	match _beat():
		HILL_BEAT: await _ceremony()
		COMMUNE_BEAT: await _commune()
		_: await _seance()
	_hold_player(false)


## On your place, facing the fire, until it's over.
func _hold_player(on: bool) -> void:
	var p: Player = director.player
	if not is_instance_valid(p) or not is_instance_valid(place):
		return
	p.rooted = on
	p.standing_on = null
	place.visible = false
	if on:
		p.global_position = place.global_position + Vector3.UP * 0.05
		p.velocity = Vector3.ZERO
		p.rotation.y = _yaw(p.global_position, Coven.hill_point(Vector2.ZERO))
	else:
		place.put_back_on()


func _place(c: Coven) -> void:
	var hill := _where == "hill"
	for id: String in ROUND_FIRE:
		if id == "morwen" and not hill:
			path._put_morwen("bed")
			path.morwen.dialogue_cue = "coven_idle" if GameState.get_flag("wd_danced") else "idle"
			continue
		var n: NPC = path.morwen if id == "morwen" else witches[id]
		n.idle_clip = "idle"
		if hill:
			var at := Coven.hill_point(Vector2.from_angle(deg_to_rad(ROUND_FIRE[id])) * RING)
			n.place_at(at, _yaw(at, Coven.hill_point(Vector2.ZERO)))
		else:
			var at := Coven.house_point(AT_HOME[id])
			n.place_at(at, _yaw(at, Coven.house_point(Vector2(0, 6))))
		n.set_meta("spot", _where)
	c.fire.visible = hill and _beat() in [HILL_BEAT, COMMUNE_BEAT]
	c.candles.visible = hill and _beat() in [SEANCE_BEAT, SEANCE_2_BEAT]
	c.shadow.visible = false


func _yaw(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


func _dancing(on: bool) -> void:
	for n: Variant in witches.values() + [path.morwen]:
		if is_instance_valid(n):
			n.idle_clip = "flirt" if on else "idle"


# --- Dancing Hill ------------------------------------------------------------------------------------

## Beat 16: the introduction, the dance, and the Lord's shadow on the stone.
func _ceremony() -> void:
	_busy = true
	var d := director
	var c := path.coven()
	await d._talk(path.morwen, "hill_intro")
	_dancing(true)
	await dance.play(12, 7)
	c.shadow.visible = true
	_dancing(false)
	await d._wait(0.6)
	await d._talk(path.morwen, "hill_lord")
	c.shadow.visible = false
	await d._talk(path.morwen, "hill_done")
	GameState.set_flag("witch_full")
	Training.give_joining_gift()
	give_clothes()
	d.player.get_node("HUD").notify("You are now a Witch")
	GameState.set_flag("wd_danced")
	_dancing(true)  # they dance on
	_busy = false


## Beat 18: candles, offerings, a shorter dance, no Lord.
func _seance() -> void:
	_busy = true
	var d := director
	await d._talk(witches.esmerelda, "seance" if _beat() == SEANCE_BEAT else "seance_again")
	_dancing(true)
	await dance.play(8, 5)
	_dancing(false)
	await d._talk(witches.esmerelda, "seance_done")
	GameState.set_flag("ws_done")
	_busy = false


func _on_woke_up() -> void:
	if _beat() == HILL_BEAT and GameState.get_flag("wd_danced"):
		GameState.set_flag("wd_slept")
	elif _beat() in [SEANCE_BEAT, SEANCE_2_BEAT] and GameState.get_flag("ws_done"):
		GameState.set_flag("ws_slept")


# --- Beats -------------------------------------------------------------------------------------------

func run_beat(b: int) -> void:
	match b:
		HILL_BEAT: await _beat_hill()
		FRENZY_BEAT: await _beat_frenzy()
		SEANCE_BEAT, SEANCE_2_BEAT: await _beat_seance()
		SUMMON_BEAT: await _beat_summon()
		CORRUPT_BEAT: await _beat_corrupt()
		COMMUNE_BEAT: await _beat_commune()
		_:
			director._clear_track()
			director._objective("The End", "The Witch path is done")


func _bed_objective() -> void:
	director._objective("Go to bed", "The Coven")
	director._track_point(Coven.house_point(Vector2(8.2, -3.5)))


func _beat_hill() -> void:
	var d := director
	if not await d._until(func() -> bool:
			if GameState.get_flag("wd_slept"):
				return not Sleeping.is_sleeping()
			if GameState.get_flag("wd_danced"):
				_bed_objective()
			else:
				d._objective("Dancing Hill at midnight", "Take the free place" if Clock.stage == Clock.Stage.MIDNIGHT else "Midnight")
				d._track_point(Coven.hill_point(Vector2.from_angle(deg_to_rad(YOUR_PLACE)) * RING))
			return false):
		return
	d._next_beat()


func _beat_seance() -> void:
	var d := director
	if not await d._until(func() -> bool:
			if GameState.get_flag("ws_slept"):
				return not Sleeping.is_sleeping()
			if GameState.get_flag("ws_done"):
				_bed_objective()
			else:
				d._objective("Séance at Dancing Hill", "Take the free place" if seance_time() else "This evening")
				d._track_point(Coven.hill_point(Vector2.from_angle(deg_to_rad(YOUR_PLACE)) * RING))
			return false):
		return
	for f: String in ["ws_done", "ws_slept"]:
		GameState.flags.erase(f)  # the next séance starts fresh
	d._next_beat()


## Beat 17: the blade, a kill to charge it, Frenzy on someone, and back to Esmerelda.
func _beat_frenzy() -> void:
	var d := director
	Training.open("esmerelda")
	var on_charged := func(_v: NPC) -> void: GameState.set_flag("wf_charged")
	var on_frenzied := func(_n: NPC) -> void: GameState.set_flag("wf_cast")
	d.player.combat.blade_charged.connect(on_charged)
	d.player.combat.spells.frenzied.connect(on_frenzied)
	var ok := await d._until(func() -> bool:
			if GameState.get_flag("wf_done"):
				return true
			if not GameState.get_flag("wf_lesson"):
				d._objective("Talk to Esmerelda", "The Coven")
				_meet_esmerelda("frenzy_lesson")
				return false
			_give_blade()
			if GameState.get_flag("wf_cast"):
				d._objective("Return to Esmerelda", "The Coven")
				_meet_esmerelda("frenzy_done")
				return false
			_set_cue("frenzy_wait")
			if GameState.get_flag("blade_charged"):
				d._objective("Cast Frenzy on someone", _hint("frenzy", "Left click"))
			else:
				d._objective("Kill someone with the blade", _hint("blade", "Left click"))
			_track_victim()
			return false)
	if is_instance_valid(d.player):
		d.player.combat.blade_charged.disconnect(on_charged)
		d.player.combat.spells.frenzied.disconnect(on_frenzied)
	if not ok:
		return
	_set_cue("start")
	Training.complete("esmerelda", "frenzy")
	await d._step_pause()
	d._next_beat()


func _set_cue(cue: String) -> void:
	if is_instance_valid(witches.get("esmerelda")):
		witches.esmerelda.dialogue_cue = cue


## Points the way to her, and she says it when you talk to her.
func _meet_esmerelda(cue: String) -> void:
	var e: NPC = witches.get("esmerelda") if is_instance_valid(witches.get("esmerelda")) else null
	if e == null or _where != "home":
		director._track_point(Coven.house_point(AT_HOME.esmerelda))
		return
	e.dialogue_cue = cue
	director._track(e, "done" if cue.ends_with("_done") else "new")
	director._talk_when_asked(e, cue)


func _give_blade() -> void:
	var combat: PlayerCombat = director.player.combat
	if not Inventory.has("sacrificial_blade"):
		Inventory.add("sacrificial_blade")
		combat.learned("blade")
		director.player.get_node("HUD").notify("Got Sacrificial Blade")
	if not GameState.get_flag("spell_frenzy"):
		GameState.set_flag("spell_frenzy")
		combat.learned("frenzy")


func _hint(weapon: String, how: String) -> String:
	return director.wizard_path._hint(weapon, how)


## The nearest person the blade and Frenzy work on; else Smalltowne, where there are plenty.
func _track_victim() -> void:
	var best: NPC = null
	var best_d := 60.0
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		var dist := n.global_position.distance_to(director.player.global_position)
		if dist < best_d and not n.is_down() and n.can_be_sacrificed():
			best = n
			best_d = dist
	if best:
		director._track(best)
	else:
		director._track_point(StoryDirector.TOWN_EDGE)


# --- Phase 29 ----------------------------------------------------------------------------------------

## The Coven's clothes: a Witch can only wear corrupted gear.
static func give_clothes() -> void:
	for id: String in ["coven_robe", "coven_skirt", "coven_boots"]:
		if not Inventory.has(id) and not id in Equipment.slots.values():
			Inventory.add(id)
			Equipment.equip(id)


## The cave fills with spiders when you go in, and empties when you leave.
func _cave_check(c: Coven) -> void:
	var inside := Coven.in_cave(director.player.global_position)
	if inside == _in_cave:
		return
	_in_cave = inside
	for s: Variant in _spiders:
		if is_instance_valid(s):
			s.queue_free()
	_spiders.clear()
	if not inside:
		return
	for at: Vector2 in SPIDER_SPOTS:
		_spider(c, "spider", at)
	if not GameState.get_flag("brood_dead"):
		_spider(c, "broodmother", BROOD_SPOT)


func _spider(c: Coven, kind: String, at: Vector2) -> void:
	var s := People.spider(kind)
	s.sight = 9.0 if kind == "spider" else 13.0
	c.add_child(s)
	s.place_at(Coven.cave_point(at), _yaw(Coven.cave_point(at), Coven.cave_point(Vector2(0, -15))))
	s.defeated.connect(_drop.bind(c))
	_spiders.append(s)


func _drop(s: NPC, c: Coven) -> void:
	var brood := s.creature == "broodmother"
	var p := Pickup.make("broodmother_veil", Color(0.6, 0.1, 0.3), Vector3(0.5, 0.3, 0.5)) if brood else Pickup.make("spider_fang", Color(0.9, 0.87, 0.75), Vector3(0.12, 0.3, 0.12))
	if brood:
		p.flag = "brood_dead"
	c.add_child(p)
	p.global_position = s.global_position + Vector3(0.8, 0.1, 0)


## Beat 19: five fangs from the cave, then Summon Spider.
func _beat_summon() -> void:
	var d := director
	var on_summoned := func(_s: NPC) -> void: GameState.set_flag("wm_cast")
	d.player.combat.spells.summoned.connect(on_summoned)
	var ok := await d._until(func() -> bool:
			if not GameState.get_flag("wm_lesson"):
				d._objective("Talk to Esmerelda", "The Coven")
				_meet_esmerelda("summon_lesson")
			elif not GameState.get_flag("wm_done"):
				if Inventory.count("spider_fang") >= FANGS:
					d._objective("Return to Esmerelda", "The Coven")
					if _in_cave:
						d._track_point(Coven.cave_point(Vector2(0, -13.4)))
					else:
						_meet_esmerelda("summon_done")
				else:
					_set_cue("summon_wait")
					d._objective("Get spider fangs", "%d/%d" % [Inventory.count("spider_fang"), FANGS])
					_track_fangs()
			elif not GameState.get_flag("spell_summon"):
				Inventory.remove("spider_fang", FANGS)
				_learn("spell_summon", "summon")
			elif not GameState.get_flag("wm_cast"):
				d._objective("Summon a spider", _hint("summon", "Left click"))
				d._track_point(Coven.house_point(AT_HOME.esmerelda))
			else:
				return true
			return false)
	if is_instance_valid(d.player):
		d.player.combat.spells.summoned.disconnect(on_summoned)
	if not ok:
		return
	_set_cue("start")
	Training.complete("esmerelda", "summoning")
	await d._step_pause()
	d._next_beat()


func _learn(flag: String, weapon: String) -> void:
	GameState.set_flag(flag)
	director.player.combat.learned(weapon)
	director.player.get_node("HUD").notify("Learned %s" % PlayerCombat.WEAPON_NAMES[weapon])


## The cave's mouth; inside, the nearest fang on the floor or spider.
func _track_fangs() -> void:
	if not _in_cave:
		director._track_point(Coven.cave_mouth())
		return
	var best: Node3D = null
	var best_d := INF
	for n: Variant in _spiders + path.coven().get_children().filter(func(k: Node) -> bool: return k is Pickup):
		if not is_instance_valid(n) or (n is NPC and ((n as NPC).is_down() or (n as NPC).creature == "broodmother")):
			continue
		var dist: float = n.global_position.distance_to(director.player.global_position)
		if dist < best_d:
			best = n
			best_d = dist
	if best:
		director._track(best)
	else:
		director._track_point(Coven.cave_point(Vector2(0, -13.4)))  # out, and back in for more


## Beat 21: a corrupted blade, someone's true form, and back to Esmerelda.
func _beat_corrupt() -> void:
	var d := director
	var on_corrupted := func(_v: NPC) -> void: GameState.set_flag("wr_used")
	d.player.combat.corrupted.connect(on_corrupted)
	var ok := await d._until(func() -> bool:
			if GameState.get_flag("wr_done"):
				return true
			if not GameState.get_flag("wr_lesson"):
				d._objective("Talk to Esmerelda", "The Coven")
				_meet_esmerelda("corrupt_lesson")
				return false
			GameState.set_flag("spell_corruption")
			if GameState.get_flag("wr_used"):
				d._objective("Return to Esmerelda", "The Coven")
				_meet_esmerelda("corrupt_done")
				return false
			_set_cue("corrupt_wait")
			var raving := _frenzied()
			if GameState.get_flag("blade_corrupted"):
				d._objective("Stab someone with the corrupted blade", _hint("blade", "Left click"))
			elif raving:
				d._objective("Kill them with the blade", _hint("blade", "While they're frenzied"))
				d._track(raving)
				return false
			elif GameState.get_flag("blade_charged"):
				d._objective("Cast Frenzy on someone", _hint("frenzy", "Left click"))
			else:
				d._objective("Kill someone with the blade", _hint("blade", "Left click"))
			_track_victim()
			return false)
	if is_instance_valid(d.player):
		d.player.combat.corrupted.disconnect(on_corrupted)
	if not ok:
		return
	_set_cue("start")
	Training.complete("esmerelda", "corruption")
	await d._step_pause()
	d._next_beat()


func _frenzied() -> NPC:
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		if n.frenzied_blood and n.state != NPC.State.DEAD:
			return n
	return null


## Beat 22: the Lord's shadow again, and what he wants.
func _beat_commune() -> void:
	var d := director
	if not await d._until(func() -> bool:
			if GameState.get_flag("wl_done"):
				return not _busy
			d._objective("The altar on Dancing Hill at midnight", "Take the free place" if Clock.stage == Clock.Stage.MIDNIGHT else "Midnight")
			d._track_point(Coven.hill_point(Vector2.from_angle(deg_to_rad(YOUR_PLACE)) * RING))
			return false):
		return
	d._next_beat()


func _commune() -> void:
	_busy = true
	var c := path.coven()
	c.shadow.visible = true
	await director._wait(0.5)
	await director._talk(path.morwen, "commune")
	c.shadow.visible = false
	GameState.set_flag("wl_done")
	_busy = false
