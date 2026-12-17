class_name LoverboyQuest
extends Node
## The Loverboy quest (GDD §26): Sable sends a Witch to the Gentleman's Club, Mind Control, two women
## for Loverboy, the check-up the next night, the fight, and the club becomes the Witch Club (City
## dresses it, see City.dress_witch_club). Blue marker and one tracker line. A child of the StoryDirector.

const WOMEN := 2
const NAMES := ["Daisy", "Fern"]
## Spots in the club (its building space).
const LOVERBOY_AT := Vector2(-11.5, -1.0)
const DANCER_AT := [Vector2(-9.0, -6.0), Vector2(9.0, -6.0)]
const SILVER_MEETING := 10
const SILVER_WOMEN := 5
const WALLET := 100

var director: StoryDirector
var loverboy: NPC
var dancers: Array = []
var wallet: QuestProp
var _timer := 0.0
var _busy := false


func _ready() -> void:
	EventBus.dialogue_ended.connect(_on_talked)


static func available() -> bool:
	return GameState.player_class == GameState.PlayerClass.WITCH and bool(GameState.get_flag("wf_done"))


static func active() -> bool:
	return available() and not GameState.get_flag("lq_done")


## The club is yours.
static func owns_club() -> bool:
	return bool(GameState.get_flag("lq_done"))


static func women_controlled(tree: SceneTree) -> Array:
	return tree.get_nodes_in_group("controlled").filter(func(n: NPC) -> bool: return n.is_woman() and not n.is_down())


func club() -> Node3D:
	return director._city_building("GentlemansClub")


## The next night or later: the show is on.
static func show_is_on() -> bool:
	return bool(GameState.get_flag("lq_delivered")) and Clock.day > int(GameState.get_flag("lq_day", 0))


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or director == null or not is_instance_valid(director.player):
		return
	_timer = 0.25
	_sable()
	if _busy:
		return
	var c := club()
	if c:
		_people(c)
		_watch_fight(c)
	_track()


# --- People ----------------------------------------------------------------------------------------

func _sable() -> void:
	var w: Dictionary = director.witch_path.part2.witches
	if not is_instance_valid(w.get("sable")):
		return
	var cue := "start"
	if available():
		if GameState.get_flag("lq_done"):
			cue = "after"
		else:
			cue = "waiting" if GameState.get_flag("lq_started") else "offer"
	(w.sable as NPC).dialogue_cue = cue


func _people(c: Node3D) -> void:
	if owns_club():
		return
	if not GameState.get_flag("lq_beaten"):
		if not is_instance_valid(loverboy):
			loverboy = People.loverboy()
			c.get_parent().add_child(loverboy)
			loverboy.place_at(_spot(c, LOVERBOY_AT), c.global_rotation.y - PI * 0.5)
		if not GameState.get_flag("lq_fight"):
			loverboy.dialogue_cue = _loverboy_cue()
	if GameState.get_flag("lq_delivered"):
		for i in WOMEN:
			if i < dancers.size() and is_instance_valid(dancers[i]):
				(dancers[i] as NPC).dialogue_cue = _dancer_cue()
				continue
			var d := People.club_recruit(i, NAMES[i], GameState.get_flag("lq_women", []))
			c.get_parent().add_child(d)
			d.place_at(_spot(c, DANCER_AT[i]), c.global_rotation.y + PI)
			d.dialogue_cue = _dancer_cue()
			if i < dancers.size():
				dancers[i] = d
			else:
				dancers.append(d)
	if GameState.get_flag("lq_beaten") and not GameState.get_flag("lq_looted") and not is_instance_valid(wallet):
		wallet = QuestProp.make("Take the wallet", Vector3(0.35, 0.1, 0.25), Color(0.4, 0.2, 0.1))
		wallet.used.connect(_take_wallet)
		c.add_child(wallet)
		wallet.position = Vector3(LOVERBOY_AT.x + 2.0, City.WALK_TOP + 0.1, LOVERBOY_AT.y)


static func _spot(c: Node3D, at: Vector2) -> Vector3:
	return c.to_global(Vector3(at.x, City.WALK_TOP + 0.05, at.y))


func _loverboy_cue() -> String:
	if not available() or not GameState.get_flag("lq_started"):
		return "stranger"
	if not GameState.get_flag("lq_met"):
		return "meet"
	if GameState.get_flag("lq_checked"):
		return "confront"
	if GameState.get_flag("lq_delivered"):
		return "busy" if show_is_on() else "tomorrow"
	return "deliver" if _women_here().size() >= WOMEN else "waiting"


func _dancer_cue() -> String:
	if GameState.get_flag("lq_beaten"):
		return "dancer_free"
	if show_is_on() and not GameState.get_flag("lq_checked"):
		return "dancer_check"
	return "dancer_spell"


## The women under your control who've come along into the club.
func _women_here() -> Array:
	var c := club()
	return women_controlled(get_tree()).filter(func(n: NPC) -> bool: return c != null and n.global_position.distance_to(c.global_position) < 20.0)


# --- Progress --------------------------------------------------------------------------------------

func _on_talked(npc_id: String) -> void:
	if not active():
		return
	match npc_id:
		"sable":
			if GameState.get_flag("lq_started") and not GameState.get_flag("spell_mind_control"):
				GameState.set_flag("spell_mind_control")
				director.player.combat.learned("mind_control")
				_hud().notify("Learned Mind Control")
		"loverboy":
			if GameState.get_flag("lq_met") and not GameState.get_flag("lq_paid_meeting"):
				GameState.set_flag("lq_paid_meeting")
				_pay(SILVER_MEETING)
			if GameState.get_flag("lq_delivered") and not GameState.get_flag("lq_paid_women"):
				GameState.set_flag("lq_paid_women")
				GameState.set_flag("lq_day", Clock.day)
				_hand_over()
				_pay(SILVER_WOMEN)
			if GameState.get_flag("lq_fight"):
				_start_fight()
		"recruit_0", "recruit_1":
			if GameState.get_flag("lq_free"):
				_finish()


func _pay(silver: int) -> void:
	PlayerStats.money += silver
	_hud().notify("+%s" % ModifierText.money(silver))


## The two women stay behind as his dancers (with the looks they came with).
func _hand_over() -> void:
	var looks: Array = []
	for n: NPC in _women_here().slice(0, WOMEN):
		looks.append({"look": var_to_str(n.look), "color": n.body_color.to_html()})
		n.queue_free()
	GameState.set_flag("lq_women", looks)


func _start_fight() -> void:
	var n := loverboy
	n.story_person = false  # your hits land now
	n.team = "hostile"
	n.aggressive = true
	n.can_die = false
	n.stay_down_when_beaten = true
	n.target = director.player
	n.add_to_group("fighters")


func _watch_fight(c: Node3D) -> void:
	if not GameState.get_flag("lq_fight") or not is_instance_valid(loverboy):
		return
	if loverboy.is_down():
		GameState.flags.erase("lq_fight")
		GameState.set_flag("lq_beaten")
		director._bark(loverboy, "My glasses... I can see... everything...")
		return
	# You went down, left, or loaded a save: he's leaning again, and you can have another go.
	if director.player.is_dead or loverboy.team != "hostile" or director.player.global_position.distance_to(c.global_position) > 45.0:
		GameState.flags.erase("lq_fight")
		loverboy.queue_free()
		loverboy = null


func _take_wallet() -> void:
	if GameState.get_flag("lq_looted"):
		return
	GameState.set_flag("lq_looted")
	wallet.queue_free()
	_pay(WALLET)
	Inventory.add("blacked_out_shades")
	_hud().notify("Got Blacked Out Shades")


## The club is yours: a fade, and it's the Witch Club.
func _finish() -> void:
	if _busy:
		return
	_busy = true
	var hud := _hud()
	if not GameState.get_flag("lq_looted"):
		_take_wallet()
	await hud.fade_out(0.8)
	GameState.set_flag("lq_done")
	for d: Variant in dancers + [loverboy]:
		if is_instance_valid(d):
			d.queue_free()
	dancers.clear()
	loverboy = null
	if club():
		(club().get_parent() as City).dress_witch_club()
	QuestManager.set_quest("loverboy", [] as Array[String], [] as Array[Vector3])
	await hud.fade_in(0.8)
	hud.notify("The Witch Club is yours")
	_busy = false


func _hud() -> Node:
	return director.player.get_node("HUD")


# --- The tracker -----------------------------------------------------------------------------------

func _track() -> void:
	if GameState.player_class != GameState.PlayerClass.WITCH:
		return
	var lines: Array[String] = []
	var at: Array[Vector3] = []
	if active():
		var line := ""
		var to := City.to_world(City.place("Gentleman's Club"))
		var c := club()
		var open := OpeningHours.is_open("gentlemans_club")
		if c:
			to = _spot(c, LOVERBOY_AT)
		if not GameState.get_flag("lq_started"):
			line = "talk to Sable"
			to = Coven.house_point(WitchCoven.AT_HOME.sable)
		elif GameState.get_flag("lq_beaten"):
			if not GameState.get_flag("lq_looted"):
				line = "take the wallet"
				if c:
					to = _spot(c, LOVERBOY_AT + Vector2(2, 0))
			else:
				line = "talk to Daisy"
				if c:
					to = _spot(c, DANCER_AT[0])
		elif GameState.get_flag("lq_met") and not GameState.get_flag("lq_delivered"):
			var have := women_controlled(get_tree()).size()
			if have < WOMEN:
				line = "mind control 2 women, %d/%d" % [have, WOMEN]
				var w := _nearest_woman()
				if w:
					to = w.global_position
			else:
				line = "bring them to him" if open else "bring them to him at night"
		elif GameState.get_flag("lq_checked"):
			line = "beat him" if GameState.get_flag("lq_fight") else "talk to him"
		elif GameState.get_flag("lq_delivered"):
			line = "talk to the dancers" if show_is_on() and open else "go back tomorrow night" if not show_is_on() else "go back at night"
			if c and show_is_on():
				to = _spot(c, DANCER_AT[0])
		else:
			line = "meet him" if open else "meet him at night"
		lines.append("Loverboy: " + line)
		at.append(to)
	QuestManager.set_quest("loverboy", lines, at, bool(GameState.get_flag("lq_fight")))


func _nearest_woman() -> NPC:
	var best: NPC = null
	var best_d := 80.0
	for n: NPC in get_tree().get_nodes_in_group("npcs"):
		var dist := n.global_position.distance_to(director.player.global_position)
		if dist < best_d and n.visible and not n.controlled and n.can_be_controlled() and n.is_woman():
			best = n
			best_d = dist
	return best


## Who has an icon above their head: NPC -> "new" or "done" (QuestIcons).
func icons() -> Dictionary:
	var out := {}
	if not active() or _busy:
		return out
	var sable: Variant = director.witch_path.part2.witches.get("sable")
	if not GameState.get_flag("lq_started"):
		if is_instance_valid(sable):
			out[sable] = "new"
		return out
	if is_instance_valid(loverboy):
		match loverboy.dialogue_cue:
			"meet", "confront":
				out[loverboy] = "new"
			"deliver":
				out[loverboy] = "done"
	if not dancers.is_empty() and is_instance_valid(dancers[0]):
		match (dancers[0] as NPC).dialogue_cue:
			"dancer_check":
				out[dancers[0]] = "new"
			"dancer_free":
				out[dancers[0]] = "done"
	return out
