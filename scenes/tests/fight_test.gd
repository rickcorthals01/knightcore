extends Node
## The fights (GDD §40): every kind of enemy does its own thing, never more than two at once, and so on.
## Windowed with a folder after --: also takes pictures there.

var _room: Node3D
var _player: CharacterBody3D
var _combat: PlayerCombat
var _failures := 0
var _dir := ""


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Player.pretend_captured = true
	NPC.block_chance = 0.0
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	_combat = _player.combat
	await _frames(10)
	for who in get_tree().get_nodes_in_group("npcs"):
		who.queue_free()
	await _frames(3)
	print("slash lands at %.2f of %.2f s" % [_combat._arms.impact_time("slash"), _combat._arms.model.clip_length("slash")])
	await _warnings()
	await _clicking()
	await _stunning()
	await _guards()
	await _groups()
	await _feel()
	await _pictures()
	await _everything()
	await _fight_room()
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


const SPOT := Vector3(20, 0.05, 20)


func _reset_player() -> void:
	_player.global_position = SPOT
	_player.velocity = Vector3.ZERO
	_player.rotation = Vector3.ZERO
	PlayerStats.refill()


## Someone in front of you, this far away.
func _foe(n: NPC, far: float, aggressive := true) -> NPC:
	n.aggressive = aggressive
	n.practice = true
	_room.add_child(n)
	n.global_position = SPOT + Vector3(0, 0, -far)
	n.rotation.y = PI
	return n


func _clear() -> void:
	for f in get_tree().get_nodes_in_group("fighters") + get_tree().get_nodes_in_group("npcs"):
		f.queue_free()
	Fights.turns.clear()
	Fights.waiting.clear()
	await _frames(3)


# --- The attacks ---------------------------------------------------------------------------------

func _warnings() -> void:
	for row: Array in [["Goblin", People.goblin(), "quick", 0.5], ["Orc", People.orc(), "heavy", 0.9], ["Wolf", People.animal("wolf"), "leap", 1.2], ["Tusker", People.animal("tusker"), "charge", 1.2], ["Elemental", People.animal("elemental"), "bolt", 0.9]]:
		_reset_player()
		var n := _foe(row[1], 5.0 if row[2] in ["leap", "charge", "bolt"] else 2.0)
		var kind := ""
		var since := 0.0
		for i in 900:
			await get_tree().physics_frame
			_player.velocity = Vector3.ZERO
			if n.moves.is_warning():
				kind = n.moves.attack
				since += 1.0 / 60.0
			elif since > 0.0:
				break
		_check("%s: a %s attack, %.2f s warning" % [row[0], kind, since], kind == row[2] and absf(since - float(row[3])) < 0.08)
		await _seconds(1.5)
		_check("  standing still, it hurts (%.0f)" % (PlayerStats.max_health - PlayerStats.health), PlayerStats.health < PlayerStats.max_health)
		# Once more: this time you walk away.
		_reset_player()
		await _clear()
		n = _foe({"Goblin": People.goblin, "Orc": People.orc}.get(row[0], People.animal.bind(String(row[0]).to_lower())).call(), 5.0 if row[2] in ["leap", "charge", "bolt"] else 2.0)
		for i in 900:
			await get_tree().physics_frame
			if n.moves.is_warning():
				break
		var way := "move_left" if row[2] in ["leap", "charge", "bolt"] else "move_back"
		Input.action_press(way)
		for i in 240:
			await get_tree().physics_frame
			if n.moves.is_open() or n.moves.step == FightMoves.Step.HOP:
				break
		await _seconds(0.5 if row[2] == "bolt" else 0.0)
		Input.action_release(way)
		_check("  walking away from it works (%.0f lost)" % (PlayerStats.max_health - PlayerStats.health), PlayerStats.health >= PlayerStats.max_health - 0.1)
		await _clear()


func _clicking() -> void:
	_reset_player()
	var n := _foe(People.templar(), 1.4)
	n.max_health = 5000.0
	n.health = 5000.0
	await _frames(5)
	for i in 14:
		_combat._cooldown = 0.0
		PlayerStats.energy = 200.0
		await _combat.attack()
		await _seconds(0.12)
	_check("punching without stopping: he pushes through and swings (%d swings)" % n.moves.swings, n.moves.swings >= 1)
	await _clear()
	_reset_player()
	var orc := _foe(People.orc(), 1.6)
	for i in 600:
		await get_tree().physics_frame
		if orc.moves.is_warning():
			break
	orc.take_hit(Hit.make(1.0, Vector3.ZERO, _player, "fist"))
	_check("an orc doesn't stop for a punch", orc.moves.is_warning())
	var big := Hit.make(1.0, Vector3.ZERO, _player, "fist")
	big.heavy = true
	orc.take_hit(big)
	_check("but he does for a heavy blow", orc.state == NPC.State.STUMBLE and not orc.moves.is_warning())
	await _clear()


func _stunning() -> void:
	_reset_player()
	var n := _foe(People.templar(), 1.4)
	n.health = 60.0
	await _frames(40)
	n.stun()
	_check("stunned: stars round his head", n.is_stunned() and is_instance_valid(n._stars))
	PlayerStats.energy = 50.0
	await _combat.attack()
	_check("the next hit does double (%.0f)" % (60.0 - n.health), is_equal_approx(n.health, 40.0))
	_check("  and gives Energy back", PlayerStats.energy > 60.0)
	_check("  and the stars are gone", not n.is_stunned())
	await _clear()
	# A parry, in the middle of his swing.
	PlayerCombat.all_moves = true
	for kind: String in ["goblin", "captain", "wolf"]:
		_reset_player()
		n = _foe(FightRoom.make(kind), 1.5 if kind != "wolf" else 4.0)
		for i in 900:
			await get_tree().physics_frame
			_player.velocity = Vector3.ZERO
			if (n.moves.step == FightMoves.Step.RUSH and n.global_position.distance_to(_player.global_position) < 2.4) if kind == "wolf" else (n.moves.is_warning() and n.moves._time < 0.1):
				break
		Input.action_press("block")
		for i in 40:
			await get_tree().physics_frame
			if n.is_stunned():
				break
		Input.action_release("block")
		_check("parried %s: seeing stars, and his attack is over" % kind, n.is_stunned() and not n.moves.is_busy())
		await _clear()
	PlayerCombat.all_moves = false
	# A boar into a wall.
	_reset_player()
	var b := _foe(People.animal("tusker"), 6.0)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(8, 4, 0.6)
	shape.shape = box
	wall.add_child(shape)
	_room.add_child(wall)
	wall.global_position = SPOT + Vector3(0, 2, 2.5)
	for i in 900:
		await get_tree().physics_frame
		if b.moves.step == FightMoves.Step.RUSH:
			_player.global_position = SPOT + Vector3(6, 0, 0)
		if b.is_stunned():
			break
	_check("a charge into a wall: seeing stars", b.is_stunned())
	wall.queue_free()
	await _clear()


func _guards() -> void:
	_reset_player()
	var n := _foe(People.templar(), 1.4)
	n.max_health = 500.0
	n.health = 500.0
	await _frames(10)
	var bounced := false
	for i in 3:
		n.moves.cancel()
		n.state = NPC.State.FIGHT
		n._steady = 0.0
		n._block_time = 0.8
		n.is_blocking = true
		_combat._cooldown = 0.0
		await _combat.attack()
		bounced = bounced or "fist_block" in Sfx.last
	_check("hits on his guard bounce off", bounced)
	_check("the third breaks it", n.is_stunned())
	# Yours: fists against a heavy blow.
	await _clear()
	_reset_player()
	n = _foe(People.orc(), 1.6, false)
	await _frames(3)
	var h := Hit.make(20.0, Vector3.ZERO, n, "enemy")
	h.heavy = true
	Input.action_press("block")
	await _seconds(0.4)
	var before := PlayerStats.health
	_player.take_hit(h)
	_check("a heavy blow goes through your fists (%.0f of 20)" % (before - PlayerStats.health), before - PlayerStats.health > 12.0)
	Input.action_release("block")
	await _clear()


# --- Groups --------------------------------------------------------------------------------------

func _groups() -> void:
	for row: Array in [["7 thugs", 7, 2, 2], ["5 orcs at the camps", 5, 3, 3], ["3 in your first fight", 3, 1, 1]]:
		_reset_player()
		Fights.most = 0
		var all: Array[NPC] = []
		for i in int(row[1]):
			var n := People.orc() if "orcs" in row[0] else People.templar()
			if "thugs" in row[0]:
				n.fight_style = "thug"
			n.crowd = row[2]
			_foe(n, 3.0)
			n.global_position = SPOT + Vector3(cos(i * 0.9), 0, sin(i * 0.9)) * 5.0
			all.append(n)
		var busy := 0
		var taken := 0.0
		var landed: Array[float] = []
		for i in 1200:
			await get_tree().physics_frame
			_player.velocity = Vector3.ZERO
			_player.global_position = SPOT
			busy = maxi(busy, all.filter(func(n: NPC) -> bool: return n.moves.is_warning()).size())
			if PlayerStats.health < PlayerStats.max_health:
				taken += PlayerStats.max_health - PlayerStats.health
				landed.append(i / 60.0)
				PlayerStats.health = PlayerStats.max_health
			if i == 500 and _dir != "" and int(row[1]) == 7:
				await _shot("group")
		_check("%s: never more than %d at once (%d had a turn, %d swinging)" % [row[0], row[3], Fights.most, busy], Fights.most <= int(row[3]) and busy <= int(row[3]) and Fights.most > 0)
		var had := all.filter(func(n: NPC) -> bool: return n.moves.swings > 0).size()
		var close := 0
		for i in range(1, landed.size()):
			if landed[i] - landed[i - 1] < 0.3:
				close += 1
		_check("  %d hits in 20 s (%.0f Health), %d of them had a go, %d too close together" % [landed.size(), taken, had, close], landed.size() >= 4 and landed.size() <= 24 and had >= mini(3, int(row[1])) and close == 0)
		await _clear()
	# At your back: a warning first.
	_reset_player()
	var n := _foe(People.goblin(), 2.0)
	n.global_position = SPOT + Vector3(0, 0, 1.6)
	var warned := 0.0
	for i in 600:
		await get_tree().physics_frame
		if n.moves.is_warning():
			warned += 1.0 / 60.0
		elif warned > 0.0:
			break
	_check("from behind: a longer warning (%.2f s), with a sign" % warned, warned > 0.8)
	await _clear()


# --- Feel ----------------------------------------------------------------------------------------

func _feel() -> void:
	_reset_player()
	var n := _foe(People.templar(), 1.3, false)
	n.max_health = 500.0
	n.health = 500.0
	await _frames(5)
	Sfx.last.clear()
	await _combat._arms.get_tree().physics_frame
	_combat._cooldown = 0.0
	_combat.attack()
	var stopped := 0.0
	for i in 30:
		await get_tree().physics_frame
		if _combat._arms._frozen > 0.0 and n._frozen > 0.0:
			stopped += 1.0 / 60.0
	_check("a punch stops you both for a moment (%.2f s)" % stopped, stopped > 0.02 and stopped < 0.12)
	_check("  with a whoosh and a thud", "fist_swing" in Sfx.last and Sfx.last.any(_is_hit))
	_check("  the view is back where it was", absf(_player._camera.rotation.x) < 0.001 and absf(_player._camera.rotation.y) < 0.001)
	await _clear()
	Sfx.last.clear()
	_combat._cooldown = 0.0
	_combat.attack()
	var froze := false
	for i in 30:
		await get_tree().physics_frame
		froze = froze or _combat._arms._frozen > 0.0
	_check("a miss: only the whoosh", not froze and not Sfx.last.any(_is_hit) and "fist_swing" in Sfx.last)
	for s: String in ["punch", "sword_swing", "sword_hit", "sword_block", "parry", "guard_break", "knockout", "heavy_hit", "ow_man", "ow_woman"]:
		_check("  there's a sound for %s" % s, Sfx.has(s))
	n = _foe(People.templar(), 1.3, false)
	n.global_position = SPOT + Vector3(1.5, 0, 0)
	_player.take_hit(Hit.make(5.0, Vector3.ZERO, n, "enemy"))
	var edges: Array = _player.get_node("HUD")._edges.strength()
	_check("hit from the right: the right edge goes red", edges[1] > 0.3 and edges[0] == 0.0)
	await _clear()


## Every animal and person there is: a few seconds each, no errors, and it does attack.
func _everything() -> void:
	for row: Array in FightRoom.ENEMIES:
		_reset_player()
		var n: NPC = FightRoom.make(row[1])
		_foe(n, 4.0)
		var got := false
		for i in 900:
			await get_tree().physics_frame
			_player.velocity.x = 0.0
			_player.velocity.z = 0.0
			PlayerStats.health = maxf(PlayerStats.health, 60.0) if PlayerStats.health > 59.0 else PlayerStats.health
			if PlayerStats.health < PlayerStats.max_health:
				got = true
				break
		_check("%s fights (%s)" % [row[0], n.moves.style_name()], got)
		await _clear()
		for s in get_tree().get_nodes_in_group("bolts"):
			s.queue_free()


func _pictures() -> void:
	if _dir == "":
		return
	for row: Array in [["orc", "orc", 1.9], ["templar", "captain", 1.7], ["wolf", "wolf", 4.0], ["tusker", "tusker", 6.0], ["elemental", "elemental", 6.0], ["spider", "spider", 1.8]]:
		_reset_player()
		var n := _foe(FightRoom.make(row[1]), row[2])
		for i in 900:
			await get_tree().physics_frame
			_player.velocity = Vector3.ZERO
			if n.moves.is_warning() and n.moves._time < n.moves._warn * 0.42 and (n.moves.attack != "quick" or row[0] in ["spider", "templar"]):
				break
		await _shot("warn_" + row[0])
		if row[0] == "orc":
			for k in 4:
				await _seconds(0.1)
				await _shot("orc_%d" % k)
		if row[0] == "elemental":
			await _seconds(0.65)
			await _shot("bolt")
		if row[0] == "orc":
			_player.global_position += Vector3(0, 0, 2.5)
			await _seconds(0.9)
			await _shot("orc_stuck")
		if row[0] == "templar":
			n.stun(3.0)
			await _seconds(0.3)
			await _shot("stunned")
			_combat._cooldown = 0.0
			_combat.attack()
			await _seconds(0.13)
			await _shot("hit")
		await _clear()
	var n2 := _foe(FightRoom.make("orc"), 1.5, false)
	n2.global_position = SPOT + Vector3(1.5, 0, 0.3)
	_player.take_hit(Hit.make(5.0, Vector3.ZERO, n2, "enemy"))
	await get_tree().process_frame
	await _shot("hurt")
	await _clear()


func _fight_room() -> void:
	_reset_player()
	var money := PlayerStats.money
	var weapon_count := _combat.available_weapons().size()
	var room := FightRoom.enter(_player)
	await _frames(30)
	_check("the fight room: you stand in it", _player.is_on_floor() and _player.global_position.y > 300.0)
	_check("  no saving in there", SaveSystem.why_cant_save() != "")
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F2
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	await get_tree().process_frame
	_check("F2 opens the menu and stops time", room.menu.visible and get_tree().paused)
	if _dir != "":
		await _shot("menu")
	room.add("goblin", 3)
	room.add("orc", 1)
	_check("  enemies wait until you close it", room.living() == 4)
	room.menu.close()
	await _seconds(1.5)
	_check("closed: they come for you", room.get_children().filter(func(c: Node) -> bool: return c is NPC and c.target == _player).size() == 4)
	if _dir != "":
		await _shot("room")
	PlayerCombat.all_moves = true
	_check("all weapons and spells (%d)" % _combat.available_weapons().size(), _combat.available_weapons().size() == PlayerCombat.WEAPON_NAMES.size() and _combat.knows("parry"))
	room.endless_power = true
	for w in _combat.available_weapons():
		_combat.set_weapon(w)
		_combat._cooldown = 0.0
		_combat.attack()
		await _seconds(0.7)
		_check("  %s works" % PlayerCombat.weapon_name(w), _combat.weapon == w)
	PlayerStats.take_damage(9999.0, true)
	await get_tree().create_timer(5.0, true).timeout
	_check("knocked out: you're back at the start, no silver lost", not _player.is_dead and PlayerStats.money == money and room.living() == 0)
	room.add("giant_boar", 1)
	room.start()
	await _seconds(5.0)
	_check("the Giant Boar too", room.living() == 1)
	room.leave()
	await _frames(5)
	_check("leaving: back where you were, with your own weapons", _player.global_position.distance_to(SPOT) < 1.5 and _combat.available_weapons().size() == weapon_count and not FightRoom.is_open())
	_check("  and dying is dying again", not _player.knockout_only)


func _shot(called: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + called + ".png")


func _is_hit(sound: String) -> bool:
	return sound.begins_with("hit_") or sound in ["punch", "heavy_hit"]
