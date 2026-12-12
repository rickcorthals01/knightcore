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
var _marker: Control
var _distance: Label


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
	_date = _line(box, 13, Color(0.95, 0.6, 0.75))
	_marker = Control.new()
	_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.draw.connect(_draw_diamond)
	_marker.size = Vector2(16, 16)
	add_child(_marker)
	_distance = UIStyle.label("", 12, UIStyle.TEXT)
	_distance.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_distance.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marker.add_child(_distance)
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
	_date.text = Relationships.date_text()
	_date.visible = _date.text != ""


func objective_text() -> String:
	return _objective.text


func job_text() -> String:
	return _job.text


func date_text() -> String:
	return _date.text


func lesson_text() -> String:
	return _lesson.text


func marker_visible() -> bool:
	return _marker.visible


func _process(_delta: float) -> void:
	var target: Variant = QuestManager.marker()
	var cam := get_viewport().get_camera_3d()
	if target == null or cam == null:
		_marker.visible = false
		return
	var at: Vector3 = target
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
	_marker.visible = true
	_marker.position = p - _marker.size * 0.5
	var d := cam.global_position.distance_to(at)
	_distance.text = "%d m" % roundi(d)
	_distance.position = Vector2(-22, 16)
	_distance.size = Vector2(60, 16)
	_marker.queue_redraw()


func _draw_diamond() -> void:
	var c := _marker.size * 0.5
	var r := 7.0
	var pts := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	_marker.draw_colored_polygon(pts, UIStyle.GOLD)
	pts.append(pts[0])
	_marker.draw_polyline(pts, Color(0, 0, 0, 0.7), 1.5)
