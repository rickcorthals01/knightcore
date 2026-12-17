class_name QuestTracker
extends Control
## Top right: the part of the day, and under it your primary quests (one main, one side, one job), any quest that's in a fight or a
## countdown, and your dates (GDD §37). Over the 3D view: a dot on the place to go for every quest you track,
## with its distance; at the screen edge when it's off to the side or behind you. Primary ones glow white.
## Also the message when you get or finish a quest. Quiet: plain text, no box.

const EDGE := 40.0

var _box: VBoxContainer
var _day_part: Label
## What's on screen now: id -> its line.
var _shown: Dictionary = {}
var _news: VBoxContainer
var _news_name: Label
var _news_line: Label
## Messages that wait until you're not talking, fighting or dancing: [name, line].
var _waiting: Array = []
var _news_tween: Tween
var _news_check := 0.0
## One diamond per marker (QuestManager.markers()), coloured by kind.
var _markers: Array[Control] = []
const MARKER_COLORS := {
	"main": Color(1.0, 0.82, 0.25),   # yellow: story and class quests
	"side": Color(0.35, 0.6, 1.0),    # blue: side quests
	"job": Color(0.7, 0.7, 0.72),     # grey: jobs
	"date": Color(0.95, 0.45, 0.7),   # pink: dates
}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box = VBoxContainer.new()
	_box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_box.offset_left = -340
	_box.offset_right = -24
	_box.offset_top = 48
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_theme_constant_override("separation", 2)
	add_child(_box)
	_day_part = UIStyle.label("", 17, UIStyle.TEXT)
	_day_part.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_day_part.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_day_part.offset_left = -340
	_day_part.offset_right = -24
	_day_part.offset_top = 18
	_day_part.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_day_part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_day_part)
	_news = VBoxContainer.new()
	_news.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_news.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_news.offset_top = 165
	_news.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_news.add_theme_constant_override("separation", 0)
	_news.modulate.a = 0.0
	add_child(_news)
	_news_name = UIStyle.label("", 24)
	_news_line = UIStyle.label("", 14)
	for l: Label in [_news_name, _news_line]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_news.add_child(l)
	QuestManager.changed.connect(_refresh)
	Relationships.changed.connect(_refresh)
	Training.changed.connect(_refresh)
	QuestManager.quest_started.connect(func(id: String) -> void: _tell(id, "New quest. [L] Quests"))
	QuestManager.quest_finished.connect(func(id: String) -> void: _tell(id, "Finished"))
	_refresh()


## The lines at the top right, from the quest list.
func _refresh() -> void:
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_shown.clear()
	for e: Dictionary in QuestManager.entries():
		if not (QuestManager.is_primary(e.id) or e.urgent or e.type == "date"):
			continue
		var line := "\n".join(e.now) if e.id == "story" else String(e.now[1 if e.now.size() > 1 else 0]) if not e.now.is_empty() else ""
		_shown[e.id] = line
		_line(TITLE_SIZE, MARKER_COLORS[e.type].lerp(Color.WHITE, 0.25), "Date" if e.type == "date" else e.title)
		if line != "":
			_line(15, UIStyle.TEXT, line)
		var gap := Control.new()
		gap.custom_minimum_size.y = 6
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_box.add_child(gap)


const TITLE_SIZE := 13


func _line(font_size: int, color: Color, text: String) -> void:
	var l := UIStyle.label(text, font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)


func _line_of(type: String) -> String:
	for id: String in _shown:
		if QuestInfo.type_of(id) == type:
			return _shown[id]
	return ""


## The part of the day at the top ("Evening").
func day_part_text() -> String:
	return _day_part.text


func objective_text() -> String:
	return _shown.get("story", "")


func job_text() -> String:
	return _line_of("job")


func date_text() -> String:
	return _line_of("date")


func side_text() -> String:
	return _line_of("side")


# --- Messages --------------------------------------------------------------------------------------

func _tell(id: String, line: String) -> void:
	var info := QuestInfo.of(id)
	if line == "Finished" and info.get("reward", "") != "":
		line = "Finished: %s" % info.reward
	_waiting.append([info.get("title", ""), line])


## The message on screen now ("" = none).
func news_text() -> String:
	return "%s\n%s" % [_news_name.text, _news_line.text] if _news_tween and _news_tween.is_running() else ""


func _show_news(delta: float) -> void:
	_news_check -= delta
	if _waiting.is_empty() or _news_check > 0.0 or (_news_tween and _news_tween.is_running()):
		return
	_news_check = 0.5
	var hud := owner_hud()
	if UIManager.is_menu_open() or (hud and (hud.is_fading() or hud.banner_text() != "" or SaveSystem.in_fight(hud.get_parent()))):
		return
	var m: Array = _waiting.pop_front()
	_news_name.text = m[0]
	_news_line.text = m[1]
	_news_tween = create_tween()
	_news_tween.tween_property(_news, "modulate:a", 1.0, 0.5)
	_news_tween.tween_interval(3.5)
	_news_tween.tween_property(_news, "modulate:a", 0.0, 1.0)


func owner_hud() -> Node:
	var n := get_parent()
	while n and not n.has_method("banner_text"):
		n = n.get_parent()
	return n


# --- The dots --------------------------------------------------------------------------------------

func marker_visible() -> bool:
	return not _markers.is_empty() and _markers[0].visible


## The kinds of the markers showing now, e.g. ["main", "date"].
func marker_kinds() -> Array:
	return _markers.filter(func(m: Control) -> bool: return m.visible).map(func(m: Control) -> String: return m.get_meta("kind"))


func _new_marker() -> Control:
	var m := Control.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.size = Vector2(16, 16)
	m.draw.connect(_draw_diamond.bind(m))
	add_child(m)
	var d := UIStyle.label("", 12, UIStyle.TEXT)
	d.name = "Distance"
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	d.position = Vector2(-22, 16)
	d.size = Vector2(60, 16)
	m.add_child(d)
	return m


func _process(delta: float) -> void:
	_day_part.text = Clock.stage_name()
	_show_news(delta)
	var list := QuestManager.markers()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		list = []
	while _markers.size() < list.size():
		_markers.append(_new_marker())
	for i in _markers.size():
		_markers[i].visible = i < list.size()
		if i < list.size():
			_place_marker(_markers[i], list[i].at, list[i].kind, list[i].primary, cam)
			_make_room(i)


## Dots for places in the same direction: side by side, their distances under each other.
func _make_room(i: int) -> void:
	var m := _markers[i]
	var row := 0
	for j in i:
		var d := m.position - _markers[j].position
		if absf(d.y) < 22.0 and absf(d.x) < 60.0:
			row += 1
			if absf(d.x) < 18.0:
				m.position.x = _markers[j].position.x + 20.0
	(m.get_node("Distance") as Control).position.y = 16.0 + row * 14.0


func _place_marker(m: Control, at: Vector3, kind: String, main_one: bool, cam: Camera3D) -> void:
	var screen := get_viewport_rect().size
	var local := cam.global_transform.affine_inverse() * (at + Vector3.UP * 1.5)
	var p: Vector2
	if local.z < -0.2:
		p = cam.unproject_position(at + Vector3.UP * 1.5)
	else:
		# Behind you: on the bottom edge, on the side you need to turn to.
		var side := signf(local.x) if absf(local.x) > 0.01 else 1.0
		p = Vector2(screen.x * 0.5 + side * screen.x, screen.y - EDGE)
	p.x = clampf(p.x, EDGE, screen.x - EDGE)
	p.y = clampf(p.y, EDGE, screen.y - EDGE)
	m.position = p - m.size * 0.5
	(m.get_node("Distance") as Label).text = "%d m" % roundi(cam.global_position.distance_to(at))
	if m.get_meta("kind", "") != kind or m.get_meta("primary", false) != main_one:
		m.set_meta("kind", kind)
		m.set_meta("primary", main_one)
		m.queue_redraw()


func _draw_diamond(m: Control) -> void:
	diamond(m, m.size * 0.5, m.get_meta("kind", "main"), m.get_meta("primary", false))


## A quest's dot: filled if you track it, with a white glow if it's primary. Call it from a draw.
static func diamond(on: CanvasItem, at: Vector2, kind: String, glow: bool, filled: bool = true, r: float = 7.0, outline: Color = Color(0, 0, 0, 0.7)) -> void:
	if glow:
		for k in 6:
			on.draw_colored_polygon(_shape(at, r + 9.0 - k * 1.4), Color(1, 1, 1, 0.1 + k * 0.05))
	var color: Color = MARKER_COLORS.get(kind, UIStyle.GOLD)
	var pts := _shape(at, r)
	if filled:
		on.draw_colored_polygon(pts, color)
	pts.append(pts[0])
	on.draw_polyline(pts, outline if filled else color, 1.5)


static func _shape(c: Vector2, r: float) -> PackedVector2Array:
	return PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
