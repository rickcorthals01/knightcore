class_name ItemPictures
extends RefCounted
## The drawn pictures of items and buffs: assets/ui/items/<id>.svg (tools/make_item_pictures.js).

const FOLDER := "res://assets/ui/items/"

static var _found: Dictionary = {}


static func of(id: String) -> Texture2D:
	if not _found.has(id):
		var file := FOLDER + id + ".svg"
		_found[id] = load(file) if id != "" and ResourceLoader.exists(file) else null
	return _found[id]


## A picture filling its parent, with a little room round it.
static func rect(picture: Texture2D, margin: float = 6.0) -> TextureRect:
	var pic := TextureRect.new()
	pic.texture = picture
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, int(margin))
	return pic
