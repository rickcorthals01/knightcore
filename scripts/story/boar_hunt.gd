class_name BoarHunt
extends Node
## The Boar Hunt (GDD §36.3): 20 boars, the tracks of a special one to the Mana Well, pulling it out, the
## wild boars on the steps, 30 more in the Stone Meadow, and the giant boar. For every class. One flag says
## how far you are (STAGES). A child of the StoryDirector.

const FLAG := "boar_hunt"
## hunt: kill 20 and go back. track: the prints to the well. rescue: pull it out. ambush: three groups.
## trail: the wet prints. meadow: talk. cull: kill 30 and talk. boss. beaten: talk. tusk: take it.
const STAGES := ["", "hunt", "track", "rescue", "ambush", "trail", "meadow", "cull", "boss", "beaten", "tusk", "done"]
const HUNT := 20
const CULL := 30
const SILVER := 100
const WAVES := [3, 4, 5]
## How many are in the meadow at once.
const AT_ONCE := 8
const LINES := "res://data/dialogue/boar_hunt.dialogue"

## On the well's map: which way the boar hangs over the edge, and where the hunter waits.
const RIM := Vector2(-0.5, 0.866)
const BY_WELL := ManaWell.WELL + Vector2(-10.2, 9.4)
const BY_MEADOW := Vector2(144, 237)
const PULLS := 6.0

var director: StoryDirector
## The hunter by the well or the meadow (at the lodge he's one of the lodge's people).
var hunter: NPC
var boars: Array = []
var boss: GiantBoar
## The boar in the well, and what you pull.
var stuck: Node3D
var pull: QuestProp
var tusk: QuestProp
var _pulled := 0.0
var _wave := 0
var _wave_timer := 0.0
var _timer := 0.0
var _going := false
var _knockout := false
var _laid: Dictionary = {}  # what -> its prints
var _carcass: Node3D


func _ready() -> void:
	EventBus.dialogue_ended.connect(_on_talked)


static func stage() -> String:
	return str(GameState.flags.get(FLAG, ""))


static func at_least(s: String) -> bool:
	return STAGES.find(stage()) >= STAGES.find(s)


func _go(s: String) -> void:
	GameState.set_flag(FLAG, s)
	GameState.flags.erase("bh_trail")


## Boars and Tuskers you beat since this part began.
static func count() -> int:
	return HubQuests.beaten_count("boar") + HubQuests.beaten_count("tusker") - int(GameState.flags.get("bh_from_" + stage(), 0))


## How many prints of this trail you've found.
static func found() -> int:
	return int(GameState.flags.get("bh_trail", 0))


func _streamer() -> RegionStreamer:
	return director.get_tree().get_first_node_in_group("region_streamer") as RegionStreamer


func _lodge() -> HuntersLodge:
	var s := _streamer()
	return s.lodge if s and is_instance_valid(s.lodge) and s.lodge.ready_to_use else null


func _well() -> ManaWell:
	var s := _streamer()
	return s.well if s and is_instance_valid(s.well) and s.well.ready_to_use else null


func _physics_process(delta: float) -> void:
	if director == null or not is_instance_valid(director.player):
		return
	if _pulled > 0.0 and _pulled < PULLS:
		_pulled = maxf(0.0, _pulled - delta * 0.8)  # it slips back
	_place_stuck()
	_wave_timer -= delta
	_timer -= delta
	if _timer > 0.0:
		return
	_timer = 0.25
	if stage() in ["hunt", "cull"] and not GameState.flags.has("bh_from_" + stage()):
		GameState.flags["bh_from_" + stage()] = HubQuests.beaten_count("boar") + HubQuests.beaten_count("tusker")
	var l := _lodge()
	if l:
		_at_lodge(l)
	var w := _well()
	if w:
		_at_well(w)
	if stage() == "track":
		_follow(track_spots(), 11.0, 22.0)
	_prints(l, w)
	_set_knockout(w != null and ((stage() == "ambush" and _wave > 0) or (stage() == "boss" and is_instance_valid(boss))))
	_track()


func _player_at() -> Vector3:
	return director.player.global_position


static func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _near(w: HubZone, p: Vector2, reach: float) -> bool:
	return w.land.to_map(_player_at()).distance_to(p) < reach


# --- The hunter -------------------------------------------------------------------------------------------

func _at_lodge(l: HuntersLodge) -> void:
	for n: Node in l.get_children():
		if not n is NPC or (n as NPC).npc_id != "hunter_1":
			continue
		var h := n as NPC
		if at_least("track") and not at_least("done"):
			if not _going:
				h.queue_free()  # he's at the well
			return
		var cue := _lodge_cue()
		h.dialogue = load(LINES) if cue != "" else null
		h.dialogue_cue = cue
		return


func _lodge_cue() -> String:
	match stage():
		"":
			return "hunt_offer" if GameState.player_class != GameState.PlayerClass.NONE else ""
		"hunt":
			return "hunt_return" if count() >= HUNT else "hunt_waiting"
	return ""


func _at_well(w: ManaWell) -> void:
	_carcass_here(w)
	if not at_least("track") or at_least("done"):
		if is_instance_valid(hunter) and at_least("done") and not _near(w, w.land.to_map(hunter.global_position), 60.0):
			hunter.queue_free()
		return
	var at := BY_MEADOW if at_least("meadow") or (stage() == "trail" and not _near(w, BY_WELL, 35.0)) else BY_WELL
	if not is_instance_valid(hunter):
		hunter = _make_hunter()
		w.add_child(hunter)
		hunter.set_meta("at", Vector2.ZERO)
	if hunter.get_meta("at") != at:
		hunter.set_meta("at", at)
		var d := (ManaWell.WELL if at == BY_WELL else ManaWell.STONES) - at
		hunter.place_at(w.land.spot(at, 1.45 if at == BY_WELL else 0.15), atan2(-d.x, -d.y))
	hunter.dialogue_cue = _well_cue()
	match stage():
		"track":
			if _near(w, ManaWell.WELL, 46.0):
				_go("rescue")
				_say("A boar has fallen into the well, help it out!")
		"rescue":
			_rescue(w)
		"ambush":
			_ambush(w)
		"trail":
			_follow(well_spots(), 8.0, 8.0)
			if _near(w, ManaWell.STONES, 27.0):
				_go("meadow")
		"cull":
			_cull(w)
		"boss":
			_boss(w)


func _well_cue() -> String:
	match stage():
		"cull":
			return "cull_done" if count() >= CULL else "cull_waiting"
	return stage()


func _make_hunter() -> NPC:
	var h: Array = HuntersLodge.HUNTERS[0]
	var n := NPC.new()
	n.npc_id = "hunter_1"
	n.name = "BoarHunter"
	n.display_name = "Hunter"
	n.body_color = h[2]
	n.legs_color = Color(0.24, 0.19, 0.14)
	n.look = Looks.from_choice(h[1])
	n.dialogue = load(LINES)
	n.story_person = true
	return n


func _say(line: String) -> void:
	if is_instance_valid(hunter):
		director._bark(hunter, line)


func _on_talked(npc_id: String) -> void:
	if npc_id != "hunter_1":
		return
	match stage():
		"track":
			_walk_off()
		"boss":
			_timer = 0.0


## He goes ahead, down the yard to his truck.
func _walk_off() -> void:
	var l := _lodge()
	if l == null or _going:
		return
	for n: Node in l.get_children():
		if n is NPC and (n as NPC).npc_id == "hunter_1":
			_going = true
			(n as NPC).dialogue = null
			await director._walk_off(n, [l.land.spot(Vector2(182, 170), 0.1), l.land.spot(Vector2(162, 180), 0.1), l.land.spot(Vector2(112, 182), 0.1), l.land.spot(Vector2(70, 196), 0.1)])
			_going = false
			return


# --- The footprints ---------------------------------------------------------------------------------------

## Every point of the trail to the well.
static func track_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var l := HuntersLodge.get_land()
	for p: Vector2 in BoarTracks.LODGE_WAY:
		out.append(l.spot(p) if l.ready else l.frame * Vector3(p.x, 0, p.y))
	out.append_array(BoarTracks.road_spots())
	out.append(ManaWell.get_land().frame * Vector3(BY_WELL.x, 1.5, BY_WELL.y))
	return out


static func well_spots() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p: Vector2 in BoarTracks.WELL_WAY:
		out.append(ManaWell.get_land().frame * Vector3(p.x, 0.5, p.y))
	return out


## You're at a point further on: everything up to there counts as found.
func _follow(spots: Array[Vector3], on_foot: float, driving: float) -> void:
	var reach := driving if director.player.get("car") != null or spots.size() > 20 and found() >= BoarTracks.LODGE_WAY.size() else on_foot
	for i in range(spots.size() - 1, found() - 1, -1):
		if _flat(_player_at(), spots[i]) < reach:
			GameState.flags["bh_trail"] = i + 1
			return


func _prints(l: HuntersLodge, w: ManaWell) -> void:
	var tracking := stage() == "track"
	_keep("lodge", tracking and l != null, func() -> Node3D: return BoarTracks.lay_line(l, l.land, BoarTracks.LODGE_WAY, false))
	_keep("well", stage() == "trail" and w != null, func() -> Node3D: return BoarTracks.lay_line(w, w.land, BoarTracks.WELL_WAY, true))
	var all := BoarTracks.patches()
	var spots := BoarTracks.road_spots()
	for i in all.size():
		var far := _flat(_player_at(), spots[i]) if tracking else INF
		if far < 240.0 or _laid.has(i):
			_keep(i, far < 300.0, func() -> Node3D: return BoarTracks.lay_patch(director.town, all[i]))


## Makes it when it should be there, and takes it away when it shouldn't.
func _keep(what: Variant, wanted: bool, make: Callable) -> void:
	var have: bool = _laid.has(what) and is_instance_valid(_laid[what])
	if wanted and not have:
		_laid[what] = make.call()
	elif not wanted and _laid.has(what):
		if have:
			(_laid[what] as Node).queue_free()
		_laid.erase(what)


# --- Out of the well --------------------------------------------------------------------------------------

func _rescue(w: ManaWell) -> void:
	if is_instance_valid(stuck):
		return
	stuck = Node3D.new()
	stuck.name = "BoarInWell"
	w.add_child(stuck)
	stuck.add_child(Forms.make("white_boar"))
	pull = QuestProp.make("Pull", Vector3(2.4, 1.8, 1.0), Color.WHITE)
	(pull.get_child(0) as MeshInstance3D).visible = false
	pull.used.connect(_on_pull)
	w.add_child(pull)
	var d := Vector3(RIM.x, 0, RIM.y)
	pull.position = Vector3(ManaWell.WELL.x, 2.6, ManaWell.WELL.y) + d * 12.0
	pull.rotation.y = atan2(d.x, d.z)
	_pulled = 0.0


## It hangs over the edge, and comes up as you pull.
func _place_stuck() -> void:
	if not is_instance_valid(stuck) or _pulled >= PULLS:
		return
	var up := _pulled / PULLS
	var d := Vector3(RIM.x, 0, RIM.y)
	var kick := sin(Time.get_ticks_msec() * 0.012)
	stuck.position = Vector3(ManaWell.WELL.x, lerpf(1.75, 2.35, up) + 0.06 * kick, ManaWell.WELL.y) + d * lerpf(10.4, 11.3, up)
	stuck.rotation = Vector3(lerpf(0.62, 0.3, up), atan2(-d.x, -d.z), 0.07 * kick)


func _on_pull() -> void:
	if _pulled >= PULLS:
		return
	_pulled += 1.0
	if _pulled >= PULLS:
		_out()


## Over the edge, down the steps and away.
func _out() -> void:
	var w := _well()
	pull.queue_free()
	GameState.set_flag(FLAG, "ambush")
	_wave = 0
	_wave_timer = 4.0
	_say("You helped it out, but it got scared and ran away!")
	var d := Vector3(RIM.x, 0, RIM.y)
	var land := Vector3(ManaWell.WELL.x, 1.25, ManaWell.WELL.y) + d * 14.2
	var t := stuck.create_tween()
	t.tween_property(stuck, "position", (stuck.position + land) * 0.5 + Vector3(0, 1.6, 0), 0.3)
	t.parallel().tween_property(stuck, "rotation:x", -0.3, 0.3)
	t.tween_property(stuck, "position", land, 0.3)
	await t.finished
	if not is_instance_valid(w) or not is_instance_valid(stuck):
		return
	var n := People.animal("white_boar")
	n.team = "town"
	n.aggressive = false
	n.story_person = true
	n.can_die = false
	w.add_child(n)
	n.place_at(stuck.global_position + Vector3.UP * 0.1, stuck.global_rotation.y)
	shine(n)
	stuck.queue_free()
	for p: Vector2 in BoarTracks.WELL_WAY.slice(0, 4):
		n.walk_to(w.land.spot(p, 0.2))
		await n.arrived
		if not is_instance_valid(n):
			return
	n.queue_free()


## What it drank shows.
static func shine(n: Node3D) -> void:
	var l := OmniLight3D.new()
	l.light_color = ManaWell.CYAN
	l.light_energy = 3.0
	l.omni_range = 7.0
	l.position.y = 1.4
	n.add_child(l)


# --- Wild boars -------------------------------------------------------------------------------------------

func _alive() -> Array:
	boars = boars.filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as NPC).state != NPC.State.DEAD)
	return boars


func _clear_boars() -> void:
	for n: NPC in _alive():
		n.queue_free()
	boars.clear()


func _ambush(w: ManaWell) -> void:
	if not _near(w, ManaWell.WELL, 80.0):
		_clear_boars()
		_wave = 0
		return
	if _wave == 0 and not _near(w, ManaWell.WELL, 45.0) or director.player.is_dead or not _alive().is_empty():
		return
	if _wave_timer > 0.0:
		return
	if _wave >= WAVES.size():
		_wave = 0
		_go("trail")
		_say("Track down the boar that escaped! I'll catch up.")
		return
	for i in WAVES[_wave]:
		_boar(w, ManaWell.WELL, 34.0, randf() * TAU)
	_wave += 1
	_wave_timer = 2.5


## One more of them, this far from a middle point.
func _boar(w: ManaWell, middle: Vector2, far: float, angle: float) -> NPC:
	var shape := SphereShape3D.new()
	shape.radius = 0.8
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = shape
	var p := middle
	for attempt in 20:
		p = middle + Vector2.from_angle(angle + attempt * 0.5) * (far - attempt * 0.4)
		q.transform = Transform3D(Basis.IDENTITY, w.land.spot(p, 1.4))
		if not w.land.is_blocked(p, 1.0) and w.land.value(w.land.stream, p) > 3.5 and w.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
			break
	var n := People.animal("boar")
	n.team = "hostile"
	n.aggressive = true
	n.sight = 95.0
	n.slow_eyes = true
	w.add_child(n)
	var d := middle - p
	n.place_at(w.land.spot(p, 0.2), atan2(-d.x, -d.y))
	boars.append(n)
	return n


func _cull(w: ManaWell) -> void:
	if not _near(w, ManaWell.STONES, 75.0):
		_clear_boars()
		return
	if not _near(w, ManaWell.STONES, 45.0) or count() >= CULL or director.player.is_dead:
		return
	var there := _alive().size() + _grazing(w).size()
	if there < mini(AT_ONCE, CULL - count()):
		# From the side where you aren't.
		var away := ManaWell.STONES - w.land.to_map(_player_at())
		_boar(w, ManaWell.STONES, 29.0, away.angle() + randf_range(-1.1, 1.1))


## The meadow's own boars.
func _grazing(w: ManaWell) -> Array:
	return (w.crowd.people.get("boars", []) as Array).filter(func(n: Variant) -> bool: return is_instance_valid(n) and (n as NPC).state != NPC.State.DEAD)


# --- The giant boar ---------------------------------------------------------------------------------------

func _boss(w: ManaWell) -> void:
	if is_instance_valid(boss):
		if not _near(w, ManaWell.STONES, 120.0):
			_reset_boss()
		return
	if not _near(w, ManaWell.STONES, 45.0) or director.player.is_dead:
		return
	for n: NPC in _alive() + _grazing(w):  # the others run for it
		var d := w.land.to_map(n.global_position) - ManaWell.STONES
		n.leave(w.land.spot(ManaWell.STONES + d.normalized() * 60.0))
	boars.clear()
	GiantBoar.mend_stones(get_tree())
	boss = GiantBoar.make()
	w.add_child(boss)
	var from := (ManaWell.STONES - w.land.to_map(_player_at())).normalized() * 12.0
	boss.place_at(w.land.spot(ManaWell.STONES + from, 0.3), atan2(from.x, from.y))
	shine(boss)
	PotionShop.puff(w, boss.global_position + Vector3.UP, ManaWell.CYAN)
	boss.defeated.connect(_boss_down)


func _reset_boss() -> void:
	if is_instance_valid(boss):
		boss.queue_free()
	boss = null
	GiantBoar.mend_stones(get_tree())


func _boss_down(n: NPC) -> void:
	var w := _well()
	if w == null:
		return
	var p := w.land.to_map(n.global_position)
	GameState.flags["bh_fell"] = [p.x, p.y, n.rotation.y]
	_go("beaten")
	_carcass_here(w)
	boss = null
	n.queue_free()


## Where it fell, until you've been away.
func _carcass_here(w: ManaWell) -> void:
	if not stage() in ["beaten", "tusk"] or is_instance_valid(_carcass):
		if is_instance_valid(tusk):
			tusk.locked = stage() != "tusk"
		return
	var at: Array = GameState.flags.get("bh_fell", [ManaWell.STONES.x, ManaWell.STONES.y, 0.0])
	var p := Vector2(at[0], at[1])
	_carcass = Node3D.new()
	_carcass.name = "FallenBoar"
	w.add_child(_carcass)
	_carcass.position = w.land.local(p)
	_carcass.rotation.y = float(at[2])
	var f := Forms.make("giant_boar")
	_carcass.add_child(f)
	f.rotation.z = PI * 0.5
	f.position = Vector3(1.9, 1.05, 0)
	var k := OrcKit.new(_carcass, "Fallen")
	k.solid(Vector3(-0.4, 0.9, 0), Vector3(2.8, 1.8, 5.0))
	k.done()
	tusk = QuestProp.make("Take the tusk", Vector3(2.6, 2.0, 2.0), Color.WHITE)
	(tusk.get_child(0) as MeshInstance3D).visible = false
	_carcass.add_child(tusk)
	tusk.position = Vector3(0.2, 1.0, -3.4)
	tusk.locked = stage() != "tusk"
	tusk.used.connect(_take_tusk)


func _take_tusk() -> void:
	if stage() != "tusk":
		return
	tusk.locked = true
	GameState.set_flag("boar_hunt_done")
	_go("done")
	Inventory.add("giant_boar_tusk")
	var hud := director.player.get_node("HUD")
	hud.notify("Got %s, +%s" % [Database.get_item("giant_boar_tusk").display_name, ModifierText.money(PlayerStats.earn_reward(SILVER))])
	hud.notify("For sale at the Pelt Shed: %s" % Database.get_item("hunters_armor").display_name)
	if is_instance_valid(hunter):
		hunter.dialogue_cue = "done"
	_say("Feel free to return to the hunters lodge soon. We will be making a lot of pelts out of this one.")


# --- Going down -------------------------------------------------------------------------------------------

## In these two fights you wake up by the hunter and try again.
func _set_knockout(on: bool) -> void:
	if on == _knockout:
		return
	_knockout = on
	director.player.knockout_only = on
	if on:
		director.player.knocked_out.connect(_woke_up)
	else:
		director.player.knocked_out.disconnect(_woke_up)


func _woke_up() -> void:
	var w := _well()
	_clear_boars()
	_reset_boss()
	_wave = 0
	_wave_timer = 4.0
	if w == null:
		return
	var p := BY_WELL + Vector2(1.6, 1.2) if stage() == "ambush" else BY_MEADOW + Vector2(-2.0, 2.0)
	director.player.global_position = w.land.spot(p, 1.5 if stage() == "ambush" else 0.3)
	_say("You're alive! Try again.")


# --- The tracker and the icons ----------------------------------------------------------------------------

func _track() -> void:
	var line := ""
	var at: Variant = null
	var hub := ManaWell.get_land()
	match stage():
		"hunt":
			if count() >= HUNT:
				line = "go back to the hunters"
				at = HuntersLodge.get_land().frame * Vector3(HuntersLodge.FIRE.x, 1.0, HuntersLodge.FIRE.y)
			else:
				line = "hunt boars, %d/%d" % [count(), HUNT]
		"track":
			line = "follow the footprints"
			var spots := track_spots()
			at = spots[mini(found(), spots.size() - 1)]
		"rescue":
			line = "pull the boar out of the well"
			at = hub.frame * Vector3(ManaWell.WELL.x + RIM.x * 12.0, 2.6, ManaWell.WELL.y + RIM.y * 12.0)
		"ambush":
			line = "survive"
			if not _alive().is_empty():
				line = "survive, %d left" % _alive().size()
			elif _wave == 0 and _wave_timer < -1.0:
				at = hub.frame * Vector3(BY_WELL.x, 1.5, BY_WELL.y)
		"trail":
			line = "follow the wet footprints"
			var spots := well_spots()
			at = spots[mini(found(), spots.size() - 1)]
		"meadow":
			line = "talk to the hunter"
		"cull":
			line = "talk to the hunter" if count() >= CULL else "cull the boars, %d/%d" % [count(), CULL]
			if count() < CULL:
				at = hub.frame * Vector3(ManaWell.STONES.x, 1.5, ManaWell.STONES.y)
		"boss":
			line = "beat the giant boar"
			if is_instance_valid(boss):
				line = "it's dizzy, hit it" if boss.mode == GiantBoar.Mode.DIZZY else "it's tired, hit it" if boss.mode == GiantBoar.Mode.TIRED else "make it run into a stone" if not GiantBoar.stones(get_tree()).is_empty() else "dodge until it's tired"
			else:
				at = hub.frame * Vector3(ManaWell.STONES.x, 1.5, ManaWell.STONES.y)
		"beaten":
			line = "talk to the hunter"
		"tusk":
			line = "take the tusk"
			if is_instance_valid(tusk):
				at = tusk.global_position
	if line == "talk to the hunter":
		at = hub.frame * Vector3(BY_MEADOW.x, 1.5, BY_MEADOW.y)
	var lines: Array[String] = []
	var spots_: Array[Vector3] = []
	if line != "":
		lines.append("Boar Hunt: " + line)
	if at != null:
		spots_.append(at)
	QuestManager.set_side(lines, spots_, "boar_hunt")


## Who has an icon above their head (QuestIcons).
func icons() -> Dictionary:
	var out := {}
	var l := _lodge()
	if l:
		for n: Node in l.get_children():
			if n is NPC and (n as NPC).npc_id == "hunter_1":
				match _lodge_cue():
					"hunt_offer":
						out[n] = "new"
					"hunt_return":
						out[n] = "done"
	if is_instance_valid(hunter):
		match _well_cue():
			"meadow":
				out[hunter] = "new"
			"cull_done", "beaten":
				out[hunter] = "done"
	return out
