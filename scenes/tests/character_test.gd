extends Node
## Phase 8 checks: the Meshy body, looks, clothing regions, animations, ragdoll, the creator,
## saving the look, the character screen preview and NPC bodies. Also the female body and your
## real first-person arms.

var _failures := 0
var _room: Node3D
var _player: Node3D


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_room = load("res://scenes/levels/test_room.tscn").instantiate()
	_room.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_room)
	_player = _room.get_node("Player")
	await _frames(5)
	_model_checks()
	await _ragdoll_checks()
	await _creator_checks()
	await _player_checks()
	_npc_checks()
	_female_checks()
	await _first_person_checks()
	print("ALL PASSED: 0 failure(s)" if _failures == 0 else "FAILED: %d failure(s)" % _failures)
	get_tree().quit(_failures)


func _model_checks() -> void:
	var m := CharacterModel.new()
	add_child(m)
	_check("body has the Mixamo skeleton (%d bones)" % m.skeleton.get_bone_count(), m.skeleton.get_bone_count() >= 60 and m.skeleton.find_bone("mixamorig_Head") >= 0)
	var missing := []
	for clip: String in CharacterModel.CLIPS:
		if clip != "flirt" and not clip.begins_with("dance_") and not m.anim.has_animation(clip):
			missing.append(clip)
	_check("all %d clips loaded %s" % [CharacterModel.CLIPS.size(), missing], missing.is_empty())
	_check("walk and idle loop, punches don't", m.anim.get_animation("walk").loop_mode == Animation.LOOP_LINEAR and m.anim.get_animation("idle").loop_mode == Animation.LOOP_LINEAR and m.anim.get_animation("jab_right").loop_mode == Animation.LOOP_NONE)
	var counts := {}
	var colors: PackedColorArray = (CharacterModel._shared.male.mesh as ArrayMesh).surface_get_arrays(0)[Mesh.ARRAY_COLOR]
	for c in colors:
		var r := roundi(c.r * 8.0)
		counts[r] = counts.get(r, 0) + 1
	_check("body split into 6 regions %s" % str(counts), counts.size() == 6)
	m.set_look({"hair": "long", "hair_color": Color.RED, "beard": "goatee", "beard_color": Color.RED, "skin": Looks.FACES[2]})
	_check("look: hair and beard on the head", m.hair_id() == "long" and m.beard_id() == "goatee")
	m.set_look({"hair": "none", "beard": "none"})
	_check("look: bald, no beard", m.hair_id() == "none" and m.beard_id() == "none")
	m.wear({ItemData.Slot.CHEST: "rag_chestpiece", ItemData.Slot.LEGS: "rag_legs"})
	var chest: Color = _rags(m)
	var feet: Color = m.material.get_shader_parameter("feet_color")
	_check("rags on the chest, bare feet stay bare", chest.a > 0.9 and is_equal_approx(chest.r, 0.47) and feet.a == 0.0)
	m.play("walk")
	_check("plays clips", m.anim.current_animation == "walk")
	m.queue_free()


func _ragdoll_checks() -> void:
	var m := CharacterModel.new()
	_room.add_child(m)
	m.global_position = Vector3(20, 0.05, 20)
	await _frames(3)
	var head_before := m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone("mixamorig_Head")).origin
	var rd := m.start_ragdoll(_room, Vector3.ZERO, Vector3(0, 1, 4))
	_check("ragdoll: 11 pieces", rd.get_children().filter(func(c: Node) -> bool: return c is RigidBody3D).size() == 11)
	await get_tree().create_timer(2.5).timeout
	var head_after := m.skeleton.global_transform * m.skeleton.get_bone_global_pose(m.skeleton.find_bone("mixamorig_Head")).origin
	var hips := Mannequin.ragdoll_position(rd)
	_check("ragdoll: falls, the skeleton follows (head %.2f -> %.2f m)" % [head_before.y, head_after.y], head_after.y < 0.6 and head_before.y > 1.4)
	_check("ragdoll: lies on the floor (hips %.2f m)" % hips.y, hips.y < 0.5 and hips.y > -0.2)
	m.stop_ragdoll()
	await _frames(3)
	_check("ragdoll: stops cleanly", not m.is_ragdoll() and not is_instance_valid(rd))
	m.queue_free()


func _creator_checks() -> void:
	var c: CharacterCreator = _player.creator
	GameState.flags.erase("made_character")
	GameState.set_appearance(Looks.default_choice())
	c.open()
	await _frames(3)
	_check("creator opens and pauses", c.visible and get_tree().paused)
	c.step("hair", -1)
	_check("hair: Short -> Bald", c.choice.hair == 0 and c._values.hair.text == "Bald")
	c.step("hair", -1)
	_check("wraps around: Bald -> Long (no punk styles)", c.choice.hair == 2 and c._values.hair.text == "Long")
	c.step("beard", 1)
	c.step("face", 2)
	_check("preview shows the choice", c._preview.model.hair_id() == "long" and c._preview.model.beard_id() == "full")
	_check("not saved until Done", GameState.appearance.hair == 1)
	c.finish()
	await _frames(2)
	_check("Done saves the look and closes", GameState.appearance.hair == 2 and GameState.appearance.face == 2 and GameState.get_flag("made_character") and not c.visible and not get_tree().paused)
	var data := GameState.to_save_data()
	GameState.set_appearance(Looks.default_choice())
	GameState.from_save_data(data)
	_check("the look is saved and loaded", GameState.appearance.hair == 2 and GameState.appearance.beard == 1)


func _player_checks() -> void:
	var screen: Node = _player.get_node("CharacterScreen")
	screen.open()
	await _frames(3)
	var preview: CharacterPreview = screen._preview
	_check("character screen shows your look", preview.model.hair_id() == "long" and preview.model.beard_id() == "full")
	_check("...and your rags", _rags(preview.model).a > 0.9)
	# Wait (2026-12-12): asks first, Yes skips 10 minutes, No doesn't.
	var stage := Clock.stage
	var day := Clock.day
	screen.wait_button.pressed.emit()
	_check("Wait asks first", screen.asking_wait() and screen._ask_text.text == "Do you want to stay here and wait a while?" and Clock.stage == stage)
	screen.answer_wait(false)
	_check("  No: no time passes", not screen.asking_wait() and Clock.stage == stage)
	screen.wait_button.pressed.emit()
	screen.answer_wait(true)
	_check("  Yes: 10 minutes pass (one stage)", (Clock.stage == (stage + 1) % Clock.STAGE_COUNT) and (Clock.day == day or Clock.stage == 0) and screen._time_label.text.ends_with(Clock.stage_name()))
	Clock.set_stage(Clock.Stage.NIGHT)
	screen.wait_button.pressed.emit()
	_check("  not at night: sleep or wait it out", screen.asking_wait() and screen._ask_text.text.begins_with("Not at night") and not screen._ask_yes.visible)
	screen.answer_wait(false)
	Clock.set_stage(Clock.Stage.MIDNIGHT)
	screen.wait_button.pressed.emit()
	_check("  nor at midnight", not screen._ask_yes.visible)
	screen.answer_wait(false)
	_check("  still night", Clock.stage == Clock.Stage.MIDNIGHT)
	Clock.set_stage(Clock.Stage.MORNING)
	screen.close()
	await _frames(2)
	var fp: CharacterModel = _player.fp_arms.model
	_check("first-person arms are your real body, arms only", fp.material.get_shader_parameter("arms_only") == true)
	_check("first-person body wears your rags", _rags(fp).is_equal_approx(Color(0.47, 0.37, 0.25, 1)))
	_check("first-person body has your face tone (%s, face %s)" % [fp.material.get_shader_parameter("skin_tint"), GameState.appearance.get("face")], (fp.material.get_shader_parameter("skin_tint") as Color).is_equal_approx(Looks.from_choice(GameState.appearance).skin))
	Equipment.unequip(ItemData.Slot.CHEST)
	await _frames(2)
	_check("no chestpiece: bare arms", (fp.material.get_shader_parameter("chest_color") as Color).a == 0.0)
	screen.open()
	await _frames(2)
	_check("character screen: chest bare too", (preview.model.material.get_shader_parameter("chest_color") as Color).a == 0.0)
	screen.close()
	Equipment.equip("rag_chestpiece")
	await _frames(2)
	_check("put it back on: rags again", _rags(fp).is_equal_approx(Color(0.47, 0.37, 0.25, 1)))


func _npc_checks() -> void:
	var tessa: NPC = _room.get_node("Tessa")
	_check("NPCs have real bodies", tessa.model != null and tessa.model.body == "female" and tessa.model.hair_id() == "sleek" and tessa.model.beard_id() == "none")
	var t := People.templar()
	_room.add_child(t)
	_check("Templars: blue top", (t.model.material.get_shader_parameter("chest_color") as Color).is_equal_approx(Color(0.15, 0.25, 0.6)))
	t.queue_free()
	var k := People.energy_knight()
	_room.add_child(k)
	_check("EnergyKnight: green mohawk", k.model.hair_id() == "mohawk")
	k.queue_free()
	var looks := {}
	for i in 8:
		var p := People.townsperson(i)
		_room.add_child(p)
		looks[str(p.model.hair_id(), p.model.beard_id())] = true
		p.queue_free()
	_check("townsfolk look different (%d looks in 8)" % looks.size(), looks.size() >= 3)



func _female_checks() -> void:
	var f := CharacterModel.new("female")
	add_child(f)
	_check("female body loads (%d bones)" % f.skeleton.get_bone_count(), f.body == "female" and f.skeleton.find_bone("mixamorig_Head") >= 0)
	var missing := []
	for clip: String in CharacterModel.CLIPS:
		if not f.anim.has_animation(clip):
			missing.append(clip)
	_check("female has every clip (own + borrowed) %s" % [missing], missing.is_empty())
	_check("her own walk, borrowed punches", f.anim.get_animation("walk").length < 1.2 and f.anim.get_animation("jab_right").length > 1.5)
	# Ghost arms fixed: no arm skin tied to the other hand.
	var arrays := (CharacterModel._shared.female.mesh as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var skin: Skin = f.body_mesh().skin
	var crossed := 0
	for v in verts.size():
		if absf(verts[v].x) < 0.2 or verts[v].y < 1.1:
			continue
		var other := "Right" if verts[v].x > 0.0 else "Left"
		for k in 4:
			if weights[v * 4 + k] > 0.0 and skin.get_bind_name(bones[v * 4 + k]).contains(other + "Hand"):
				crossed += 1
	_check("no arm skin tied to the other hand (%d)" % crossed, crossed == 0)
	f.set_look({"body": "male"})
	_check("a look can swap the body back", f.body == "male")
	f.queue_free()
	var rosie: NPC = _room.get_node("Rosie")
	_check("Rosie is a woman with short hair", rosie.model.body == "female" and rosie.model.hair_id() == "short")
	rosie.gesture("flirt")
	_check("a successful flirt: she plays the heart gesture", rosie.model.current_clip == "flirt")
	var women := 0
	for i in 6:
		var p := People.townsperson(i)
		_room.add_child(p)
		if p.model.body == "female":
			women += 1
			if p.model.beard_id() != "none" or p.display_name != "Townswoman":
				women = -99
		p.queue_free()
	_check("half the townsfolk are women, no beards (%d of 6)" % women, women == 3)


func _first_person_checks() -> void:
	var arms: FirstPersonArms = _player.fp_arms
	var sk := arms.model.skeleton
	var cam: Camera3D = _player.get_node("Head/Camera3D")
	await _frames(20)
	var hand := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_LeftHand")).origin
	var local := cam.global_transform.affine_inverse() * hand
	# (In a 16:9 picture: without a window the test's own picture is square.)
	var half := tan(deg_to_rad(cam.fov / 2.0))
	_check("guard: your fist is in front of you, in view (%s)" % local, local.z < -0.15 and absf(local.y) < -local.z * half and absf(local.x) < -local.z * half * 16.0 / 9.0)
	_check("the body casts no shadow (it's only arms)", arms.model.body_mesh().cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	arms.strike("fist_right", 0.1, 0.2)
	await get_tree().create_timer(0.1).timeout
	var r := cam.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("mixamorig_RightHand")).origin)
	_check("a punch reaches out (%.2f m)" % -r.z, -r.z > 0.45)
	await get_tree().create_timer(0.4).timeout
	_check("then back to the guard", not arms.is_busy())
	_player.combat.set_process(false)
	arms.set_blocking(true)
	await _frames(2)
	_check("blocking raises the guard", arms.model.current_clip.begins_with("block"))
	arms.set_blocking(false)
	_player.combat.set_process(true)


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_failures += 1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The rags' colour: worn as clothes (GDD §44; then it's their own texture, so the item's colour), or else
## painted on.
func _rags(m: CharacterModel) -> Color:
	if m._garments.has("rag_chestpiece") and (m._garments["rag_chestpiece"] as Node).is_inside_tree():
		return Database.get_item("rag_chestpiece").wear_color
	return m.material.get_shader_parameter("chest_color")
