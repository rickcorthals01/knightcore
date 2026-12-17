extends Node
## Test of combat (Phase 7): fists, sword, Fireball, blocking, ragdolls, townsfolk getting up and
## running, Templars and EnergyKnight, dying and respawning, sparring with Pym.
## Run in a window (it needs the captured mouse):
##   godot --path . --fixed-fps 60 res://scenes/tests/combat_test.tscn

var _failures: int = 0
var _room: Node3D
var _player: CharacterBody3D
var _combat: PlayerCombat


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	_room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_room)
	_player = _room.get_node("Player")
	_combat = _player.combat
	# Fighters block 30% of punches at random; here every punch lands so the checks are steady.
	NPC.block_chance = 0.0
	Clock.set_stage(Clock.Stage.MORNING)
	await _frames(5)
	_player.capture_mouse()
	await _fists_and_townsfolk()
	await _knockout_and_get_up()
	await _sword_and_strength()
	await _blocking()
	await _knight_moves()
	await _fireball()
	await _templar_fight()
	await _resolves()
	await _dying()
	await _sparring()
	print("ALL PASSED" if _failures == 0 else "FAILED", ": %d failure(s)" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)


# --- Fists ---------------------------------------------------------------------------------------

func _fists_and_townsfolk() -> void:
	var gerald: NPC = _room.get_node("Rosie")  # Cowardly
	await _face(gerald, 1.2)
	var energy := PlayerStats.energy
	_check("you start with fists", _combat.weapon == "fists" and _combat.available_weapons() == ["fists"])
	await _combat.attack()
	_check("punch: 10 damage", is_equal_approx(gerald.health, 90.0))
	_check("punch costs 5 Energy", energy - PlayerStats.energy >= 4.9)
	_check("punch shows his health bar", _player.get_node("HUD")._enemy_box.visible)
	_check("punched: he stumbles", gerald.state == NPC.State.STUMBLE)
	await _seconds(1.0)
	_check("then runs away", gerald.state == NPC.State.FLEE)
	var d := gerald.global_position.distance_to(_player.global_position)
	_check("running away from you (%.1f m)" % d, d > 3.0)
	_check("can't talk to her while she runs", not gerald.can_interact(_player))
	var home := gerald._home
	Engine.time_scale = 3.0
	await _until(func() -> bool: return gerald.state == NPC.State.WARY, 4.0)
	var far := gerald.global_position.distance_to(_player.global_position)
	_check("she stops running (%.1f m away)" % far, gerald.state == NPC.State.WARY and far < 32.0)
	await _until(func() -> bool: return gerald.state == NPC.State.WALK_HOME, 7.0)
	_check("then walks back home", gerald.state == NPC.State.WALK_HOME)
	await _until(func() -> bool: return gerald.state == NPC.State.IDLE, 12.0)
	Engine.time_scale = 1.0
	_check("home again, full health (%.1f m from home)" % gerald.global_position.distance_to(home), gerald.state == NPC.State.IDLE and gerald.global_position.distance_to(home) < 0.6 and is_equal_approx(gerald.health, 100.0))


func _knockout_and_get_up() -> void:
	var rosie := People.townsperson(7)
	rosie.resolve = NPC.Resolve.COWARDLY
	_room.add_child(rosie)
	rosie.global_position = Vector3(20, 0, 20)
	await _face(rosie, 1.2)
	rosie.health = 5.0
	await _combat.attack()
	_check("0 Health: knocked out", rosie.state == NPC.State.DOWN)
	var ragdoll := _room.get_node_or_null("Ragdoll") as Node3D
	_check("a ragdoll replaces her body", ragdoll != null and rosie.model.is_ragdoll())
	var start := rosie.global_position
	await _seconds(2.0)
	if ragdoll:
		var hips := Mannequin.ragdoll_position(ragdoll)
		_check("the ragdoll lies on the floor (hips at %.2f m)" % hips.y, hips.y < 0.6 and hips.y > -0.2)
		_check("the ragdoll stays in one piece (%.1f m away)" % hips.distance_to(start), hips.distance_to(start) < 5.0)
	await _seconds(2.6)
	_check("townsfolk never die: she gets up", rosie.state in [NPC.State.GETTING_UP, NPC.State.FLEE])
	_check("the ragdoll is gone, her body is back", not is_instance_valid(ragdoll) and not rosie.model.is_ragdoll())
	await _seconds(2.2)
	_check("then runs", rosie.state == NPC.State.FLEE)
	rosie.queue_free()
	await _frames(2)


# --- Sword ---------------------------------------------------------------------------------------

func _sword_and_strength() -> void:
	Inventory.add("debug_sword")
	_check("swords are Knight-only: no class, no sword", not Equipment.equip("debug_sword"))
	GameState.set_player_class(GameState.PlayerClass.WIZARD)
	_check("  nor for a Wizard", not Equipment.equip("debug_sword"))
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	Equipment.equip("debug_sword")  # +5 Strength
	_check("sword equipped: sword available", "sword" in _combat.available_weapons())
	_combat.switch_weapon()
	_check("Q switches to the sword", _combat.weapon == "sword" and _combat._held != null)
	_check("+5 Strength: +25% melee damage", is_equal_approx(PlayerStats.melee_damage_multiplier, 1.25))
	var tessa: NPC = _room.get_node("Tessa")
	tessa.health = 100.0
	await _face(tessa, 1.6)
	var energy := PlayerStats.energy
	await _combat.attack()
	_check("sword: 25 x 1.25 = 31.25 damage (got %.2f)" % (100.0 - tessa.health), is_equal_approx(tessa.health, 100.0 - 31.25))
	_check("swing costs 10 Energy", energy - PlayerStats.energy >= 9.9)
	tessa.calm_down()
	tessa._timer = 0.0
	tessa.state = NPC.State.IDLE
	tessa.health = 100.0
	Equipment.unequip(ItemData.Slot.WEAPON)
	await _frames(2)
	_check("sword off: back to fists", _combat.weapon == "fists")
	GameState.set_player_class(GameState.PlayerClass.NONE)


# --- Blocking ------------------------------------------------------------------------------------

func _blocking() -> void:
	var t := People.templar()
	_room.add_child(t)
	t.aggressive = false
	t.global_position = _player.global_position + -_player.global_basis.z * 1.3
	await _frames(3)
	PlayerStats.refill()
	Input.action_press("block")
	await _frames(3)
	_check("holding right click blocks", _combat.is_blocking)
	var h := Hit.make(10.0, Vector3.ZERO, t, "enemy")
	var before := PlayerStats.health
	var energy := PlayerStats.energy
	_player.take_hit(h)
	var taken := before - PlayerStats.health
	_check("fist block: 50%% stopped (took %.1f of 10)" % taken, taken <= 5.01 and taken > 4.0)
	_check("a blocked hit costs 10 Energy", energy - PlayerStats.energy >= 9.9)
	Input.action_release("block")
	await _frames(3)
	before = PlayerStats.health
	_player.take_hit(h)
	_check("not blocking: full hit (less Stamina reduction)", before - PlayerStats.health > 9.0)
	t.queue_free()
	PlayerStats.refill()
	await _frames(2)


# --- Knight moves (Phase 23) --------------------------------------------------------------------

func _knight_moves() -> void:
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	Training.reset()
	Equipment.equip("debug_sword")
	_combat.set_weapon("sword")
	var t := People.templar()
	_room.add_child(t)
	t.aggressive = false
	t.global_position = _player.global_position + -_player.global_basis.z * 1.3
	await _frames(3)
	PlayerStats.refill()
	_check("not learned yet: no dodge, no heavy blow", not _combat.dodge() and not _combat.can_heavy())
	# A Knight's sword block.
	Input.action_press("block")
	await _seconds(0.4)
	var h := Hit.make(10.0, Vector3.ZERO, t, "enemy")
	var before := PlayerStats.health
	var energy := PlayerStats.energy
	_player.take_hit(h)
	_check("sword block: 90%% stopped (took %.2f of 10)" % (before - PlayerStats.health), before - PlayerStats.health <= 1.01)
	_check("  for 6 Energy", is_equal_approx(energy - PlayerStats.energy, 6.0))
	Input.action_release("block")
	await _frames(3)
	for l: String in ["parry", "dodge", "heavy"]:
		Training.complete("energyknight", l)
	# Parry: the guard goes up just before the hit.
	t.target = _player
	t.state = NPC.State.FIGHT
	Input.action_press("block")
	await _frames(2)
	before = PlayerStats.health
	energy = PlayerStats.energy
	var parried := [0]
	_combat.parried.connect(func(_s: Node) -> void: parried[0] += 1)
	_player.take_hit(h)
	_check("parry: no damage, no Energy", before == PlayerStats.health and energy == PlayerStats.energy and parried[0] == 1)
	_check("  and he staggers", t.state == NPC.State.STUMBLE)
	await _seconds(0.4)
	_player.take_hit(h)
	_check("too late for a parry: a normal block", parried[0] == 1 and before - PlayerStats.health > 0.0)
	Input.action_release("block")
	await _frames(3)
	# Dodge.
	t.state = NPC.State.FIGHT
	t.target = _player
	t.moves._begin("quick", 0.3)
	var dodged := [0]
	_combat.dodged.connect(func(_s: Node) -> void: dodged[0] += 1)
	var from := _player.global_position
	energy = PlayerStats.energy
	_check("dodge: Left Alt hops", _combat.dodge())
	_check("  for 15 Energy", is_equal_approx(energy - PlayerStats.energy, 15.0))
	_check("  his swing counts as dodged", dodged[0] == 1)
	before = PlayerStats.health
	_player.take_hit(h)
	_check("  nothing hits you mid-hop", before == PlayerStats.health)
	await _seconds(0.3)
	_check("  you hopped (%.1f m)" % _player.global_position.distance_to(from), _player.global_position.distance_to(from) > 1.2)
	_check("  not again straight away", not _combat.dodge())
	t.moves.cancel()
	# Heavy blow: hold left click, let go.
	t.queue_free()
	var dummy := People.templar()
	_room.add_child(dummy)
	dummy.aggressive = false
	dummy.max_health = 1000.0
	dummy.health = 1000.0
	await _seconds(0.7)
	await _face(dummy, 1.6)
	PlayerStats.refill()
	PlayerCombat.heavy_knockdown_chance = 0.0
	energy = PlayerStats.energy
	var press := InputEventAction.new()
	press.action = "attack"
	press.pressed = true
	Input.parse_input_event(press)
	await _seconds(0.6)
	var release := InputEventAction.new()
	release.action = "attack"
	release.pressed = false
	Input.parse_input_event(release)
	await _seconds(0.8)
	_check("heavy blow: twice the sword (25 x 1.25 x 2 = 62.5, got %.1f)" % (1000.0 - dummy.health), is_equal_approx(dummy.health, 1000.0 - 62.5))
	_check("  for 20 Energy", energy - PlayerStats.energy >= 19.9)
	_check("  no knockdown this time", not dummy.is_down())
	PlayerCombat.heavy_knockdown_chance = 1.0
	dummy.health = 1000.0
	dummy.state = NPC.State.IDLE
	await _face(dummy, 1.6)
	PlayerStats.refill()
	_combat._cooldown = 0.0
	await _combat.heavy_attack()
	_check("  sometimes it knocks them down", dummy.is_down())
	PlayerCombat.heavy_knockdown_chance = 0.2
	var hits := 0
	for i in 2000:
		if randf() < PlayerCombat.heavy_knockdown_chance:
			hits += 1
	_check("  1 in 5 (%d of 2000)" % hits, hits > 320 and hits < 480)
	dummy.queue_free()
	Equipment.unequip(ItemData.Slot.WEAPON)
	Inventory.remove("debug_sword", Inventory.count("debug_sword"))
	Training.reset()
	GameState.set_player_class(GameState.PlayerClass.NONE)
	PlayerStats.refill()
	await _frames(3)


# --- Fireball ------------------------------------------------------------------------------------

func _fireball() -> void:
	_check("no Fireball before learning it", not "fireball" in _combat.available_weapons())
	GameState.set_flag("spell_fireball")
	_combat.set_weapon("fireball")
	_check("Fireball learned and selected", _combat.weapon == "fireball")
	var t := People.templar()
	t.aggressive = false
	_room.add_child(t)
	var t2 := People.templar()
	t2.aggressive = false
	_room.add_child(t2)
	# Open ground in the room's south-east corner.
	t.global_position = Vector3(20, 0, 18)
	t2.global_position = Vector3(21.2, 0, 17.5)
	await _frames(3)
	await _face(t, 6.0)
	_player._head.rotation.x = deg_to_rad(-6.0)
	_player._pitch = -6.0
	var mana := PlayerStats.mana
	await _combat.attack()
	_check("Fireball costs 35 Mana (%.1f, less a little regen)" % (mana - PlayerStats.mana), mana - PlayerStats.mana > 32.5)
	await _seconds(0.6)
	_check("direct hit: 35 damage (%.0f left of 60)" % t.health, is_equal_approx(t.health, 25.0))
	_check("direct hit: knocked over", t.state == NPC.State.DOWN)
	_check("the blast catches the one beside him", t2.health < 60.0 and t2.state == NPC.State.DOWN)
	_check("the blast doesn't hurt you", is_equal_approx(PlayerStats.health, PlayerStats.max_health))
	# Down, but not out: a punch on the ragdoll still lands.
	_combat.set_weapon("fists")
	var down_at := Mannequin.ragdoll_position(t._ragdoll)
	await _place(down_at + (down_at - t2.global_position).normalized() * 1.2 + Vector3(0, 0.1, 0))
	var to_body := down_at - (_player.get_node("Head/Camera3D") as Camera3D).global_position
	_player.rotation.y = atan2(-to_body.x, -to_body.z)
	_player._pitch = rad_to_deg(atan2(to_body.y, Vector2(to_body.x, to_body.z).length()))
	_player._head.rotation.x = deg_to_rad(_player._pitch)
	await _frames(2)
	var before := t.health
	await _combat.attack()
	await _seconds(0.3)
	_check("punching someone who's down still hurts (%.0f -> %.0f)" % [before, t.health], t.health < before and t.state in [NPC.State.DOWN, NPC.State.DEAD])
	# Story people shrug off your hits.
	var ek := People.energy_knight()
	_room.add_child(ek)
	ek.global_position = _player.global_position + Vector3(4, 0, 0)
	await _frames(3)
	var ek_health := ek.health
	ek.take_hit(Hit.make(50.0, Vector3(0, 0, 3), _player, "fist"))
	var h := Hit.make(35.0, Vector3(0, 2, 3), _player, "fire")
	h.knockdown = true
	ek.take_hit(h)
	await _frames(5)
	_check("EnergyKnight shrugs off your punch and Fireball", ek.health == ek_health and ek.state != NPC.State.DOWN and ek.target != _player)
	ek.queue_free()
	_combat.set_weapon("fireball")
	PlayerStats.mana = 10.0
	await _seconds(0.7)
	await _combat.attack()
	_check("not enough Mana: no Fireball", PlayerStats.mana >= 10.0)
	_combat.set_weapon("fists")
	_player._head.rotation.x = 0.0
	_player._pitch = 0.0
	for n in [t, t2]:
		if n._ragdoll:
			n._ragdoll.queue_free()
		n.queue_free()
	PlayerStats.refill()
	await _frames(3)


# --- A group fight -------------------------------------------------------------------------------

func _templar_fight() -> void:
	await _place(Vector3(20, 0.05, 27))
	_player.rotation.y = 0.0
	People.spawn_templar_fight(_player)
	await _frames(3)
	var templars := get_tree().get_nodes_in_group("fighters").filter(func(f: Node) -> bool: return f.team == "templars")
	var ek: NPC = get_tree().get_nodes_in_group("fighters").filter(func(f: Node) -> bool: return f.team == "allies")[0]
	_check("4 Templars and EnergyKnight", templars.size() == 4 and ek != null)
	PlayerStats.max_health  # (Stamina etc. unchanged)
	var hp := PlayerStats.health
	Engine.time_scale = 2.0
	await _seconds(5.0)
	Engine.time_scale = 1.0
	_check("Templars come for you (lost %.0f Health)" % (hp - PlayerStats.health), PlayerStats.health < hp)
	var hurt := templars.filter(func(t: NPC) -> bool: return not is_instance_valid(t) or t.health < t.max_health)
	_check("EnergyKnight fights the Templars (%d hurt)" % hurt.size(), hurt.size() >= 1)
	_check("Templars attack EnergyKnight too", ek.health < ek.max_health or ek.target != null)
	# Finish them so they die and stay down.
	var victim: NPC = templars[0]
	victim.take_hit(Hit.make(999.0, Vector3.FORWARD, _player, "fist"))
	_check("Templars can die", victim.state == NPC.State.DEAD)
	_check("dead Templars don't fight", not victim.is_in_group("fighters"))
	for t: NPC in templars:
		if is_instance_valid(t):
			t.aggressive = false
			t.target = null
	ek.target = null
	ek.aggressive = false
	PlayerStats.refill()
	await _frames(3)


# --- Resolve -------------------------------------------------------------------------------------

func _resolves() -> void:
	var talk: CanvasLayer = _player.get_node("TalkUI")
	PlayerStats.refill()
	# Assertive: a warning first.
	var gerald: NPC = _room.get_node("OldGerald")
	await _face(gerald, 1.2)
	await _combat.attack()
	_check("Assertive: warns you", talk.bubble_text().begins_with("Old Gerald:") and _said(talk, "assertive_warn"))
	await _seconds(0.7)
	_check("Assertive: doesn't run yet", gerald.state == NPC.State.IDLE)
	await _combat.attack()
	await _seconds(0.6)
	_check("Assertive: hit again, he walks off (doesn't run)", gerald.state == NPC.State.WALK_HOME and _said(talk, "assertive_flee"))
	await _face(gerald, 1.2)
	await _combat.attack()
	await _seconds(0.6)
	_check("Assertive: hit him once more, he fights", gerald.state == NPC.State.FIGHT and gerald.target == _player and _said(talk, "fed_up"))
	gerald.calm_down()
	gerald.state = NPC.State.IDLE
	gerald.global_position = gerald._home
	gerald.health = 100.0
	# Defensive: fights back.
	var d := People.townsperson(8)
	d.resolve = NPC.Resolve.DEFENSIVE
	_room.add_child(d)
	d.global_position = Vector3(20, 0, 20)
	await _face(d, 1.3)
	PlayerStats.refill()
	await _combat.attack()
	_check("Defensive: says so", _said(talk, "defensive_hit"))
	await _seconds(0.6)
	_check("Defensive: fights you", d.state == NPC.State.FIGHT and d.target == _player and d.is_in_group("fighters"))
	var hp := PlayerStats.health
	await _seconds(3.0)
	_check("Defensive: hits you (%.0f)" % (hp - PlayerStats.health), PlayerStats.health < hp)
	d.health = 25.0
	await _combat.attack()
	await _seconds(0.6)
	_check("Defensive: low Health, still fights (never runs)", d.state == NPC.State.FIGHT and d._provoked)
	# Defensive, knocked down: gives up.
	d.state = NPC.State.IDLE
	d.global_position = Vector3(20, 0, 20)
	d.health = 100.0
	await _face(d, 1.3)
	await _combat.attack()
	await _seconds(0.6)
	d.health = 3.0
	await _seconds(0.5)
	await _combat.attack()
	_check("Defensive: knocked down", d.state == NPC.State.DOWN)
	await _seconds(6.3)
	_check("then gives up and walks off", d.state == NPC.State.WALK_HOME and d._gave_up and not d._provoked and _said(talk, "give_up"))
	d.queue_free()
	# Aggressive: picks on you for your rags.
	PlayerStats.refill()
	await _place(Vector3(20, 0.05, 27))
	_player.rotation.y = 0.0
	var a := People.townsperson(9)
	a.resolve = NPC.Resolve.AGGRESSIVE
	a.trigger = "rags"
	var calm := People.townsperson(10)
	calm.resolve = NPC.Resolve.AGGRESSIVE
	calm.trigger = "drunk"
	_room.add_child(a)
	_room.add_child(calm)
	a.global_position = Vector3(19, 0, 21)
	calm.global_position = Vector3(22, 0, 21)
	_check("you're in rags", a.triggered_by_player())
	await _seconds(1.0)
	_check("Aggressive (rags): attacks on sight", a._provoked and a.state == NPC.State.FIGHT and _said(talk, "aggro_rags"))
	_check("Aggressive (drunk): you're sober, he leaves you alone", not calm._provoked)
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	calm.trigger = "class_knight"
	_check("class trigger", calm.triggered_by_player())
	GameState.set_player_class(GameState.PlayerClass.NONE)
	_check("class trigger off", not calm.triggered_by_player())
	calm.queue_free()
	# He may block; keep swinging.
	for i in 5:
		if a.state == NPC.State.DOWN:
			break
		a.health = 1.0
		a._block_time = 0.0
		a.is_blocking = false
		await _face(a, 1.2)
		await _combat.attack()
		await _seconds(0.5)
	_check("Aggressive: fights until knocked down", a.state == NPC.State.DOWN)
	await _seconds(6.3)
	_check("Aggressive: gets up and gives up", a.state == NPC.State.WALK_HOME and not a._provoked)
	await _seconds(1.5)
	_check("...and doesn't pick on you again", not a._provoked)
	a.queue_free()
	# The mix.
	var counts := [0, 0, 0, 0]
	for i in 4000:
		counts[People.random_resolve()] += 1
	_check("Resolve mix ~20/35/40/5 (%s)" % str(counts), absf(counts[0] - 800) < 130 and absf(counts[1] - 1400) < 160 and absf(counts[2] - 1600) < 160 and absf(counts[3] - 200) < 70)
	# A beaten enemy in a planned fight stays down, out cold: no getting up, no running off.
	var s := People.templar()
	s.aggressive = false
	s.can_die = false
	s.stay_down_when_beaten = true
	_room.add_child(s)
	s.place_at(_player.global_position + -_player.global_basis.z * 3.0, 0.0)
	await _frames(3)
	s.take_hit(Hit.make(999.0, Vector3(0, 1, 1), _player, "fist"))
	await _seconds(8.0)
	_check("planned-fight enemy, beaten: stays down", is_instance_valid(s) and s.state == NPC.State.DOWN)
	s.queue_free()
	NPC.show_resolve = true
	await _frames(2)
	_check("debug: Resolve shown over heads", gerald._resolve_label.visible and gerald._resolve_label.text == "Assertive")
	NPC.show_resolve = false
	PlayerStats.refill()


func _said(talk: CanvasLayer, key: String) -> bool:
	for line: String in NPC.LINES[key]:
		if talk.bubble_text().ends_with(line):
			return true
	return false


func _until(condition: Callable, max_seconds: float) -> void:
	var t := 0.0
	while t < max_seconds and not condition.call():
		await get_tree().process_frame
		t += get_process_delta_time()


# --- Dying ---------------------------------------------------------------------------------------

func _dying() -> void:
	PlayerStats.money = 50
	var stage := int(Clock.stage)
	var day := Clock.day
	var spot := get_tree().get_first_node_in_group("respawn") as Node3D
	var t := People.templar()
	_room.add_child(t)
	t.global_position = _player.global_position + -_player.global_basis.z * 1.3
	await _frames(2)
	PlayerStats.health = 3.0
	_player.take_hit(Hit.make(8.0, Vector3.ZERO, t, "enemy"))
	_check("0 Health: you die", _player.is_dead)
	_check("the Templar calms down", t.target == null and not t.aggressive)
	await _seconds(5.0)
	_check("you're back", not _player.is_dead and not get_tree().paused)
	_check("at the Tavern bed", _player.global_position.distance_to(spot.global_position) < 0.5)
	_check("lost 20 silver", PlayerStats.money == 30)
	_check("full bars", is_equal_approx(PlayerStats.health, PlayerStats.max_health))
	var moved := (Clock.day - day) * Clock.STAGE_COUNT + int(Clock.stage) - stage
	_check("1 stage later (moved %d)" % moved, moved == 1)
	PlayerStats.money = 8
	PlayerStats.take_damage(9999.0, true)
	await _seconds(5.0)
	_check("dying with 8 silver: lose 8, never below 0", PlayerStats.money == 0)
	t.queue_free()


# --- Sparring ------------------------------------------------------------------------------------

func _sparring() -> void:
	var pym: NPC = _room.get_node("Pym")
	await _place(pym.global_position + Vector3(0, 0.05, 1.3))
	await _face(pym, 1.3)
	pym.start_spar()
	var result := []
	pym.spar_ended.connect(func(won: bool) -> void: result.append(won), CONNECT_ONE_SHOT)
	PlayerStats.refill()
	pym.health = 25.0
	await _combat.attack()
	_check("spar: he doesn't go down at 0", pym.state != NPC.State.DOWN and pym.state != NPC.State.DEAD)
	_check("spar won", result == [true])
	_check("spar over: he heals up", not pym.sparring and pym.sword == null)
	await _frames(5)
	_close_talk()
	await _frames(3)
	# Losing.
	pym.start_spar()
	result.clear()
	pym.spar_ended.connect(func(won: bool) -> void: result.append(won), CONNECT_ONE_SHOT)
	PlayerStats.health = PlayerStats.max_health * 0.22
	var h := Hit.make(10.0, Vector3.ZERO, pym, "enemy")
	h.nonlethal = true
	_player.take_hit(h)
	_check("spar lost: you stop at 20%%, not dead", not _player.is_dead and PlayerStats.health >= PlayerStats.max_health * 0.2 - 0.01)
	_check("spar lost", result == [false])
	await _frames(5)
	_close_talk()


# --- Helpers -------------------------------------------------------------------------------------

func _close_talk() -> void:
	var talk: CanvasLayer = _player.get_node("TalkUI")
	if talk.is_talking():
		talk._left = true
		talk._chosen.emit(-1)
		talk._advance.emit()


## Stands distance metres from someone, looking at them.
func _face(target: Node3D, distance: float) -> void:
	var from := target.global_position + Vector3(0, 0, distance)
	await _place(from)
	_player.rotation.y = 0.0
	_player._pitch = 0.0
	_player._head.rotation.x = 0.0
	await _frames(3)


func _place(at: Vector3) -> void:
	_player.global_position = at
	_player.velocity = Vector3.ZERO
	await _frames(3)


func _seconds(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
