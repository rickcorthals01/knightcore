extends Node
## Automated test for the road (GDD §41): the wider view, the horn, how events come and go, the goblin toll,
## the snail, the hitchhiking wizard and the radio.
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/drive_test.tscn
## Windowed with "-- <folder>" it takes pictures too.

var _fails := 0
var _town: Node3D
var _player: Player
var _car: Car
var _events: RoadEvents
var _talk: TalkUI
var _hud: Node
var _dir := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	GameState.set_flag("has_car_keys", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Traffic.enabled = false
	RoadEvents.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	add_child(_town)
	_player = _town.get_node("Player")
	_car = _town.get_node("StarterCar")
	_events = _town.get_node("RoadEvents")
	_talk = _player.get_node("TalkUI")
	_hud = _player.get_node("HUD")
	Player.pretend_captured = true
	await _frames(30)
	_rules()
	_lines()
	await _buttons()
	await _toll()
	await _snail()
	await _wizard()
	await _wreck()
	await _speed()
	await _radio()
	await _drives()
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


# --- Choosing -----------------------------------------------------------------------------------

func _rules() -> void:
	var seen := {}
	var bad := 0
	var none := 0
	for i in 200:
		var way := 1 if i % 2 == 0 else -1
		var start := 60.0 if way > 0 else RoadPath.length() - 60.0
		var p := _events.choose(start + way * 130.0, way, start)
		if p.is_empty():
			none += 1
			continue
		seen[p[0]] = true
		var s: float = p[1]
		var ahead := (s - start) * way
		if ahead < RoadEvents.CALM or not RoadEvents.is_free(s) or s < RoadEvents.all()[p[0]][1] or s > RoadEvents.all()[p[0]][2]:
			bad += 1
	_check("200 drives: always ahead, in its own stretch, not at a turn-off (%d wrong, %d empty)" % [bad, none], bad == 0 and none == 0)
	_check("  all three turn up", seen.size() == 3)
	GameState.set_flag("road_last", "toll")
	var again := false
	for i in 60:
		var p := _events.choose(190.0, 1, 60.0)
		again = again or (not p.is_empty() and p[0] == "toll")
	_check("never the same one twice in a row", not again)
	_check("nothing if you only start past them", _events.choose(4000.0, 1, 3870.0).is_empty())
	GameState.flags.erase("road_last")


func _lines() -> void:
	var long: Array[String] = []
	var all: Array = RadioLines.NEWS.map(func(n: Array) -> Array: return n[2])
	for st: String in RadioLines.LINES:
		all.append_array(RadioLines.LINES[st])
	for item: Array in all:
		for l: String in item:
			if l.split(" ").size() > 10 or l.length() > 60 or l == "":
				long.append(l)
	_check("radio: every line is short enough to read at the wheel %s" % [long], long.is_empty())


## F1 > Road, through the real buttons.
func _buttons() -> void:
	for which: Array in [["Goblin toll", "toll"], ["Snail crossing", "snail"], ["Hitchhiker", "hitch"]]:
		var key := InputEventAction.new()
		key.action = "debug_menu"
		key.pressed = true
		Input.parse_input_event(key)
		await _frames(5)
		for b: Node in _player.find_children("*", "Button", true, false):
			if (b as Button).text == which[0] and (b as Button).is_visible_in_tree():
				(b as Button).pressed.emit()
				break
		await _frames(60)
		await _shot("road_f1_" + which[1])
		var ok: bool = _events.event != null and _events.event.id == which[1] and _player.car == _car
		_check("F1 > %s: it's right in front of you" % which[0], ok and _ahead() > 10.0 and _ahead() < 35.0 and not UIManager.is_menu_open())
	_events.finish()
	_player.exit_car()
	for f: String in GameState.flags.keys():
		if f.begins_with("road_") or f.begins_with("toll_") or f.begins_with("snail_") or f.begins_with("hitch_"):
			GameState.flags.erase(f)


# --- The goblin toll ----------------------------------------------------------------------------

func _toll() -> void:
	PlayerStats.money = 20
	_events.try_now("toll", _car)
	await _frames(40)
	var t := _events.event as GoblinToll
	_check("toll: you sit in your car, the plank is ahead", _player.car == _car and t != null and _ahead() > 15.0 and _ahead() < 35.0)
	_car.place(_on_road(t.s - 7.0, 2.0), _yaw(t.s))
	await _frames(40)
	await _shot("road_toll")
	_check("stopped next to them: talk through the window (%s)" % _car.inside_prompt(), _car.inside_prompt().begins_with("Talk to"))
	_car.honk()
	_check("honking costs one silver extra", t.price() == 3)
	await _choose(t.grub, ["Pay"])
	await _frames(3)
	_check("paying 3: the plank goes up (%d left)" % PlayerStats.money, PlayerStats.money == 17 and t.ended == "paid")
	await _frames(70)
	_check("  and it's out of the way", t._bar.rotation.z > 1.2 and t._block.collision_layer == 0)
	_events._mind_event(_player)
	_events.finish()
	_check("remembered", RoadEvents.visits("toll") == 1 and GameState.get_flag("toll_last") == "paid")
	# The second time: dearer. Straight through it.
	_events.try_now("toll", _car)
	await _frames(30)
	t = _events.event as GoblinToll
	_check("second time it's 5", t.price() == 5 and t.grub.dialogue_cue == "toll_paid_before")
	_car.repair()
	_car.place(_on_road(t.s - 40.0, 0.0), _yaw(t.s - 40.0))
	_car.linear_velocity = RoadPath.forward(t.s - 40.0) * 20.0
	Input.action_press("move_forward")
	for i in 240:
		await get_tree().physics_frame
		if t.ended != "":
			break
	await _frames(12)
	await _shot("road_plank")
	await _frames(25)
	Input.action_release("move_forward")
	_check("at speed you go through it (%.0f m/s after, health %.0f)" % [_car.speed(), _car.health], t.ended == "broke" and _car.speed() > 10.0 and _car.health > 85.0)
	_events.event.met = true
	_events.finish()
	# No silver at all.
	PlayerStats.money = 0
	_events.try_now("toll", _car)
	await _frames(30)
	t = _events.event as GoblinToll
	_check("they know you broke it", t.grub.dialogue_cue == "toll_broke_before")
	_car.place(_on_road(t.s - 7.0, 2.0), _yaw(t.s))
	await _frames(30)
	await _choose(t.grub, ["I'm broke"])
	await _frames(3)
	_check("broke: you get one", PlayerStats.money == 1 and t.ended == "poor")
	_events.finish()
	# On foot, and no.
	_player.exit_car()
	_events.try_now("toll")
	await _frames(30)
	t = _events.event as GoblinToll
	_player.global_position = _on_road(t.s - 6.0, 0.0)
	await _frames(20)
	await _choose(t.grub, ["No"])
	await _frames(20)
	_check("no: they fight", t.grub.state == NPC.State.FIGHT and t.nib.state == NPC.State.FIGHT)
	for n: NPC in [t.grub, t.nib]:
		n.take_hit(Hit.make(200.0, Vector3.ZERO, _player, "punch"))
	await _frames(20)
	_check("beaten: the plank opens, 6 silver", t.ended == "beat" and PlayerStats.money == 7)
	_events.finish()


# --- The snail ----------------------------------------------------------------------------------

func _snail() -> void:
	_events.try_now("snail", _car)
	await _frames(40)
	var e := _events.event as SnailCrossing
	_car.place(_on_road(e.s - 9.0, 2.0), _yaw(e.s))
	await _frames(60)
	await _shot("road_snail")
	_check("the snail is on the road, going across", absf(e.snail.u) < 4.0)
	# Room to get by, the whole way over.
	if _dir != "":
		var cam := Camera3D.new()
		add_child(cam)
		cam.look_at_from_position(_on_road(e.s - 16.5, 0.5) + Vector3.UP * 1.6, _on_road(e.s - 7.0, 4.2), Vector3.UP)
		cam.make_current()
		await _shot("road_picnic")
		cam.queue_free()
		_player._camera.make_current()
	var tight := 0
	for i in 21:
		var u := lerpf(-5.0, 5.0, i / 20.0)
		if maxf(u - 2.4 + RoadRegion.ROAD_FLAT, RoadRegion.ROAD_FLAT - (u + 2.4)) < 2.2:
			tight += 1
	_check("there's always room to go round it", tight == 0)
	var was := e.snail.u
	_car.honk()
	await _frames(120)
	_check("honking: it hides", absf(e.snail.u - was) < 0.05 and e.snail.hiding > 5.0)
	await _frames(400)
	was = e.snail.u
	await _frames(60)
	var alone := absf(e.snail.u - was)
	_car.place(_on_road(e.s - 4.3, clampf(e.snail.u, -3.0, 3.0)), _yaw(e.s))
	Input.action_press("move_forward")
	was = e.snail.u
	await _frames(60)
	Input.action_release("move_forward")
	_check("pushing helps (%.2f m a second, alone %.2f)" % [absf(e.snail.u - was), alone], absf(e.snail.u - was) > alone * 2.0)
	_car.place(_on_road(e.s - 9.5, 2.0), _yaw(e.s))
	for i in 3000:
		await get_tree().physics_frame
		if e.over:
			break
	_check("it makes it", e.snail.is_over and e.barnaby.dialogue_cue == "snail_done")
	var beers := Inventory.count("beer")
	await _choose(e.barnaby, [])
	await _frames(5)
	_check("he shares his beer, once", Inventory.count("beer") == beers + 1 and e.barnaby.dialogue_cue == "snail_after")
	var at := e.s
	_events._mind_event(_player)
	_events.finish()
	_check("next time it got 20 m further", is_equal_approx(float(GameState.get_flag("road_snail_s")), at + 20.0))
	GameState.set_flag("road_snail", 2)
	_events.try_now("snail", _car)
	await _frames(40)
	_car.place(_on_road(_events.event.s - 24.0, 1.0), _yaw(_events.event.s))
	await _frames(40)
	await _shot("road_snailville")
	_events.finish()


# --- The wizard ---------------------------------------------------------------------------------

func _wizard() -> void:
	_events.try_now("hitch", _car)
	await _frames(40)
	var e := _events.event as HitchWizard
	_car.place(_on_road(e.s - 8.0, 2.0), _yaw(e.s))
	await _frames(40)
	await _shot("road_hitch")
	var before := e.wizard.global_position
	_car.honk()
	await _frames(5)
	_check("honking: he jumps across the road", e.wizard.global_position.distance_to(before) > 8.0)
	await _shot("road_puff")
	_car.place(_on_road(e.s - 3.0, -1.0), _yaw(e.s))
	await _frames(30)
	await _choose(e.wizard, ["Get in"])
	await _frames(30)
	_check("he's in the car", e.riding == _car and e.wizard.get_parent() == _car)
	_player._rotate_view(Vector2(88, 4))
	await _frames(10)
	await _shot("road_wizard_inside")
	_player._rotate_view(Vector2(-88, -4))
	var said := {}
	for i in 1800:
		await get_tree().physics_frame
		if _talk.bubble_text() != "":
			said[_talk.bubble_text().split(":")[0] + str(_talk._bubble_label.text)] = true
	_check("and talks (%d things in 30 s)" % said.size(), said.size() >= 2)
	_check("the event stays with you, however far", e.keeps_going())
	_car.place(RoadPath.point(RoadPath.length() - 8.0, 2.0) + Vector3.UP * 0.6, _yaw(RoadPath.length() - 8.0))
	_player.get_tree().get_first_node_in_group("region_streamer").update_now()
	var got := false
	for i in 900:
		await get_tree().physics_frame
		if _talk.is_talking():
			got = true
			break
	_check("at the City he gets out and says goodbye", got and e.riding == null)
	await _answer([])
	await _frames(10)
	_check("you get an apple, and he's gone", Inventory.has("apple") and not is_instance_valid(e.wizard))
	Consumption.consume("apple")
	_check("the apple does something", Buffs.has("apple"))
	_events.finish()
	_check("one lift, remembered", int(GameState.get_flag("hitch_rides")) == 1 and RoadEvents.visits("hitch") == 1)


## You wreck the car with him in it: he leaves, and keeps his apple.
func _wreck() -> void:
	Inventory.remove("apple", Inventory.count("apple"))
	_events.try_now("hitch", _car)
	await _frames(40)
	var e := _events.event as HitchWizard
	_car.place(_on_road(e.s - 3.0, 1.0), _yaw(e.s))
	await _frames(30)
	await _choose(e.wizard, ["Get in"])
	await _frames(30)
	_check("second ride: he's in", e.riding == _car)
	_car.take_damage(1000.0)
	await _frames(60)
	_check("car wrecked: he says so (%s)" % _talk._bubble_label.text, "NOW I'll teleport" in _talk._bubble_label.text and is_instance_valid(e.wizard))
	await _frames(300)
	_check("  and he's gone, without giving you anything", not is_instance_valid(e.wizard) and not Inventory.has("apple") and not e.keeps_going())
	_check("  it doesn't count as a lift", int(GameState.get_flag("hitch_rides")) == 1)
	_car.repair()
	_events.finish()


# --- Speed, the horn and the radio --------------------------------------------------------------

func _speed() -> void:
	var s := 1150.0
	_car.place(_on_road(s, 0.0), _yaw(s))
	_town.get_node("Regions").update_now()
	await _frames(60)
	var slow := _player._camera.fov
	_car.repair()
	Input.action_press("move_forward")
	var top := 0.0
	for i in 420:
		# Keep it on the road: the test can't steer.
		var here := RoadPath.local_of(_car.global_position)
		_car.linear_velocity = RoadPath.forward(here.x) * minf(4.0 + i * 0.12, 24.0)
		_car.global_position += RoadPath.right(here.x) * -here.y * 0.1
		_car.rotation.y = _yaw(here.x)
		await get_tree().physics_frame
		top = maxf(top, _player._camera.fov)
	_check("the view stays the same at %.0f m/s" % _car.speed(), absf(top - slow) < 0.5)
	_check("the engine runs", _car._sound != null and (_car._sound._players["engine"] as AudioStreamPlayer).playing)
	await _shot("road_fast")
	Input.action_release("move_forward")
	_car.place(_on_road(s, 6.5), _yaw(s))
	await _frames(30)
	_check("next to the road is rough (%s, wheels down %s)" % [RoadPath.local_of(_car.global_position), _car.get_children().filter(func(c: Node) -> bool: return c is VehicleWheel3D and (c as VehicleWheel3D).is_in_contact()).size()], _car.off_road)
	_car.place(_on_road(s, 1.0), _yaw(s))
	await _frames(30)
	_check("on it isn't", not _car.off_road)
	_car.honk()
	_check("the horn", Sfx.last.has("horn") and Sfx.has("horn"))


func _radio() -> void:
	var r := _player.radio
	r.tune("")
	_check("forest, midday: only Energy FM", r.available() == ["energy"])
	Clock.set_stage(Clock.Stage.NIGHT)
	_check("at night the witches too", r.available() == ["energy", "coven"])
	r.next_station()
	await _frames(20)
	_check("R: Energy FM (%s)" % r.shown(), r.station == "energy" and r.shown() == "Energy FM" and _car.station.text == "Energy FM")
	GameState.set_flag("boar_hunt_done")
	GameState.set_flag("toll_last", "broke")
	var heard := {}
	for i in 2400:
		await get_tree().process_frame
		if r.shown() != "":
			heard[r.shown()] = true
		if i == 420:
			await _shot("road_radio")
	_check("it talks (%d lines in 40 s), and knows what you did" % heard.size(), heard.size() > 5 and heard.has("Somebody drove through their toll."))
	var unsaid: Array = RadioLines.LINES["energy"].filter(func(l: Array) -> bool: return RadioVoices.of(l).is_empty())
	for news: Array in RadioLines.NEWS:
		if news[1] == "energy" and RadioVoices.of(news[2]).is_empty():
			unsaid.append(news[2])
	_check("EnergyKnight says all of it out loud %s" % [unsaid], unsaid.is_empty())
	r._wait = 0.0
	r._parts = []
	await _frames(20)
	_check("you hear him, with the text on screen (%s)" % r.shown(), r.voice.playing and r.shown() != "")
	_talk.show_bubble(_player.get_tree().get_first_node_in_group("npcs"), "Hello", INF)
	await _frames(3)
	_check("quiet while someone talks", r.shown() == "" and not r.voice.playing)
	_talk._hide_bubble()
	r.next_station()
	Clock.set_stage(Clock.Stage.MIDDAY)
	await _frames(300)
	_check("when the witches stop at dawn it goes back to Energy FM", r.station == "energy")
	_check("it's in your save", GameState.get_flag("radio") == "energy")
	r.tune("")
	_check("and off", r.shown() == "" and not r.is_on() and not r.voice.playing)


## Whole drives, sped up: does one come, in time, and never two?
func _drives() -> void:
	RoadEvents.enabled = true
	_events.finish()
	var came := 0
	var too_near := 0
	var two := 0
	var quiet := 0
	var dull := false
	for d in 10:
		_events.end_drive()
		GameState.flags.erase("road_last")
		var s := 150.0
		var count := 0
		var old: RoadEvent = null
		while s < 3300.0:
			s += 24.0 * 0.2 * 2.0
			_car.place(_on_road(s, 2.0), _yaw(s))
			_town.get_node("Regions").update_now()
			_events._timer = 0.0
			await get_tree().physics_frame
			if _events.event and _events.event != old:
				old = _events.event
				count += 1
				if absf(old.s - s) < 100.0:
					too_near += 1
		came += mini(count, 1)
		quiet = quiet + 1 if count == 0 else 0
		dull = dull or quiet > 1
		two += 1 if count > 1 else 0
		_events.finish()
	_check("never two drives in a row without one", not dull)
	_check("10 drives: something on %d, never two (%d), never too close (%d)" % [came, two, too_near], came >= 3 and two == 0 and too_near == 0)


# --- Helpers ------------------------------------------------------------------------------------

func _ahead() -> float:
	return (_events.event.s - RoadPath.s_at(_car.global_position)) * _events.event.way


func _on_road(s: float, u: float) -> Vector3:
	return RoadPath.point(s, u) + Vector3.UP * 0.6


func _yaw(s: float) -> float:
	var f := RoadPath.forward(s)
	return atan2(f.x, f.z)


## Talks to them and picks these answers (by how they begin).
func _choose(n: NPC, picks: Array) -> void:
	_talk.talk_to(n)
	await _answer(picks)


func _answer(picks: Array) -> void:
	var left := picks.duplicate()
	for i in 1500:
		if not _talk.is_talking():
			return
		await get_tree().process_frame
		if _talk._text.is_typing:
			_talk._text.skip_typing()
		elif _talk._waiting_to_advance:
			_talk._advance.emit()
		elif _talk._choosing:
			var pick := 0
			for b in _talk._choices.get_child_count():
				for want: String in left:
					if (_talk._choices.get_child(b) as Button).text.substr(4).begins_with(want):
						pick = b
			_talk._chosen.emit(pick)
	_check("the conversation ends", false)


func _shot(file: String) -> void:
	if _dir == "":
		return
	await _frames(2)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
