class_name SpeedLines
extends Control
## Thin streaks of wind along the edges of the windscreen, only near top speed (GDD §41.2).

const COUNT := 26

## 0 = none, 1 = all of them.
var amount := 0.0
var _lines: Array[Vector3] = []  # angle, how far out, length


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in COUNT:
		_lines.append(_new_line(randf()))


func _new_line(out: float) -> Vector3:
	return Vector3(randf() * TAU, out, randf_range(0.05, 0.12))


func _process(delta: float) -> void:
	visible = amount > 0.01
	if not visible:
		return
	for i in _lines.size():
		_lines[i].y += delta * (0.9 + _lines[i].y * 1.8)
		if _lines[i].y > 1.0:
			_lines[i] = _new_line(0.0)
	queue_redraw()


func _draw() -> void:
	# An oval the size of the windscreen: the roof and the dashboard stay clear.
	var mid := size * Vector2(0.5, 0.49)
	var reach := size * Vector2(0.56, 0.17)
	for l in _lines:
		var dir := Vector2.from_angle(l.x)
		var a := 0.58 + l.y * 0.42  # never in the middle, where you look
		draw_line(mid + dir * reach * a, mid + dir * reach * (a + l.z), Color(1, 1, 1, 0.42 * amount * l.y), 1.5, true)
