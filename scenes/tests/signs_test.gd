extends "res://scenes/tests/feedback_test.gd"
## Automated test for signposts and map boards (GDD §28).
##   godot --headless --path . --fixed-fps 60 res://scenes/tests/signs_test.tscn


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.get_cmdline_user_args().size() > 0:
		_dir = OS.get_cmdline_user_args()[0].trim_suffix("/") + "/"
	GameState.set_flag("made_character", true)
	StoryDirector.setup_beat(14, GameState.PlayerClass.KNIGHT)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	Wildlife.enabled = false
	_town = load("res://scenes/levels/smalltowne.tscn").instantiate()
	_town.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_town)
	_player = _town.get_node("Player")
	_streamer = _town.get_node("Regions")
	_talk = _player.get_node("TalkUI")
	Player.pretend_captured = true
	await _frames(60)
	await _check_town(_town, "town", 1, ["The City", "Tavern", "MagicBurger", "Job Center", "Horse breeder", "Globby's"])
	await _go(City.to_world(City.place("City") + Vector3(0, 0.7, 0)))
	var city: City = _streamer.get_children().filter(func(n: Node) -> bool: return n is City)[0] if not _streamer.find_children("*", "City", false, false).is_empty() else get_tree().root.find_children("*", "City", true, false)[0]
	await _until(func() -> bool: return city.ready_to_use, 60.0)
	await _check_town(city, "city", 4, ["Market Square", "Smalltowne", "Hospital", "Inn", "Knight Hall", "Wizard Guild", "Town Hall", "Workshop", "Nightclub", "Shady District"])
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(_fails)


func _check_town(level: GreyBoxLevel, label: String, boards: int, must: Array) -> void:
	var m := level.street_map
	var posts := level.find_children("SignPost*", "SignPost", false, false)
	var maps := level.find_children("MapBoard*", "MapBoard", false, false)
	_check("%s: %d signposts, %d map boards" % [label, posts.size(), maps.size()], posts.size() >= 3 and maps.size() == boards)
	var said := {}
	var wrong: Array = []
	for s: SignPost in posts:
		var p := Vector2(s.position.x, s.position.z)
		print("  ", s.name, " ", p.round(), " ", s.arrows.map(func(a: Array) -> String: return a[0]))
		if m.off_road(p) < 1.0:
			wrong.append("%s stands on the road" % s.name)
		for a: Array in s.arrows:
			said[a[0]] = true
			# Walk 18 m the way it points along the streets: closer than before?
			for pl: Array in m.places:
				if pl[0] == a[0] and p.distance_to(pl[1]) > 40.0:
					var before := StreetMap.length_of(m.way(p, pl[1]))
					var after := StreetMap.length_of(m.way(p + a[1] * 18.0, pl[1]))
					if after > before + 1.0 and m.places.filter(func(o: Array) -> bool: return o[0] == a[0]).size() == 1:
						wrong.append("%s: %s (%.0f -> %.0f)" % [s.name, a[0], before, after])
	_check("  the arrows lead there %s" % str(wrong), wrong.is_empty())
	var missing := must.filter(func(n: String) -> bool: return not said.has(n))
	_check("  every main place is on a signpost %s" % str(missing), missing.is_empty())
	# Nothing solid in the same spot.
	var space := level.get_world_3d().direct_space_state
	var stuck: Array = []
	for s: Node3D in posts + maps:
		var q := PhysicsShapeQueryParameters3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.5
		sh.height = 1.2
		q.shape = sh
		q.transform = Transform3D(Basis(), s.global_position + Vector3(0, 1.2, 0))
		q.exclude = [(s as CollisionObject3D).get_rid()]
		for hit: Dictionary in space.intersect_shape(q):
			if not hit.collider is CharacterBody3D:
				stuck.append("%s in %s" % [s.name, hit.collider.name])
	_check("  nothing in their way %s" % str(stuck), stuck.is_empty())
	for i in mini(posts.size(), 2):
		await _picture(posts[i * (posts.size() - 1)], Vector3(2.6, 0, 3.6), 2.4, "sign_%s_%d" % [label, i])
	var board: MapBoard = maps[0]
	await _picture(board, Vector3(0.6, 0, 3.0), 1.6, "board_" + label)
	board.interact(_player)
	await get_tree().process_frame
	var ui: MapUI = _player.get_node("MapUI")
	_check("  E opens the map", ui.visible and UIManager.is_menu_open() and ui._title.text == m.title)
	_check("  you're on it", Rect2(Vector2.ZERO, ui.view.size).has_point(ui.view.spot(m.to_map(_player.global_position))))
	await _shot("map_" + label)
	ui.close()
	_check("  and closes", not UIManager.is_menu_open())


func _picture(n: Node3D, from: Vector3, look_y: float, label: String) -> void:
	await _go(n.global_position + n.global_basis * from + Vector3.UP * 0.4)
	_look(n.global_position + Vector3.UP * look_y)
	await _frames(5)
	await _shot(label)
