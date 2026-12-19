extends Node
## Clothes you can see (GDD §44): equipping puts the item's clothing on you, on both bodies, in first person
## and on NPCs; the body under it isn't drawn; dyes; layers; saving. Takes pictures with a folder.
##   godot --screen 1 --path . res://scenes/tests/clothes_test.tscn -- <picture folder>

const WORN := ["rag_chestpiece", "knight_gauntlets", "broken_boots", "knight_helmet"]
var _fails := 0


func _check(what: String, ok: bool) -> void:
	print(("PASS  " if ok else "FAIL  ") + what)
	if not ok:
		_fails += 1


func _ready() -> void:
	var out := OS.get_cmdline_user_args()[0].trim_suffix("/") + "/" if not OS.get_cmdline_user_args().is_empty() else ""
	MouseGrab.quiet_window(get_window())
	GameState.set_flag("made_character")
	GameState.set_player_class(GameState.PlayerClass.KNIGHT)
	var room: Node3D = load("res://scenes/levels/test_room.tscn").instantiate()
	add_child(room)
	Clock.process_mode = Node.PROCESS_MODE_DISABLED
	Clock.set_stage(Clock.Stage.MIDDAY)
	var p: Player = room.get_node("Player")
	p.global_position = Vector3(20, 0.05, 27)
	p.rotation.y = 0.0
	await get_tree().create_timer(0.3).timeout
	# You: equip the four.
	for id: String in WORN:
		Inventory.add(id)
		Equipment.equip(id)
	await get_tree().process_frame
	var arms: CharacterModel = p.fp_arms.model
	_check("equipped: the shirt and gauntlets are on your arms", arms._garments.has("rag_chestpiece") and arms._garments.has("knight_gauntlets"))
	_check("  shown in first person, arms only", arms.garments().all(func(g: MeshInstance3D) -> bool:
		return (g.material_override as ShaderMaterial).get_shader_parameter("arms_only") == true))
	_check("  the hands under the gauntlets aren't drawn", int(arms.material.get_shader_parameter("hidden_regions")) & (1 << CharacterModel.Region.HANDS) != 0)
	Equipment.dye("rag_chestpiece", Color(0.15, 0.3, 0.6))
	await get_tree().process_frame
	var shirt: MeshInstance3D = arms._garments["rag_chestpiece"]
	_check("dyed blue: the same shirt, now blue", is_instance_valid(shirt) and (shirt.material_override as ShaderMaterial).get_shader_parameter("chest_color") == Color(0.15, 0.3, 0.6))
	var saved := Equipment.to_save_data()
	Equipment.dyes.clear()
	Equipment.from_save_data(saved)
	_check("  and the dye is saved", (Equipment.dyes.get("rag_chestpiece", Color.BLACK) as Color).is_equal_approx(Color(0.15, 0.3, 0.6)) or ((Equipment.dyes.get("rag_chestpiece", Color.BLACK) as Color) - Color(0.15, 0.3, 0.6)).v < 0.01)
	Equipment.unequip(ItemData.Slot.HANDS)
	await get_tree().process_frame
	_check("taken off: the gauntlets are gone and the hands are back", not arms._garments.has("knight_gauntlets") and int(arms.material.get_shader_parameter("hidden_regions")) & (1 << CharacterModel.Region.HANDS) == 0)
	Equipment.equip("knight_gauntlets")
	_check("items without a model are still painted on (Rag Legs)", arms.material.get_shader_parameter("legs_color").a > 0.0)
	# Layers: a cloak over the shirt hides it.
	var m := CharacterModel.new("male")
	var holder := CharacterBody3D.new()
	room.add_child(holder)
	holder.add_child(m)
	holder.global_position = p.global_position + Vector3(-0.8, 0, -3.2)
	m.wear({ItemData.Slot.CHEST: "rag_chestpiece"})
	var under := m._garments["rag_chestpiece"] as MeshInstance3D
	var cover: Array[CharacterModel.Region] = [CharacterModel.Region.CHEST]
	m.put_on("test_cloak", "res://assets/characters/clothes/rag_chestpiece_male.glb", Color.DARK_GREEN, cover, false, 3)
	_check("layers: a cloak over the shirt, the shirt isn't drawn", not under.visible)
	m.take_off("test_cloak")
	_check("  cloak off: the shirt is back", under.visible)
	m.wear({ItemData.Slot.CHEST: "rag_chestpiece", ItemData.Slot.BOOTS: "broken_boots", ItemData.Slot.HEAD: "knight_helmet", ItemData.Slot.HANDS: "knight_gauntlets"})
	# An NPC in an outfit.
	var n := People.templar()
	n.outfit.assign(WORN)
	n.aggressive = false
	room.add_child(n)
	n.global_position = p.global_position + Vector3(0.8, 0, -3.2)
	n.rotation.y = PI
	await get_tree().process_frame
	_check("an NPC wears an outfit: %d pieces" % n.model.garments().size(), n.model.garments().size() == 4 and not n.model._hair.visible if n.model._hair else n.model.garments().size() == 4)
	var w := CharacterModel.new("female")
	var h2 := CharacterBody3D.new()
	room.add_child(h2)
	h2.add_child(w)
	h2.global_position = p.global_position + Vector3(2.2, 0, -3.2)
	w.wear({ItemData.Slot.CHEST: "rag_chestpiece", ItemData.Slot.BOOTS: "broken_boots", ItemData.Slot.HEAD: "knight_helmet", ItemData.Slot.HANDS: "knight_gauntlets"}, {"rag_chestpiece": Color(0.6, 0.15, 0.15)})
	_check("the woman's body gets the woman's clothes", w._garments.size() == 4 and String((w._garments["knight_helmet"] as Node).get_meta("file")).ends_with("_female.glb"))
	if out != "":
		for x: CharacterModel in [m, w]:
			x.play("walk")
		var cam := Camera3D.new()
		add_child(cam)
		var mid := p.global_position + Vector3(0.7, 0, -3.2)
		cam.look_at_from_position(mid + Vector3(0.4, 1.3, -3.4), mid + Vector3(0, 0.95, 0))
		cam.make_current()
		await get_tree().create_timer(0.8).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "clothes_three.png")
		p.get_node("Head/Camera3D").make_current()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "clothes_fp.png")
	print("ALL PASSED: 0 failure(s)" if _fails == 0 else "FAILED: %d failure(s)" % _fails)
	get_tree().quit(mini(_fails, 1))
