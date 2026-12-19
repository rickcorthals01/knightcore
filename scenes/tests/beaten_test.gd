extends Node
## Beating people up (GDD §40.12): fists knock townsfolk out, a sword or a spell kills them until a part of the day
## later; knocked over (not out) they get up quicker; blades make them bleed; bushes shake, then go poof.
##   godot --screen 1 --path . --fixed-fps 60 res://scenes/tests/beaten_test.tscn -- <folder for pictures>

var _room: Node3D
var _player: Player
var _combat: PlayerCombat
var _fails := 0
var _dir := ""
const SPOT := Vector3(20, 0.05, 20)


func _ready() -> void:
	if not OS.get_cmdline_user_args().is_empty():
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Player.pretend_captured = true
	NPC.block_chance = 0.0
	PlayerCombat.all_moves = true
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(_room)
	_player = _room.get_node("Player")
	_combat = _player.combat
	await _frames(10)
	for who in get_tree().get_nodes_in_group("npcs"):
		who.queue_free()
	await _frames(3)

	# Fists: out cold, then up again, like before.
	var n := await _someone()
	n.health = 5.0
	await _attack("fists")
	_check("punched out: down, not dead", n.state == NPC.State.DOWN)
	await _seconds(4.6)
	_check("  up again after about 4 s", n.state in [NPC.State.GETTING_UP, NPC.State.FLEE, NPC.State.IDLE, NPC.State.WARY])
	n.queue_free()

	# A sword: dead, the body goes, back home a part of the day later.
	n = await _someone()
	var home: Vector3 = n._home
	n.health = 5.0
	var splats := _splats()
	await _attack("sword")
	_check("a sword: dead", n.state == NPC.State.DEAD and is_instance_valid(n))
	await _seconds(0.8)
	_check("  blood: a few drops landed as splats", _splats() > splats)
	var before_pool := _splats()
	await _seconds(5.0)
	_check("  a pool spread under the body (%d more)" % (_splats() - before_pool), _splats() - before_pool >= 14)
	if _dir != "":
		_player._head.rotation.x = deg_to_rad(-40.0)
		await _frames(3)
		await _shot("blood")
		_player._head.rotation.x = 0.0
	n._timer = 0.01
	await _frames(5)
	_check("  the body goes", not n.visible)
	Clock.skip(200.0)
	await _frames(3)
	_check("  still gone after 200 s", n.state == NPC.State.DEAD and not n.visible)
	Clock.skip(110.0)
	await _frames(3)
	_check("  back home after a part of the day, full health", n.state == NPC.State.IDLE and n.visible and n.global_position.distance_to(home) < 0.1 and is_equal_approx(n.health, n.max_health))
	n.queue_free()

	# Spells and the revolver kill too; sleeping brings them back.
	for w: String in ["fireball", "gun"]:
		n = await _someone()
		n.health = 1.0
		await _attack(w)
		await _seconds(0.6)
		_check("%s: dead" % w, n.state == NPC.State.DEAD)
		Clock.skip_stages(3, true)
		await _frames(3)
		_check("  back after you slept", n.state == NPC.State.IDLE and n.visible)
		n.queue_free()

	# Not story people, and not someone a quest needs.
	n = await _someone()
	n.keep_alive = true
	n.health = 5.0
	await _attack("sword")
	_check("someone a quest needs: only knocked out", n.state == NPC.State.DOWN)
	n.queue_free()

	# Knocked over, not out: up much quicker.
	n = await _someone()
	n.health = 200.0
	n.max_health = 200.0
	var h := Hit.make(10.0, Vector3(0, 1, -3), _player, "fire")
	h.knockdown = true
	n.take_hit(h)
	_check("a Fireball knocks them over", n.state == NPC.State.DOWN)
	await _seconds(1.6)
	_check("  up again after about 1.3 s", n.state != NPC.State.DOWN)
	n.queue_free()

	# They drip for a bit after a cut.
	n = await _someone()
	n.health = 500.0
	n.max_health = 500.0
	await _attack("sword")
	_check("cut: bleeding", n._bleed > 0.0)
	n.queue_free()
	await _frames(3)

	# Bushes.
	var forest := ForestLook.new()
	_room.add_child(forest)
	var at := SPOT + Vector3(0, -0.05, -1.6)
	forest.undergrowth([], [Transform3D(Basis(), at), Transform3D(Basis(), at + Vector3(4, 0, 0)), Transform3D(Basis(), at + Vector3(-4, 0, 0))], [])
	await _frames(3)
	var bushes := get_tree().get_nodes_in_group("bushes")
	_check("the bushes are there", bushes.size() == 1)
	var mm := (bushes[0] as MultiMeshInstance3D).multimesh
	_combat.set_weapon("sword")
	await _look_at_bush(at)
	await _attack("sword", false)
	_check("first sword hit: it shakes, still there", "leaves_sword" in Sfx.last and Bushes.gone_count() == 0)
	await _seconds(0.5)
	await _attack("sword", false)
	_check("second: poof", Bushes.gone_count() == 1 and is_zero_approx(mm.get_instance_transform(0).basis.determinant()) and "bush_poof" in Sfx.last)
	_check("  grass where it stood", get_tree().get_nodes_in_group("bush_grass").size() == 1)
	if _dir != "":
		await _seconds(0.15)
		await _shot("bush_poof")
	await _look_at_bush(at + Vector3(4, 0, 0))
	for i in 4:
		await _attack("fists", false)
		await _seconds(0.3)
	_check("4 punches: still there", Bushes.gone_count() == 1)
	await _attack("fists", false)
	_check("the 5th: poof", Bushes.gone_count() == 2)
	Bushes.blast(_room, at + Vector3(-4, 0.5, 0), 2.5)
	_check("a Fireball blast: poof at once", Bushes.gone_count() == 3)
	Clock.day += 1
	Clock.day_started.emit(Clock.day)
	await _frames(3)
	_check("next day: all back", Bushes.gone_count() == 0 and not is_zero_approx(mm.get_instance_transform(0).basis.determinant()))
	if _dir != "":
		await _shot("bushes_back")
	PlayerCombat.all_moves = false
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


## A townsperson right in front of you.
func _someone() -> NPC:
	_player.global_position = SPOT
	_player.rotation = Vector3.ZERO
	_player._pitch = 0.0
	_player._head.rotation.x = 0.0
	PlayerStats.refill()
	var n := People.townsperson(3)
	n.resolve = NPC.Resolve.COWARDLY
	_room.add_child(n)
	n.global_position = SPOT + Vector3(0, -0.05, -1.4)
	n.rotation.y = PI
	await _frames(5)
	return n


func _look_at_bush(at: Vector3) -> void:
	_player.global_position = at + Vector3(0, 0.05, 1.7)
	_player.rotation = Vector3.ZERO
	_player._pitch = -22.0
	_player._head.rotation.x = deg_to_rad(-22.0)
	await _frames(5)


func _attack(w: String, wait := true) -> void:
	PlayerStats.refill()
	_combat.set_weapon(w)
	_combat._cooldown = 0.0
	await _frames(2)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	Input.parse_input_event(e)
	await _frames(3)
	var up := e.duplicate() as InputEventMouseButton
	up.pressed = false
	Input.parse_input_event(up)
	await _seconds(0.45 if wait else 0.35)


func _splats() -> int:
	return Blood.field().count_splats() if Blood.field() else 0


func _shot(file: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_dir + file + ".png")


func _seconds(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1
