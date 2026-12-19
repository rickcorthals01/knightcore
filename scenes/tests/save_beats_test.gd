extends Node
## Phase 21: save and load at the start of every beat (1-22), and for beats 8-22 in the City too
## (14-22, the Knight's path, at the Knight Hall as well; 14-16, the Wizard's path, at the Guild).
## After loading: the same beat, the same objective, a marker if it had one, and you're where you
## saved, standing. Saves go to user://test_saves_beats_<part>/.
## Run: godot --headless --path . --fixed-fps 60 res://scenes/tests/save_beats_test.tscn
## It takes 10 minutes; in 4 parts at the same time, under 3: add "-- 1/4", "-- 2/4" and so on.

const TOWN := "res://scenes/levels/smalltowne.tscn"

var _failures := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go.call_deferred()


func _go() -> void:
	var tree := get_tree()
	get_parent().remove_child(self)
	tree.root.add_child(self)
	tree.current_scene = null
	var args := OS.get_cmdline_user_args()
	var part := int(args[0].get_slice("/", 0)) if not args.is_empty() else 1
	var parts := int(args[0].get_slice("/", 1)) if not args.is_empty() else 1
	SaveSystem.save_dir = "user://test_saves_beats_%d/" % part
	DirAccess.make_dir_recursive_absolute(SaveSystem.save_dir)
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	GameState.set_flag("made_character", true)
	get_tree().change_scene_to_file(TOWN)
	await _until(_town_ready, 10.0)
	var beats: Array[Array] = []
	for n in range(1, 23):
		beats.append([n, GameState.PlayerClass.KNIGHT])
	for n in range(14, 17):
		beats.append([n, GameState.PlayerClass.WIZARD])
	for n in range(14, 24):
		beats.append([n, GameState.PlayerClass.WITCH])
	for i in beats.size():
		if i % parts == part - 1:
			await _beat(beats[i][0], beats[i][1])
	for f: String in DirAccess.get_files_at(SaveSystem.save_dir):
		DirAccess.remove_absolute(SaveSystem.save_dir + f)
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	get_tree().quit()


func _beat(n: int, path: int = GameState.PlayerClass.KNIGHT) -> void:
	var wiz := path == GameState.PlayerClass.WIZARD
	var witch := path == GameState.PlayerClass.WITCH
	var tag := "wizard beat %d" if wiz else ("witch beat %d" if witch else "beat %d")
	StoryDirector.jump_to_beat(get_tree(), n, path)
	await _frames(5)
	await _until(_town_ready, 10.0)
	await _seconds(2.0)
	await _save_and_load(tag % n, n)
	if n >= 8:
		var p := _player()
		p.global_position = City.to_world(City.place("City Hospital") + Vector3(0, 0.5, 0))
		p.velocity = Vector3.ZERO
		var streamer := get_tree().current_scene.get_node("Regions") as RegionStreamer
		streamer.update_now()
		await _until(func() -> bool: return streamer.city != null and streamer.city.ready_to_use, 30.0)
		await _seconds(1.0)
		await _save_and_load((tag + ", in the City") % n, n)
	if n >= 14:
		var p2 := _player()
		p2.global_position = Coven.door_step() + Vector3(0, 0.5, 0) if witch else City.to_world(City.place("Wizard Guild" if wiz else "Knight Hall") + Vector3(0, 0.5, 0))
		p2.velocity = Vector3.ZERO
		(get_tree().current_scene.get_node("Regions") as RegionStreamer).update_now()
		await _seconds(3.0)
		await _save_and_load((tag + (", at the cottage" if witch else (", at the Guild" if wiz else ", at the Knight Hall"))) % n, n)


func _save_and_load(label: String, n: int) -> void:
	var talk: TalkUI = _player().get_node("TalkUI")
	# Some beats open with someone talking: finish that first.
	for i in 20:
		if not talk.is_talking():
			break
		await _finish_talk(talk)
	if not await _until(func() -> bool: return SaveSystem.why_cant_save() == "", 5.0):
		_check("%s: can save (%s)" % [label, SaveSystem.why_cant_save()], false)
		return
	var p := _player()
	var at := p.global_position
	var objective := QuestManager.story_objective
	var had_marker := QuestManager.marker() != null
	var path := SaveSystem.save_to("", "manual")
	if path == "":
		_check("%s: saved" % label, false)
		return
	PlayerStats.money += 77
	p.global_position += Vector3(30, 0, 30)
	SaveSystem.load_save(path)
	await _until(func() -> bool: return _town_ready() and _player() != p, 10.0)
	await _seconds(2.5)
	p = _player()
	var standing := p.is_on_floor() or absf(p.velocity.y) < 0.5
	var same_obj := QuestManager.story_objective == objective
	var ok := int(GameState.get_flag("beat")) == n and same_obj and p.global_position.distance_to(at) < 2.0 \
		and standing and (QuestManager.marker() != null or not had_marker)
	_check("%s: loads back the same (objective \"%s\"%s, %.1f m off)" % [label, objective.replace("\n", " "),
		"" if same_obj else " -> \"%s\"" % QuestManager.story_objective.replace("\n", " "), p.global_position.distance_to(at)], ok)
	SaveSystem.delete_save(path)


func _finish_talk(talk: TalkUI) -> void:
	var give_up := Time.get_ticks_msec() + 20000
	while talk.is_talking() and Time.get_ticks_msec() < give_up:
		if talk._choosing:
			await _frames(1)
			talk._chosen.emit(0)
		elif talk._waiting_to_advance:
			talk._advance.emit()
		elif talk._text.is_typing:
			talk._text.skip_typing()
		await _frames(1)
	await _frames(2)


func _player() -> Player:
	return get_tree().get_first_node_in_group("player") as Player


func _town_ready() -> bool:
	var s := get_tree().current_scene
	return s != null and s.scene_file_path == TOWN and _player() != null


func _until(cond: Callable, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		if cond.call():
			return true
		await get_tree().physics_frame
		t += 1.0 / 60.0
	return cond.call()


func _seconds(s: float) -> void:
	await _frames(int(s * 60.0))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _check(label: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + label)
	if not ok:
		_failures += 1
