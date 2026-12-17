extends CanvasLayer
## Debug menu (F1), for testing only. Doesn't pause, so you can watch buffs tick down behind it.
## Phase 12 grows this into the full debug menu (teleport, story flags, time of day...).

var _status: Label
var _time_label: Label
var _places: GridContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 20
	visible = false
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIStyle.panel_style())
	# Full screen height on the left, scrolls with the mouse wheel when it doesn't fit.
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = 16
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.offset_right = 16 + 460
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	col.add_child(UIStyle.label("DEBUG  [F1] Close", 16, UIStyle.BAD))

	col.add_child(UIStyle.header("Fights"))
	var fights := _grid(col)
	_button(fights, "Fight room", func() -> void:
		visible = false
		UIManager.close_menu(self)
		FightRoom.enter(get_parent()))
	_button(fights, "Wall room", func() -> void:
		visible = false
		UIManager.close_menu(self)
		FightRoom.enter(get_parent()).to_walls())
	_button(fights, "All weapons + spells", func() -> void:
		PlayerCombat.all_moves = not PlayerCombat.all_moves
		_say("All weapons and spells: press Q" if PlayerCombat.all_moves else "Back to your own"))

	col.add_child(UIStyle.header("Road"))
	var road := _grid(col)
	for e: Array in [["toll", "Goblin toll"], ["snail", "Snail crossing"], ["hitch", "Hitchhiker"]]:
		_button(road, e[1], func() -> void:
			var events := get_tree().get_first_node_in_group("road_events") as RoadEvents
			if events == null:
				return
			visible = false
			UIManager.close_menu(self)
			events.try_now(e[0], events.get_parent().get_node_or_null("StarterCar") as Car))

	col.add_child(UIStyle.header("Add a buff"))
	var ids := Database.buffs.keys()
	ids.sort()
	var grid := _grid(col)
	for buff_id: String in ids:
		var data := Database.get_buff(buff_id)
		_button(grid, data.display_name, func() -> void: Buffs.add(buff_id))
	grid = _grid(col)
	_button(grid, "Clear all buffs", func() -> void: Buffs.clear())

	col.add_child(UIStyle.header("Time"))
	_time_label = UIStyle.label("", 12, UIStyle.TEXT)
	col.add_child(_time_label)
	grid = _grid(col)
	_button(grid, "+1 min", func() -> void: Clock.skip(60.0))
	_button(grid, "+1 stage", func() -> void: Clock.skip_stages(1))
	_button(grid, "+3 stages", func() -> void: Clock.skip_stages(3))
	_button(grid, "Clock speed x1 / x60", _toggle_clock_speed)

	col.add_child(UIStyle.header("Food and vices"))
	grid = _grid(col)
	_button(grid, "Give 12 of each", _give_consumables)
	_button(grid, "Walk off 100 m", func() -> void: Buffs.add_walked(100.0))

	col.add_child(UIStyle.header("Combat"))
	grid = _grid(col)
	_button(grid, "Templar fight", func() -> void: People.spawn_templar_fight(get_parent()))
	_button(grid, "Character creator", func() -> void: get_parent().creator.open())
	_button(grid, "One of each Resolve", func() -> void: People.spawn_one_of_each(get_parent()))
	_button(grid, "Show Resolve", func() -> void: NPC.show_resolve = not NPC.show_resolve)
	_button(grid, "Give sword", _give_sword)
	_button(grid, "Learn Fireball", func() -> void:
		GameState.set_flag("spell_fireball")
		_say("Fireball learned"))
	_button(grid, "Die", func() -> void: PlayerStats.take_damage(9999.0, true))

	col.add_child(UIStyle.header("Gear and class"))
	grid = _grid(col)
	_button(grid, "Give test gear", _give_test_gear)
	_button(grid, "Starting outfit", _reset_outfit)
	grid = _grid(col)
	for c: int in GameState.PlayerClass.values():
		var class_label := String(GameState.PlayerClass.keys()[c]).capitalize()
		_button(grid, "Class: " + class_label, func() -> void: GameState.set_player_class(c))
	_button(grid, "Open mentors + hat", func() -> void:
		for m: Dictionary in Training.mentors():
			Training.open(m.id)
		var hat := Training.give_joining_gift()
		_say(("Got %s" % hat) if hat != "" else "Rank: %s" % Training.rank()))
	_button(grid, "Next lesson done", func() -> void:
		for m: Dictionary in Training.mentors():
			if Training.next_lesson(m.id) != "" and (m == Training.mentors()[0] or Training.mentor_finished(Training.mentors()[Training.mentors().find(m) - 1].id)):
				Training.last_day.erase(m.id)
				Training.complete(m.id, Training.next_lesson(m.id))
				_say("Rank: %s" % Training.rank())
				return)

	col.add_child(UIStyle.header("Bars and money"))
	grid = _grid(col)
	_button(grid, "-25 Health", func() -> void: PlayerStats.take_damage(25.0, true))
	_button(grid, "-100 Energy", func() -> void: PlayerStats.use_energy(100.0))
	_button(grid, "-100 Mana", func() -> void: PlayerStats.use_mana(minf(100.0, PlayerStats.mana)))
	_button(grid, "Refill all", func() -> void: PlayerStats.refill())
	_button(grid, "+100 silver", func() -> void: PlayerStats.earn(100))
	_button(grid, "Money to 0", func() -> void: PlayerStats.money = 0)

	col.add_child(UIStyle.header("Save"))
	grid = _grid(col)
	_button(grid, "Quick save", func() -> void: _say("Saved" if SaveSystem.save_game() else "Save failed"))
	_button(grid, "Quick load", func() -> void:
		if not FileAccess.file_exists(SaveSystem.quick_path()) or not SaveSystem.load_save(SaveSystem.quick_path()):
			_say("No save"))
	_button(grid, "Autosave now", func() -> void: _say("Saved" if SaveSystem.autosave_now() != "" else "Save failed"))
	col.add_child(UIStyle.header("Car"))
	grid = _grid(col)
	_button(grid, "Car keys", func() -> void: GameState.set_flag("has_car_keys", true))
	_button(grid, "Car here", _spawn_car)
	_button(grid, "Empty tank", func() -> void: _for_car(func(c: Car) -> void: c.fuel = 0.0))
	_button(grid, "Break car", func() -> void: _for_car(func(c: Car) -> void: c.take_damage(1000.0)))
	_button(grid, "Fix car", func() -> void: _for_car(func(c: Car) -> void:
		c.repair()
		c.refuel(1.0)))
	col.add_child(UIStyle.header("Story"))
	grid = _grid(col)
	for b in range(1, 23):
		_button(grid, ("Beat %d" if b < 14 else "Knight %d") % b, func() -> void:
			UIManager.close_menu(self)
			visible = false
			StoryDirector.jump_to_beat(get_tree(), b))
	for b in range(14, 17):
		_button(grid, "Wizard %d" % b, func() -> void:
			UIManager.close_menu(self)
			visible = false
			StoryDirector.jump_to_beat(get_tree(), b, GameState.PlayerClass.WIZARD))
	for b in range(14, 24):
		_button(grid, "Witch %d" % b, func() -> void:
			UIManager.close_menu(self)
			visible = false
			StoryDirector.jump_to_beat(get_tree(), b, GameState.PlayerClass.WITCH))
	_button(grid, "Finish job", func() -> void:
		var j := QuestManager.job()
		if j:
			QuestManager.add_job_progress(j.count))
	col.add_child(UIStyle.header("Dating"))
	grid = _grid(col)
	_button(grid, "Rosie +20 Affection", func() -> void:
		Relationships.change_affection("rosie", 20)
		_say("Rosie: %d" % Relationships.get_affection("rosie")))
	_button(grid, "Rosie -20 Affection", func() -> void:
		Relationships.change_affection("rosie", -20)
		_say("Rosie: %d" % Relationships.get_affection("rosie")))
	_button(grid, "Reset flirt day", func() -> void:
		Relationships.last_flirt_day.clear()
		Relationships.no_ask_day.clear())
	col.add_child(UIStyle.header("Places"))
	_places = _grid(col)
	_status = UIStyle.label("", 12, UIStyle.TEXT_DIM)
	col.add_child(_status)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug_menu"):
		visible = not visible
		if visible:
			UIManager.open_menu(self, false)
			_fill_places()
		else:
			UIManager.close_menu(self)
		get_viewport().set_input_as_handled()
	elif visible and event.is_action_pressed("pause"):
		visible = false
		UIManager.close_menu(self)
		get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		_time_label.text = "Day %d, %s  (%s)%s" % [Clock.day, Clock.stage_name(), ModifierText.duration(Clock.stage_time), "  x60" if Clock.speed > 1.0 else ""]


## Runs `action` on the car you're in, or the nearest one.
func _for_car(action: Callable) -> void:
	var player := get_parent()
	var c: Car = player.car if player.car else FuelPump.nearest_car(player, 30.0)
	if c:
		action.call(c)


## A stealable car 5 m in front of you.
func _spawn_car() -> void:
	var player := get_parent() as Node3D
	if player.get("car"):
		return
	var c := Car.new()
	var ahead := -player.global_basis.z
	ahead.y = 0.0
	player.get_parent().add_child(c)
	c.global_position = player.global_position + ahead.normalized() * 5.0 + Vector3.UP * 0.3
	c.rotation.y = player.global_rotation.y + PI * 0.5


## One button per place marker in the level (group "places"): teleports you there.
func _fill_places() -> void:
	for c in _places.get_children():
		c.queue_free()
	var player := get_parent() as Node3D
	for m: Node3D in get_tree().get_nodes_in_group("places"):
		_button(_places, m.get_meta("label", m.name), func() -> void:
			player.global_position = m.global_position
			player.rotation.y = m.global_rotation.y
			player.velocity = Vector3.ZERO
			# Build the ground there right away (the road regions and the City).
			var streamer := player.get_tree().get_first_node_in_group("region_streamer")
			if streamer:
				streamer.update_now())


func _toggle_clock_speed() -> void:
	Clock.speed = 60.0 if is_equal_approx(Clock.speed, 1.0) else 1.0


func _grid(parent: Control) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 4)
	parent.add_child(g)
	return g


func _button(parent: Control, text: String, action: Callable) -> void:
	var b := UIStyle.button(text)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	parent.add_child(b)


func _give_test_gear() -> void:
	for item_id: String in Database.items:
		if item_id.begins_with("debug_") and not Inventory.has(item_id) and not item_id in Equipment.slots.values():
			Inventory.add(item_id)
	_say("Added to bag")


func _give_consumables() -> void:
	for item_id: String in ["beer", "magic_burger", "silk_road_smokes", "energy_drink"]:
		Inventory.add(item_id, 12)
	_say("Added 12 of each")


func _reset_outfit() -> void:
	# Put whatever you're wearing back in the bag, then dress in rags again.
	for slot: int in Equipment.slots.keys():
		var item_id: String = Equipment.slots[slot]
		if not item_id in Equipment.STARTING_OUTFIT:
			Inventory.add(item_id)
	Equipment.reset_to_starting_outfit()
	_say("Done")


func _say(text: String) -> void:
	_status.text = text


func _give_sword() -> void:
	if not Inventory.has("debug_sword") and Equipment.get_equipped(ItemData.Slot.WEAPON) == null:
		Inventory.add("debug_sword")
	Equipment.equip("debug_sword")
	_say("Sword: press Q")
