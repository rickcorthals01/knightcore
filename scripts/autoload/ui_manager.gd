extends Node
## Keeps track of open menus: frees the mouse (showing the gauntlet cursor) while any is open,
## pauses the game for menus that ask for it, and gives the mouse back to the game when all close.

signal menus_changed

var _open: Array[Node] = []
var _pausing: Array[Node] = []
var _exit_hooks: Dictionary = {}  # menu -> its tree_exiting hook


func _ready() -> void:
	MouseGrab.quiet_window(get_window())


func open_menu(menu: Node, pause_game: bool) -> void:
	if menu in _open:
		return
	_open.append(menu)
	# A menu freed while open (the level was reloaded mid-conversation) closes itself.
	var hook := close_menu.bind(menu)
	_exit_hooks[menu] = hook
	menu.tree_exiting.connect(hook)
	if pause_game:
		_pausing.append(menu)
	_apply()


func close_menu(menu: Node) -> void:
	if not menu in _open:
		return
	var hook: Callable = _exit_hooks.get(menu, Callable())
	_exit_hooks.erase(menu)
	if hook.is_valid() and menu.tree_exiting.is_connected(hook):
		menu.tree_exiting.disconnect(hook)
	_open.erase(menu)
	_pausing.erase(menu)
	_apply()
	if _open.is_empty():
		MouseGrab.grab()


func is_menu_open() -> bool:
	return not _open.is_empty()


func _apply() -> void:
	get_tree().paused = not _pausing.is_empty()
	if not _open.is_empty():
		MouseGrab.free_mouse()
	menus_changed.emit()
