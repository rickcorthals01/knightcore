extends SceneTree
## Paints the night shop's pictures (GDD §30.4) into assets/textures/shop/: 32 made-up products (no
## real brands) and 4 posters, in big pixels.
##   godot --headless --path . --script res://tools/make_shop_pictures.gd

const OUT := "res://assets/textures/shop/"
const T := 32  # one label

## Little pictures, 10 by 10. # the colour, o the second colour.
const PICS := {
	"star": ["....##....", "....##....", "...####...", "##########", ".########.", "..######..", "..######..", ".###..###.", ".##....##.", ".#......#."],
	"moon": ["...####...", "..####....", ".####.....", ".###......", ".###......", ".###......", ".####.....", "..####..#.", "...######.", ".....###.."],
	"skull": ["..######..", ".########.", ".########.", ".#oo##oo#.", ".#oo##oo#.", ".####o###.", "..######..", "..#o##o#..", "..#o##o#..", ".........."],
	"eye": ["..........", "...####...", ".########.", "###oooo###", "##oo##oo##", "##oo##oo##", "###oooo###", ".########.", "...####...", ".........."],
	"shroom": ["...####...", ".##o####..", ".######o#.", "##o#######", "####o##o##", "...oooo...", "...oooo...", "...oooo...", "..oooooo..", ".........."],
	"flame": [".....#....", "....##....", "...###.#..", "..####.##.", ".#####.##.", ".###o####.", ".##ooo###.", ".##oooo##.", "..#oooo#..", "...####..."],
	"fish": ["..........", "....###..#", "..######.#", ".##o######", ".#########", ".#########", "..######.#", "....###..#", "..........", ".........."],
	"cat": [".#......#.", ".##....##.", ".########.", ".#o####o#.", ".#o####o#.", ".########.", ".###oo###.", "..######..", "...####...", ".........."],
	"potion": ["...####...", "....##....", "....##....", "...####...", "..#oooo#..", ".#oooooo#.", ".#oo#ooo#.", ".#oooooo#.", "..######..", ".........."],
	"leaf": ["......###.", "....#####.", "..######..", ".####o###.", ".###o###..", ".##o####..", ".#o####...", ".o####....", "o.........", ".........."],
	"bolt": ["....####..", "...####...", "..####....", ".#######..", "....###...", "...###....", "..###.....", "..##......", ".##.......", ".#........"],
	"mug": ["..oooo....", ".oooooo...", ".######...", ".#####.##.", ".#####..#.", ".#####..#.", ".#####.##.", ".######...", ".#####....", ".........."],
	"camel": ["..........", ".##..#....", ".##.###.#.", "..#######.", "..########", "...######.", "...######.", "...#...#..", "...#...#..", "..##..##.."],
}
## [picture, background, colour, second colour]. The first three are what's really for sale.
const LABELS := [
	["camel", "e8dcc0", "9c3b22", "d98b3e"], ["mug", "7a3f16", "f4b23c", "fff3d0"], ["bolt", "1f8f46", "f7ee4a", "ffffff"],
	["star", "d42a2a", "ffd83c", "ffffff"], ["moon", "2b2a78", "f6e7a0", "ffffff"], ["skull", "1c1c22", "f1ece0", "c22a22"],
	["eye", "5b2a8c", "f3f0ff", "18a39b"], ["shroom", "f0e2bc", "cf2b25", "fff8e8"], ["flame", "21110e", "ff7a1c", "ffe14a"],
	["fish", "1f74c4", "ffd0a8", "16324f"], ["cat", "f2a1c0", "4a2a3a", "ffe36a"], ["potion", "123c3a", "d8fff4", "39d7a3"],
	["leaf", "cfe6a0", "2f7a2c", "e8ffcc"], ["star", "18a39b", "ffffff", "ffffff"], ["flame", "f7c530", "cf2b25", "fff1a8"],
	["skull", "77c043", "ffffff", "1c3a12"], ["cat", "222a44", "ffa63d", "fff7c8"], ["eye", "ee7a1c", "fff5dc", "3a1a66"],
	["fish", "f5f2e8", "d43a2a", "ffffff"], ["shroom", "3b7d3a", "e9c9f2", "8a3fb0"], ["moon", "0f5c6e", "bff3ff", "ffffff"],
	["bolt", "c81e5b", "ffffff", "ffffff"], ["leaf", "5a2f14", "8fd14a", "e8ffcc"], ["potion", "f3e6ff", "6a2bb0", "e04fd0"],
	["mug", "2a5f9e", "ffffff", "ffe9a8"], ["star", "f2f2f2", "2b5fd0", "ffffff"], ["flame", "2b2a78", "ff5fa8", "ffd6f0"],
	["cat", "ffd23c", "1c1c22", "ffffff"], ["eye", "f5f2e8", "c22a22", "1c1c22"], ["skull", "a01f6a", "ffe3f4", "4a0a30"],
	["fish", "0d3b4f", "5ff0d0", "04161d"], ["moon", "8a1f1f", "ffcf5a", "ffffff"],
]
## [picture, top colour, bottom colour, colour, second colour]
const POSTERS := [["camel", "f7a83c", "c7451e", "54200f", "8c3716"], ["mug", "3a1c0c", "8a4a16", "f7b83c", "fff3d0"],
	["bolt", "0d4a2a", "2fc45e", "fff04a", "ffffff"], ["eye", "1c0f3c", "6b2fa0", "e8dcff", "1fd0c0"]]

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	rng.seed = 24
	var sheet := Image.create(T * 8, T * 4, false, Image.FORMAT_RGB8)
	for i in LABELS.size():
		_label(sheet, Vector2i(i % 8, i / 8) * T, LABELS[i], i % 3)
	# The energy drink is the user's own can (tools/make_energy_can.gd).
	var can: Image = load("res://tools/make_energy_can.gd").flat(Image.load_from_file("res://assets/models/energy_drink/picture.png"))
	can.resize(T, T, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(can, Rect2i(0, 0, T, T), Vector2i(2, 0) * T)
	sheet.save_png(ProjectSettings.globalize_path(OUT + "goods.png"))
	var posters := Image.create(48 * 4, 64, false, Image.FORMAT_RGB8)
	for i in POSTERS.size():
		_poster(posters, 48 * i, POSTERS[i])
	posters.save_png(ProjectSettings.globalize_path(OUT + "posters.png"))
	_pump()
	print("shop pictures painted")
	quit()


func _pic(im: Image, pic: String, at: Vector2i, times: int, a: Color, b: Color) -> void:
	for y in 10:
		for x in 10:
			var c: String = PICS[pic][y][x]
			if c != ".":
				im.fill_rect(Rect2i(at + Vector2i(x, y) * times, Vector2i.ONE * times), a if c == "#" else b)


func _label(im: Image, at: Vector2i, l: Array, style: int) -> void:
	var back := Color(l[1])
	var a := Color(l[2])
	im.fill_rect(Rect2i(at, Vector2i(T, T)), back)
	if style == 0:  # a band across the top
		im.fill_rect(Rect2i(at, Vector2i(T, 5)), a)
	elif style == 1:  # a light plate behind the picture
		im.fill_rect(Rect2i(at + Vector2i(4, 4), Vector2i(T - 8, 18)), back.lightened(0.2) if back.v < 0.6 else back.darkened(0.14))
	else:  # slanted stripes
		for y in T:
			for x in T:
				if (x + y) / 5 % 4 == 0:
					im.set_pixelv(at + Vector2i(x, y), back.darkened(0.18))
	_pic(im, l[0], at + Vector2i(6, 5 if style else 6), 2, a, Color(l[3]))
	# The name: marks you can't read.
	var x := 4
	while x < T - 5:
		var w := rng.randi_range(1, 4)
		im.fill_rect(Rect2i(at + Vector2i(x, 26), Vector2i(mini(w, T - 4 - x), 3)), a)
		x += w + 1
	for i in T:  # darker edges
		for p: Vector2i in [Vector2i(i, T - 1), Vector2i(0, i), Vector2i(T - 1, i)]:
			im.set_pixelv(at + p, im.get_pixelv(at + p).darkened(0.3))


func _poster(im: Image, x0: int, p: Array) -> void:
	for y in 64:
		for x in 48:
			var c := Color(p[1]).lerp(Color(p[2]), floorf(y / 8.0) / 7.0)
			var d := Vector2(x - 24, y - 26)
			if int(floorf(d.angle() / TAU * 16.0 + 16.0)) % 2 == 0:
				c = c.lightened(0.12)
			if d.length() < 17.0:
				c = c.lightened(0.3)
			if mini(x, 47 - x) < 2 or mini(y, 63 - y) < 2:
				c = Color(p[3])
			im.set_pixel(x0 + x, y, c)
	_pic(im, p[0], Vector2i(x0 + 9, 11), 3, Color(p[3]), Color(p[4]))
	im.fill_rect(Rect2i(x0 + 5, 47, 38, 12), Color(p[3]))


## The front of a gas pump: a screen with numbers, four buttons, and the Dragon flame.
func _pump() -> void:
	var im := Image.create(40, 64, false, Image.FORMAT_RGB8)
	for y in 64:
		for x in 40:
			im.set_pixel(x, y, Color("0c2f6e").lerp(Color("071b45"), floorf(y / 8.0) / 8.0))
	im.fill_rect(Rect2i(5, 4, 30, 14), Color("04101f"))
	im.fill_rect(Rect2i(6, 5, 28, 12), Color("1f6f86"))
	for row in 2:  # numbers you can nearly read
		for i in 5:
			im.fill_rect(Rect2i(9 + i * 5, 7 + row * 5, 3, 3), Color("c8fff2"))
			im.set_pixel(10 + i * 5, 8 + row * 5, Color("1f6f86"))
	for i in 4:
		im.fill_rect(Rect2i(5 + i * 8, 22, 6, 8), [Color("e8e2d0"), Color("2f9ad8"), Color("d8372a"), Color("f2b632")][i])
		im.fill_rect(Rect2i(5 + i * 8, 29, 6, 1), Color("04101f"))
	for i in 3:
		im.fill_rect(Rect2i(5 + i * 4, 33, 3, 2), Color("8fb4e0"))
	im.fill_rect(Rect2i(26, 33, 9, 2), Color("04101f"))
	_pic(im, "flame", Vector2i(10, 38), 2, Color("ff7a1c"), Color("ffe14a"))
	for i in 40:
		im.set_pixel(i, 60, Color("f2b632"))
	for p: Rect2i in [Rect2i(0, 0, 40, 1), Rect2i(0, 63, 40, 1), Rect2i(0, 0, 1, 64), Rect2i(39, 0, 1, 64)]:
		im.fill_rect(p, Color("04101f"))
	im.save_png(ProjectSettings.globalize_path(OUT + "pump.png"))
