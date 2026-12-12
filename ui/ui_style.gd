class_name UIStyle
extends RefCounted
## Shared look for all placeholder UI, after the "Ignite the Depths" reference:
## dark, thin-framed, mostly empty screen. The font (Olde English) and the default size are in
## ui/theme.tres, set as the project theme.

## Every text size in the UI is multiplied by this (Olde English needs it bigger to read).
const TEXT_SCALE := 1.35


## Nothing smaller than this: blackletter turns to mush below it.
const MIN_TEXT := 17


## A text size, scaled up by TEXT_SCALE, never below MIN_TEXT.
static func px(font_size: int) -> int:
	return maxi(roundi(font_size * TEXT_SCALE), MIN_TEXT)

const HEALTH := Color(0.72, 0.09, 0.08)
const ENERGY := Color(0.86, 0.68, 0.16)
const MANA := Color(0.2, 0.42, 0.9)
const TEXT := Color(0.9, 0.87, 0.8)
const TEXT_DIM := Color(0.62, 0.6, 0.56)
const GOOD := Color(0.45, 0.85, 0.45)
const BAD := Color(0.95, 0.4, 0.35)
const GOLD := Color(0.93, 0.78, 0.36)
const PANEL_BG := Color(0.06, 0.055, 0.07, 0.94)
const FRAME := Color(0.28, 0.25, 0.22)


## A thin, dark-framed bar.
static func bar(fill_color: Color, size: Vector2) -> ProgressBar:
	var bar_node := ProgressBar.new()
	bar_node.custom_minimum_size = size
	bar_node.show_percentage = false
	bar_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.05, 0.06, 0.85)
	bg.border_color = Color(0.0, 0.0, 0.0, 0.95)
	bg.set_border_width_all(1)
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.border_color = fill_color.darkened(0.45)
	fill.border_width_bottom = 1
	bar_node.add_theme_stylebox_override("background", bg)
	bar_node.add_theme_stylebox_override("fill", fill)
	return bar_node


## Text with a dark outline so it reads over any background.
static func label(text: String, font_size: int = 14, color: Color = TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", px(font_size))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 4)
	return l


static func panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_BG
	s.border_color = FRAME
	s.set_border_width_all(2)
	s.set_content_margin_all(14)
	return s


static func button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.13, 0.12, 0.13)
	normal.border_color = FRAME
	normal.set_border_width_all(1)
	normal.set_content_margin_all(5)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.22, 0.17, 0.15)
	hover.border_color = GOLD.darkened(0.3)
	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.09, 0.09, 0.1)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_disabled_color", TEXT_DIM.darkened(0.3))
	b.add_theme_font_size_override("font_size", px(13))
	return b


static func header(text: String) -> Label:
	var l := label(text, 18, GOLD)
	return l
