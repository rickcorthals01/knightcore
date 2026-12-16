class_name MapView
extends Control
## Draws a StreetMap: streets, water, buildings with their names, you, and your quest markers.

const PAPER := Color(0.86, 0.79, 0.62)
const INK := Color(0.2, 0.13, 0.07)
const STREET := Color(0.97, 0.94, 0.84)
const WATER := Color(0.45, 0.62, 0.7)
const HOUSE := Color(0.62, 0.42, 0.28)
const FONT_SIZE := 17
const ICON := 34.0

var map: StreetMap
## Names, you and the markers (off on the board in the street).
var names := true
var you: Node3D
var _scale := 1.0
var _shift := Vector2.ZERO


func _ready() -> void:
	resized.connect(queue_redraw)


## Map point -> screen point.
func spot(p: Vector2) -> Vector2:
	return p * _scale + _shift


func _fit() -> void:
	var r := Rect2()
	var first := true
	for road: Array in map.roads + map.walls:
		for p: Vector2 in (road[1] if road[0] is String else road[0]):
			r = Rect2(p, Vector2.ZERO) if first else r.expand(p)
			first = false
	for b: Array in map.buildings:
		r = r.expand(b[1])
	r = r.grow(22.0)
	_scale = minf(size.x / r.size.x, size.y / r.size.y)
	_shift = size * 0.5 - r.get_center() * _scale


func _draw() -> void:
	if map == null:
		return
	_fit()
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	for a: Array in map.areas:
		var r: Rect2 = a[1]
		draw_rect(Rect2(spot(r.position), r.size * _scale), a[2])
	for w: Array in map.water:
		if w[0].size() == 1:
			draw_circle(spot(w[0][0]), float(w[1]) * _scale, WATER)
		else:
			_line(w[0], float(w[1]) * 2.0, WATER)
	for w: Array in map.walls:
		_line(w[0], w[1], INK.lightened(0.15))
	for r: Array in map.roads:
		_line(r[1], float(r[2]) + 3.0, INK.lightened(0.35))
	for r: Array in map.roads:
		_line(r[1], float(r[2]), STREET)
	for b: Array in map.buildings:
		draw_set_transform(spot(b[1]), -float(b[3]), Vector2.ONE)
		var s: Vector2 = b[2] * _scale
		draw_rect(Rect2(-s * 0.5, s), HOUSE)
		draw_rect(Rect2(-s * 0.5, s), INK, false, 1.5)
	draw_set_transform(Vector2.ZERO)
	if names:
		_names()
		_markers()


func _line(points: Array, width: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for p: Vector2 in points:
		pts.append(spot(p))
	draw_polyline(pts, color, maxf(width * _scale, 1.5), true)
	for p: Vector2 in pts:
		draw_circle(p, maxf(width * _scale, 1.5) * 0.5, color)


## Names go above, below or beside their building: wherever there's still room.
func _names() -> void:
	var font := get_theme_default_font()
	var used: Array[Rect2] = []
	var list: Array = []
	for b: Array in map.buildings:
		if b[0] != "":
			list.append([_shown(b[0]), spot(b[1]), (b[2] as Vector2).length() * 0.36 * _scale])
	for a: Array in map.areas:
		if a[0] != "":
			list.append([a[0], spot((a[1] as Rect2).get_center()), 0.0 if (a[1] as Rect2).has_area() else 8.0])
	for n: Array in list:
		var w := font.get_string_size(n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE)
		var gap: float = n[2] + 2.0
		var tries: Array[Vector2] = [Vector2(-w.x * 0.5, gap), Vector2(-w.x * 0.5, -gap - w.y), Vector2(gap, -w.y * 0.5), Vector2(-gap - w.x, -w.y * 0.5),
			Vector2(-w.x * 0.5, gap + w.y), Vector2(-w.x * 0.5, -gap - w.y * 2.0)]
		var at := Rect2(n[1] + tries[0], w)
		for t: Vector2 in tries:
			var r := Rect2(n[1] + t, w)
			if Rect2(Vector2.ZERO, size).encloses(r) and not used.any(func(u: Rect2) -> bool: return u.intersects(r)):
				at = r
				break
		used.append(at)
		var base := at.position + Vector2(0, font.get_ascent(FONT_SIZE))
		draw_string_outline(font, base, n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, 6, PAPER)
		draw_string(font, base, n[0], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, INK)


static func _shown(n: String) -> String:
	return "Witch Club" if n == "Gentleman's Club" and LoverboyQuest.owns_club() else n


## Everyone who has something for you, with the icon that's above their head (GDD §27). Icons that
## would cover each other stand side by side.
func quests() -> Array:
	var out: Array = []
	var icons := get_tree().get_first_node_in_group("quest_icons") as QuestIcons
	if icons == null:
		return out
	for q: Array in icons.on_map():
		var p := spot(map.to_map(q[0]))
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue  # somewhere else
		while out.any(func(o: Array) -> bool: return o[0].distance_to(p) < ICON * 0.7):
			p.x += ICON * 0.75
		out.append([p, q[1]])
	return out


func _quests() -> void:
	for q: Array in quests():
		draw_texture_rect(QuestIcon.picture(q[1]), Rect2(q[0] - Vector2.ONE * ICON * 0.5, Vector2.ONE * ICON), false)


func _markers() -> void:
	for m: Dictionary in QuestManager.markers():
		var p := spot(map.to_map(m.at))
		if not Rect2(Vector2.ZERO, size).has_point(p):
			continue  # somewhere else
		var pts := PackedVector2Array([p + Vector2(0, -9), p + Vector2(9, 0), p + Vector2(0, 9), p + Vector2(-9, 0)])
		draw_colored_polygon(pts, QuestTracker.MARKER_COLORS.get(m.kind, UIStyle.GOLD))
		pts.append(pts[0])
		draw_polyline(pts, INK, 2.0)
	_quests()
	if you:
		var p := spot(map.to_map(you.global_position))
		var f := (map.to_map(you.global_position - you.global_basis.z) - map.to_map(you.global_position)).normalized()
		var s := Vector2(-f.y, f.x)
		var pts := PackedVector2Array([p + f * 14.0, p - f * 9.0 + s * 9.0, p - f * 4.0, p - f * 9.0 - s * 9.0])
		draw_colored_polygon(pts, Color(0.85, 0.1, 0.1))
		pts.append(pts[0])
		draw_polyline(pts, INK, 2.0)
