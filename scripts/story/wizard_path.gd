class_name WizardPath
extends Node
## The Wizard's path (Phase 26, GDD §14.2): beat 14 joins you up at the Wizard Guild (Archibald at
## the door, Skeenus and Roberto in the Sanctum, the Mana lesson), beat 15 is his other four lessons,
## one a day, in the Sanctum's spell range. All five: rank Wizard, and beat 16 is the end.
## A child of the StoryDirector, which runs these beats for Wizards and lends its helpers.

## Spots in the Guild's building space ([position, facing]): "sanctum" ones are on the upper floor.
## Facing PI looks towards the door side.
const SPOTS := {
	"arch_door": [Vector3(3.5, 0, 19.0), PI, false],
	"arch_range": [Vector3(-3.5, 0, -6.0), PI * 0.5, true],
}
## The lesson props on the range (Sanctum floor, building space).
const BOOK_FROM := Vector3(-6.0, 0.9, -12.5)
const BOOK_TO := Vector3(-9.5, 0.9, -12.5)
const APPLE_AT := Vector3(-8.0, 0.2, -7.0)
## Conjuration: hold the Fire Stream on the dummy this many fire ticks (0.2 s each).
const FLAME_TICKS := 10
## Each lesson's spell: lesson -> [flag, weapon].
const LESSON_SPELLS := {
	"teleportation": ["spell_teleport", "teleport"],
	"divination": ["spell_divination", "divination"],
	"conjuration": ["spell_flames", "flames"],
	"transfiguration": ["spell_transfigure", "transfigure"],
}
const LESSON_NAMES := {"mana": "Mana", "teleportation": "Teleportation", "divination": "Divination",
	"conjuration": "Conjuration", "transfiguration": "Transfiguration"}

var director: StoryDirector
## The dusty book and the apple (made for their lessons).
var book: StaticBody3D
var apple: Apple
## A lesson is on: Archibald stays put.
var in_lesson := false
var _timer := 0.0


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.5
	if GameState.player_class == GameState.PlayerClass.WIZARD and GameState.get_flag("wg_open"):
		ensure_people()


func guild() -> Node3D:
	return director._city_building("WizardGuild")


## A spot in the Guild as a world position and facing.
func spot(id: String) -> Array:
	var g := guild()
	var s: Array = SPOTS[id]
	var y := City.SANCTUM_FLOOR if s[2] else 0.05
	return [g.to_global(s[0] + Vector3(0, y, 0)), g.global_rotation.y + float(s[1])]


## Archibald at the door (before you've joined) or at the range (after).
func ensure_people() -> void:
	if guild() == null or in_lesson:
		return
	var w := director._city_wizard()
	if w == null:
		return
	var id := "arch_range" if GameState.get_flag("wg_joined") else "arch_door"
	if w.get_meta("spot", "") != id and w.state in [NPC.State.IDLE, NPC.State.WALK_HOME]:
		var s := spot(id)
		w.place_at(s[0], s[1])
		w.set_meta("spot", id)
	var cue := _cue()
	if w.dialogue_cue != cue and not _busy():
		w.dialogue_cue = cue


func _cue() -> String:
	if not GameState.get_flag("wg_joined"):
		return "guild_welcome"
	if not (GameState.get_flag("met_skeenus") and GameState.get_flag("met_roberto")):
		return "guild_go_meet"
	if GameState.get_flag("wg_mana_homework") and not Training.has_done("archibald", "mana"):
		return "mana_wait"
	return "guild_idle"


func sanctum_person(id: String) -> NPC:
	for n: Node in get_tree().get_nodes_in_group("sanctum"):
		if n is NPC and (n as NPC).npc_id == id:
			return n
	return null


func _busy() -> bool:
	return director.player.get_node("TalkUI").is_talking()


# --- Beats ---------------------------------------------------------------------------------------

func run_beat(b: int) -> void:
	match b:
		14: await _beat_joining()
		15: await _beat_apprentice()
		16: _beat_the_end()


## Beat 14: the morning after you text Archibald back, join up at the Wizard Guild, meet the
## apprentices, and the Mana lesson.
func _beat_joining() -> void:
	var d := director
	if int(GameState.get_flag("wg_day", 0)) == 0:
		GameState.set_flag("wg_day", Clock.day + 1)
	if not GameState.get_flag("wg_open"):
		d._objective("Go to the Wizard Guild", "Tomorrow morning")
		d._track_point(City.to_world(City.place("Wizard Guild")))
		if not await d._until(func() -> bool: return Clock.day >= int(GameState.get_flag("wg_day", 0))):
			return
		GameState.set_flag("wg_open")
	if not GameState.get_flag("wg_joined"):
		if not await d._until(func() -> bool:
				if guild() == null or d.wizard == null or not is_instance_valid(d.wizard) or d.wizard.get_parent() != guild().get_parent():
					d._objective("Go to the Wizard Guild", "")
					d._track_point(City.to_world(City.place("Wizard Guild")))
					return false
				d._objective("Talk to Archibald", "")
				d._track(d.wizard)
				if not GameState.get_flag("wg_joined"):
					d._talk_when_close(d.wizard, "guild_welcome", 4.0)
				return GameState.get_flag("wg_joined") and not _busy()):
			return
	_joined()
	if not (GameState.get_flag("met_skeenus") and GameState.get_flag("met_roberto")):
		if not await d._until(func() -> bool:
				if _busy():
					return false
				var met_s: bool = GameState.get_flag("met_skeenus")
				var met_r: bool = GameState.get_flag("met_roberto")
				if met_s and met_r:
					return true
				d._objective("Meet Skeenus and Roberto", "The Sanctum, upstairs")
				var s := sanctum_person("skeenus")
				var r := sanctum_person("roberto")
				if s and r:
					d._track(r if met_s else s)
				elif guild():
					d._track_point(spot("arch_range")[0])
				return false):
			return
	await d._step_pause()
	if not Training.has_done("archibald", "mana"):
		if not await _lesson("mana"):
			return
	d._next_beat()


## Beat 15: Archibald's other four lessons, one a day. All five: Wizard.
func _beat_apprentice() -> void:
	var d := director
	_joined()
	while not Training.mentor_finished("archibald"):
		if not Training.lesson_ready("archibald"):
			d._objective("Archibald's lessons", "%d/5, next one tomorrow" % Training.lessons_done("archibald"))
			d._clear_track()
			if not await d._until(func() -> bool: return Training.lesson_ready("archibald")):
				return
			continue
		if not await _lesson(Training.next_lesson("archibald")):
			return
	d._next_beat()


## Beat 16: the end of the Wizard's path (for now). The world stays open.
func _beat_the_end() -> void:
	var d := director
	d._clear_track()
	d._objective("The End", "The Wizard path is done")


## The joining gift and Archibald's lessons, once you've joined (safe to call again).
func _joined() -> void:
	Training.open("archibald")
	var hat := Training.give_joining_gift()
	if hat != "":
		director.player.get_node("HUD").notify("Got %s" % Database.get_item(hat).display_name)


# --- A lesson ------------------------------------------------------------------------------------

## To Archibald at the range: he explains, you practise, he says well done. False if the scene went.
func _lesson(kind: String) -> bool:
	var d := director
	if not await _to_archibald("Lesson: %s" % LESSON_NAMES[kind]):
		return false
	in_lesson = true
	await d._talk(d.wizard, "lesson_" + kind)
	var ok := true
	match kind:
		"mana": ok = await _practise_mana()
		"teleportation": ok = await _practise_teleport()
		"divination": ok = await _practise_divination()
		"conjuration": ok = await _practise_conjuration()
		"transfiguration": ok = await _practise_transfiguration()
	in_lesson = false
	if not ok:
		return false
	await d._step_pause()
	in_lesson = true
	await d._talk(d.wizard, "done_" + kind)
	Training.complete("archibald", kind)
	if WizardQuests.NAMES.has(kind):
		d.player.get_node("HUD").notify("Side quest: %s" % WizardQuests.NAMES[kind])
	in_lesson = false
	return true


## Up to Archibald at the range. False if the scene went away.
func _to_archibald(title: String) -> bool:
	var d := director
	return await d._until(func() -> bool:
		if guild() == null or d._city_wizard() == null:
			d._objective(title, "The Wizard Guild")
			d._track_point(City.to_world(City.place("Wizard Guild")))
			return false
		ensure_people()
		d._objective(title, "The Sanctum, upstairs")
		d._track(d.wizard)
		return d.player.global_position.distance_to(d.wizard.global_position) < 4.0 and not _busy() \
			and d.player.car == null)


## Learns a lesson's spell: into the spell book (and the cycle, if there's room).
func learn(kind: String) -> void:
	var s: Array = LESSON_SPELLS[kind]
	if GameState.get_flag(s[0]):
		return
	GameState.set_flag(s[0])
	var combat: PlayerCombat = director.player.combat
	combat.learned(s[1])
	director.player.get_node("HUD").notify("Learned %s" % PlayerCombat.WEAPON_NAMES[s[1]])


## The tracker's hint while practising: the spell has to be in your Q cycle first.
func _hint(weapon: String, how: String) -> String:
	var combat: PlayerCombat = director.player.combat
	if not weapon in combat.cycle():
		return "B: put %s in your cycle" % PlayerCombat.WEAPON_NAMES[weapon]
	if combat.weapon != weapon:
		return "Q: switch to %s" % PlayerCombat.WEAPON_NAMES[weapon]
	return how


## Mana: flirt with any girl (it has to work), then back to Archibald.
func _practise_mana() -> bool:
	var d := director
	GameState.set_flag("wg_mana_homework")
	var flirted := [GameState.get_flag("wg_flirted")]
	var on_flirt := func(_id: String) -> void:
		flirted[0] = true
		GameState.set_flag("wg_flirted")
	Relationships.flirt_worked.connect(on_flirt)
	in_lesson = false
	var ok := await d._until(func() -> bool:
		d._objective("Flirt with a girl", "Any girl. It has to work.")
		d._clear_track()
		return flirted[0])
	Relationships.flirt_worked.disconnect(on_flirt)
	if not ok:
		return false
	await d._step_pause()
	return await _to_archibald("Back to Archibald")


## New spells live in the spell book: open it once.
func _open_the_book() -> bool:
	var d := director
	GameState.set_flag("book_opened", false)  # also if you found it yourself earlier
	return await d._until(func() -> bool:
		d._objective("Open your spell book", "Press B. Known spells go in your Q cycle, 4 at most.")
		d._clear_track()
		return GameState.get_flag("book_opened"))


## Teleportation: Archibald poofs the book across, then you tag it and send it somewhere.
func _practise_teleport() -> bool:
	var d := director
	var g := guild()
	if g == null:
		return false
	_make_book(g)
	await d._wait(0.6)
	var spells: WizardSpells = d.player.combat.spells
	if is_instance_valid(book):
		book.global_position = g.to_global(BOOK_TO + Vector3(0, City.SANCTUM_FLOOR, 0))
		spells._poof(book.global_position)
	await d._wait(0.6)
	await d._talk(d.wizard, "teleport_try")
	learn("teleportation")
	if not await _open_the_book():
		return false
	var done := [false]
	var on_tp := func(thing: Node3D) -> void:
		if thing == book:
			done[0] = true
	spells.teleported.connect(on_tp)
	var ok := await d._until(func() -> bool:
		d._objective("Teleport the book", _hint("teleport", "Blue shot on the book, red shot where it goes"))
		if is_instance_valid(book):
			d._track(book)
		return done[0] or guild() == null)
	spells.teleported.disconnect(on_tp)
	return ok and done[0]


func _make_book(g: Node3D) -> void:
	if is_instance_valid(book):
		book.queue_free()
	book = StaticBody3D.new()
	book.name = "DustyBook"
	book.add_to_group("teleportable")
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 0.25, 0.8)
	col.shape = shape
	book.add_child(col)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.45, 0.12, 0.6)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.25, 0.15)
	mesh.material_override = mat
	book.add_child(mesh)
	g.add_child(book)
	book.position = BOOK_FROM + Vector3(0, City.SANCTUM_FLOOR, 0)


## Divination: peer into Archibald's mind.
func _practise_divination() -> bool:
	var d := director
	learn("divination")
	var spells: WizardSpells = d.player.combat.spells
	var done := [false]
	var on_div := func(who: Node) -> void:
		if who == d.wizard:
			done[0] = true
	spells.divined.connect(on_div)
	var ok := await d._until(func() -> bool:
		d._objective("Read Archibald's mind", _hint("divination", "Hold left click on Archibald"))
		if is_instance_valid(d.wizard):
			d._track(d.wizard, "")
		return done[0] or guild() == null)
	spells.divined.disconnect(on_div)
	return ok and done[0]


## Conjuration: hold the Fire Stream on the dummy.
func _practise_conjuration() -> bool:
	var d := director
	learn("conjuration")
	var spells: WizardSpells = d.player.combat.spells
	var ticks := [0]
	var on_flame := func(target: Node) -> void:
		if target.name == "SanctumDummy":
			ticks[0] += 1
	spells.flamed.connect(on_flame)
	var ok := await d._until(func() -> bool:
		d._objective("Fire Stream on the dummy", _hint("flames", "Hold left click"))
		var dummy := guild().get_node_or_null("SanctumDummy") as Node3D if guild() else null
		if dummy:
			d._track(dummy)
		return ticks[0] >= FLAME_TICKS or guild() == null)
	spells.flamed.disconnect(on_flame)
	return ok and ticks[0] >= FLAME_TICKS


## Transfiguration: the apple on the floor becomes a chicken.
func _practise_transfiguration() -> bool:
	var d := director
	learn("transfiguration")
	var g := guild()
	if g == null:
		return false
	if not is_instance_valid(apple):
		apple = Apple.new()
		apple.name = "LessonApple"
		g.add_child(apple)
		apple.position = APPLE_AT + Vector3(0, City.SANCTUM_FLOOR, 0)
	var spells: WizardSpells = d.player.combat.spells
	var done := [false]
	var on_tf := func(_c: Node3D) -> void:
		done[0] = true
	spells.transfigured.connect(on_tf)
	var ok := await d._until(func() -> bool:
		d._objective("Turn the apple into a chicken", _hint("transfigure", "Transfigure, aimed at the apple"))
		if is_instance_valid(apple):
			d._track(apple)
		return done[0] or guild() == null)
	spells.transfigured.disconnect(on_tf)
	return ok and done[0]
