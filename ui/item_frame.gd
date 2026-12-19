class_name ItemFrame
extends Control
## The border round an item: its colour says how rare it is (ItemData.Rarity, GDD §46.4). Trash and common are
## flat; bronze, silver, gold and diamond shine like metal, so silver never looks like grey or white.

const COLORS := {
	ItemData.Rarity.TRASH: Color(0.4, 0.39, 0.38),
	ItemData.Rarity.COMMON: Color(0.86, 0.85, 0.82),
	ItemData.Rarity.UNCOMMON: Color(0.74, 0.42, 0.2),
	ItemData.Rarity.RARE: Color(0.62, 0.67, 0.75),
	ItemData.Rarity.EPIC: Color(1.0, 0.74, 0.15),
	ItemData.Rarity.LEGENDARY: Color(0.45, 0.9, 1.0),
}

var edge := BagStyle.EDGE
## -1: no item, or one without a rarity.
var rarity := -1
var lit := false
var thick := 3.0


func _init(width: float = 3.0) -> void:
	thick = width
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


static func color_of(item: ItemData) -> Color:
	return COLORS[item.rarity] if item and not item.quest_item else BagStyle.EDGE


func show_item(item: ItemData) -> void:
	rarity = item.rarity if item and not item.quest_item else -1
	queue_redraw()


func _draw() -> void:
	var metal := rarity >= ItemData.Rarity.UNCOMMON
	var c: Color = COLORS[rarity] if rarity >= 0 else edge
	var t := thick if rarity >= 0 else thick * 0.75
	if rarity >= ItemData.Rarity.EPIC:
		# A soft shine on the inside.
		for i in 6:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-t - i - 0.5), Color(c, 0.3 * (1.0 - i / 6.0)), false, 1.0)
	var light := c.lightened(0.5) if metal else c
	var dark := c.darkened(0.35) if metal else c
	if rarity == ItemData.Rarity.LEGENDARY:
		light = Color.WHITE
		dark = Color(0.2, 0.62, 0.95)
	var o := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	var n := [Vector2(t, t), Vector2(size.x - t, t), size - Vector2(t, t), Vector2(t, size.y - t)]
	var corners := [light, c, dark, c]
	for i in 4:
		var j := (i + 1) % 4
		draw_polygon(PackedVector2Array([o[i], o[j], n[j], n[i]]), PackedColorArray([corners[i], corners[j], corners[j], corners[i]]))
	if lit:
		draw_rect(Rect2(Vector2.ZERO, size).grow(2.0), BagStyle.LETTERS, false, 2.0)
