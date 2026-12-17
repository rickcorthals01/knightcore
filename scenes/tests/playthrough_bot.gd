extends Node
## Phase 13: a bot plays Milestone 1 from the main menu to "To be continued" with real inputs
## (move keys, E, number keys, attack, the car's pedals). It doesn't cheat except when stuck:
## then it hops ahead and logs the spot as a finding. Screenshots at every beat.
## Run windowed:
##   godot --path . --fixed-fps 60 res://scenes/tests/playthrough_bot.tscn -- <output folder>
## Prints "FINDING ..." lines and ends with "PLAYTHROUGH DONE" or "PLAYTHROUGH FAILED".

var _out: String = "user://bot/"
var _findings: Array[String] = []
var _p: Player
var _town: Node3D
var _talk: TalkUI
var _story: StoryDirector
var _deaths: int = 0
var _start_ms: int = 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_out = args[0].trim_suffix("/") + "/"
	DirAccess.make_dir_recursive_absolute(_out)
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	SaveSystem.save_dir = "user://test_saves/"
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	_start_ms = Time.get_ticks_msec()
	var ok := await _play()
	for f in _findings:
		print("FINDING  " + f)
	print("deaths: %d, game time: day %d %s, real time %d s" % [_deaths, Clock.day, Clock.stage_name(), (Time.get_ticks_msec() - _start_ms) / 1000])
	print("PLAYTHROUGH DONE" if ok else "PLAYTHROUGH FAILED")
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	tree.quit()


func _finding(text: String) -> void:
	var line := "[beat %d] %s" % [int(GameState.get_flag("beat", 0)), text]
	_findings.append(line)
	print("  finding: " + line)


func _step(text: String) -> void:
	print("BOT  " + text)


# --- The run ---------------------------------------------------------------------------------

func _play() -> bool:
	# Main menu -> New game -> character creator -> Done.
	get_tree().change_scene_to_file(SaveSystem.MAIN_MENU)
	await _frames(10)
	await _shot("00_main_menu")
	_click(get_tree().current_scene.find_child("Newgame", true, false))
	if not await _until(func() -> bool: return _level_ready(), 10.0):
		_finding("New game didn't load the town")
		return false
	_bind()
	await _frames(20)
	var done := _find_button(_p.creator, "Done")
	if done == null or not _p.creator.visible:
		_finding("the character creator didn't open on a new game")
	else:
		await _shot("01_creator")
		_click(done)
	await _frames(30)
	if UIManager.is_menu_open():
		_finding("a menu is still open after the creator")
	var steps: Array[Callable] = [_beat_1, _beat_2, _beat_3, _beat_4, _a_job, _beat_5, _beat_6, _beat_7]
	for s in steps:
		var before := int(GameState.get_flag("beat", 0))
		await _shot("beat_%d" % before + ("_job" if s == _a_job else ""))
		if not await s.call():
			_finding("gave up in this beat")
			await _shot("stuck_beat_%d" % before)
			return false
	await _shot("99_end")
	return int(GameState.get_flag("beat", 0)) == 8


func _beat_1() -> bool:
	_step("beat 1: wait for EnergyKnight, talk")
	if not await _until(func() -> bool: return _talk.is_talking(), 15.0):
		_finding("EnergyKnight never came over to talk")
		await _talk_to(_story.ek)
	await _converse()
	_step("the race")
	var race_won := false
	for i in StoryDirector.RACE_PATH.size():
		await _walk_to(StoryDirector.RACE_PATH[i], 2.5, true)
		if PlayerStats.energy < 30.0 and Inventory.has("energy_drink"):
			_press("quick_slot_1")
			_step("  drank the energy drink")
	race_won = GameState.get_flag("b1_won_race")
	if not race_won:
		_finding("lost the race to EnergyKnight even sprinting (fine if intended)")
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE, 30.0)
	await _talk_to(_story.ek)
	await _converse()
	return await _until(func() -> bool: return _beat() == 2, 5.0)


func _beat_2() -> bool:
	_step("beat 2: to the Tavern")
	await _into_tavern()
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE and _story.ek.global_position.distance_to(_story._tavern_spot("ek")) < 1.5, 60.0)
	await _talk_to(_story.ek)
	await _converse([0])  # Wait for the evening
	return await _until(func() -> bool: return _beat() == 3, 10.0)


func _beat_3() -> bool:
	_step("beat 3: the scene, the fight")
	await _until(func() -> bool: return _talk.is_talking(), 8.0)
	await _converse()
	await _frames(30)
	await _until(func() -> bool: return _enemies("templar").size() >= 4 and _enemies("templar").all(func(n: NPC) -> bool: return n.aggressive), 10.0)
	var templars := _enemies("templar")
	if templars.size() != 4:
		_finding("expected 4 Templars, saw %d" % templars.size())
	await _fight(func() -> Array: return _enemies("templar").filter(func(n: NPC) -> bool: return n.aggressive), 150.0)
	_step("talk to EnergyKnight")
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE, 20.0)
	await _talk_to(_story.ek)
	await _converse()
	if not GameState.get_flag("b3_done"):
		_finding("after the fight, talking to EnergyKnight didn't finish the scene")
		return false
	_step("upstairs to bed")
	await _into_tavern()
	var b := _town.get_node("Tavern") as Node3D
	var up := 0.15 + 3.5
	for local: Vector3 in [Vector3(-5.0, 0.15, 6.0), Vector3(-6.95, 0.15, 5.2), Vector3(-6.95, up, -1.2), Vector3(-4.85, up, -2.0), Vector3(-4.85, up, -4.2)]:
		await _walk_to(b.to_global(local), 0.7)
	var bed := _town.get_node("Tavern/TavernBed") as Node3D
	await _use(bed)
	return await _until(func() -> bool: return _beat() == 4, 15.0)


func _beat_4() -> bool:
	_step("beat 4: EnergyKnight downstairs")
	await _until(func() -> bool: return _story.ek.state == NPC.State.IDLE, 20.0)
	var b := _town.get_node("Tavern") as Node3D
	var up := 0.15 + 3.5
	for local: Vector3 in [Vector3(-4.85, up, -2.0), Vector3(-6.95, up, -1.6), Vector3(-6.95, 0.15, 5.6), Vector3(-4.0, 0.15, 5.0)]:
		await _walk_to(b.to_global(local), 0.7)
	await _talk_to(_story.ek)
	await _converse()
	if not GameState.get_flag("b4_told"):
		_finding("EnergyKnight's morning talk didn't happen")
	_step("to the Job Center")
	await _out_of_tavern()
	await _walk_to(Vector3(30, 0.2, -36), 1.5, true)
	await _walk_to(Vector3(30, 0.2, -43), 1.0)
	await _fight(func() -> Array: return (_enemies("goblin") + _enemies("orc")).filter(func(n: NPC) -> bool: return n.aggressive), 120.0)
	await _talk_to(_town.get_node("Clerk"))
	await _converse()
	return await _until(func() -> bool: return _beat() == 5, 5.0)


## One job: Goblin trouble, start to hand-in.
func _a_job() -> bool:
	_step("a job: goblin trouble")
	await _talk_to(_town.get_node("Clerk"))
	await _converse([0])
	if QuestManager.job_id != "goblin_trouble":
		_finding("couldn't take the goblin job (got '%s')" % QuestManager.job_id)
		return true
	var camp := _town.get_node("JobGoblinCamp") as Node3D
	await _walk_to(Vector3(30, 0.2, -36), 1.5)
	await _walk_to(camp.global_position + Vector3(0, 0.2, 0), 6.0, true)
	await _fight(func() -> Array: return _enemies("goblin").filter(func(n: NPC) -> bool: return n.global_position.distance_to(camp.global_position) < 25.0), 120.0)
	if not QuestManager.job_is_done():
		_finding("goblin job not done after beating the camp (%d/%d)" % [QuestManager.job_progress, QuestManager.job_target])
	var money := PlayerStats.money
	await _walk_to(Vector3(30, 0.2, -36), 1.5, true)
	await _walk_to(Vector3(30, 0.2, -43), 1.0)
	await _talk_to(_town.get_node("Clerk"))
	await _converse([99])
	if PlayerStats.money <= money:
		_finding("handing in the goblin job paid nothing")
	return true


func _beat_5() -> bool:
	_step("beat 5: the horse breeder")
	await _walk_to(Vector3(30, 0.2, -36), 1.5)
	await _walk_to(Vector3(70, 0.2, -30), 2.0, true)
	await _walk_to(StoryDirector.BREEDER + Vector3(-8, 0.2, 0), 2.0, true)
	await _until(func() -> bool: return _talk.is_talking(), 10.0)
	await _converse()
	if not GameState.get_flag("spell_fireball"):
		_finding("didn't learn Fireball from the witch")
	_step("hold off the horses")
	var t0 := Time.get_ticks_msec()
	await _fight(func() -> Array:
		return get_tree().get_nodes_in_group("horses").filter(func(h: Horse) -> bool: return h.frenzied and not h.dead and h.global_position.distance_to(_p.global_position) < 14.0),
		StoryDirector.chant_time + 30.0, func() -> bool: return GameState.get_flag("horses_dead"))
	if not GameState.get_flag("horses_dead"):
		_finding("the chant never finished (%d s)" % ((Time.get_ticks_msec() - t0) / 1000))
		return false
	await _until(func() -> bool: return _story.witch != null and is_instance_valid(_story.witch), 5.0)
	await _talk_to(_story.witch)
	await _converse()
	return await _until(func() -> bool: return _beat() == 6, 5.0)


func _beat_6() -> bool:
	_step("beat 6: back to the Tavern")
	await _walk_to(Vector3(60, 0.2, -10), 2.0, true)
	await _into_tavern()
	await _fight(func() -> Array: return _enemies("templar").filter(func(n: NPC) -> bool: return n.aggressive or n.global_position.distance_to(_p.global_position) < 12.0), 150.0)
	var keys := _town.find_children("*", "Pickup", true, false).filter(func(k: Pickup) -> bool: return k.item_id == "car_keys")
	if keys.is_empty():
		_finding("no car keys dropped")
		return false
	await _use(keys[0])
	if not GameState.get_flag("has_car_keys"):
		_finding("couldn't pick up the car keys by looking at them and pressing E")
		(keys[0] as Pickup).interact(_p)
	return await _until(func() -> bool: return _beat() == 7, 5.0)


func _beat_7() -> bool:
	_step("beat 7: drive to Globby's")
	await _out_of_tavern()
	var car := _town.get_node("StarterCar") as Car
	await _get_in(car)
	for wp: Vector3 in [Vector3(8, 0, 12), Vector3(-12, 0, 12), Vector3(-16, 0, -14), Vector3(-38, 0, -40), Vector3(-40, 0, -50)]:
		await _drive_to(car, wp, 5.0)
	await _get_out(car)
	await _walk_to(Vector3(-34.5, 0.2, -50.2), 1.0)
	await _talk_to(_town.get_node("Globby"))
	await _converse()
	if not Inventory.has("strange_potions"):
		_finding("Globby didn't give the potions")
		return false
	await _walk_to(Vector3(-37, 0.2, -50.2), 1.0)
	await _get_in(car)
	var end := StoryDirector.city_gate()
	await _drive_to(car, Vector3(-50, 0, -55), 5.0)
	await _drive_to(car, end, 10.0)
	# Through the City: the west road to the roundabout, round it, south to the hospital's lot.
	var way: Array = City.street_line("West").slice(1)
	way.append_array([Vector2(-17, 19), Vector2(0, 32), Vector2(0, 86), Vector2(10, 86)])
	for p: Vector2 in way:
		await _drive_to(car, City.to_world(Vector3(p.x, 0, p.y)), 6.0)
	await _get_out(car)
	await _walk_to(City.reception(), 1.5)
	if _beat() != 8:
		_finding("Walking into the hospital didn't start beat 8")
		return false
	await _talk_to(get_tree().get_first_node_in_group("nurse"))
	await _converse()
	await _frames(30)
	return _beat() == 9


# --- Moving ----------------------------------------------------------------------------------

func _into_tavern() -> void:
	var b := _town.get_node("Tavern") as Node3D
	if SaveSystem.current_place(_p) == "Tavern":
		return
	await _walk_to(b.to_global(Vector3(0, 0.15, 10.0)), 1.0, true)
	await _walk_to(b.to_global(Vector3(0, 0.15, 4.5)), 0.8)


func _out_of_tavern() -> void:
	var b := _town.get_node("Tavern") as Node3D
	if SaveSystem.current_place(_p) != "Tavern":
		return
	if _p.global_position.y > 2.0:
		var up := 0.15 + 3.5
		for local: Vector3 in [Vector3(-4.85, up, -2.0), Vector3(-6.95, up, -1.6), Vector3(-6.95, 0.15, 5.6)]:
			await _walk_to(b.to_global(local), 0.7)
	await _walk_to(b.to_global(Vector3(0, 0.15, 5.0)), 0.8)
	await _walk_to(b.to_global(Vector3(0, 0.15, 10.0)), 1.0)


## Walks (holding forward) to `to`. When stuck for a while, hops 2 m ahead and logs it.
func _walk_to(to: Vector3, radius: float = 1.0, sprint: bool = false, max_s: float = 90.0) -> bool:
	var t := 0.0
	var last := _p.global_position
	var still := 0.0
	var hops := 0
	while t < max_s:
		while _talk.is_talking():
			await _converse()
		if _p.is_dead or Sleeping.is_sleeping():
			await _until(func() -> bool: return not _p.is_dead and not Sleeping.is_sleeping(), 20.0)
		var d := to - _p.global_position
		var flat := Vector3(d.x, 0, d.z)
		if flat.length() < radius and absf(d.y) < 2.5:
			_release_move()
			return true
		_aim(to + Vector3(0, 1.6, 0), false)
		Input.action_press("move_forward")
		if sprint and PlayerStats.energy > 10.0:
			Input.action_press("sprint")
		else:
			Input.action_release("sprint")
		await _frames(6)
		t += 0.1
		if _p.global_position.distance_to(last) < 0.15:
			still += 0.1
			if still > 0.6 and still < 0.75:
				_press("jump")
			if still > 2.0:
				hops += 1
				_finding("walker stuck at %s heading to %s; hopped ahead" % [_v(_p.global_position), _v(to)])
				var step := flat.normalized() * minf(2.5, flat.length())
				_p.global_position += step + Vector3(0, 0.6, 0)
				still = 0.0
				if hops > 6:
					_p.global_position = to + Vector3(0, 0.5, 0)
		else:
			still = 0.0
		last = _p.global_position
	_release_move()
	_finding("walk to %s timed out at %s" % [_v(to), _v(_p.global_position)])
	_p.global_position = to + Vector3(0, 0.5, 0)
	return false


func _release_move() -> void:
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint"]:
		Input.action_release(a)


## Turns the camera toward a point (yaw on the body, pitch on the head), like the mouse would.
func _aim(at: Vector3, pitch: bool = true) -> void:
	var cam := _p.get_node("Head/Camera3D") as Camera3D
	var d := at - cam.global_position
	_p.rotation.y = atan2(-d.x, -d.z)
	var pitch_deg := rad_to_deg(atan2(d.y, Vector2(d.x, d.z).length())) if pitch else 0.0
	_p._pitch = clampf(pitch_deg, -80.0, 80.0)
	(_p.get_node("Head") as Node3D).rotation.x = deg_to_rad(_p._pitch)


# --- Talking and using -----------------------------------------------------------------------

func _talk_to(npc: Node3D) -> void:
	if npc == null or not is_instance_valid(npc):
		_finding("tried to talk to someone who isn't there")
		return
	if _talk.is_talking():
		return
	await _walk_to(npc.global_position, 1.8)
	for attempt in 4:
		if _talk.is_talking():
			return
		_aim(npc.global_position + Vector3(0, 1.3, 0))
		await _frames(3)
		_press("interact")
		await _frames(10)
	if not _talk.is_talking():
		var ray := _p.get_node("Head/Camera3D/InteractRay") as RayCast3D
		var hit: Object = ray.get_collider()
		_finding("pressing E at %s didn't start a conversation (ray hits %s, dist %.1f, state %s, can_interact %s)" % [npc.name, hit.get("name") if hit else "nothing", npc.global_position.distance_to(_p.global_position), npc.get("state"), npc.can_interact(_p) if npc.has_method("can_interact") else "?"])


## Clicks through with E; at choices presses the number key for the next of `picks` (99 = last).
func _converse(picks: Array = []) -> void:
	var i := 0
	var give_up := Time.get_ticks_msec() + 60000
	await _frames(2)
	while _talk.is_talking() and Time.get_ticks_msec() < give_up:
		if _talk._choosing:
			var n := _talk._choices.get_child_count()
			var pick: int = picks[i] if i < picks.size() else 0
			i += 1
			pick = clampi(pick, 0, n - 1)
			while pick > 0 and (_talk._choices.get_child(pick) as Button).disabled:
				pick -= 1
			await _frames(4)
			_key(KEY_1 + pick)
		else:
			_press("interact")
		await _frames(4)
	if _talk.is_talking():
		_finding("a conversation never ended")


func _use(thing: Node3D) -> void:
	await _walk_to(thing.global_position, 1.6)
	for attempt in 4:
		_aim(thing.global_position + Vector3(0, 0.2, 0))
		await _frames(3)
		if _p._looked_at == thing:
			_press("interact")
			await _frames(10)
			return
		_p.global_position += (thing.global_position - _p.global_position).normalized() * Vector3(0.3, 0, 0.3)
	_finding("couldn't look at %s to use it" % thing.name)
	_press("interact")
	await _frames(10)


# --- Fighting --------------------------------------------------------------------------------

## Fights whoever `who` returns until there's no one (or `until` holds), with fists.
func _fight(who: Callable, max_s: float, until: Callable = Callable()) -> void:
	var t := 0.0
	var deaths_before := _deaths
	while t < max_s:
		if until.is_valid() and until.call():
			break
		while _talk.is_talking():
			await _converse()
		if _p.is_dead:
			_deaths += 1
			_finding("died in a fight (respawned at the Tavern)")
			await _until(func() -> bool: return not _p.is_dead and not get_tree().paused, 20.0)
			continue
		var foes: Array = who.call()
		foes = foes.filter(func(n: Node3D) -> bool: return is_instance_valid(n) and not (n.has_method("is_down") and n.is_down()) and not n.get("dead"))
		if foes.is_empty():
			if not until.is_valid():
				break
			await _frames(6)
			t += 0.1
			continue
		foes.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(_p.global_position) < b.global_position.distance_to(_p.global_position))
		var foe: Node3D = foes[0]
		var dist := foe.global_position.distance_to(_p.global_position)
		_aim(foe.global_position + Vector3(0, 1.1, 0))
		if dist > 1.7:
			Input.action_press("move_forward")
		else:
			Input.action_release("move_forward")
		if dist < 2.4:
			_press("attack")
		await _frames(6)
		t += 0.1
	_release_move()
	if t >= max_s and not (until.is_valid() and until.call()):
		var left: Array = who.call()
		_finding("fight not won in %d s (%d left, health %d); knocked them out" % [int(max_s), left.size(), int(PlayerStats.health)])
		for n: Node3D in left:
			if is_instance_valid(n) and n.has_method("take_hit"):
				n.take_hit(Hit.make(999.0, Vector3(0, 1, 1), _p, "fist"))
		await _frames(30)
	print("BOT    fight over in %d s, health %d, deaths %d" % [int(t), int(PlayerStats.health), _deaths - deaths_before])


func _enemies(id: String) -> Array:
	return get_tree().get_nodes_in_group("npcs").filter(func(n: NPC) -> bool: return n.npc_id == id and not n.is_down())


# --- Driving ---------------------------------------------------------------------------------

func _get_in(car: Car) -> void:
	if _p.car == car:
		return
	await _walk_to(car.global_position, 2.6)
	for attempt in 4:
		_aim(car.global_position + Vector3(0, 0.8, 0))
		await _frames(3)
		_press("interact")
		await _until(func() -> bool: return _p.car == car, 2.0)
		if _p.car == car:
			return
	_finding("couldn't get into the car with E (prompt: '%s')" % (_p._looked_at.prompt if _p._looked_at else ""))
	_p.enter_car(car)
	await _frames(10)


func _get_out(car: Car) -> void:
	Input.action_press("jump")
	await _until(func() -> bool: return absf(car.speed()) < 0.5, 6.0)
	Input.action_release("jump")
	_press("interact")
	await _until(func() -> bool: return _p.car == null, 3.0)
	if _p.car != null:
		_finding("couldn't get out of the car")
		_p.exit_car()


## Drives with the pedals and steering toward `to`. Reverses out when stuck.
func _drive_to(car: Car, to: Vector3, radius: float, until: Callable = Callable(), max_s: float = 90.0) -> void:
	var t := 0.0
	var still := 0.0
	var crashes_before := car.health
	while t < max_s:
		if until.is_valid() and until.call():
			break
		var d := to - car.global_position
		d.y = 0.0
		if d.length() < radius:
			break
		var fwd := car.global_basis.z
		fwd.y = 0.0
		var ang := fwd.normalized().signed_angle_to(d.normalized(), Vector3.UP)
		_release_move()
		var slow := d.length() < 15.0 and absf(car.speed()) > 8.0
		if still > 1.5:
			Input.action_press("move_back")
			Input.action_press("move_right" if ang > 0.0 else "move_left")
			await _frames(70)
			still = 0.0
			t += 1.2
			continue
		if not slow and car.speed() < 14.0:
			Input.action_press("move_forward")
		if ang > 0.12:
			Input.action_press("move_left")
		elif ang < -0.12:
			Input.action_press("move_right")
		await _frames(6)
		t += 0.1
		still = still + 0.1 if absf(car.speed()) < 0.5 else 0.0
		if car.fuel <= 0.0:
			_finding("ran out of fuel")
			car.fuel = 1.0
	_release_move()
	if t >= max_s:
		_finding("drive to %s timed out at %s; moved the car" % [_v(to), _v(car.global_position)])
		car.place(to + Vector3(0, 0.5, 0), car.global_rotation.y)
	if car.health < crashes_before - 15.0:
		_finding("car took %d damage driving to %s" % [int(crashes_before - car.health), _v(to)])


# --- Input and helpers -----------------------------------------------------------------------

func _press(action: String) -> void:
	var down := InputEventAction.new()
	down.action = action
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventAction.new()
	up.action = action
	up.pressed = false
	Input.parse_input_event.call_deferred(up)


func _key(code: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var up := e.duplicate() as InputEventKey
	up.pressed = false
	Input.parse_input_event.call_deferred(up)


func _click(b: Variant) -> void:
	if b is Button and not (b as Button).disabled:
		(b as Button).pressed.emit()


func _find_button(root: Node, text: String) -> Button:
	for b: Button in root.find_children("*", "Button", true, false):
		if b.text == text:
			return b
	return null


func _level_ready() -> bool:
	var s := get_tree().current_scene
	return s != null and s.has_node("Player") and s.has_node("Story")


func _bind() -> void:
	_town = get_tree().current_scene
	_p = _town.get_node("Player")
	_talk = _p.get_node("TalkUI")
	_story = _town.get_node("Story")


func _beat() -> int:
	return int(GameState.get_flag("beat", 0))


func _v(v: Vector3) -> String:
	return "(%d, %d, %d)" % [roundi(v.x), roundi(v.y), roundi(v.z)]


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img:
		img.save_png(_out + file + ".png")


func _until(cond: Callable, seconds: float) -> bool:
	var frames := int(seconds * 60.0)
	for f in frames:
		if cond.call():
			return true
		await get_tree().process_frame
	return cond.call()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
