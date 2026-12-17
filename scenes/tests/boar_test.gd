extends "res://scenes/tests/feedback_test.gd"
## Automated test for the Boar Hunt (GDD §36.3), from the hunter's question to the tusk: the 20 boars, the
## whole trail, the well, the waves, going down, the cull, the giant boar and its stones, and the rewards.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/boar_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _q: BoarHunt
var _story: StoryDirector
var _well: ManaWell


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
		DirAccess.make_dir_recursive_absolute(_dir)
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(15, GameState.PlayerClass.WIZARD)
	PlayerStats.money = 0
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	Traffic.enabled = false
	NPC.block_chance = 0.0
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	_story = _town.get_node("Story")
	_q = _story.boar_hunt
	await _frames(60)
	await _hunt()
	await _track()
	await _rescue()
	await _ambush()
	await _wet_trail()
	await _cull()
	await _boss()
	await _reward()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _line() -> String:
	return " | ".join(QuestManager.side_lines)


func _has(part: String) -> bool:
	return part in _line()


func _marker() -> Vector3:
	return QuestManager.side_targets[0] if not QuestManager.side_targets.is_empty() else Vector3.INF


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## At a spot of the well's land.
func _at(p: Vector2, up: float = 0.4) -> Vector3:
	return _well.land.spot(p, up)


func _put(p: Vector3) -> void:
	_player.global_position = p
	_player.velocity = Vector3.ZERO
	_streamer.update_now()
	await _frames(25)


func _chat(n: NPC, picks: Array = [0]) -> void:
	await _put(n.global_position - n.global_basis.z * 1.8 + Vector3.UP * 0.3)
	_look(n.global_position + Vector3.UP * 1.3)
	await _frames(6)
	_check("  E talks to the hunter", _player._looked_at == n)
	n.interact(_player)
	await _frames(5)
	var i := 0
	for k in 600:
		if not _talk.is_talking():
			break
		if _talk._choosing:
			_talk._chosen.emit(mini(picks[mini(i, picks.size() - 1)], _talk._choices.get_child_count() - 1))
			i += 1
		else:
			_talk._advance.emit()
		await _frames(2)
	_check("  ...and the talk ends", not _talk.is_talking())
	await _frames(30)


func _hit(n: NPC, damage: float) -> void:
	n.take_hit(Hit.make(damage, Vector3.ZERO, _player, "sword"))


func _lodge_hunter() -> NPC:
	for n: Node in _streamer.lodge.get_children():
		if n is NPC and (n as NPC).npc_id == "hunter_1" and not n.is_queued_for_deletion():
			return n
	return null


func _hunt() -> void:
	await _put(HuntersLodge.entry())
	await _frames(60)
	var h := _lodge_hunter()
	_check("the hunter has a blue !", h != null and _story.quest_icons.icon_of(h) == "side_new" and _line() == "")
	await _chat(h, [2])
	_check("'Not now' starts nothing", BoarHunt.stage() == "")
	await _chat(h, [0])
	_check("'I'm in' starts the hunt", BoarHunt.stage() == "hunt" and _has("hunt boars, 0/20"))
	for i in 18:
		HubQuests.beaten("boar", _player)
	HubQuests.beaten("wolf", _player)
	HubQuests.beaten("tusker", _player)
	await _frames(20)
	_check("boars and Tuskers count, wolves don't", _has("19/20"))
	_check("not enough yet", h.dialogue_cue == "hunt_waiting")
	HubQuests.beaten("boar", _player)
	await _frames(20)
	_check("20: back to him, with a blue X", _has("go back") and _story.quest_icons.icon_of(h) == "side_done" and _flat(_marker(), h.global_position) < 6.0)
	await _chat(h, [0])
	_check("now there's a trail", BoarHunt.stage() == "track" and _has("follow the footprints"))
	await _frames(240)
	_check("he walks off", is_instance_valid(h) and _flat(h.global_position, _streamer.lodge.land.spot(HuntersLodge.FIRE)) > 5.0)


func _track() -> void:
	var l := _streamer.lodge
	var prints := l.find_child("BoarTracks", true, false) as MultiMeshInstance3D
	_check("footprints on the lodge's land", prints != null and prints.multimesh.instance_count > 200)
	if _dir != "":
		await _put(l.land.spot(BoarTracks.LODGE_WAY[5] + Vector2(2, -3), 0.4))
		_look(l.land.spot(BoarTracks.LODGE_WAY[6], 0.3))
		await _frames(20)
		await _shot("boar_1_prints")
	_check("you can walk the whole trail", await _walk_way(l.land, BoarTracks.LODGE_WAY))
	await _frames(40)
	_check("you follow them to the road", BoarHunt.found() == BoarTracks.LODGE_WAY.size())
	_check("the marker goes to the first patch along the road (%d m)" % _flat(_marker(), _player.global_position), _flat(_marker(), BoarTracks.road_spots()[0]) < 1.0)
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	var spots := BoarTracks.road_spots()
	var worst := 0.0
	for i in range(1, spots.size()):
		worst = maxf(worst, spots[i].distance_to(spots[i - 1]))
	_check("%d patches, never far apart (%d m)" % [spots.size(), worst], spots.size() > 25 and worst < 190.0)
	_player.global_position = spots[8] + Vector3.UP * 1.0
	await _frames(30)
	_check("one found further on counts for all before it", BoarHunt.found() == BoarTracks.LODGE_WAY.size() + 9)
	_check("only patches near you are there", _q._laid.size() >= 3 and _q._laid.size() < 8)
	if _dir != "":
		_streamer.update_now()
		await _frames(200)
		_player.process_mode = Node.PROCESS_MODE_INHERIT
		await _put(BoarTracks.patch_at(BoarTracks.patches()[8], -9.0, -3.5) + Vector3.UP * 0.5)
		_look(BoarTracks.patch_at(BoarTracks.patches()[8], 6.0))
		await _frames(30)
		await _shot("boar_2_road")
	_player.process_mode = Node.PROCESS_MODE_INHERIT


func _rescue() -> void:
	await _put(ManaWell.entry())
	_well = _streamer.well
	_check("the well is there", _well != null and _well.ready_to_use)
	await _put(_at(Vector2(150, 152)))
	await _frames(30)
	_check("at the well there's a boar in it", BoarHunt.stage() == "rescue" and is_instance_valid(_q.stuck) and is_instance_valid(_q.hunter))
	_check("the footprints are gone", _streamer.mana_road == null or _q._laid.is_empty())
	var d := Vector2(BoarHunt.RIM)
	await _put(_at(ManaWell.WELL + d * 14.2, 1.5))
	_check("you stand by it on the top step", _player.is_on_floor() and _player.global_position.y - _well.land.frame.origin.y > 1.0)
	_look(_q.pull.global_position)
	await _frames(6)
	_check("E pulls", _player._looked_at == _q.pull)
	await _shot("boar_3_well")
	if _dir != "":
		await _put(_at(ManaWell.WELL + d * 15.0 + Vector2(4.0, 2.0), 1.4))
		_look(_q.stuck.global_position + Vector3.UP)
		await _frames(6)
		await _shot("boar_3b_well")
	_check("he stands on the steps", _q.hunter.is_on_floor() and _flat(_q.hunter.global_position, _at(BoarHunt.BY_WELL)) < 0.6)
	for i in 3:
		_q.pull.interact(_player)
		await _frames(10)
	await _frames(300)
	_check("stop and it slips back", BoarHunt.stage() == "rescue" and _q._pulled == 0.0)
	for i in 8:
		if is_instance_valid(_q.pull):
			_q.pull.interact(_player)
		await _frames(12)
	_check("keep pulling and it's out", BoarHunt.stage() == "ambush")
	await _frames(45)
	var boar := _well.find_child("WhiteBoar*", true, false) as NPC
	if boar == null:
		for n: Node in _well.get_children():
			if n is NPC and (n as NPC).creature == "white_boar":
				boar = n
	_check("a white boar runs off", boar != null)
	if boar:
		var from := boar.global_position
		await _frames(90)
		_check("...away from the well", not is_instance_valid(boar) or _flat(boar.global_position, from) > 6.0)


func _ambush() -> void:
	await _until_(func() -> bool: return _q._alive().size() >= 3, 600)
	_check("wild boars: 3", _q._alive().size() == 3 and _has("survive, 3 left"))
	var first: NPC = _q.boars[0]
	var from := _flat(first.global_position, _player.global_position)
	PlayerStats.health = PlayerStats.max_health
	var hurt := false
	for i in 900:
		await get_tree().physics_frame
		if PlayerStats.health < PlayerStats.max_health - 5.0:
			hurt = true
			break
	_check("they come up the steps and get you (from %d m)" % from, hurt)
	var day := Clock.day * 10 + int(Clock.stage)
	_player.take_hit(Hit.make(9999.0, Vector3.ZERO, first, "enemy"))
	await _until_(func() -> bool: return _player.is_dead, 60)
	await _until_(func() -> bool: return not _player.is_dead and not get_tree().paused, 900)
	await _frames(20)
	_check("you go down: you wake up beside him", _flat(_player.global_position, _q.hunter.global_position) < 4.0 and Clock.day * 10 + int(Clock.stage) == day)
	_check("...and they start again", BoarHunt.stage() == "ambush" and _q._wave <= 1)
	var seen := 0
	var most := 0
	for i in 60 * 60:
		if BoarHunt.stage() != "ambush":
			break
		var up := _q._alive()
		most = maxi(most, up.size())
		for n: NPC in up:
			seen += 1
			_hit(n, 999.0)
		PlayerStats.health = PlayerStats.max_health
		await _frames(5)
	_check("12 boars in three groups (%d, at most %d at once)" % [seen, most], seen == 12 and most == 5)
	_check("then the wet trail", BoarHunt.stage() == "trail" and _has("wet footprints"))
	await _frames(20)
	_check("going down works normally again", not _player.knockout_only)


func _wet_trail() -> void:
	await _frames(20)
	_check("glowing prints", _well.find_child("BoarTracks*", true, false) != null)
	if _dir != "":
		await _put(_at(BoarTracks.WELL_WAY[2] + Vector2(-9, -2)))
		_look(_at(BoarTracks.WELL_WAY[3], 0.6))
		await _frames(20)
		await _shot("boar_4_wet")
	_check("you can walk the trail", await _walk_way(_well.land, BoarTracks.WELL_WAY.slice(0, -1)))
	await _put(_at(Vector2(136, 241)))
	await _frames(20)
	_check("it ends in the Stone Meadow, where he waits", BoarHunt.stage() == "meadow" and _flat(_q.hunter.global_position, _at(BoarHunt.BY_MEADOW)) < 0.6)
	_check("with a blue !", _story.quest_icons.icon_of(_q.hunter) == "side_new")


func _walk_way(land: HubLand, points: Array) -> bool:
	var way: Array = []
	for p: Vector2 in points:
		way.append(land.spot(p, 0.4))
	var ok := true
	_player.global_position = way[0]
	for p: Vector3 in way.slice(1):
		var left := int(_flat(_player.global_position, p) * 40.0) + 120
		while _flat(_player.global_position, p) > 2.0 and left > 0:
			var d := p - _player.global_position
			_player.global_rotation.y = atan2(-d.x, -d.z)
			Input.action_press("move_forward")
			await get_tree().physics_frame
			left -= 1
		if left <= 0:
			print("stuck at ", land.to_map(_player.global_position))
			ok = false
			_player.global_position = p
	Input.action_release("move_forward")
	return ok


func _cull() -> void:
	await _chat(_q.hunter, [0])
	_check("30 boars to cull", BoarHunt.stage() == "cull" and _has("0/30"))
	await _put(_at(ManaWell.STONES))
	await _frames(400)
	var up: int = _q._alive().size()
	_check("8 at a time (%d)" % up, up == 8)
	await _shot("boar_5_cull")
	for n: NPC in _q._alive():
		_hit(n, 999.0)
	await _frames(20)
	_check("they count", _has("8/30"))
	await _put(RoadPath.point(330.0, 0.0) + Vector3.UP)
	await _frames(20)
	_check("away from here your count stays", _has("8/30") and BoarHunt.stage() == "cull")
	_player.process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = ManaWell.get_land().spot(ManaWell.STONES, 0.5)
	_streamer.update_now()
	await _until_(func() -> bool: return is_instance_valid(_streamer.well) and _streamer.well.ready_to_use, 900)
	_player.process_mode = Node.PROCESS_MODE_INHERIT
	_well = _streamer.well
	for i in 200:
		for n: NPC in _q._alive():
			_hit(n, 999.0)
		if BoarHunt.count() >= BoarHunt.CULL:
			break
		PlayerStats.health = PlayerStats.max_health
		await _frames(15)
	await _frames(20)
	_check("30, and no more come", BoarHunt.count() == 30 and _has("talk to the hunter") and _q._alive().is_empty())
	_check("a blue X above him", _story.quest_icons.icon_of(_q.hunter) == "side_done")


func _boss() -> void:
	await _chat(_q.hunter, [0])
	_check("the giant boar is coming", BoarHunt.stage() == "boss")
	await _put(_at(ManaWell.STONES + Vector2(8, 0)))
	await _until_(func() -> bool: return is_instance_valid(_q.boss), 120)
	var b := _q.boss
	_check("there it is, still small", b != null and b.mode == GiantBoar.Mode.GROW and b._form_node.scale.x < 1.2)
	_hit(b, 50.0)
	_check("nothing hurts it while it grows", b.health == b.max_health)
	await _until_(func() -> bool: return b.mode != GiantBoar.Mode.GROW, 300)
	_check("now it's a giant", b._form_node.scale.x > 1.9)
	if _dir != "":
		_player.process_mode = Node.PROCESS_MODE_DISABLED
		_player.global_position = _at(_well.land.to_map(b.global_position) + Vector2(9, 5), 0.6)
		await _frames(30)
		_look(b.global_position + Vector3.UP * 2.0)
		await _frames(3)
		await _shot("boar_6_giant")
		_player.process_mode = Node.PROCESS_MODE_INHERIT
	_hit(b, 40.0)
	_check("its hide is thick: 40 does 10", is_equal_approx(b.max_health - b.health, 10.0))
	b.petrify(5.0)
	_check("it can't be turned to stone or frenzied", not b.is_stone() and not b.can_be_frenzied())
	# In the open it runs you over.
	PlayerStats.health = PlayerStats.max_health
	var hurt := false
	for i in 1500:
		await get_tree().physics_frame
		if PlayerStats.health < PlayerStats.max_health - 15.0:
			hurt = true
			break
	await _frames(20)
	_check("it charges and runs you over", hurt)
	# You go down.
	_player.take_hit(Hit.make(9999.0, Vector3.ZERO, b, "enemy"))
	await _until_(func() -> bool: return _player.is_dead, 60)
	await _until_(func() -> bool: return not _player.is_dead and not get_tree().paused, 900)
	await _frames(10)
	_check("you wake up by the hunter", _flat(_player.global_position, _q.hunter.global_position) < 5.0 and BoarHunt.stage() == "boss")
	await _until_(func() -> bool: return is_instance_valid(_q.boss) and _q.boss != b, 300)
	b = _q.boss
	_check("...and it starts again, unhurt", b != null and b.health == b.max_health and GiantBoar.stones(get_tree()).size() == 7)
	await _until_(func() -> bool: return b.mode != GiantBoar.Mode.GROW, 300)
	# Behind a stone.
	var dizzy := 0
	for round_ in 10:
		var all := GiantBoar.stones(get_tree())
		if all.is_empty():
			break
		var before := all.size()
		for i in 1500:
			await get_tree().physics_frame
			PlayerStats.health = PlayerStats.max_health
			if b.mode == GiantBoar.Mode.WALK or b.mode == GiantBoar.Mode.SCRAPE:
				# The stone nearest to it, and you right behind it.
				all.sort_custom(func(x: Node3D, y: Node3D) -> bool: return _flat(x.global_position, b.global_position) < _flat(y.global_position, b.global_position))
				var stone: Node3D = all[0]
				var d := stone.global_position - b.global_position
				d.y = 0.0
				if d.length() > 5.0:
					_player.global_position = _at(_well.land.to_map(stone.global_position + d.normalized() * 3.6), 0.3)
					_player.velocity = Vector3.ZERO
			if b.mode == GiantBoar.Mode.DIZZY:
				break
		if b.mode != GiantBoar.Mode.DIZZY:
			break
		dizzy += 1
		if dizzy == 1:
			_check("it ran into the stone: dizzy, and the stone's gone", GiantBoar.stones(get_tree()).size() == before - 1)
			await _frames(20)
			_check("the tracker says so", _has("dizzy"))
			var had := b.health
			_hit(b, 40.0)
			_check("now 40 does 40", is_equal_approx(had - b.health, 40.0))
			if _dir != "":
				await _put(_at(_well.land.to_map(b.global_position) + Vector2(7, 7), 0.4))
				_look(b.global_position + Vector3.UP * 2.5)
				await _frames(3)
				await _shot("boar_7_dizzy")
		await _until_(func() -> bool: return b.mode != GiantBoar.Mode.DIZZY, 600)
	_check("every stone breaks once (%d)" % dizzy, dizzy == 7 and GiantBoar.stones(get_tree()).is_empty())
	var tired := false
	for i in 3000:
		await get_tree().physics_frame
		PlayerStats.health = PlayerStats.max_health
		if b.mode == GiantBoar.Mode.TIRED:
			tired = true
			break
	_check("no stones left: it gets tired", tired and b.is_open())
	_hit(b, 9999.0)
	await _frames(30)
	_check("it's beaten", BoarHunt.stage() == "beaten" and _q.boss == null and HubQuests.beaten_count("giant_boar") == 1)
	_check("going down works normally again", not _player.knockout_only)


func _reward() -> void:
	_check("it lies there, and you can't take the tusk yet", is_instance_valid(_q._carcass) and _q.tusk.locked)
	await _shot_carcass()
	await _chat(_q.hunter, [0])
	_check("now you can", BoarHunt.stage() == "tusk" and not _q.tusk.locked)
	var t := _q.tusk
	var front := t.global_position - _q._carcass.global_basis.z * 2.2
	front.y = _well.land.spot(_well.land.to_map(front)).y + 0.4
	await _put(front)
	_look(t.global_position)
	await _frames(6)
	_check("E takes it", _player._looked_at == t)
	var silver := PlayerStats.money
	t.interact(_player)
	await _frames(20)
	_check("a Giant Boar Tusk and 100 silver", Inventory.has("giant_boar_tusk") and PlayerStats.money == silver + 100)
	_check("the quest is done", BoarHunt.stage() == "done" and not _has("Boar Hunt"))
	_check("a Wizard can use it", Equipment.equip("giant_boar_tusk"))
	_player.combat.set_cycle(["sword"])
	await _frames(10)
	_check("...in hand", _player.combat.weapon == "sword" and _player.combat._held.get_child_count() >= 2 and PlayerCombat.weapon_name("sword") == "Giant Boar Tusk")
	await _shot("boar_8_tusk")
	await _put(_at(ManaWell.STONES + Vector2(4, 4)))
	var dummy := People.animal("boar")
	_well.add_child(dummy)
	dummy.place_at(_player.global_position - _player.global_basis.z * 1.8)
	_look(dummy.global_position + Vector3.UP * 0.8)
	await _frames(4)
	_player.combat.attack()
	await _frames(50)
	var want := 36.0 * PlayerStats.melee_damage_multiplier
	_check("it hits for %.1f" % want, absf(dummy.max_health - dummy.health - want) < 0.6)
	dummy.queue_free()
	await _put(HuntersLodge.entry())
	await _frames(30)
	_check("he's back at the lodge", _lodge_hunter() != null and _lodge_hunter().dialogue == null)
	var shed := load("res://data/shops/hunters_shed.tres") as ShopData
	_check("the Hunter's Armor is for sale", "hunters_armor" in shed.for_sale())
	Inventory.add("hunters_armor")
	var most := PlayerStats.max_health
	Equipment.unequip(ItemData.Slot.CHEST)
	most = PlayerStats.max_health
	_check("you can wear it", Equipment.equip("hunters_armor"))
	_check("+25%% gun damage, +20 Max Health (%d to %d)" % [most, PlayerStats.max_health], is_equal_approx(PlayerStats.gun_damage_multiplier, 1.25) and is_equal_approx(PlayerStats.max_health, most + 20.0))
	_streamer.lodge._show_trophies()
	_check("its head is on the wall", (_streamer.lodge.find_child("TrophyGiantBoar", true, false) as Node3D).visible)
	if _dir != "":
		await _put(_streamer.lodge.land.frame * Vector3(HuntersLodge.LODGE.x + 1.0, 1.2, HuntersLodge.LODGE.y - 0.5))
		_look(_streamer.lodge.land.frame * Vector3(HuntersLodge.LODGE.x + 1.0, 3.2, HuntersLodge.LODGE.y - 7.0))
		await _frames(20)
		await _shot("boar_9_wall")


func _shot_carcass() -> void:
	if _dir == "":
		return
	await _put(_q._carcass.global_transform * Vector3(-8.0, 0.6, -7.0))
	_look(_q._carcass.global_position + Vector3.UP)
	await _frames(10)
	await _shot("boar_7b_fallen")


func _until_(cond: Callable, frames: int) -> void:
	for i in frames:
		if cond.call():
			return
		await get_tree().physics_frame
