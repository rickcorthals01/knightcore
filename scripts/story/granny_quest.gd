class_name GrannyQuest
extends Node
## Granny Smalltowne (GDD §32): she hasn't heard from her grandchildren. Waldo and Nancy own Strange
## Potions in the shady district and have three jobs, in any order: the stolen supplies (seven thugs),
## the unhappy customer (Boris the boar) and the delivery (Mildred the witch). Then the illegal potions
## go on sale, and Granny has a sweater for you. For Knights and Wizards. A child of the StoryDirector.

## In front of her bench; her body sits back on it.
const BENCH := Vector3(-10.9, 0.05, 26.0)
const SIT_BACK := 0.4
const THUGS := 7
## How many of them come at you at once.
const AT_ONCE := 3
const SILVER_THUGS := 30
const SILVER_BOAR := 30
const SILVER_DELIVERY := 50
const DONE_FLAGS := ["gq_thugs_done", "gq_boar_done", "gq_delivery_done"]

var director: StoryDirector
var granny: NPC
var waldo: NPC
var nancy: NPC
var thugs: Array = []
var box: QuestProp
var boris: NPC
var mildred: NPC
var _timer := 0.0


func _ready() -> void:
	EventBus.dialogue_ended.connect(_on_talked)


## Knights and Wizards: the sweater is made for one of them.
static func available() -> bool:
	return GameState.player_class in [GameState.PlayerClass.KNIGHT, GameState.PlayerClass.WIZARD]


static func active() -> bool:
	return available() and _is("gq_started") and not _is("gq_done")


static func _is(flag: String) -> bool:
	return bool(GameState.get_flag(flag))


static func jobs_done() -> int:
	return DONE_FLAGS.filter(func(f: String) -> bool: return _is(f)).size()


func _shop() -> Node3D:
	return director._city_building("StrangePotions")


func _squat() -> Node3D:
	return director._city_building("Squat")


static func _in(b: Node3D, at: Vector2) -> Vector3:
	return b.to_global(Vector3(at.x, City.WALK_TOP + 0.05, at.y))


static func _wild(s: float, u: float) -> Vector3:
	var p := RoadPath.point(s, u)
	p.y = RoadRegion.height(s, u) + 0.1
	return p


static func mildred_at() -> Vector3:
	return _wild(RoadRegion.mildred_s(), RoadRegion.MILDRED_U)


static func boris_at() -> Vector3:
	return _wild(RoadRegion.boris_s(), RoadRegion.BORIS_U)


static func shop_at() -> Vector3:
	return City.to_world(Vector3(City.STRANGE_POTIONS.x * City.K, 0.3, City.STRANGE_POTIONS.y * City.K))


static func squat_at() -> Vector3:
	return City.to_world(Vector3(City.SQUAT.x * City.K, 0.3, City.SQUAT.y * City.K))


func _physics_process(delta: float) -> void:
	_timer -= delta
	if _timer > 0.0 or director == null or not is_instance_valid(director.player):
		return
	_timer = 0.25
	_granny()
	var s := _shop()
	if s:
		_shopkeepers(s)
	var q := _squat()
	if q:
		_thugs(q)
	_boris()
	_mildred()
	_track()


# --- Granny ------------------------------------------------------------------------------------------

func _granny() -> void:
	if not is_instance_valid(granny):
		granny = People.granny()
		director.town.add_child(granny)
		granny.place_at(BENCH, -PI * 0.5)
		granny._body.position.z = SIT_BACK
		_knitting(granny)
	granny.dialogue_cue = _granny_cue()


func _granny_cue() -> String:
	if GameState.player_class == GameState.PlayerClass.WITCH:
		return "granny_witch"
	if not available():
		return "granny_idle"
	if _is("gq_done"):
		return "granny_after"
	if _is("gq_thanks"):
		return "granny_done"
	return "granny_waiting" if _is("gq_started") else "granny_offer"


## Two needles and the sweater on her lap, and a ball of wool.
func _knitting(n: NPC) -> void:
	var wool := ShopKit.clean(Color(0.42, 0.1, 0.2))
	var k := Node3D.new()
	k.name = "Knitting"
	n.add_child(k)
	k.position = Vector3(0, 0.66, SIT_BACK - 0.27)
	ShopKit._block(k, Vector3.ZERO, Vector3(0.26, 0.03, 0.2), wool)
	ShopKit._block(k, Vector3(0.0, -0.08, -0.11), Vector3(0.24, 0.17, 0.03), wool)
	for s: float in [-1.0, 1.0]:
		ShopKit._round(k, Vector3(s * 0.07, 0.09, 0.02), 0.006, 0.006, 0.26, ShopKit.clean(Color(0.85, 0.85, 0.88)), 6, Vector3(0.5, 0, s * 0.7))
	var ball := SphereMesh.new()
	ball.radius = 0.09
	ball.height = 0.18
	WorldLook.mesh(k, ball, Vector3(0.46, -0.07, 0.25), ShopKit.clean(Color(0.5, 0.14, 0.25)))


# --- The shop ----------------------------------------------------------------------------------------

func _shopkeepers(s: Node3D) -> void:
	if not is_instance_valid(nancy):
		nancy = People.nancy()
		s.get_parent().add_child(nancy)
		People.goggles(nancy, Color(1.0, 0.55, 0.9))
		nancy.place_at(_in(s, PotionShop.NANCY_AT), s.global_rotation.y + PI)
		waldo = People.waldo()
		s.get_parent().add_child(waldo)
		People.goggles(waldo, Color(0.5, 1.0, 0.35))
		waldo.place_at(_in(s, PotionShop.WALDO_AT), s.global_rotation.y + PI)
	var cue := _shop_cue()
	waldo.dialogue_cue = cue
	nancy.dialogue_cue = cue


func _shop_cue() -> String:
	if not available() or not _is("gq_started"):
		return "shop_stranger"
	if not _is("gq_met"):
		return "shop_meet"
	if _is("gq_thanks"):
		return "shop_friend"
	if _is("gq_thugs_box") and not _is("gq_thugs_done"):
		return "thugs_handin"
	if _is("gq_boar_back") and not _is("gq_boar_done"):
		return "boar_handin"
	if _is("gq_witch_beaten") and not _is("gq_delivery_done"):
		return "witch_handin"
	if _is("gq_boar_angry") and not _is("gq_boar_second"):
		return "boar_shop"
	if jobs_done() == 3:
		return "shop_thanks"
	if _is("gq_thugs") and _is("gq_boar") and _is("gq_delivery"):
		return "shop_busy"
	return "shop_jobs"


# --- A. The stolen supplies --------------------------------------------------------------------------

func _thugs(q: Node3D) -> void:
	if not _is("gq_thugs") or _is("gq_thugs_box") or not available():
		return
	if not is_instance_valid(box):
		box = QuestProp.make("Take the box", Vector3(0.7, 0.55, 0.55), Color(0.55, 0.4, 0.25))
		box.used.connect(_take_box)
		q.add_child(box)
		box.position = PotionShop.BOX_AT + Vector3(0, 0.28, 0)
	box.locked = not _is("gq_thugs_beaten")
	if _is("gq_thugs_beaten"):
		return
	if thugs.is_empty() or not thugs.all(func(n: Variant) -> bool: return is_instance_valid(n)):
		_clear_thugs()
		for i in THUGS:
			var n := People.squat_thug(i)
			q.get_parent().add_child(n)
			var at: Vector2 = PotionShop.THUGS_AT[i]
			n.place_at(_in(q, at), q.global_rotation.y + PI)
			thugs.append(n)
	if not _is("gq_thugs_fight"):
		return
	var up := thugs.filter(_still_fighting)
	if up.is_empty():
		GameState.flags.erase("gq_thugs_fight")
		GameState.set_flag("gq_thugs_beaten")
		director._bark(thugs[0], "Fine... take it... it's a terrible chair...")
		return
	# You went down, left, or loaded a save: they're back inside, and you can have another go.
	# (Nearer than NPC.CLEAR_AWAY_DISTANCE, or the beaten ones would go first.)
	if director.player.is_dead or (thugs[0] as NPC).team != "hostile" or _far(q.global_position, 24.0):
		GameState.flags.erase("gq_thugs_fight")
		_clear_thugs()
		return
	# A few at a time; the rest watch.
	for n: NPC in up.slice(0, AT_ONCE):
		if not n.aggressive:
			n.aggressive = true
			n.target = director.player


static func _still_fighting(n: Variant) -> bool:
	return is_instance_valid(n) and (n as NPC).health > 0.0


func thugs_left() -> int:
	return thugs.filter(_still_fighting).size()


func _clear_thugs() -> void:
	for n: Variant in thugs:
		if is_instance_valid(n):
			if (n as NPC)._ragdoll:
				(n as NPC)._ragdoll.queue_free()
			n.queue_free()
	thugs.clear()


func _take_box() -> void:
	if _is("gq_thugs_box"):
		return
	GameState.set_flag("gq_thugs_box")
	box.queue_free()
	box = null
	_give("stolen_supplies")


# --- B. The boar -------------------------------------------------------------------------------------

func _boris() -> void:
	if not available() or not _is("gq_boar"):
		return
	var r := director.wizard_quests._region(RoadRegion.boris_s())
	if r == null:
		return
	var as_boar := not _is("gq_boar_human") or _is("gq_boar_back")
	if is_instance_valid(boris) and (boris.form != "") != as_boar:
		PotionShop.puff(r, boris.global_position + Vector3.UP * 0.8, Color(0.7, 0.45, 0.9))
		boris.queue_free()
		boris = null
	if not is_instance_valid(boris):
		boris = People.boris(as_boar)
		r.add_child(boris)
		_face_road(boris, boris_at(), RoadRegion.boris_s())
	boris.dialogue_cue = _boris_cue()


func _boris_cue() -> String:
	if _is("gq_boar_back"):
		return "boar_after"
	if _is("gq_boar_second"):
		return "boar_again"
	if _is("gq_boar_angry"):
		return "boar_human_wait"
	return "boar_human" if _is("gq_boar_human") else "boar_first"


# --- C. The delivery ---------------------------------------------------------------------------------

func _mildred() -> void:
	if not available() or not _is("gq_delivery") or _is("gq_witch_beaten"):
		return
	var r := director.wizard_quests._region(RoadRegion.mildred_s())
	if r == null:
		return
	if not is_instance_valid(mildred):
		mildred = People.mildred()
		r.add_child(mildred)
		_face_road(mildred, mildred_at(), RoadRegion.mildred_s())
	if not _is("gq_witch_fight"):
		mildred.dialogue_cue = "witch_again" if _is("gq_witch_paid") else "witch_meet"
		return
	if mildred.team == "hostile" and not _still_fighting(mildred):
		GameState.flags.erase("gq_witch_fight")
		GameState.set_flag("gq_witch_beaten")
		director._bark(mildred, "Should have... worn... the mask...")
		return
	if director.player.is_dead or mildred.team != "hostile" or _far(mildred_at(), 60.0):
		GameState.flags.erase("gq_witch_fight")
		mildred.queue_free()
		mildred = null


# --- Progress ----------------------------------------------------------------------------------------

func _on_talked(npc_id: String) -> void:
	if not active() and not _is("gq_done"):
		return
	match npc_id:
		"waldo", "nancy":
			if _is("gq_boar") and not _is("gq_boar_human"):
				_give("cure_potion")
			if _is("gq_boar_second") and not _is("gq_boar_back"):
				_give("strong_boar_potion")
			if _is("gq_delivery") and not _is("gq_witch_paid"):
				_give("death_delivery")
			_hand_in("gq_thugs_done", "stolen_supplies", SILVER_THUGS)
			_hand_in("gq_boar_done", "", SILVER_BOAR)
			_hand_in("gq_delivery_done", "mildreds_money", SILVER_DELIVERY)
			if _is("gq_thanks") and not _is("gq_potions_told"):
				GameState.set_flag("gq_potions_told")
				_hud().notify("New potions for sale")
		"squat_thug":
			if _is("gq_thugs_fight"):
				for n: NPC in thugs:
					_turn_on_you(n)
		"boris":
			if _is("gq_boar_human"):
				_take("cure_potion")
			if _is("gq_boar_back"):
				_take("strong_boar_potion")
		"mildred":
			if _is("gq_witch_fight") and is_instance_valid(mildred):
				if not _is("gq_witch_paid"):
					GameState.set_flag("gq_witch_paid")
					_take("death_delivery")
					_give("mildreds_money")
				_turn_on_you(mildred)
				mildred.aggressive = true
				mildred.target = director.player
		"granny":
			if _is("gq_done") and not _is("gq_sweater"):
				GameState.set_flag("gq_sweater")
				_give(sweater())


static func sweater() -> String:
	return "grandmas_sweater_knight" if GameState.player_class == GameState.PlayerClass.KNIGHT else "grandmas_sweater_wizard"


## Pays for a job once, when its flag is set.
func _hand_in(flag: String, item: String, silver: int) -> void:
	if not _is(flag) or _is(flag + "_paid"):
		return
	GameState.set_flag(flag + "_paid")
	if item != "":
		_take(item)
	_hud().notify("+%s" % ModifierText.money(PlayerStats.earn_reward(silver)))


func _give(item: String) -> void:
	if not Inventory.has(item):
		Inventory.add(item)
		_hud().notify("Got %s" % Database.get_item(item).display_name)


func _take(item: String) -> void:
	Inventory.remove(item, Inventory.count(item))


## Your hits land now, and so do theirs (they fight back; aggressive ones come for you).
func _turn_on_you(n: NPC) -> void:
	n.story_person = false
	n.team = "hostile"
	n.can_die = false
	n.stay_down_when_beaten = true
	n.add_to_group("fighters")


func _far(at: Vector3, limit: float) -> bool:
	return director.player.global_position.distance_to(at) > limit


func _face_road(n: NPC, at: Vector3, s: float) -> void:
	var d := RoadPath.centre(s) - at
	n.place_at(at, atan2(-d.x, -d.z))


func _hud() -> Node:
	return director.player.get_node("HUD")


# --- The tracker and the icons -----------------------------------------------------------------------

func _track() -> void:
	var lines: Array[String] = []
	var at: Array[Vector3] = []
	if active():
		var to_shop := false
		if _is("gq_thanks"):
			lines.append("Granny: tell her the good news")
			at.append(BENCH)
		elif not _is("gq_met"):
			lines.append("Granny: find Waldo and Nancy in the City")
			to_shop = true
		elif jobs_done() == 3:
			lines.append("Granny: talk to Waldo")
			to_shop = true
		else:
			lines.append("Granny: help Waldo and Nancy, %d/3" % jobs_done())
			to_shop = not (_is("gq_thugs") and _is("gq_boar") and _is("gq_delivery"))
		if _is("gq_thugs") and not _is("gq_thugs_done"):
			if _is("gq_thugs_box"):
				lines.append("Stolen supplies: bring the box back")
				to_shop = true
			else:
				at.append(squat_at())
				if _is("gq_thugs_beaten"):
					lines.append("Stolen supplies: take the box")
				elif _is("gq_thugs_fight"):
					lines.append("Stolen supplies: beat the thugs, %d/%d" % [THUGS - thugs_left(), THUGS])
				else:
					lines.append("Stolen supplies: go to the squat")
		if _is("gq_boar") and not _is("gq_boar_done"):
			if _is("gq_boar_back"):
				lines.append("Unhappy customer: tell Waldo")
				to_shop = true
			elif _is("gq_boar_angry") and not _is("gq_boar_second"):
				lines.append("Unhappy customer: get another potion")
				to_shop = true
			else:
				lines.append("Unhappy customer: " + ("give Boris the potion" if _is("gq_boar_second") else "talk to him" if _is("gq_boar_human") else "find the boar"))
				at.append(boris_at())
		if _is("gq_delivery") and not _is("gq_delivery_done"):
			if _is("gq_witch_beaten"):
				lines.append("Delivery: bring the money back")
				to_shop = true
			else:
				lines.append("Delivery: " + ("beat Mildred" if _is("gq_witch_paid") else "bring it to the witch"))
				at.append(mildred_at())
		if to_shop:
			at.append(shop_at())
	QuestManager.set_quest("granny", lines, at, _is("gq_thugs_fight") and not _is("gq_thugs_beaten"))


## Who has an icon above their head: NPC -> "new" or "done" (QuestIcons).
func icons() -> Dictionary:
	var out := {}
	if not available():
		return out
	for pair: Array in [[granny, {"granny_offer": "new", "granny_done": "done"}],
			[waldo, {"shop_meet": "new", "shop_jobs": "new", "boar_shop": "new", "thugs_handin": "done", "boar_handin": "done", "witch_handin": "done", "shop_thanks": "done"}],
			[boris, {"boar_first": "new", "boar_human": "new", "boar_again": "done"}],
			[mildred, {"witch_meet": "done", "witch_again": "new"}],
			[thugs[0] if not thugs.is_empty() else null, {"thugs_start": "new"}]]:
		if is_instance_valid(pair[0]) and pair[1].has((pair[0] as NPC).dialogue_cue):
			out[pair[0]] = pair[1][(pair[0] as NPC).dialogue_cue]
	return out
