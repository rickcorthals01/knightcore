class_name HurtEdges
extends Control
## The edge of the screen lights up on the side something comes from (GDD §40.2).

const DEPTH := 0.13  # how far in, as a share of the screen
const FADE := 0.7

## Left, right, top, bottom: [colour, how strong]
var _sides := [[Color.RED, 0.0], [Color.RED, 0.0], [Color.RED, 0.0], [Color.RED, 0.0]]


func _ready() -> void:
	name = "HurtEdges"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## turn: 0 ahead, PI behind, + to the right.
func show_from(turn: float, color: Color, strong: float) -> void:
	for s: Array in [[0, maxf(0.0, -sin(turn))], [1, maxf(0.0, sin(turn))], [2, maxf(0.0, cos(turn))], [3, maxf(0.0, -cos(turn))]]:
		if float(s[1]) > 0.4:
			_sides[s[0]] = [color, strong * float(s[1])]
	queue_redraw()


## How strong each side is now: left, right, top, bottom.
func strength() -> Array:
	return _sides.map(func(s: Array) -> float: return s[1])


func _process(delta: float) -> void:
	var on := false
	for s: Array in _sides:
		if float(s[1]) > 0.0:
			s[1] = maxf(0.0, float(s[1]) - delta / FADE)
			on = true
	if on:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var dx := w * DEPTH
	var dy := h * DEPTH
	var shapes := [
		[Vector2(0, 0), Vector2(0, h), Vector2(dx, h), Vector2(dx, 0)],
		[Vector2(w, 0), Vector2(w, h), Vector2(w - dx, h), Vector2(w - dx, 0)],
		[Vector2(0, 0), Vector2(w, 0), Vector2(w, dy), Vector2(0, dy)],
		[Vector2(0, h), Vector2(w, h), Vector2(w, h - dy), Vector2(0, h - dy)]]
	for i in 4:
		var a: float = _sides[i][1]
		if a <= 0.0:
			continue
		var c: Color = _sides[i][0]
		var full := Color(c, a)
		var none := Color(c, 0.0)
		draw_polygon(PackedVector2Array(shapes[i]), PackedColorArray([full, full, none, none]))
