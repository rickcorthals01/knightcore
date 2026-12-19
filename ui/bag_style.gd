class_name BagStyle
extends RefCounted
## The look of the bag screen (GDD §46, docs/bag_idea.png): a worn gold frame, leather, readable letters.
## Sizes are the drawing's (1600 wide), made smaller for the game's 1280.

const K := 0.8
const LETTERS := Color(0.914, 0.875, 0.784)
const DIM := Color(0.71, 0.66, 0.55)
const TITLE := Color(0.94, 0.79, 0.36)
const GOLD := Color(0.84, 0.66, 0.29)
const EDGE := Color(0.416, 0.337, 0.216)
const QUICK_EDGE := Color(0.69, 0.54, 0.27)
const GOOD_EDGE := Color(0.42, 0.69, 0.29)
const BAD_EDGE := Color(0.78, 0.27, 0.235)
const GOOD := Color(0.5, 0.88, 0.48)
const BAD := Color(1.0, 0.55, 0.49)

static var _serif: SystemFont


## Readable letters: a serif from your computer (Olde English stays for the titles).
static func serif() -> Font:
	if _serif == null:
		_serif = SystemFont.new()
		_serif.font_names = PackedStringArray(["Constantia", "Palatino Linotype", "Palatino", "Georgia", "DejaVu Serif", "serif"])
	return _serif


static func text(words: String, size: float, color: Color = LETTERS) -> Label:
	var l := Label.new()
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", serif())
	l.add_theme_font_size_override("font_size", roundi(size * K))
	l.add_theme_color_override("font_color", color)
	return l


static func title(words: String, size: float = 40.0, color: Color = TITLE) -> Label:
	var l := Label.new()
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", roundi(size * K))
	l.add_theme_color_override("font_color", color)
	return l


static func flat(back: Color, edge: Color, width: float = 2.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = back
	s.border_color = edge
	s.set_border_width_all(roundi(maxf(1.0, width * K)))
	return s


## Colours running from one to the next, filling its parent.
static func fade(colors: PackedColorArray, stops: PackedFloat32Array, round_one: bool, from: Vector2, to: Vector2) -> TextureRect:
	var g := Gradient.new()
	g.colors = colors
	g.offsets = stops
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill = GradientTexture2D.FILL_RADIAL if round_one else GradientTexture2D.FILL_LINEAR
	t.fill_from = from
	t.fill_to = to
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	return r


## A small picture of an item in its border, for lists (shops, loot).
static func framed(item: ItemData, side: float) -> Control:
	var square := Control.new()
	square.custom_minimum_size = Vector2.ONE * side
	square.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	square.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := ColorRect.new()
	back.color = Color(0.09, 0.075, 0.06)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	square.add_child(back)
	square.add_child(ItemPictures.rect(item.picture(), 4.0))
	var frame := ItemFrame.new(2.0)
	frame.show_item(item)
	square.add_child(frame)
	return square


## A key, as in the line at the bottom.
static func key(words: String) -> PanelContainer:
	var p := PanelContainer.new()
	var s := flat(Color(0, 0, 0, 0), Color(0.8, 0.75, 0.64), 2.0)
	s.set_corner_radius_all(4)
	s.content_margin_left = 8 * K
	s.content_margin_right = 8 * K
	p.add_theme_stylebox_override("panel", s)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(text(words, 21, Color.WHITE))
	return p


## A button with no box of its own.
static func bare(b: Button, font: Font, size: float, color: Color) -> void:
	b.focus_mode = Control.FOCUS_NONE
	for state: String in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", roundi(size * K))
	b.add_theme_color_override("font_color", color)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.88, 0.54))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 0.88, 0.54))
	b.add_theme_color_override("font_disabled_color", Color(color, 0.3))
