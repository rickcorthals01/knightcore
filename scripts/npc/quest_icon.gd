class_name QuestIcon
extends Sprite3D
## The icon above someone's head (GDD §27): "!" there's something for you, "X" ready to turn in, a
## contract for jobs, a heart for dates (filled: the date is now). Drawn here, no picture files.

const COLORS := {
	"main": Color(1.0, 0.82, 0.2),
	"side": Color(0.3, 0.58, 1.0),
	"job": Color(0.66, 0.66, 0.7),
	"date": Color(0.98, 0.4, 0.68),
}
const PAPER := Color(0.95, 0.9, 0.76)
const INK := Color(0.06, 0.05, 0.07)
const SIZE := 96
const LINE := 0.05
## Metres above the ground; people with a pointy hat need more.
const HEIGHT := 2.2
const HAT_HEIGHT := 2.6

static var _made: Dictionary = {}

## E.g. "main_new", "side_done".
var kind := ""
var _time := 0.0
var _base := HEIGHT


func _init() -> void:
	name = "QuestIcon"
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	shaded = false
	pixel_size = 0.45 / SIZE
	texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 60.0


func show_kind(k: String) -> void:
	_base = HAT_HEIGHT if get_parent().has_node("Hat") else HEIGHT
	kind = k
	texture = picture(k)


func _process(delta: float) -> void:
	_time += delta
	position.y = _base + 0.04 * sin(_time * 2.5)


static func picture(k: String) -> Texture2D:
	if not _made.has(k):
		_made[k] = _draw_icon(k)
	return _made[k]


## Every shape is a distance (below 0 = inside), in a square of -0.5..0.5 with y up.
static func _draw_icon(k: String) -> Texture2D:
	var parts := k.split("_")
	var what := parts[0]
	var done := parts[1] == "done"
	var color: Color = COLORS[what]
	var im := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	var soft := 1.5 / SIZE
	for y in SIZE:
		for x in SIZE:
			var p := Vector2((x + 0.5) / SIZE - 0.5, 0.5 - (y + 0.5) / SIZE)
			var d: float
			var fill := color
			if what == "date":
				d = _heart(p)
				if not done:
					d = maxf(d, -d - 0.085)  # only the outline
			elif done:
				d = minf(_stroke(p, Vector2(-0.24, -0.24), Vector2(0.24, 0.24)), _stroke(p, Vector2(-0.24, 0.24), Vector2(0.24, -0.24))) - 0.085
			elif what == "job":
				d = maxf(absf(p.x) - 0.28, absf(p.y) - 0.37)
				fill = PAPER
				for line: Vector2 in [Vector2(0.22, 0.17), Vector2(0.09, 0.17), Vector2(-0.04, 0.17), Vector2(-0.23, 0.03)]:
					if absf(p.y - line.x) < 0.022 and p.x > -0.18 and p.x < line.y:
						fill = INK
				if p.distance_to(Vector2(0.15, -0.22)) < 0.075:
					fill = Color(0.75, 0.15, 0.12)  # the seal
			else:
				var bar := _stroke(p, Vector2(0, 0.3), Vector2(0, -0.04)) - lerpf(0.06, 0.1, clampf((p.y + 0.04) / 0.34, 0.0, 1.0))
				d = minf(bar, p.distance_to(Vector2(0, -0.29)) - 0.085)
			var c := INK
			c = c.lerp(fill, clampf(0.5 - d / soft, 0.0, 1.0))
			c.a = clampf(0.5 - (d - LINE) / soft, 0.0, 1.0)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


static func _stroke(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)


static func _heart(p: Vector2) -> float:
	var q := Vector2(absf(p.x), p.y + 0.38) / 0.72
	if q.x + q.y > 1.0:
		return (q.distance_to(Vector2(0.25, 0.75)) - 0.3535) * 0.72
	var a := q.distance_squared_to(Vector2(0, 1))
	var m := maxf(q.x + q.y, 0.0) * 0.5
	var b := (q - Vector2(m, m)).length_squared()
	return sqrt(minf(a, b)) * signf(q.x - q.y) * 0.72
