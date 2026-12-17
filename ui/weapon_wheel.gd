class_name WeaponWheel
extends Control
## The wheel you get when you hold the switch button: move the mouse (or the right stick) towards a weapon
## and let go. It holds what Q goes through: the (up to) 4 from your spell book. PlayerCombat opens and closes it.

const WIDE := 92.0
const GAP := 3.0
## How far the mouse has to go before it picks something, and the furthest it counts.
const AIM_MIN := 24.0
const AIM_MAX := 110.0

var names: Array[String] = []
var picked := 0
var _aim := Vector2.ZERO


func _init() -> void:
	name = "WeaponWheel"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func open(weapons: Array[String], now: String) -> void:
	names = weapons
	picked = maxi(0, weapons.find(now))
	_aim = Vector2.ZERO
	visible = true
	queue_redraw()


## The mouse moved this much.
func move(by: Vector2) -> void:
	aim(_aim + by)


func aim(to: Vector2) -> void:
	_aim = to.limit_length(AIM_MAX)
	if _aim.length() >= AIM_MIN:
		picked = wrapi(roundi((_aim.angle() + PI * 0.5) / (TAU / names.size())), 0, names.size())
	queue_redraw()


## Closes it; the weapon you picked.
func close() -> String:
	visible = false
	return names[picked]


func _draw() -> void:
	var mid := (size * 0.5).round()
	var ring := 150.0 + maxf(0.0, names.size() - 6) * 12.0
	var font := get_theme_default_font()
	var part := TAU / names.size()
	var gap := GAP / ring if names.size() > 1 else 0.0
	for i in names.size():
		var at := -PI * 0.5 + part * i
		var on := i == picked
		var steps := maxi(8, int(64.0 / names.size()))
		draw_arc(mid, ring, at - part * 0.5 + gap, at + part * 0.5 - gap, steps, Color(0.22, 0.17, 0.1, 0.92) if on else Color(0.06, 0.06, 0.07, 0.72), WIDE)
		draw_arc(mid, ring + WIDE * 0.5, at - part * 0.5 + gap, at + part * 0.5 - gap, steps, UIStyle.GOLD if on else UIStyle.FRAME, 3.0 if on else 2.0)
		var text := PlayerCombat.weapon_name(names[i])
		var big := UIStyle.px(17 if on else 14)
		var box := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, big)
		var spot := (mid + Vector2.from_angle(at) * ring + Vector2(-box.x * 0.5, box.y * 0.3)).round()
		draw_string_outline(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, 4, Color(0, 0, 0, 0.8))
		draw_string(font, spot, text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, UIStyle.GOLD if on else Color.WHITE)
	draw_circle(mid + _aim * 0.75, 4.0, UIStyle.GOLD)
