class_name StoryDirector
extends Node
## Runs the story, beats 1-13 (GDD §18), and spawns what Job Center jobs need.
## The beat you're on is the story flag "beat" (1-9); each beat sets up the town, sets the
## tracker's objective (QuestManager) and waits for you. Dialogue (data/dialogue/) sets the
## flags that move a scene on. Loading a save restarts the beat it was in, using its flags (you stay where you saved).
##
## The story only runs when Smalltowne is the running scene (not when a test loads the town),
## or when `force_on` is set.

static var force_on: bool = false

const BEAT_TITLES := ["", "A new world", "Smalltowne", "A night at the Tavern", "Get a job, bum",
	"The horse breeder", "The keys", "Special delivery", "Getting paid", "A night out", "Closed for business", "Magic bullets", "The Wizard's Guild", "Choose your path", "The Knight Hall", "Squire", "Sergeant", "Knight-Errant", "Knight-in-Waiting", "Knighted", "The Templars", "The feast", "The End"]
## Beats from 14 on are your class's path; these classes have none yet (Phase 26 on).
const PATH_BEATS_FROM := 14
## The Wizard's path (Phase 26): its beats' titles from beat 14, and its last beat.
const WIZARD_TITLES := ["The Wizard Guild", "Apprentice", "The End"]
const WIZARD_LAST_BEAT := 16
## The Witch's path (Phase 27): its beats' titles from beat 14, and its last beat so far.
const WITCH_TITLES := ["The newborn", "Midnight", "Dancing Hill", "Frenzy", "Séance", "Summoning", "Séance", "Corruption", "The Lord's wish", "The End"]
const WITCH_LAST_BEAT := 23
## Every story flag, so the debug menu can wind the story back.
const STORY_FLAGS := ["beat", "b1_talked", "b1_won_race", "b1_done", "b2_wait", "b3_insulted",
	"b3_done", "room_paid", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open",
	"b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn", "b9_met", "b9_pitch", "b9_won", "b10_met", "b11_lesson", "b11_done", "spell_magic_bullets",
	"b12_in", "b12_brew_given", "b12_range", "b12_fireball", "magic_lighter", "b12_smoked", "b12_orb_room", "b12_orb_looked", "b12_done",
	"orb_read_archibald", "orb_read_energyknight", "orb_read_unknown", "orb_replied_archibald", "orb_replied_energyknight", "orb_replied_unknown", "witch_lead",
	"kh_day", "knight_hall_open", "kh_joined", "met_tessa", "tessa_got_smokes", "tessa_thanked", "met_pym", "pym_introduced",
	"kh_block_given", "kh_after_block", "tessa_after_block", "pym_after_block", "kh_squire_said",
	"tessa_introduced", "kh_courting", "kh_subaru_keys", "kh_subaru_set", "kh_subaru_filled", "kh_subaru_fixed",
	"kh_letter", "knighted", "templars_beaten", "templar_bane",
	"wg_day", "wg_open", "wg_joined", "met_skeenus", "met_roberto", "wg_mana_homework", "wg_flirted",
	"spell_teleport", "spell_divination", "spell_flames", "spell_transfigure", "loadout", "book_opened",
	"sq_tower_done", "sq_ned_met", "sq_ned_minds", "sq_ned_done", "sq_monks_met", "sq_monks_done", "spell_blink", "spell_see_through", "spell_lightning", "orb_read_archibald", "orb_replied_archibald",
	"witch_locked", "wc_in", "wc_kicked", "wc_agreed", "wc_fight", "wc_bundle", "wc_midnight", "wc_ritual_done", "wc_awake",
	"witch_maiden", "witch_full", "wd_danced", "wd_slept", "wf_lesson", "wf_charged", "wf_cast", "wf_done", "ws_done", "ws_slept", "blade_charged", "spell_frenzy",
	"wm_lesson", "wm_done", "wm_cast", "spell_summon", "brood_dead", "wr_lesson", "wr_used", "wr_done", "spell_corruption", "blade_corrupted", "wl_done",
	"lq_started", "spell_mind_control", "lq_met", "lq_paid_meeting", "lq_delivered", "lq_paid_women", "lq_day", "lq_women", "lq_checked", "lq_fight", "lq_beaten", "lq_looted", "lq_free", "lq_done",
	"gq_started", "gq_met", "gq_thugs", "gq_thugs_fight", "gq_thugs_beaten", "gq_thugs_box", "gq_thugs_done", "gq_thugs_done_paid",
	"gq_boar", "gq_boar_human", "gq_boar_angry", "gq_boar_second", "gq_boar_back", "gq_boar_done", "gq_boar_done_paid",
	"gq_delivery", "gq_witch_fight", "gq_witch_paid", "gq_witch_beaten", "gq_delivery_done", "gq_delivery_done_paid",
	"gq_thanks", "gq_potions_told", "gq_done", "gq_sweater"]

## A breather after you finish a step, before the next objective or talk pops up.
static var step_pause: float = 1.5
## After a fight's last enemy goes down: let them land first.
static var fight_pause: float = 2.5

## Story spots in Smalltowne (world positions).
const HILL_SPAWN := Vector3(0, 5.3, 106)
const HILL_EK := Vector3(1.6, 5.3, 103.5)
const TOWN_EDGE := Vector3(0, 0.1, 24)
const RACE_PATH := [Vector3(0, 0.1, 88), Vector3(0, 0.1, 56), Vector3(0, 0.1, 27)]
const TAVERN := Vector3(34, 0, 4)
const TAVERN_DOOR := Vector3(25.5, 0.2, 4)
const JOB_CENTER := Vector3(30, 0, -46)
const BREEDER := Vector3(104, 0.05, -29)
## Beat 5: how long the witch chants.
static var chant_time: float = 45.0
const HORSE_WAVE_TIME := 15.0

var town: Node3D
var player: Player
var ek: NPC
var greta: NPC
var witch: NPC
var _car: Car
var _job_things: Array[Node] = []
var _active := false
## The Knight's path (beats 14 on, for Knights): the Knight Hall, Tessa, Pym and the lessons.
var knight: KnightPath
var wizard_path: WizardPath
var witch_path: WitchPath
var wizard_quests: WizardQuests
var loverboy_quest: LoverboyQuest
var granny_quest: GrannyQuest
var boar_hunt: BoarHunt
var quest_icons: QuestIcons
## Who the main quest needs you to talk to, and their icon: "new" (!), "done" (X) or "" (none).
var marked: NPC
var marked_icon := ""


static func is_story_running(level: Node) -> bool:
	return force_on or level.get_tree().current_scene == level


func _ready() -> void:
	town = get_parent()
	player = town.get_node("Player")
	_car = town.get_node_or_null("StarterCar")
	greta = town.get_node_or_null("Greta")
	_last_step = QuestManager.story_objective.get_slice("\n", 0)
	QuestManager.job_started.connect(_on_job_started)
	QuestManager.job_ended.connect(func(_j: JobData) -> void: _clear_job_things())
	if QuestManager.job():
		_on_job_started.call_deferred(QuestManager.job())
	knight = KnightPath.new()
	knight.name = "KnightPath"
	knight.director = self
	add_child(knight)
	wizard_path = WizardPath.new()
	wizard_path.name = "WizardPath"
	wizard_path.director = self
	add_child(wizard_path)
	wizard_quests = WizardQuests.new()
	wizard_quests.name = "WizardQuests"
	wizard_quests.director = self
	add_child(wizard_quests)
	loverboy_quest = LoverboyQuest.new()
	loverboy_quest.name = "LoverboyQuest"
	loverboy_quest.director = self
	add_child(loverboy_quest)
	granny_quest = GrannyQuest.new()
	granny_quest.name = "GrannyQuest"
	granny_quest.director = self
	add_child(granny_quest)
	boar_hunt = BoarHunt.new()
	boar_hunt.name = "BoarHunt"
	boar_hunt.director = self
	add_child(boar_hunt)
	quest_icons = QuestIcons.new()
	quest_icons.name = "QuestIcons"
	quest_icons.director = self
	add_child(quest_icons)
	witch_path = WitchPath.new()
	witch_path.name = "WitchPath"
	witch_path.director = self
	add_child(witch_path)
	_active = is_story_running(town)
	if not _active:
		return
	if int(GameState.get_flag("beat", 0)) == 0:
		GameState.set_flag("beat", 1)
	# The Templars' car only turns up in beat 3.
	if beat() < 3 and _car:
		town.remove_child(_car)
	if beat() >= 5 and greta:
		pass
	_run.call_deferred()


func beat() -> int:
	return int(GameState.get_flag("beat", 1))


func _run() -> void:
	# A new game opens the character creator first.
	while UIManager.is_menu_open():
		await get_tree().process_frame
	while is_inside_tree():
		var b := beat()
		match b:
			1: await _beat_1()
			2: await _beat_2()
			3: await _beat_3()
			4: await _beat_4()
			5: await _beat_5()
			6: await _beat_6()
			7: await _beat_7()
			8: await _beat_8()
			9: await _beat_9()
			10: await _beat_10()
			11: await _beat_11()
			12: await _beat_12()
			13: await _beat_13()
			14, 15, 16, 17, 18, 19, 20, 21, 22, 23:
				if GameState.player_class == GameState.PlayerClass.KNIGHT:
					await knight.run_beat(b)
				elif GameState.player_class == GameState.PlayerClass.WIZARD and b <= WIZARD_LAST_BEAT:
					await wizard_path.run_beat(b)
				elif GameState.player_class == GameState.PlayerClass.WITCH and b <= WITCH_LAST_BEAT:
					await witch_path.run_beat(b)
				else:
					_objective("To be continued", "")
					return
			_:
				_objective("To be continued", "")
				return
		if not is_inside_tree() or beat() == b:
			return  # the scene is going (debug jump) or the beat didn't finish
		_autosave_point()
		await _step_pause()


## The tracker's title for the beat you're on (a class path's beats only for that class).
func beat_title() -> String:
	return title_of(beat())


static func title_of(b: int) -> String:
	if b >= PATH_BEATS_FROM and GameState.player_class == GameState.PlayerClass.WITCH:
		return WITCH_TITLES[mini(b - PATH_BEATS_FROM, WITCH_TITLES.size() - 1)]
	if b >= PATH_BEATS_FROM and GameState.player_class == GameState.PlayerClass.WIZARD:
		return WIZARD_TITLES[mini(b - PATH_BEATS_FROM, WIZARD_TITLES.size() - 1)]
	if b >= PATH_BEATS_FROM and GameState.player_class != GameState.PlayerClass.KNIGHT:
		return "To be continued"
	return BEAT_TITLES[mini(b, BEAT_TITLES.size() - 1)]


func _next_beat() -> void:
	GameState.set_flag("beat", beat() + 1)


## A new beat autosaves.
func _autosave_point() -> void:
	if _active:
		SaveSystem.request_autosave("beat")


# --- Beat 1: the hill, EnergyKnight, the race to town ----------------------------------------

func _beat_1() -> void:
	_ensure_ek()
	if not GameState.get_flag("b1_talked"):
		ek.place_at(HILL_EK, _yaw_to(HILL_EK, HILL_SPAWN))
		# A new game wakes you on the hill; a loaded save leaves you where you saved.
		if not town.has_meta("loaded"):
			player.global_position = HILL_SPAWN
			player.rotation.y = 0.0
			var hud: Node = player.get_node("HUD")
			hud.fade_out(0.0)
			hud.fade_in(2.0)
		_objective("Talk to EnergyKnight", "Press E")
		_track(ek)
		ek.dialogue_cue = "hill"
		if not await _until(func() -> bool: return GameState.get_flag("b1_talked") or _talk_when_asked(ek, "hill")):
			return
		await _until(func() -> bool: return GameState.get_flag("b1_talked"))
	if not GameState.get_flag("b1_done"):
		# The race. He runs the path; you sprint after him.
		_objective("Race EnergyKnight to Smalltowne", "Hold Shift to sprint")
		_track_point(TOWN_EDGE)
		ek.run_speed = 8.6  # 0.75 of it: about 6.5 m/s, faster than you walk
		ek.dialogue_cue = "town"
		var hinted := false
		var leg := 0
		ek.walk_to(RACE_PATH[0])
		while is_inside_tree():
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			if ek.state == NPC.State.IDLE and leg < RACE_PATH.size() - 1:
				leg += 1
				ek.walk_to(RACE_PATH[leg])
			if not hinted and PlayerStats.energy < 30.0 and Inventory.has("energy_drink"):
				hinted = true
				_objective("Race EnergyKnight to Smalltowne", "Out of Energy: drink the energy drink (1)")
				_bark(ek, "Out of Energy? Drink up, rookie! Press 1!")
			var you_in := player.global_position.distance_to(TOWN_EDGE) < 6.0
			var he_in := leg == RACE_PATH.size() - 1 and ek.state == NPC.State.IDLE
			if you_in and not he_in and not GameState.get_flag("b1_won_race") and leg < RACE_PATH.size() - 1:
				GameState.set_flag("b1_won_race")
			if you_in or (he_in and player.global_position.distance_to(TOWN_EDGE) < 14.0):
				break
		# He finishes the run even if you beat him.
		if ek.global_position.distance_to(RACE_PATH[-1]) > 1.0:
			await _walk_path(ek, RACE_PATH.slice(leg))
		_objective("Talk to EnergyKnight", "")
		_track(ek)
		if not await _until(func() -> bool: return GameState.get_flag("b1_done") or _talk_when_asked(ek, "town")):
			return
		await _until(func() -> bool: return GameState.get_flag("b1_done"))
	_next_beat()


# --- Beat 2: free roam until the evening ----------------------------------------------------

func _beat_2() -> void:
	_ensure_ek()
	if ek.global_position.distance_to(_tavern_spot("ek")) > 3.0:
		_walk_path(ek, [RACE_PATH[-1], Vector3(1, 0.15, 18), Vector3(11.5, 0.15, 13.0), Vector3(20, 0.15, 9), TAVERN_DOOR + Vector3(-2.0, 0, 0), TAVERN_DOOR + Vector3(3.0, 0, 0), _tavern_spot("ek")], _tavern_yaw(PI))
	ek.dialogue_cue = "tavern_wait"
	_objective("Look around Smalltowne", "Meet EnergyKnight at the Tavern in the evening")
	_track_point(TAVERN_DOOR)
	while is_inside_tree():
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		if GameState.get_flag("b2_wait"):
			GameState.set_flag("b2_wait", false)
			await _skip_to_evening()
		if _is_evening() and _in_tavern():
			break
	_next_beat()


# --- Beat 3: EnergyKnight insults Greta; 4 Templars outside --------------------------------

func _beat_3() -> void:
	_ensure_ek()
	ek.set_meta("path", 0)  # stops a walk left over from beat 2
	ek.place_at(_tavern_spot("ek"), _tavern_yaw(PI))
	if not GameState.get_flag("b3_insulted"):
		_objective("Find EnergyKnight in the Tavern", "")
		_track(ek)
		ek.dialogue_cue = "tavern_scene"
		if not await _until(func() -> bool: return asks(ek)):
			return
		await _talk(ek, "tavern_scene")
		await _until(func() -> bool: return GameState.get_flag("b3_insulted"))
	if not GameState.get_flag("b3_done"):
		# The Templars pull up in their car.
		if _car and not _car.is_inside_tree():
			town.add_child(_car)
		var templars := _spawn_templars(_car_park_spots(), false)
		for t in templars:
			t.stay_down_when_beaten = true
			t.can_die = false
		_objective("Fight the Subaru Templars outside", "0/4")
		_track_nearest(templars)
		ek.aggressive = true
		await _wait(1.5)
		for t in templars:
			t.aggressive = true
		if not await _fight(templars, "Fight the Subaru Templars outside"):
			return
		# Greta comes out to see.
		ek.calm_down()
		_walk_out(ek, TAVERN_DOOR + Vector3(-2.5, 0, 0), PI * 0.5)
		if greta:
			greta.place_at(TAVERN_DOOR + Vector3(-2.5, 0.05, 1.2), PI * 0.5)
		_objective("Talk to EnergyKnight", "")
		_track(ek, "done")
		ek.dialogue_cue = "after_fight"
		if not await _until(func() -> bool: return GameState.get_flag("b3_done") or _talk_when_asked(ek, "after_fight")):
			return
		await _until(func() -> bool: return GameState.get_flag("b3_done"))
		_walk_path(ek, [TAVERN_DOOR + Vector3(-1.0, 0, 0), TAVERN_DOOR + Vector3(3.0, 0, 0), _tavern_spot("ek_morning")], _tavern_yaw(0.0))
		if greta:
			greta.place_at(_tavern_spot("greta"), _tavern_yaw(PI))
	# Bed. The room's paid for tonight.
	_objective("Sleep in your room at the Tavern", "Upstairs, Room 1")
	_track_point(town.get_node("Tavernroom").global_position)
	if not await _until(func() -> bool: return _woke):
		return
	_woke = false
	# Day 2, morning.
	Clock.day = maxi(Clock.day, 2)
	Clock.set_stage(Clock.Stage.MORNING)
	_next_beat()


var _woke := false


func _on_woke_up() -> void:
	_woke = true


# --- Beat 4: the Job Center, the thieves, the delivery job ----------------------------------

func _beat_4() -> void:
	_ensure_ek()
	if not GameState.get_flag("b4_told"):
		ek.place_at(_tavern_spot("ek_morning"), _tavern_yaw(0.0))
		_objective("Talk to EnergyKnight", "Downstairs")
		_track(ek)
		ek.dialogue_cue = "morning"
		if not await _until(func() -> bool: return GameState.get_flag("b4_told") or _talk_when_asked(ek, "morning")):
			return
		await _until(func() -> bool: return GameState.get_flag("b4_told"))
	ek.dialogue_cue = "idle"
	if not GameState.get_flag("b4_thieves_beaten"):
		# The queue: two goblins and an orc, waiting for jobs. And for wallets.
		var jc: Node3D = town.get_node("JobCenter")
		var queue: Array[NPC] = []
		for i in 3:
			var n := People.orc() if i == 1 else People.goblin()
			n.aggressive = false
			n.stay_down_when_beaten = true
			n.can_die = false
			n.crowd = 1  # your very first fight: one at a time
			town.add_child(n)
			n.place_at(jc.to_global(Vector3(-2.3, 0.15, 0.6 + i * 1.3)), PI)
			queue.append(n)
		_objective("Go to the Job Center", "")
		_track_point(jc.to_global(Vector3(0, 0, 5.5)))
		if not await _until(func() -> bool: return _in_box(jc, Vector2(13, 9))):
			return
		_bark(queue[0], "Ooh, nice wallet! GET HIM!")
		for n in queue:
			n.aggressive = true
		if not await _fight(queue, "Beat up the wallet thieves"):
			return
		GameState.set_flag("b4_thieves_beaten")
	_objective("Talk to the clerk", "")
	var clerk: NPC = town.get_node("Clerk")
	_track(clerk)
	if not await _until(func() -> bool: return GameState.get_flag("got_story_job")):
		return
	_next_beat()


# --- Beat 5: the cursed horses, Fireball, "oops" -------------------------------------------

func _beat_5() -> void:
	if not GameState.get_flag("b5_hold"):
		_objective("Get a horse at the horse breeder", "")
		_track_point(BREEDER)
		if not await _until(func() -> bool: return player.global_position.distance_to(BREEDER) < 14.0):
			return
		witch = People.witch()
		town.add_child(witch)
		witch.place_at(BREEDER + Vector3(-2.5, 0, -1.5), _yaw_to(BREEDER + Vector3(-2.5, 0, -1.5), player.global_position))
		_objective("Talk to the witch", "")
		_track(witch)
		if not await _until(func() -> bool: return asks(witch)):
			return
		var knew := bool(GameState.get_flag("spell_fireball"))
		await _talk(witch, "curse")
		await _until(func() -> bool: return GameState.get_flag("b5_hold"))
		if not knew:
			player.get_node("HUD").notify("Learned Fireball")
	if witch == null:
		witch = People.witch()
		town.add_child(witch)
		witch.place_at(BREEDER + Vector3(-2.5, 0, -1.5), 0.0)
	# Hold them off while she chants.
	var horses: Array = get_tree().get_nodes_in_group("horses").filter(func(h: Horse) -> bool: return not h.dead)
	var gate := Vector3(108, 0.1, -29.5)
	for i in horses.size():
		var h: Horse = horses[i]
		h.set_meta("paddock", h.global_position)
		h.global_position = gate + Vector3((i - 2) * 2.0, 0, -1.0 - (i % 2) * 2.0)
		h.set_frenzied(true)
	var left := chant_time
	var wave := HORSE_WAVE_TIME
	while left > 0.0 and is_inside_tree():
		_objective("Hold off the horses", "%d s" % ceili(left))
		await get_tree().physics_frame
		if not is_inside_tree():
			return
		var dt := get_physics_process_delta_time()
		left -= dt
		wave -= dt
		# Dying here starts the scene again: back to the stables, horses calm, no timer.
		if player.is_dead:
			await _reset_horse_scene()
			await _beat_5()
			return
		if wave <= 0.0 and left > 5.0:
			wave = HORSE_WAVE_TIME
			for i in 2:
				var h := Horse.new()
				h.frenzied = true
				h.set_meta("wave", true)
				town.add_child(h)
				h.global_position = Vector3(104 + i * 3.0, 0.1, -38)
	# The reversal. All of them, at once.
	for h: Horse in get_tree().get_nodes_in_group("horses"):
		h.die(Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
	GameState.set_flag("horses_dead")
	await _wait(2.0)
	_objective("Talk to the witch", "")
	_track(witch, "done")
	witch.dialogue_cue = "after"
	if not await _until(func() -> bool: return GameState.get_flag("b5_done") or _talk_when_asked(witch, "after")):
		return
	await _until(func() -> bool: return GameState.get_flag("b5_done"))
	witch.dialogue_cue = "start"
	witch.leave(witch.global_position + Vector3(40, 0, -30))
	_next_beat()


## You died holding off the horses: the extra horses go, the rest calm down back in the paddock,
## the witch goes, and once you're back up you have to walk to the stables again (Fireball stays).
func _reset_horse_scene() -> void:
	for h: Horse in get_tree().get_nodes_in_group("horses"):
		if h.has_meta("wave"):
			h.queue_free()
			continue
		h.set_frenzied(false)
		h.health = Horse.MAX_HEALTH
		h.velocity = Vector3.ZERO
		if h.has_meta("paddock"):
			h.global_position = h.get_meta("paddock")
	if witch and is_instance_valid(witch):
		witch.queue_free()
	witch = null
	GameState.set_flag("b5_hold", false)
	await _until(func() -> bool: return not player.is_dead and not get_tree().paused)


# --- Beat 6: the Templars at the bar, the car keys ------------------------------------------

func _beat_6() -> void:
	if _car and not _car.is_inside_tree():
		town.add_child(_car)
	if ek:
		ek.queue_free()  # Upstairs with Greta. Asleep. Don't ask.
		ek = null
	_objective("Find another ride", "Back to the Tavern")
	_track_point(TAVERN_DOOR)
	if not GameState.get_flag("has_car_keys"):
		# Anyone left over from the beat 3 fight goes first, so only these 4 count.
		for n: NPC in get_tree().get_nodes_in_group("npcs"):
			if n.npc_id == "templar":
				n.queue_free()
		var spots: Array[Vector3] = []
		for p: Vector3 in [Vector3(-2.5, 0, 2.5), Vector3(2.5, 0, 2.5), Vector3(4.5, 0, -1.0), Vector3(-1.0, 0, -0.5)]:
			spots.append(town.get_node("Tavern").to_global(p + Vector3(0, 0.15, 0.9)))
		var templars := _spawn_templars(spots, true)
		if not await _until(func() -> bool: return _in_tavern()):
			return
		_bark(templars[0], "YOU! You're the one who beat us up! GET HIM!")
		for t in templars:
			t.aggressive = true
		var last := [templars[0].global_position]
		for t in templars:
			t.defeated.connect(func(n: NPC) -> void: last[0] = n.global_position)
		if not await _fight(templars, "Beat the Subaru Templars"):
			return
		# The last one drops the keys.
		var keys := Pickup.make("car_keys", Color(0.9, 0.8, 0.3), Vector3(0.12, 0.05, 0.2))
		keys.flag = "has_car_keys"
		town.add_child(keys)
		keys.global_position = last[0] + Vector3(0, 0.05, 0)
		_objective("Take the car keys", "")
		_track(keys)
		if not await _until(func() -> bool: return GameState.get_flag("has_car_keys")):
			return
	_next_beat()


# --- Beats 7-8: Globby's potions, to the City hospital ---------------------------------------

## Where the road to the City ends, at the City's west gate.
static func city_gate() -> Vector3:
	return RoadPath.centre(RoadPath.length() - 20.0)


func _beat_7() -> void:
	if _car and not _car.is_inside_tree():
		town.add_child(_car)
	var globby: NPC = town.get_node_or_null("Globby")
	if not GameState.get_flag("b7_potions"):
		_objective("Drive to Globby's workshop", "Your car is by the Tavern")
		if globby:
			_track(globby)
		if not await _until(func() -> bool: return GameState.get_flag("b7_potions")):
			return
	_objective("Drive the potions to the City hospital", "North-west road, then the City")
	_track_point(City.reception())
	if not await _until(func() -> bool:
			return GameState.get_flag("b8_paid") or (player.car == null and player.global_position.distance_to(City.reception()) < 12.0)):
		return
	_next_beat()


## Beat 8: the nurse takes the potions and pays you; the hospital is your respawn point from now on.
func _beat_8() -> void:
	if not GameState.get_flag("b8_paid"):
		_objective("Give the potions to the nurse", "Hospital reception")
		_track_point(City.reception())
		if not await _until(func() -> bool:
				_mark(get_tree().get_first_node_in_group("nurse") as NPC, "done")
				return GameState.get_flag("b8_paid")):
			return
	_clear_track()
	_next_beat()


# --- Beat 9: the night out with EnergyKnight --------------------------------------------------

## Beers EnergyKnight gets you at the Club (5: proper drunk, and a Hangover in the morning).
const CLUB_ROUNDS := 5
## The pitch comes after this many.
const PITCH_AT := 3
const ROUND_LINES := ["First round! To the delivery guy!", "Second round! To silver!", "Third! To... the third one!",
	"Fourth! Keep up, rookie!", "Last one! For now! Probably!"]
## The street fight's spots, by the Club (City space, after K): [you, EnergyKnight, the Templars...].
const STREET := [Vector3(243, 0.3, 38), Vector3(245, 0.3, 40.5), Vector3(256, 0.3, 36), Vector3(258, 0.3, 39.5), Vector3(253.5, 0.3, 41.5)]

var _street_templars: Array[NPC] = []
var _street_beaten := 0


func _beat_9() -> void:
	if not GameState.get_flag("b9_won"):
		if not GameState.get_flag("b9_met"):
			_objective("Meet EnergyKnight at the Gentleman's Club", "Shady district, in the evening")
			_track_point(City.to_world(City.place("Gentleman's Club")))
			# The flag first: on the frame the talk ends he must not start it again.
			if not await _until(func() -> bool:
					if GameState.get_flag("b9_met"):
						return true
					_club_ek_outside()
					return false):
				return
		await _into_club()
		# The rounds. He hands you a beer; you drink it (a quick slot).
		while is_inside_tree() and Buffs.count("beer") < CLUB_ROUNDS:
			var had := Buffs.count("beer")
			if had >= PITCH_AT and not GameState.get_flag("b9_pitch") and is_instance_valid(ek):
				await _talk(ek, "club_pitch")
				continue
			if not Inventory.has("beer"):
				Inventory.add("beer")
				if QuickSlots.slot_of("beer") < 0:
					QuickSlots.assign(_free_quick_slot(), "beer")
				if is_instance_valid(ek):
					_bark(ek, ROUND_LINES[mini(had, ROUND_LINES.size() - 1)])
			_objective("Drink with EnergyKnight", "%d/%d, press %d" % [had, CLUB_ROUNDS, QuickSlots.slot_of("beer") + 1])
			if not await _until(func() -> bool: return Buffs.count("beer") != had or not Inventory.has("beer")):
				return
		if not GameState.get_flag("b9_pitch") and is_instance_valid(ek):
			await _talk(ek, "club_pitch")
		if is_instance_valid(ek):
			ek.dialogue_cue = "club_idle"
			_bark(ek, "Fresh air! Come on, rookie! Outside!")
		await _wait(2.5)
		# The street: three Templars. Go down and it starts over.
		await _street_fight()
		if not is_inside_tree():
			return
		GameState.set_flag("b9_won")
		if is_instance_valid(ek):
			ek.calm_down()
			_objective("Talk to EnergyKnight", "")
			if not await _until(func() -> bool: return not is_instance_valid(ek) or asks(ek)):
				return
		if is_instance_valid(ek):
			await _talk(ek, "fight_won")
		QuestManager.set_story(QuestManager.story_title, "")  # the fight's over; nothing to do until you wake up
		_clear_track()
	await _wake_in_shady_inn()
	player.get_node("HUD").notify("Room paid by EnergyKnight")
	await _wait(2.0)
	_next_beat()


## The City, once it's built (null on the road or in Smalltowne).
func _city() -> City:
	var streamer := town.get_node_or_null("Regions") as RegionStreamer
	return streamer.city if streamer and streamer.city and streamer.city.ready_to_use else null


func _city_building(node_name: String) -> Node3D:
	var city := _city()
	return city.get_node_or_null(node_name) as Node3D if city else null


## EnergyKnight in the City (he lives in the City node, so he goes when it does).
func _city_ek() -> NPC:
	var city := _city()
	if city == null:
		return null
	if ek and is_instance_valid(ek) and ek.get_parent() == city:
		return ek
	if ek and is_instance_valid(ek):
		ek.queue_free()
	ek = People.energy_knight()
	ek.name = "EnergyKnight"
	ek.dialogue = load("res://data/dialogue/energy_knight.dialogue")
	ek.dialogue_cue = "club_outside"
	ek.aggressive = false
	city.add_child(ek)
	return ek


## From the evening on he waits outside the Club, and talks when you talk to him.
func _club_ek_outside() -> void:
	var club := _city_building("GentlemansClub")
	if club == null or Clock.stage < Clock.Stage.EVENING:
		return
	if ek == null or not is_instance_valid(ek) or ek.get_parent() != _city():
		_city_ek().place_at(club.to_global(Vector3(3.0, City.WALK_TOP, 15.0)), club.global_rotation.y)
		_track(ek)
	_talk_when_asked(ek, "club_outside")


## A short fade: in through the door (waiting for the night if it's still evening), on a sofa
## with EnergyKnight in front of the stage.
func _into_club() -> void:
	# After loading a save you may be anywhere: back to the Club first.
	var near := func() -> bool:
		var c := _city_building("GentlemansClub")
		return c != null and player.global_position.distance_to(c.global_position) < 60.0
	if not near.call():
		_objective("Go to the Gentleman's Club", "Shady district")
		_track_point(City.to_world(City.place("Gentleman's Club")))
		if not await _until(near):
			return
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(0.8)
	if Clock.stage < Clock.Stage.NIGHT:
		Clock.skip_stages(Clock.Stage.NIGHT - Clock.stage)
	var club := _city_building("GentlemansClub")
	if player.car:
		player.exit_car()
	_put_player(club.to_global(Vector3(-3.0, City.WALK_TOP + 0.1, 1.6)), club.global_rotation.y)
	_city_ek().place_at(club.to_global(Vector3(-1.4, City.WALK_TOP, 1.6)), club.global_rotation.y)
	ek.dialogue_cue = "club_idle"
	_track(ek, "")
	await _wait(0.4)
	await hud.fade_in(1.0)


func _put_player(at: Vector3, yaw: float) -> void:
	player.global_position = at
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO


func _free_quick_slot() -> int:
	for i in QuickSlots.slots.size():
		if QuickSlots.slots[i] == "":
			return i
	return QuickSlots.slots.size() - 1


## The fight outside: you and EnergyKnight against three Templars. If you go down you're only
## knocked out, and it starts over.
func _street_fight() -> void:
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(0.8)
	_street_setup()
	await _wait(0.3)
	await hud.fade_in(0.8)
	_bark(_street_templars[0], "Oi! That's the one who nicked our car! GET HIM!")
	player.knockout_only = true
	player.knocked_out.connect(_street_setup)
	await _wait(1.0)
	for t in _street_templars:
		t.aggressive = true
	if is_instance_valid(ek):
		ek.aggressive = true
	while is_inside_tree() and _street_beaten < _street_templars.size():
		_objective("Beat the Subaru Templars", "%d/%d" % [_street_beaten, _street_templars.size()])
		_track_nearest(_street_templars)
		await get_tree().physics_frame
		if not player.is_dead:
			for t in _street_templars:
				if is_instance_valid(t) and not t.is_down() and not t.aggressive:
					t.aggressive = true
	if player.knocked_out.is_connected(_street_setup):
		player.knocked_out.disconnect(_street_setup)
	player.knockout_only = false
	Fights.last_one(get_tree())
	_objective("Beat the Subaru Templars", "3/3")
	if fight_pause > 0.0:
		await _wait(fight_pause)
	if is_instance_valid(ek):
		_track(ek, "done")  # he has something to say


## Puts everyone on their spots with three fresh Templars (the start, and after a knockout).
func _street_setup() -> void:
	for t in _street_templars:
		if is_instance_valid(t):
			t.queue_free()
	_street_templars.clear()
	_street_beaten = 0
	var city := _city()
	if city == null:
		return
	if ek and is_instance_valid(ek) and ek.is_down():
		ek.queue_free()  # knocked flat too: a fresh one, on his feet
		ek = null
	var spots: Array[Vector3] = []
	for p: Vector3 in STREET:
		spots.append(City.to_world(p))
	_put_player(spots[0], _yaw_to(spots[0], spots[2]))
	_city_ek().place_at(spots[1], _yaw_to(spots[1], spots[3]))
	ek.calm_down()
	ek.health = ek.max_health
	for i in 3:
		var t := People.templar()
		t.aggressive = false
		t.stay_down_when_beaten = true
		t.can_die = false
		city.add_child(t)
		t.place_at(spots[2 + i], _yaw_to(spots[2 + i], spots[0]))
		t.defeated.connect(func(_n: NPC) -> void: _street_beaten += 1)
		_street_templars.append(t)
	if not player.is_dead:
		return
	# After a knockout: they square up again once you're back on your feet.
	(func() -> void:
		await _wait(1.5)
		for t in _street_templars:
			if is_instance_valid(t):
				t.aggressive = true
		if is_instance_valid(ek):
			ek.aggressive = true).call()


## You wake up in the Shady Inn the next morning, with a Hangover. EnergyKnight is gone.
func _wake_in_shady_inn() -> void:
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(1.2)
	for t in _street_templars:
		if is_instance_valid(t):
			t.queue_free()
	_street_templars.clear()
	if ek and is_instance_valid(ek):
		ek.queue_free()
	ek = null
	_clear_track()
	EventBus.going_to_sleep.emit()
	Clock.skip_stages((Clock.STAGE_COUNT - Clock.stage + Clock.Stage.MORNING) % Clock.STAGE_COUNT, true)
	PlayerStats.refill()
	EventBus.woke_up.emit()
	if not Buffs.has("hangover"):
		Buffs.add("hangover")  # the night always ends this way
	if player.car:
		player.exit_car()
	_put_player(City.to_world(City.at3(Vector3(206, 0.3, 52))), 0.0)
	var streamer := town.get_node_or_null("Regions")
	if streamer:
		streamer.update_now()
	var inn := _city_building("ShadyInn")
	if inn:
		_put_player(inn.to_global(Vector3(7.75, City.WALK_TOP + 0.1, -3.2)), inn.global_rotation.y + PI)
	await _wait(0.6)
	await hud.fade_in(1.5)


# --- Beats 10-11: the Knight's Guild is closed; Archibald and the gun range ------------------

## Targets to knock down in the range lesson.
const RANGE_TARGETS := 5

var wizard: NPC
var _range_hits := 0


func _beat_10() -> void:
	if not GameState.get_flag("b10_met"):
		_objective("Go to the Knight's Guild", "Knight Hall")
		_track_point(City.to_world(City.place("Knight Hall")))
		if not await _until(func() -> bool:
				if GameState.get_flag("b10_met"):
					return true
				var hq := _city_building("KnightHall")
				if hq == null:
					return false
				if _city_wizard() != null and not wizard.has_meta("placed"):
					wizard.set_meta("placed", true)
					wizard.dialogue_cue = "knight_hq"
					wizard.place_at(hq.to_global(Vector3(4.0, 0.05, 28.0)), hq.global_rotation.y + PI)
				if wizard and player.global_position.distance_to(wizard.global_position) < 15.0:
					_objective("Talk to the wizard", "")
					_track(wizard)
				_talk_when_asked(wizard, "knight_hq")
				return false):
			return
	if wizard and is_instance_valid(wizard):
		_walk_off(wizard, WIZARD_WALK.map(func(p: Vector2) -> Vector3: return City.to_world(City.at3(Vector3(p.x, 0.1, p.y)))))
		wizard = null  # the one at the Arms Shop comes once he's out of sight
	_next_beat()


## Archibald's way from the Knight Hall: down the lane, over the square and out along the west road.
const WIZARD_WALK := [Vector2(-103.5, -62), Vector2(-98.5, -44), Vector2(-98.5, -20), Vector2(-38, -20), Vector2(-40, 1), Vector2(-62, 5), Vector2(-98, 25), Vector2(-150, 72)]
const OUT_OF_SIGHT := 70.0

var _walker: NPC


## Someone walks away, and is gone once they're there or you've lost sight of them.
func _walk_off(npc: NPC, points: Array) -> void:
	_walker = npc
	npc.dialogue_cue = "idle"
	_walk_path(npc, points)
	while is_inside_tree() and is_instance_valid(npc) and npc.is_inside_tree():
		var to: Vector3 = points[-1] - npc.global_position
		if Vector2(to.x, to.z).length() < 1.5 or npc.global_position.distance_to(player.global_position) > OUT_OF_SIGHT:
			npc.queue_free()
			return
		await get_tree().physics_frame


func _beat_11() -> void:
	if not GameState.get_flag("b11_lesson"):
		_objective("Meet the wizard at the Arms Shop", "")
		_track_point(City.to_world(City.place("Arms Shop")))
		if not await _until(func() -> bool:
				if GameState.get_flag("b11_lesson"):
					return true
				if _range_wizard() and player.global_position.distance_to(wizard.global_position) < 20.0:
					_track(wizard)
				if wizard and is_instance_valid(wizard):
					_talk_when_asked(wizard, "range_intro")
				return false):
			return
	if not GameState.get_flag("b11_done"):
		if "gun" in player.combat.available_weapons():
			player.combat.set_weapon("gun")
		_range_hits = 0
		var count := func() -> void: _range_hits += 1
		EventBus.range_target_hit.connect(count)
		while is_inside_tree() and _range_hits < RANGE_TARGETS:
			_objective("Knock down targets on the range", "%d/%d" % [_range_hits, RANGE_TARGETS])
			var arms := _city_building("ArmsShop")
			if arms:
				_range_wizard()
				_track_point(arms.to_global(Vector3(10.0, 1.5, -4.75)))
			await get_tree().physics_frame
		EventBus.range_target_hit.disconnect(count)
		if not is_inside_tree():
			return
		_objective("Knock down targets on the range", "%d/%d" % [RANGE_TARGETS, RANGE_TARGETS])
		if not await _until(func() -> bool:
				if _range_wizard() == null:
					return false
				_objective("Talk to the wizard", "The Arms Shop")
				_track(wizard, "done")
				return asks(wizard)):
			return
		await _talk(wizard, "range_done")
		if not await _until(func() -> bool: return GameState.get_flag("b11_done")):
			return
	_clear_track()
	if wizard and is_instance_valid(wizard):
		wizard.dialogue_cue = "idle"
	_next_beat()


## Archibald in the City (he lives in the City node, so he goes when it does).
func _city_wizard() -> NPC:
	var city := _city()
	if city == null:
		return null
	if wizard and is_instance_valid(wizard) and wizard.get_parent() == city:
		return wizard
	if wizard and is_instance_valid(wizard):
		wizard.queue_free()
	wizard = People.wizard()
	wizard.name = "Archibald"
	city.add_child(wizard)
	return wizard


## Archibald at the gun range, by the shooting booths (null while the City isn't there).
func _range_wizard() -> NPC:
	var arms := _city_building("ArmsShop")
	if arms == null or is_instance_valid(_walker) or _city_wizard() == null:
		return null
	if wizard.get_meta("spot", "") != "range":
		wizard.set_meta("spot", "range")
		wizard.dialogue_cue = "range_intro" if not GameState.get_flag("b11_lesson") else "idle"
		wizard.place_at(arms.to_global(Vector3(-17.0, City.WALK_TOP, -3.0)), arms.global_rotation.y - PI * 0.5)
	return wizard


# --- Beats 12-13: the night at Wizard Guild, the orb, the three texts ------------------------------

func _beat_12() -> void:
	if not GameState.get_flag("b12_in"):
		_objective("Meet the wizard at Wizard Guild", "Tonight")
		_track_point(City.to_world(City.place("Wizard Guild")))
		if not await _until(func() -> bool:
				if GameState.get_flag("b12_in"):
					return true
				_hq_wizard_outside()
				return false):
			return
	if not GameState.get_flag("b12_done"):
		if not await _into_sanctum():
			return
		if not GameState.get_flag("b12_brew_given"):
			await _talk(wizard, "brew")
		# The brew: you drink it yourself.
		if not GameState.get_flag("b12_range"):
			if not Buffs.has("brewed"):
				if not Inventory.has("wizard_brew"):
					Inventory.add("wizard_brew")
				if QuickSlots.slot_of("wizard_brew") < 0:
					QuickSlots.assign(_free_quick_slot(), "wizard_brew")
				_objective("Drink the brew", "Press %d" % (QuickSlots.slot_of("wizard_brew") + 1))
				_track(wizard, "")
				if not await _until(func() -> bool: return Buffs.has("brewed")):
					return
			await _talk(wizard, "fireball")
		# Fireball the dummy.
		if not GameState.get_flag("b12_fireball"):
			var dummy := _sanctum_node("SanctumDummy") as TrainingDummy
			if dummy == null:
				return
			if "fireball" in player.combat.available_weapons():
				player.combat.set_weapon("fireball")
			var burnt := func(kind: String) -> void:
				if kind == "fire":
					GameState.set_flag("b12_fireball")
			dummy.hit_by.connect(burnt)
			_objective("Hit the dummy with a Fireball", "Q switches")
			_track(dummy)
			if not await _until(func() -> bool: return GameState.get_flag("b12_fireball")):
				return
			if is_instance_valid(dummy):
				dummy.hit_by.disconnect(burnt)
		# Light a smoke with magic.
		if not GameState.get_flag("b12_smoked"):
			if not GameState.get_flag("magic_lighter"):
				await _talk(wizard, "smoke")
			var smoked := Buffs.count("silk_road_smokes")
			if not Inventory.has("silk_road_smokes"):
				Inventory.add("silk_road_smokes")
			if QuickSlots.slot_of("silk_road_smokes") < 0:
				QuickSlots.assign(_free_quick_slot(), "silk_road_smokes")
			_objective("Light a smoke with magic", "Press %d" % (QuickSlots.slot_of("silk_road_smokes") + 1))
			_track(wizard, "")
			if not await _until(func() -> bool: return Buffs.count("silk_road_smokes") > smoked):
				return
			GameState.set_flag("b12_smoked")
		# The Orb Room.
		if not GameState.get_flag("b12_orb_looked"):
			if not GameState.get_flag("b12_orb_room"):
				await _talk(wizard, "orb_room")
			_objective("Look into the big orb", "Orb Room")
			var orb := _sanctum_node("BigOrb") as Node3D
			if orb:
				_track(orb)
			if not await _until(func() -> bool: return GameState.get_flag("b12_orb_looked")):
				return
		_sanctum_wizard(Vector3(7.0, 0, -1.0))
		_track(wizard)
		await _talk(wizard, "orb_gift")
		if not await _until(func() -> bool: return GameState.get_flag("b12_done")):
			return
	if wizard and is_instance_valid(wizard):
		wizard.dialogue_cue = "sanctum_idle"
	_clear_track()
	_next_beat()


func _beat_13() -> void:
	if GameState.player_class == GameState.PlayerClass.NONE:
		_objective("Reply to a message", "Tab")
		_clear_track()
		await _wait(3.0)
		if OrbUI.unread() > 0:
			player.get_node("HUD").notify("New message")
		if not await _until(func() -> bool:
				_objective("Reply to a message", "Tab, or find the Coven" if GameState.get_flag("witch_lead") else "Tab")
				if GameState.get_flag("witch_lead") and not GameState.get_flag("witch_locked"):
					_track_point(Coven.door_step())
				return GameState.player_class != GameState.PlayerClass.NONE):
			return
	_next_beat()


## Something in Wizard Guild's Sanctum (null while the City isn't there).
func _sanctum_node(node_name: String) -> Node:
	var hq := _city_building("WizardGuild")
	return hq.get_node_or_null(node_name) if hq else null


## Archibald by Wizard Guild's door; talk to him to go in.
func _hq_wizard_outside() -> void:
	var hq := _city_building("WizardGuild")
	if hq == null or _city_wizard() == null:
		return
	if wizard.get_meta("spot", "") == "range" and player.global_position.distance_to(wizard.global_position) < OUT_OF_SIGHT:
		return  # he stays at the range till you've left
	if wizard.get_meta("spot", "") != "hq_door":
		wizard.set_meta("spot", "hq_door")
		wizard.dialogue_cue = "hq_outside"
		wizard.place_at(hq.to_global(Vector3(3.5, 0.05, 19.0)), hq.global_rotation.y + PI)
	if player.global_position.distance_to(wizard.global_position) < 20.0:
		_objective("Talk to the wizard", "")
		_track(wizard)
	_talk_when_asked(wizard, "hq_outside")


## Archibald in the Sanctum at a spot (building space, on the upper floor), facing the door side.
func _sanctum_wizard(local: Vector3) -> void:
	var hq := _city_building("WizardGuild")
	if hq == null or _city_wizard() == null:
		return
	wizard.dialogue_cue = "sanctum_idle"
	wizard.place_at(hq.to_global(local + Vector3(0, City.SANCTUM_FLOOR, 0)), hq.global_rotation.y + PI)


## A short fade: in through the door (on to the night if it's still day) and up to the Sanctum,
## with Archibald. False if the scene went away.
func _into_sanctum() -> bool:
	var near := func() -> bool:
		var hq := _city_building("WizardGuild")
		return hq != null and player.global_position.distance_to(hq.global_position) < 60.0
	if not near.call():
		_objective("Go to Wizard Guild", "")
		_track_point(City.to_world(City.place("Wizard Guild")))
		if not await _until(near):
			return false
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(0.8)
	if Clock.stage < Clock.Stage.EVENING:
		Clock.skip_stages(Clock.Stage.NIGHT - Clock.stage)
	var hq := _city_building("WizardGuild")
	if hq == null:
		return false
	if player.car:
		player.exit_car()
	_put_player(hq.to_global(Vector3(-3.0, City.SANCTUM_FLOOR + 0.1, 12.5)), hq.global_rotation.y)
	_sanctum_wizard(Vector3(1.5, 0, 8.0))
	_track(wizard, "")
	await _wait(0.4)
	await hud.fade_in(1.0)
	return true


# --- Jobs: what each one puts in the world ---------------------------------------------------

func _on_job_started(j: JobData) -> void:
	_clear_job_things()
	var place := town.get_node_or_null(j.place) as Node3D
	if place == null:
		push_warning("Job place missing: " + j.place)
		return
	QuestManager.job_target = place.global_position
	QuestManager.has_job_target = true
	var left := j.count - QuestManager.job_progress
	match j.kind:
		JobData.Kind.KILL:
			for i in left:
				var n := People.orc() if j.enemy == "orc" else People.goblin()
				town.add_child(n)
				n.place_at(place.global_position + Vector3(cos(i * 2.1) * 3.0, 0.1, sin(i * 2.1) * 3.0), randf() * TAU)
				n.defeated.connect(func(_n: NPC) -> void: QuestManager.add_job_progress())
				_job_things.append(n)
		JobData.Kind.COLLECT:
			for i in left:
				var p := Pickup.make(j.item_id, Color(0.85, 0.78, 0.65), Vector3(0.22, 0.18, 0.22))
				town.add_child(p)
				var a := i * 2.4
				p.global_position = place.global_position + Vector3(cos(a) * (3.0 + i), 0.02, sin(a) * (3.0 + i))
				p.picked.connect(func(_p: Pickup) -> void: QuestManager.add_job_progress())
				_job_things.append(p)


func _clear_job_things() -> void:
	for n in _job_things:
		if is_instance_valid(n) and not (n is NPC and (n as NPC).is_down()):
			n.queue_free()
	_job_things.clear()
	QuestManager.has_job_target = false


func _process(_delta: float) -> void:
	# The job marker moves to the Job Center once it's done.
	if QuestManager.job_is_done() and town.has_node("JobCenter"):
		QuestManager.job_target = (town.get_node("JobCenter") as Node3D).to_global(Vector3(0, 0, 5.5))
		QuestManager.has_job_target = true
	if _tracked and is_instance_valid(_tracked):
		QuestManager.set_story_target(_tracked.global_position)


# --- Helpers ---------------------------------------------------------------------------------

func _enter_tree() -> void:
	if not EventBus.woke_up.is_connected(_on_woke_up):
		EventBus.woke_up.connect(_on_woke_up)


func _exit_tree() -> void:
	if EventBus.woke_up.is_connected(_on_woke_up):
		EventBus.woke_up.disconnect(_on_woke_up)


func _objective(text: String, detail: String) -> void:
	var full := text if detail == "" else "%s\n%s" % [text, detail]
	if QuestManager.story_objective != full or QuestManager.story_title != beat_title():
		var keep := QuestManager.has_story_target
		var at := QuestManager.story_target
		QuestManager.set_story(beat_title(), full)
		if keep:
			QuestManager.set_story_target(at)
		# Every new quest step autosaves (not the countdowns and n/m counters ticking).
		if _active and text != _last_step:
			_last_step = text
			SaveSystem.request_autosave("quest")


var _last_step: String = ""
var _tracked: Node3D


## Only the icon, not the marker.
func _mark(n: NPC, icon: String = "new") -> void:
	marked = n if n and n.story_person else null
	marked_icon = icon


## `icon`: what shows above them if it's someone to talk to: "new" (!), "done" (X) or "" (nothing).
func _track(n: Node3D, icon: String = "new") -> void:
	_tracked = n
	_mark(n as NPC, icon)
	QuestManager.set_story_target(n.global_position)


func _track_point(at: Vector3) -> void:
	_tracked = null
	_mark(null)
	QuestManager.set_story_target(at)


## The marker on the nearest one still standing (fights).
func _track_nearest(enemies: Array) -> void:
	var best: Node3D = null
	for n: Variant in enemies:
		if is_instance_valid(n) and not (n as NPC).is_down() and (best == null
				or player.global_position.distance_to((n as NPC).global_position) < player.global_position.distance_to(best.global_position)):
			best = n
	if best and best != _tracked:
		_track(best)


func _clear_track() -> void:
	_tracked = null
	_mark(null)
	QuestManager.clear_story_target()


## Walks someone to a spot outside the Tavern, through the door if they're inside.
func _walk_out(npc: NPC, to: Vector3, facing: float) -> void:
	var l := (town.get_node("Tavern") as Node3D).to_local(npc.global_position)
	var inside := absf(l.x) < 8.0 and absf(l.z) < 7.0
	var points: Array = [TAVERN_DOOR + Vector3(3.0, 0, 0), TAVERN_DOOR + Vector3(-1.0, 0, 0), to] if inside else [to]
	_walk_path(npc, points, facing)


## Walks a person along a few points (around walls), then has them face `facing`.
func _walk_path(npc: NPC, points: Array, facing: float = NAN) -> void:
	var id := randi()
	npc.set_meta("path", id)
	for i in points.size():
		if not is_instance_valid(npc) or not is_inside_tree() or npc.get_meta("path", 0) != id:
			return
		npc.walk_to(points[i], facing if i == points.size() - 1 else NAN)
		await npc.arrived


## Waits until cond is true. Returns false if the scene went away meanwhile.
func _until(cond: Callable) -> bool:
	while is_inside_tree() and not cond.call():
		await get_tree().physics_frame
	return is_inside_tree()


## A breather between steps (see step_pause).
func _step_pause() -> void:
	if step_pause > 0.0:
		await _wait(step_pause)


func _wait(seconds: float) -> void:
	if is_inside_tree():
		await get_tree().create_timer(seconds, false).timeout


## Starts a conversation and waits for it to end.
func _talk(npc: NPC, cue: String) -> void:
	var talk: TalkUI = player.get_node("TalkUI")
	while talk.is_talking() or Sleeping.is_sleeping():
		await get_tree().physics_frame
	await talk.talk_to(npc, cue)


# Nobody starts a story scene by themselves (GDD §29): the story waits for someone (asks), they get
# the icon (QuestIcons), and the scene starts when you press E on them (NPC.interact).
static var _ask_id := 0
static var _ask_frame := 0
static var _asked_id := 0


## Used inside _until, every frame (or a few times a second): waits for you to talk to n. True once you did.
static func asks(n: NPC) -> bool:
	if not is_instance_valid(n) or n.state != NPC.State.IDLE:
		return false
	var id := n.get_instance_id()
	if _asked_id == id:
		_asked_id = 0
		_ask_id = 0
		return true
	_asked_id = 0
	_ask_id = id
	_ask_frame = Engine.get_physics_frames()
	return false


## Is the story waiting for you to talk to n?
static func is_asked(n: NPC) -> bool:
	return _ask_id != 0 and n.get_instance_id() == _ask_id and Engine.get_physics_frames() - _ask_frame < 40


## You pressed E on n. True if the story takes it from here.
static func answer(n: NPC) -> bool:
	if not is_asked(n):
		return false
	_asked_id = _ask_id
	return true


## Starts the scene's conversation when you talk to them (used inside _until). Always false.
func _talk_when_asked(npc: NPC, cue: String) -> bool:
	var talk: TalkUI = player.get_node("TalkUI")
	if not talk.is_talking() and asks(npc):
		talk.talk_to(npc, cue)
	return false


func _bark(npc: NPC, line: String) -> void:
	var talk: TalkUI = player.get_node("TalkUI")
	talk.show_bubble(npc, line, 40.0)


## Waits until every enemy is beaten. If you go down, they go back to waiting for you.
func _fight(enemies: Array, label: String) -> bool:
	var total := enemies.size()
	var beaten := [0]
	for n: NPC in enemies:
		n.defeated.connect(func(_n: NPC) -> void: beaten[0] += 1)
	while is_inside_tree() and beaten[0] < total:
		_objective(label, "%d/%d" % [beaten[0], total])
		_track_nearest(enemies)
		await get_tree().physics_frame
		if not is_inside_tree():
			return false
		if not player.is_dead:
			for n: Variant in enemies:
				if is_instance_valid(n) and not n.is_down() and not n.aggressive and n.state != NPC.State.WALK_HOME:
					n.aggressive = true  # picks the fight up again after you respawn
	Fights.last_one(get_tree())
	_clear_track()
	_objective(label, "%d/%d" % [total, total])
	if fight_pause > 0.0:
		await _wait(fight_pause)
	return is_inside_tree()


func _spawn_templars(spots: Array, inside: bool) -> Array[NPC]:
	var out: Array[NPC] = []
	for i in 4:
		var t := People.templar_captain() if i == 3 else People.templar()
		t.aggressive = false
		town.add_child(t)
		var at: Vector3 = spots[i % spots.size()]
		t.place_at(at, _yaw_to(at, player.global_position) if not inside else randf() * TAU)
		out.append(t)
	return out


func _car_park_spots() -> Array[Vector3]:
	return [Vector3(19, 0.15, 10.5), Vector3(20.5, 0.15, 14.5), Vector3(24.5, 0.15, 9.5), Vector3(25.5, 0.15, 15)]


func _ensure_ek() -> void:
	if ek and is_instance_valid(ek):
		return
	ek = People.energy_knight()
	ek.name = "EnergyKnight"
	ek.dialogue = load("res://data/dialogue/energy_knight.dialogue")
	ek.dialogue_cue = "idle"
	town.add_child(ek)
	ek.aggressive = false
	if beat() >= 2:
		var spot := _tavern_spot("ek_morning" if beat() >= 4 else "ek")
		ek.place_at(spot, _tavern_yaw(0.0 if beat() >= 4 else PI))


## Spots inside the Tavern (its local space).
func _tavern_spot(which: String) -> Vector3:
	var b: Node3D = town.get_node("Tavern")
	match which:
		"ek":
			return b.to_global(Vector3(2.0, 0.15, -3.5))  # at the bar
		"greta":
			return b.to_global(Vector3(3.0, 0.15, -5.8))  # behind the bar
		"ek_morning":
			return b.to_global(Vector3(-4.5, 0.15, 5.0))  # by the stairs
	return b.global_position


## A facing (yaw) in the Tavern's frame: 0 = toward its back wall, PI = toward its front.
func _tavern_yaw(local_yaw: float) -> float:
	return (town.get_node("Tavern") as Node3D).global_rotation.y + local_yaw


func _yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)


func _in_tavern() -> bool:
	return _in_box(town.get_node("Tavern"), Vector2(16, 14))


## Is the player inside this building's footprint (local x, z)?
func _in_box(b: Node3D, size: Vector2) -> bool:
	var l := b.to_local(player.global_position)
	return absf(l.x) < size.x * 0.5 and absf(l.z) < size.y * 0.5


func _is_evening() -> bool:
	return Clock.stage >= Clock.Stage.EVENING or Clock.day > 1


## "Wait for the evening": fade out, jump to Evening, fade in.
func _skip_to_evening() -> void:
	var hud: Node = player.get_node("HUD")
	await hud.fade_out(0.8)
	if Clock.stage < Clock.Stage.EVENING:
		Clock.skip_stages(Clock.Stage.EVENING - Clock.stage)
	await hud.fade_in(1.0)


# --- Debug: jump to the start of a beat --------------------------------------------------------

## Sets the story up as it is at the start of beat n (1-13), then reloads the level.
static func jump_to_beat(tree: SceneTree, n: int, path: int = GameState.PlayerClass.KNIGHT) -> void:
	setup_beat(n, path)
	tree.reload_current_scene()


## Sets the story up as it is at the start of beat n (on a class path from 14), without reloading.
static func setup_beat(n: int, path: int = GameState.PlayerClass.KNIGHT) -> void:
	for f: String in STORY_FLAGS:
		GameState.flags.erase(f)
	QuestManager.reset()
	GameState.set_flag("beat", n)
	var steps := {
		2: ["b1_talked", "b1_done"],
		3: ["b1_talked", "b1_done"],
		4: ["b1_talked", "b1_done", "b3_insulted", "b3_done"],
		5: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open"],
		6: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball"],
		7: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys"],
		8: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions"],
		9: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn"],
		10: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn", "b9_met", "b9_pitch", "b9_won"],
		11: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn", "b9_met", "b9_pitch", "b9_won", "b10_met"],
		12: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn", "b9_met", "b9_pitch", "b9_won", "b10_met", "b11_lesson", "b11_done", "spell_magic_bullets"],
		13: ["b1_talked", "b1_done", "b3_insulted", "b3_done", "b4_told", "b4_thieves_beaten", "got_story_job", "jobs_open", "b5_hold", "b5_done", "horses_dead", "spell_fireball", "has_car_keys", "b7_potions", "b8_paid", "hospital_respawn", "b9_met", "b9_pitch", "b9_won", "b10_met", "b11_lesson", "b11_done", "spell_magic_bullets",
			"b12_in", "b12_brew_given", "b12_range", "b12_fireball", "magic_lighter", "b12_smoked", "b12_orb_room", "b12_orb_looked", "b12_done"],
	}
	var wiz := path == GameState.PlayerClass.WIZARD
	var witch := path == GameState.PlayerClass.WITCH
	if n >= 14:
		steps[n] = steps[13] + (["orb_read_archibald", "orb_replied_archibald"] if wiz
			else (["orb_read_unknown", "orb_replied_unknown", "witch_lead", "wc_in", "wc_agreed"] if witch
			else ["orb_read_energyknight", "orb_replied_energyknight"]))
	if witch:
		if n >= 15:
			steps[n] += ["wc_bundle"]
		if n >= 16:
			steps[n] += ["wc_midnight", "wc_ritual_done", "wc_awake", "witch_maiden"]
		if n >= 17:
			steps[n] += ["witch_full", "wd_danced", "wd_slept"]
		if n >= 18:
			steps[n] += ["wf_lesson", "wf_charged", "wf_cast", "wf_done", "spell_frenzy"]
		if n >= 20:
			steps[n] += ["wm_lesson", "wm_done", "wm_cast", "spell_summon"]
		if n >= 22:
			steps[n] += ["wr_lesson", "wr_used", "wr_done", "spell_corruption"]
		if n >= 23:
			steps[n] += ["wl_done"]
	elif wiz:
		if n >= 15:
			steps[n] += ["wg_open", "wg_joined", "met_skeenus", "met_roberto", "wg_mana_homework", "wg_flirted"]
		if n >= 16:
			steps[n] += ["spell_teleport", "spell_divination", "spell_flames", "spell_transfigure"]
	elif n >= 15:
		steps[n] += ["knight_hall_open", "kh_joined", "met_tessa", "met_pym", "pym_introduced", "kh_block_given", "kh_after_block"]
	for f: String in steps.get(n, []):
		GameState.set_flag(f)
	Clock.day = 1 if n <= 3 else 2
	Clock.set_stage(Clock.Stage.EVENING if n == 3 or n == 9 else Clock.Stage.MORNING)
	if n >= 2 and not Inventory.has("energy_drink"):
		Inventory.add("energy_drink")
	if n == 8 and not Inventory.has("strange_potions"):
		Inventory.add("strange_potions")
	if n <= 11 and Inventory.has("revolver"):
		Inventory.remove("revolver", Inventory.count("revolver"))
	if n >= 12 and not Inventory.has("revolver"):
		Inventory.add("revolver")
	if n <= 12 and Inventory.has("personal_orb"):
		Inventory.remove("personal_orb", Inventory.count("personal_orb"))
	if n >= 13 and not Inventory.has("personal_orb"):
		Inventory.add("personal_orb")
	Training.reset()
	for item: String in ["knight_helmet", "knight_sword", "kings_sword", "bobs_letter"]:
		Inventory.remove(item, Inventory.count(item))
		for slot: int in Equipment.slots.keys():
			if Equipment.slots[slot] == item:
				Equipment.slots.erase(slot)
	for item: String in ["wizard_hat", "witch_hat", "sacrificial_blade", "coven_robe", "coven_skirt", "coven_boots", "broodmother_veil", "spider_fang", "blacked_out_shades",
			"grandmas_sweater_knight", "grandmas_sweater_wizard", "stolen_supplies", "cure_potion", "strong_boar_potion", "death_delivery", "mildreds_money", "giant_boar_tusk", "hunters_armor"]:
		Inventory.remove(item, Inventory.count(item))
		for slot: int in Equipment.slots.keys():
			if Equipment.slots[slot] == item:
				Equipment.slots.erase(slot)
	GameState.set_player_class(path if n >= 14 else GameState.PlayerClass.NONE)
	if n >= 14:
		Clock.day = 3
		GameState.set_flag("wg_day" if wiz else "kh_day", 3)
	var look := GameState.appearance.duplicate()
	look["body"] = 1 if witch and n >= 16 else 0
	if look["body"] == 1:
		look["beard"] = 0
	GameState.set_appearance(look)
	Inventory.remove("swaddled_bundle", Inventory.count("swaddled_bundle"))
	if Equipment.slots.is_empty() and not (witch and n >= 16):
		Equipment.reset_to_starting_outfit()
	if witch:
		if n >= 16:
			WitchPath.burn_gear()
		if n >= 17:
			Inventory.add("witch_hat")
			WitchCoven.give_clothes()
			Training.open("esmerelda")
		if n >= 18:
			Inventory.add("sacrificial_blade")
			Training.complete("esmerelda", "frenzy")
		if n >= 20:
			Training.complete("esmerelda", "summoning")
		if n >= 22:
			Training.complete("esmerelda", "corruption")
		return
	if wiz:
		if n >= 15:
			Training.open("archibald")
			Training.complete("archibald", "mana")
			Training.last_day["archibald"] = 2  # yesterday
			Inventory.add("wizard_hat")
		if n >= 16:
			for l: String in ["teleportation", "divination", "conjuration", "transfiguration"]:
				Training.complete("archibald", l)
			Training.last_day["archibald"] = 2
		return
	if n >= 15:
		Training.open("energyknight")
		Training.complete("energyknight", "block")
		Training.last_day["energyknight"] = 2  # the block lesson was yesterday
		Inventory.add("knight_helmet")
		Inventory.add("knight_sword")
		Equipment.equip("knight_sword")
	if n >= 16:
		GameState.set_flag("kh_squire_said")
		for l: String in ["parry", "dodge", "heavy"]:
			Training.complete("energyknight", l)
		Training.last_day["energyknight"] = 2
	# Mentors before the one this beat is about: done, their last lesson yesterday.
	if n >= 19:
		Training.open("rollo")
		Training.complete("rollo", "drive")
		Training.last_day["rollo"] = 2
		for f: String in ["kh_subaru_keys", "kh_subaru_set", "kh_subaru_filled", "kh_subaru_fixed"]:
			GameState.set_flag(f)
	if n >= 20:
		GameState.set_flag("kh_letter")
		GameState.set_flag("knighted")
	if n >= 21:
		GameState.set_flag("templars_beaten")
	if n >= 22:
		GameState.set_flag("templar_bane")
		Inventory.add("kings_sword")
	for pair: Array in [[17, "steve"], [18, "lance"]]:
		if n >= pair[0]:
			Training.open(pair[1])
			for l: String in Training.mentor(pair[1]).lessons:
				Training.complete(pair[1], l)
			Training.last_day[pair[1]] = 2
