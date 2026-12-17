class_name WizardQuests
extends Node
## The Wizard's side quests, each given by one of Archibald's lessons (2026-12-15):
## - Teleportation -> the Tower of Bazel: climb it, take the scroll. Teaches Blink.
## - Divination -> Nedward the Foul: read three people's minds for him. Teaches See Through.
## - Conjuration -> the Thunder Monks: ring three gongs in time. Teaches Lightning.
## Blue markers and one tracker line each. A child of the StoryDirector.

const MINDS := 3
const GONG_TIME := 15.0
const NAMES := {"teleportation": "The Tower of Bazel", "divination": "Nedward the Foul", "conjuration": "The Thunder Monks"}

var director: StoryDirector
var scroll: QuestProp
var nedward: NPC
var abbot: NPC
var gongs: Array[QuestProp] = []
## Seconds left to ring the rest, and which have rung.
var gong_time := 0.0
var rung: Array = []
var _timer := 0.0
var _divining := false


static func given(lesson: String) -> bool:
	return GameState.player_class == GameState.PlayerClass.WIZARD and Training.has_done("archibald", lesson)


static func tower_active() -> bool:
	return given("teleportation") and not GameState.get_flag("sq_tower_done")


static func nedward_active() -> bool:
	return given("divination") and not GameState.get_flag("sq_ned_done")


static func monks_active() -> bool:
	return given("conjuration") and not GameState.get_flag("sq_monks_done")


static func minds() -> Array:
	return GameState.get_flag("sq_ned_minds", [])


## Where things are, in the world.
static func scroll_at() -> Vector3:
	return RoadRegion.spot_frame(RoadRegion.tower_s(), RoadRegion.TOWER_U) * Vector3(0, RoadRegion.tower_top() + 1.05, 0)


static func monks_frame() -> Transform3D:
	return RoadRegion.spot_frame(RoadRegion.monks_s(), RoadRegion.MONKS_U)


static func abbot_at() -> Vector3:
	return monks_frame() * Vector3(-5, 0.15, 0)


static func nedward_at() -> Vector3:
	return RoadRegion.spot_frame(RoadRegion.nedward_s(), RoadRegion.NEDWARD_U) * Vector3(-1.5, 0.1, 0)


func _physics_process(delta: float) -> void:
	if gong_time > 0.0:
		gong_time -= delta
		if gong_time <= 0.0:
			_gongs_failed()
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.4
	if not _divining and director.player and director.player.get("combat"):
		_divining = true
		director.player.combat.spells.divined.connect(_on_divined)
		EventBus.dialogue_ended.connect(_on_talked)
	_people()
	_track()


func _region(s: float) -> Node3D:
	for r: Node in director.get_tree().get_nodes_in_group("region_streamer"):
		for reg: Variant in r.regions.values():
			if is_instance_valid(reg) and reg.ready_to_use and s >= reg.s_from and s < reg.s_to:
				return reg
	return null


## Puts the scroll, Nedward and the Monks in their regions while those are loaded.
func _people() -> void:
	var r := _region(RoadRegion.tower_s())
	if r and tower_active() and not is_instance_valid(scroll):
		scroll = QuestProp.make("Take the scroll", Vector3(0.5, 0.18, 0.18), Color(0.95, 0.88, 0.65))
		scroll.used.connect(_take_scroll)
		r.add_child(scroll)
		scroll.global_position = scroll_at()
	r = _region(RoadRegion.nedward_s())
	if r and not is_instance_valid(nedward):
		nedward = People.nedward()
		r.add_child(nedward)
		_face_road(nedward, nedward_at(), RoadRegion.nedward_s())
	if is_instance_valid(nedward):
		nedward.dialogue_cue = _nedward_cue()
	r = _region(RoadRegion.monks_s())
	if r and not is_instance_valid(abbot):
		abbot = People.thunder_monk("abbot", "Abbot Boom")
		r.add_child(abbot)
		_face_road(abbot, abbot_at(), RoadRegion.monks_s())
		for i in 2:
			var m := People.thunder_monk("monk_%d" % i, "Thunder Monk")
			m.dialogue = null
			r.add_child(m)
			_face_road(m, monks_frame() * Vector3(-7, 0.15, -2.5 + i * 5.0), RoadRegion.monks_s())
		gongs.clear()
		for i in RoadRegion.GONGS.size():
			var g := QuestProp.make("Ring", Vector3(0.2, 1.5, 1.5), Color(0.85, 0.65, 0.2))
			g.used.connect(_ring.bind(i))
			r.add_child(g)
			g.global_position = monks_frame() * (RoadRegion.GONGS[i] + Vector3(0, 1.2, 0))
			g.global_rotation.y = monks_frame().basis.get_euler().y
			gongs.append(g)
	if is_instance_valid(abbot):
		abbot.dialogue_cue = _abbot_cue()


func _face_road(n: NPC, at: Vector3, s: float) -> void:
	var d := RoadPath.centre(s) - at
	n.place_at(at, atan2(-d.x, -d.z))


func _nedward_cue() -> String:
	if GameState.get_flag("sq_ned_done"):
		return "after"
	if not given("divination"):
		return "stranger"
	if not GameState.get_flag("sq_ned_met"):
		return "start"
	return "done" if minds().size() >= MINDS else "waiting"


func _abbot_cue() -> String:
	if GameState.get_flag("sq_monks_done"):
		return "after"
	if not given("conjuration"):
		return "stranger"
	return "waiting" if GameState.get_flag("sq_monks_met") else "start"


# --- Progress ------------------------------------------------------------------------------------

func _take_scroll() -> void:
	if not tower_active():
		return
	GameState.set_flag("sq_tower_done")
	scroll.queue_free()
	_learn("spell_blink", "blink")


func _on_divined(who: Node) -> void:
	if not nedward_active() or not GameState.get_flag("sq_ned_met") or not who is NPC or who == nedward:
		return
	var list: Array = minds().duplicate()
	var id := (who as NPC).npc_id
	if id in list or list.size() >= MINDS:
		return
	list.append(id)
	GameState.set_flag("sq_ned_minds", list)


func _on_talked(npc_id: String) -> void:
	match npc_id:
		"nedward":
			if GameState.get_flag("sq_ned_done") and not GameState.get_flag("spell_see_through"):
				GameState.set_flag("spell_see_through")
				_hud().notify("Divination now works through walls")


func _ring(i: int) -> void:
	_chime(i)
	if not monks_active() or not GameState.get_flag("sq_monks_met") or i in rung:
		return
	if rung.is_empty():
		gong_time = GONG_TIME
	rung.append(i)
	if rung.size() < RoadRegion.GONGS.size():
		return
	gong_time = 0.0
	rung.clear()
	GameState.set_flag("sq_monks_done")
	_learn("spell_lightning", "lightning")
	if is_instance_valid(abbot):
		director.player.get_node("TalkUI").show_bubble(abbot, "BOOM! You have the thunder now!", 60.0)


func _gongs_failed() -> void:
	gong_time = 0.0
	rung.clear()
	_hud().notify("Too slow")


## The gong swings.
func _chime(i: int) -> void:
	var m := gongs[i].get_child(0) as Node3D
	var t := m.create_tween()
	for a: float in [0.35, -0.25, 0.12, 0.0]:
		t.tween_property(m, "rotation:z", a, 0.12)


func _learn(flag: String, weapon: String) -> void:
	GameState.set_flag(flag)
	director.player.combat.learned(weapon)
	_hud().notify("Learned %s" % PlayerCombat.WEAPON_NAMES[weapon])


func _hud() -> Node:
	return director.player.get_node("HUD")


# --- The tracker -----------------------------------------------------------------------------------

func _track() -> void:
	if GameState.player_class == GameState.PlayerClass.WITCH:
		return  # hers are in LoverboyQuest
	_report("tower", tower_active(), "The Tower of Bazel: take the scroll at the top", [scroll_at()])
	var n := minds().size()
	if not GameState.get_flag("sq_ned_met"):
		_report("nedward", nedward_active(), "Nedward the Foul: talk to him", [nedward_at()])
	elif n < MINDS:
		_report("nedward", nedward_active(), "Nedward the Foul: read minds, %d/%d" % [n, MINDS], [])
	else:
		_report("nedward", nedward_active(), "Nedward the Foul: go back to him", [nedward_at()])
	if not GameState.get_flag("sq_monks_met"):
		_report("monks", monks_active(), "The Thunder Monks: talk to the Abbot", [abbot_at()])
	elif gong_time > 0.0:
		var left := range(RoadRegion.GONGS.size()).filter(func(i: int) -> bool: return not i in rung)
		_report("monks", monks_active(), "The Thunder Monks: gongs %d/3, %d s" % [rung.size(), ceili(gong_time)],
			left.map(func(i: int) -> Vector3: return monks_frame() * RoadRegion.GONGS[i]), true)
	else:
		_report("monks", monks_active(), "The Thunder Monks: ring 3 gongs in %d s" % int(GONG_TIME), [abbot_at()])


func _report(id: String, on: bool, line: String, at: Array, urgent: bool = false) -> void:
	var lines: Array[String] = []
	var spots: Array[Vector3] = []
	if on:
		lines.append(line)
		spots.assign(at)
	QuestManager.set_quest(id, lines, spots, urgent)


## Who has an icon above their head: NPC -> "new" or "done" (QuestIcons).
func icons() -> Dictionary:
	var out := {}
	for n: Variant in [nedward, abbot]:
		if is_instance_valid(n) and (n as NPC).dialogue_cue in ["start", "done"]:
			out[n] = "new" if (n as NPC).dialogue_cue == "start" else "done"
	return out
