class_name Radio
extends CanvasLayer
## The car radio (GDD §41.5): R turns it on and goes to the next station, hold R to turn it off. One
## short line at a time at the bottom of the screen; no voices. Quiet while someone talks to you or a
## fight is on. The player has one of these.

const HOLD := 0.5
const PAUSE := 2.6
const SHORTEST := 2.6
## After an item, before the next one.
const REST := Vector2(7.0, 13.0)
const NAMES := {"energy": "Energy FM", "templar": "Templar Radio", "coven": "Coven Radio"}
const COLORS := {"energy": Color(0.95, 0.8, 0.35), "templar": Color(0.55, 0.72, 0.95), "coven": Color(0.8, 0.62, 0.95)}

## "" = off. Kept in your save as "radio".
var station := ""
var player: Player
var _box: PanelContainer
var _name: Label
var _text: Label
var _parts: Array = []  # what's left of this item
var _wait := 0.0
var _held := -1.0
var _show := 0.0
## station -> what it hasn't said yet, so nothing repeats until everything has been said.
static var _left: Dictionary = {}


func _ready() -> void:
	layer = 2
	name = "Radio"
	player = get_parent() as Player
	_box = PanelContainer.new()
	var style := UIStyle.panel_style()
	style.bg_color.a = 0.72
	style.set_content_margin_all(8)
	_box.add_theme_stylebox_override("panel", style)
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.anchor_top = 0.72
	_box.anchor_bottom = 0.72
	_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_box.visible = false
	add_child(_box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	_box.add_child(row)
	_name = UIStyle.label("", 13)
	row.add_child(_name)
	_text = UIStyle.label("", 16)
	row.add_child(_text)
	station = str(GameState.get_flag("radio", ""))


func _unhandled_input(event: InputEvent) -> void:
	if player.car == null or UIManager.is_menu_open():
		_held = -1.0
		return
	if event.is_action_pressed("radio") and not event.is_echo():
		_held = 0.0
	elif event.is_action_released("radio") and _held >= 0.0:
		_held = -1.0
		next_station()


## The stations you can get here, now.
func available() -> Array[String]:
	var out: Array[String] = ["energy"]
	var at := player.global_position
	var s := RoadPath.s_at(at)
	if s > RoadEvents.gas_s() or City.contains(at):
		out.append("templar")
	if Clock.is_night() and s < RoadPath.forest_end():
		out.append("coven")
	return out


func next_station() -> void:
	var list := available()
	var i := list.find(station)
	tune(list[(i + 1) % list.size()])


func tune(to: String) -> void:
	if to == station and to != "" and _wait > 0.0:
		return
	station = to
	GameState.set_flag("radio", to)
	_parts = []
	_box.visible = false
	Sfx.play("crackle", Vector3.INF, 1.0, -8.0)
	if to != "":
		_say(NAMES[to], to)
		_wait = 1.6


func is_on() -> bool:
	return station != "" and player.car != null


func shown() -> String:
	return _text.text if _box.visible else ""


func _process(delta: float) -> void:
	if _held >= 0.0:
		_held += delta
		if _held > HOLD:
			_held = -1.0
			if station != "":
				tune("")
				player.get_node("HUD").notify("Radio off")
	if player.car and player.car.station:
		player.car.station.text = NAMES.get(station, "")
	if not is_on() or _interrupted():
		_box.visible = false
		_parts = []
		_wait = maxf(_wait, 2.0)
		return
	_show -= delta
	if _show <= 0.0:
		_box.visible = false
	_wait -= delta
	if _wait > 0.0:
		return
	if not station in available():  # out of reach: back to the one that's everywhere
		tune("energy")
		return
	if _parts.is_empty():
		_parts = next_item().duplicate()
		Sfx.play("crackle", Vector3.INF, 1.0, -14.0)
	var line: String = _parts.pop_front()
	_say(line, station)
	_wait = _show + (0.3 if not _parts.is_empty() else randf_range(REST.x, REST.y))


func _say(line: String, from: String) -> void:
	_name.text = "" if line == NAMES[from] else NAMES[from]
	_name.visible = _name.text != ""
	_name.add_theme_color_override("font_color", COLORS[from])
	_text.text = line
	_text.add_theme_color_override("font_color", COLORS[from] if line == NAMES[from] else UIStyle.TEXT)
	_show = maxf(SHORTEST, 1.2 + line.length() * 0.065)
	_box.visible = true


## Someone's talking to you, or fighting you.
func _interrupted() -> bool:
	var talk := player.get_node("TalkUI") as TalkUI
	if talk.is_talking() or talk.bubble_text() != "" or player.is_dead:
		return true
	for n: NPC in get_tree().get_nodes_in_group("fighters"):
		if n.state == NPC.State.FIGHT and n.target == player:
			return true
	return false


## News about you first (each once), then whatever it hasn't said yet.
func next_item() -> Array:
	for news: Array in RadioLines.NEWS:
		if news[1] == station and not GameState.get_flag("radio_" + news[0]) and RadioLines.happened(news[0]):
			GameState.set_flag("radio_" + news[0])
			return news[2]
	var left: Array = _left.get(station, [])
	if left.is_empty():
		left = (RadioLines.LINES[station] as Array).duplicate()
		left.shuffle()
		_left[station] = left
	return left.pop_back()
