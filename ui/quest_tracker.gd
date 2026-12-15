class_name QuestTracker
extends Control
## Top right: the story beat and what to do now, then the job you've taken (QuestManager).
## Over the 3D view: a small diamond on the place to go, with its distance; at the screen
## edge when it's off to the side or behind you. Quiet: plain text, no box.

const EDGE := 40.0

var _title: Label
var _objective: Label
var _job: Label
var _date: Label
var _lesson: Label
var _side: Label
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
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	box.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	box.offset_left = -340
	box.offset_right = -24
	box.offset_top = 20
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2)
	add_child(box)
	_title = _line(box, 13, UIStyle.GOLD)
	_objective = _line(box, 15, UIStyle.TEXT)
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(gap)
	_job = _line(box, 13, UIStyle.TEXT_DIM)
	_lesson = _line(box, 13, UIStyle.GOLD)
	_side = _line(box, 13, Color(0.55, 0.75, 1.0))
	_date = _line(box, 13, Color(0.95, 0.6, 0.75))
	QuestManager.changed.connect(_refresh)
	Relationships.changed.connect(_refresh)
	Training.changed.connect(_refresh)
	_refresh()


func _line(box: VBoxContainer, font_size: int, color: Color) -> Label:
	var l := UIStyle.label("", font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
	return l


func _refresh() -> void:
	_title.text = QuestManager.story_title
	_title.visible = QuestManager.story_title != ""
	_objective.text = QuestManager.story_objective
	_objective.visible = QuestManager.story_objective != ""
	var j := QuestManager.job()
	_job.text = ("Job: " + QuestManager.job_objective()) if j else ""
	_job.visible = j != null
	_lesson.text = Training.lesson_text()
	_lesson.visible = _lesson.text != ""
	_side.text = "\n".join(QuestManager.side_lines)
	_side.visible = _side.text != ""
	_date.text = Relationships.date_text()
	_date.visible = _date.text != ""


func objective_text() -> String:
	return _objective.text


func job_text() -> String:
	return _job.text


func date_text() -> String:
	return _date.text


func side_text() -> String:
	return _side.text


func lesson_text() -> String:
	return _lesson.text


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


func _process(_delta: float) -> void:
	var list := QuestManager.markers()
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		list = []
	while _markers.size() < list.size():
		_markers.append(_new_marker())
	for i in _markers.size():
		_markers[i].visible = i < list.size()
		if i < list.size():
			_place_marker(_markers[i], list[i].at, list[i].kind, cam)


func _place_marker(m: Control, at: Vector3, kind: String, cam: Camera3D) -> void:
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
	if m.get_meta("kind", "") != kind:
		m.set_meta("kind", kind)
		m.queue_redraw()


func _draw_diamond(m: Control) -> void:
	var c := m.size * 0.5
	var r := 7.0
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	m.draw_colored_polygon(pts, MARKER_COLORS.get(m.get_meta("kind", "main"), UIStyle.GOLD))
	pts.append(pts[0])
	m.draw_polyline(pts, Color(0, 0, 0, 0.7), 1.5)
