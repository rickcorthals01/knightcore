class_name MenuTabs
extends Node
## Q and E go from the character screen to the quests, your spells and the orb, and round again (GDD §46).
## Clicking a tab on the character screen does the same. Each keeps its own key too. Child of the player.

const TABS := [["CharacterScreen", "Character"], ["HUD/QuestLog", "Quests"], ["SpellBook", "Spells"], ["OrbUI", "Orb"]]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _menu(i: int) -> Node:
	return get_parent().get_node_or_null(TABS[i][0])


func _is_open(i: int) -> bool:
	var m := _menu(i)
	if m == null:
		return false
	return (m as OrbUI).is_open() if m is OrbUI else (m as CanvasLayer).visible


## The open one, or -1.
func now() -> int:
	for i in TABS.size():
		if _is_open(i):
			return i
	return -1


## The orb has to be yours first.
func can_show(i: int) -> bool:
	return _menu(i) != null and (TABS[i][0] != "OrbUI" or OrbUI.has_orb())


func show_tab(i: int) -> void:
	var from := now()
	if from < 0 or i == from or not can_show(i):
		return
	_menu(i).call("open")  # before closing the other one, so the game stays paused
	_menu(from).call("close")


func step(by: int) -> void:
	var i := now()
	if i < 0:
		return
	for n in TABS.size():
		i = posmod(i + by, TABS.size())
		if can_show(i):
			show_tab(i)
			return


func _input(event: InputEvent) -> void:
	var by := 0
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_Q:
			by = -1
		elif event.physical_keycode == KEY_E:
			by = 1
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_LEFT_SHOULDER:
		by = 1
	if by == 0 or now() < 0:
		return
	var screen := _menu(0)
	if screen and screen.asking_wait():
		return
	get_viewport().set_input_as_handled()
	step(by)
