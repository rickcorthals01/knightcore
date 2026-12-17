extends SceneTree
## Paints the smooth, seamless world textures (GDD §30) into assets/textures/world/.
##   godot --headless --path . --script res://tools/make_world_textures.gd

const N := 256
const OUT := "res://assets/textures/world/"

var rng := RandomNumberGenerator.new()


func _initialize() -> void:
	rng.seed = 30
	_stones("cobble", 6, 6, Color(0.16, 0.12, 0.09), Color(0.36, 0.33, 0.34), Color(0.66, 0.63, 0.68), 0.16)
	_stones("stone_wall", 6, 9, Color(0.1, 0.1, 0.12), Color(0.3, 0.31, 0.36), Color(0.58, 0.59, 0.68), 0.1)
	_stones("rock", 2, 2, Color(0.2, 0.2, 0.2), Color(0.3, 0.31, 0.31), Color(0.46, 0.48, 0.47), 0.02)
	_grass()
	_bark()
	_roof()
	_leaves()
	_clouds()
	_moon()
	_plaster()
	_planks()
	_shingles()
	_dirt()
	_hedge()
	_tuft("tuft", 0)
	_tuft("flowers", 6)
	_stars()
	rng.seed = 31  # (the ones above stay exactly as they are)
	_redwood()
	_moss()
	_forest_path()
	_canopy()
	_fern()
	_pond()
	_rings()
	_boulder()
	_brick()
	_checker()
	_tiles()
	_fallen_leaves()
	rng.seed = 33  # the Orc Camps
	_ash()
	_cracked()
	_mud()
	_cliff()
	_dead_wood()
	_reeds()
	quit()


# --- Noise that repeats every `cells` cells ---

func _hash(x: int, y: int, s: int) -> float:
	var h := (x * 374761393 + y * 668265263 + s * 1274126177) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float((h ^ (h >> 16)) & 0xffff) / 65535.0


func _noise(u: float, v: float, cx: int, cy: int, s: int) -> float:
	var x := u * cx
	var y := v * cy
	var xi := floori(x)
	var yi := floori(y)
	var fx := smoothstep(0.0, 1.0, x - xi)
	var fy := smoothstep(0.0, 1.0, y - yi)
	var a := lerpf(_hash(posmod(xi, cx), posmod(yi, cy), s), _hash(posmod(xi + 1, cx), posmod(yi, cy), s), fx)
	var b := lerpf(_hash(posmod(xi, cx), posmod(yi + 1, cy), s), _hash(posmod(xi + 1, cx), posmod(yi + 1, cy), s), fx)
	return lerpf(a, b, fy)


func _fbm(u: float, v: float, cx: int, cy: int, s: int, octaves: int = 4) -> float:
	var out := 0.0
	var amp := 0.5
	for o in octaves:
		out += _noise(u, v, cx << o, cy << o, s + o) * amp
		amp *= 0.5
	return out / (1.0 - pow(0.5, octaves))


func _save(im: Image, file: String) -> void:
	im.save_png(ProjectSettings.globalize_path(OUT + file + ".png"))
	print(file)


## Rounded stones with dark gaps: lit from the top left, each its own shade.
func _stones(file: String, cx: int, cy: int, gap: Color, dark: Color, light: Color, gap_w: float) -> void:
	var height := PackedFloat32Array()
	height.resize(N * N)
	var tone := PackedFloat32Array()
	tone.resize(N * N)
	for y in N:
		for x in N:
			var u := float(x) / N + (_noise(float(x) / N, float(y) / N, 16, 16, 5) - 0.5) * 0.03
			var v := float(y) / N + (_noise(float(x) / N, float(y) / N, 16, 16, 6) - 0.5) * 0.03
			var px := u * cx
			var py := v * cy
			var f1 := 9.0
			var f2 := 9.0
			var id := 0.0
			for j in range(-1, 2):
				for i in range(-1, 2):
					var gx := floori(px) + i
					var gy := floori(py) + j
					var kx := posmod(gx, cx)
					var ky := posmod(gy, cy)
					var off := 0.5 * float(ky % 2)
					var d := Vector2(gx + 0.5 + (_hash(kx, ky, 1) - 0.5) * 0.6 + off * 0.5 - px, gy + 0.5 + (_hash(kx, ky, 2) - 0.5) * 0.5 - py).length()
					if d < f1:
						f2 = f1
						f1 = d
						id = _hash(kx, ky, 3)
					elif d < f2:
						f2 = d
			var edge := smoothstep(gap_w * 0.4, gap_w + 0.28, f2 - f1)
			height[y * N + x] = edge + (_fbm(float(x) / N, float(y) / N, 12, 12, 9) - 0.5) * 0.45
			tone[y * N + x] = id
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var h := height[y * N + x]
			var lit := (h - height[posmod(y - 3, N) * N + posmod(x - 2, N)]) * 0.9
			var grain := _fbm(float(x) / N, float(y) / N, 24, 24, 20, 3)
			var k := clampf(0.1 + h * 0.45 + lit + (tone[y * N + x] - 0.5) * 0.4 + (grain - 0.5) * 0.5, 0.0, 1.0)
			var c := gap.lerp(dark.lerp(light, k * k * 1.15), smoothstep(0.1, 0.5, h))
			var moss := smoothstep(0.55, 0.75, _fbm(float(x) / N, float(y) / N, 5, 5, 33)) * (1.0 - smoothstep(0.3, 0.9, h))
			c = c.lerp(Color(0.16, 0.22, 0.1), moss * 0.7)
			im.set_pixel(x, y, c)
	_save(im, file)


## A soft brush stroke that wraps round the edges.
func _stroke(im: Image, at: Vector2, dir: Vector2, length: float, width: float, c: Color, strength: float) -> void:
	var steps := ceili(length)
	for i in steps:
		var t := float(i) / steps
		var p := at + dir * t * length
		var w := width * sin(PI * clampf(t * 0.9 + 0.1, 0.0, 1.0))
		for oy in range(-ceili(w), ceili(w) + 1):
			for ox in range(-ceili(w), ceili(w) + 1):
				var d := Vector2(ox, oy).length()
				if d > w + 0.5:
					continue
				var x := posmod(roundi(p.x) + ox, N)
				var y := posmod(roundi(p.y) + oy, N)
				var a := strength * clampf(w + 0.5 - d, 0.0, 1.0) * 0.6
				im.set_pixel(x, y, im.get_pixel(x, y).lerp(c, a))


func _grass() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var k := _fbm(float(x) / N, float(y) / N, 5, 5, 40)
			im.set_pixel(x, y, Color(0.07, 0.13, 0.06).lerp(Color(0.15, 0.27, 0.11), k))
	for i in 5200:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		var patch := _fbm(at.x / N, at.y / N, 4, 4, 41)
		var bright := clampf(float(i) / 5200.0 * 0.6 + (patch - 0.5) * 1.1 + rng.randf_range(-0.15, 0.15), 0.0, 1.0)
		var c := Color(0.08, 0.16, 0.07).lerp(Color(0.36, 0.56, 0.24), bright)
		_stroke(im, at, Vector2(rng.randf_range(-0.5, 0.5), -1.0).normalized(), rng.randf_range(4, 11), rng.randf_range(0.5, 1.1), c, 0.75)
	_save(im, "grass")


func _bark() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var ridge := absf(_fbm(u + (_noise(u, v, 4, 4, 51) - 0.5) * 0.08, v, 12, 2, 50) - 0.5) * 2.0
			var k := clampf(pow(ridge, 0.6) * 0.9 + (_fbm(u, v, 24, 8, 52) - 0.5) * 0.7, 0.0, 1.0)
			var c := Color(0.1, 0.08, 0.07).lerp(Color(0.42, 0.36, 0.3), k)
			c = c.lerp(Color(0.18, 0.28, 0.14), smoothstep(0.5, 0.75, _fbm(u, v, 3, 3, 53)) * 0.65)
			im.set_pixel(x, y, c)
	for i in 500:
		var l := rng.randf()
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2(rng.randf_range(-0.15, 0.15), 1.0).normalized(), rng.randf_range(12, 36), rng.randf_range(0.6, 1.5),
			Color(0.07, 0.06, 0.05) if l < 0.5 else Color(0.5, 0.45, 0.38), 0.45)
	_save(im, "bark")


func _roof() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var rows := 8
	var cols := 8
	for y in N:
		for x in N:
			var v := float(y) / N * rows
			var row := floori(v)
			var u := float(x) / N * cols + 0.5 * (row % 2)
			var col := posmod(floori(u), cols)
			var fu := fposmod(u, 1.0)
			var fv := v - row - (_hash(col, row, 61) - 0.5) * 0.18
			var id := _hash(col, row, 60)
			var edge := minf(fu, 1.0 - fu)
			var k := 0.3 + id * 0.35 + fv * 0.4 + (_fbm(float(x) / N, float(y) / N, 20, 20, 62) - 0.5) * 0.5
			var c := Color(0.1, 0.11, 0.13).lerp(Color(0.42, 0.45, 0.5), clampf(k, 0.0, 1.0))
			c = c.lerp(Color(0.04, 0.04, 0.06), 1.0 - smoothstep(0.02, 0.1, edge))
			c = c.lerp(Color(0.04, 0.04, 0.06), 1.0 - smoothstep(0.0, 0.2, fv))
			c = c.lerp(Color(0.17, 0.23, 0.12), smoothstep(0.55, 0.75, _fbm(float(x) / N, float(y) / N, 4, 4, 63)) * 0.5)
			im.set_pixel(x, y, c)
	_save(im, "roof")


## A clump of leaves on nothing, for the crowns of trees.
func _leaves() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.08, 0.16, 0.07, 0.0))
	for i in 760:
		var r := sqrt(rng.randf()) * 0.44
		var a := rng.randf() * TAU
		var at := Vector2(0.5 + cos(a) * r, 0.5 + sin(a) * r * 0.85) * N
		var light := clampf(0.75 - at.y / N + rng.randf_range(-0.2, 0.3) + float(i) / 760.0 * 0.3, 0.0, 1.0)
		var c := Color(0.06, 0.13, 0.06).lerp(Color(0.34, 0.52, 0.22), light)
		var dir := Vector2.from_angle(rng.randf_range(0.2, PI - 0.2))
		var long := rng.randf_range(8, 15)
		for s2 in ceili(long * 2.0):
			var s := s2 * 0.5
			var t := s / long
			var w := 3.6 * sin(PI * t)
			var p := at + dir * s
			for o2 in range(-8, 9):
				var o := o2 * 0.5
				if absf(o) <= w:
					var q := (p + dir.orthogonal() * o).round()
					if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N:
						im.set_pixel(int(q.x), int(q.y), Color(c.lightened(0.12) if o > 0 else c, 1.0))
	_save(im, "leaves")


## Torn clouds all the way round the sky (added on top of the sky's own colours).
func _clouds() -> void:
	var w := 1024
	var h := 512
	var im := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var u := float(x) / w
			var v := float(y) / h
			var bend := _fbm(u, v, 6, 6, 71) - 0.5
			var k := _fbm(u + bend * 0.12, v + bend * 0.1, 7, 9, 70, 5)
			var c := pow(smoothstep(0.42, 0.78, k), 1.3)
			c *= smoothstep(0.0, 0.12, v) * (1.0 - smoothstep(0.44, 0.52, v))
			im.set_pixel(x, y, Color(c, c, c))
	_save(im, "clouds")


## A pale moon with clouds of light on it, on nothing.
func _moon() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := (Vector2(x + 0.5, y + 0.5) / N - Vector2(0.5, 0.5)) * 2.1
			var r := p.length()
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u + (_noise(u, v, 5, 5, 81) - 0.5) * 0.2, v, 4, 4, 80, 5)
			var c := Color(0.2, 0.24, 0.62).lerp(Color(0.95, 0.96, 1.0), smoothstep(0.35, 0.66, k))
			c = c.lerp(Color(0.5, 0.56, 1.0), smoothstep(0.75, 1.0, r) * 0.5)
			im.set_pixel(x, y, Color(c, 1.0 - smoothstep(0.97, 1.0, r)))
	_save(im, "moon")


# --- Smalltowne: bright, so each wall and roof can be tinted its own colour ---

func _plaster() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 4, 4, 90, 5)
			var c := Color(0.78, 0.73, 0.65).lerp(Color(1.0, 0.97, 0.9), smoothstep(0.2, 0.7, k))
			c = c.lerp(Color(0.5, 0.44, 0.36), smoothstep(0.6, 0.85, _fbm(u, v, 3, 6, 91)) * 0.35)
			im.set_pixel(x, y, c)
	for i in 260:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf_range(-0.5, 0.5)), rng.randf_range(10, 30), rng.randf_range(1.0, 2.5),
			Color(1.0, 0.98, 0.93) if rng.randf() < 0.6 else Color(0.74, 0.68, 0.58), 0.16)
	_save(im, "plaster")


func _planks() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var count := 6
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var board := floori(u * count)
			var fu := u * count - board
			var id := _hash(board, 0, 92)
			var grain := _fbm(u, fposmod(v + id, 1.0), 48, 3, 93, 3)
			var k := 0.35 + id * 0.3 + (grain - 0.5) * 1.1
			var c := Color(0.5, 0.42, 0.34).lerp(Color(1.0, 0.92, 0.8), clampf(k, 0.0, 1.0))
			c = c.lerp(Color(0.16, 0.11, 0.08), 1.0 - smoothstep(0.02, 0.09, minf(fu, 1.0 - fu)))
			im.set_pixel(x, y, c)
	for i in 160:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2(rng.randf_range(-0.04, 0.04), 1.0), rng.randf_range(16, 60), rng.randf_range(0.5, 1.1),
			Color(0.35, 0.27, 0.2) if rng.randf() < 0.6 else Color(1.0, 0.95, 0.85), 0.4)
	_save(im, "planks")


func _shingles() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var rows := 6
	var cols := 8
	for y in N:
		for x in N:
			var wob := (_noise(float(x) / N, float(y) / N, 8, 6, 95) - 0.5) * 0.22
			var v := fposmod(float(y) / N * rows + wob, rows)
			var row := floori(v)
			var u := float(x) / N * cols + 0.5 * (row % 2)
			var col := posmod(floori(u), cols)
			var fu := fposmod(u, 1.0)
			var fv := v - row
			var id := _hash(col, row, 96)
			var grain := _fbm(float(x) / N, float(y) / N, 40, 4, 97, 3)
			var k := 0.2 + id * 0.4 + fv * 0.5 + (grain - 0.5) * 0.7
			var c := Color(0.45, 0.4, 0.38).lerp(Color(1.0, 0.93, 0.88), clampf(k, 0.0, 1.0))
			c = c.lerp(Color(0.14, 0.1, 0.1), 1.0 - smoothstep(0.02, 0.1, minf(fu, 1.0 - fu)))
			c = c.lerp(Color(0.1, 0.07, 0.08), (1.0 - smoothstep(0.0, 0.24, fv)) * 0.9)
			im.set_pixel(x, y, c)
	_save(im, "shingles")


func _dirt() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 6, 6, 100, 5)
			im.set_pixel(x, y, Color(0.22, 0.14, 0.08).lerp(Color(0.56, 0.4, 0.25), smoothstep(0.25, 0.72, k)))
	for i in 900:
		var light := rng.randf()
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf_range(-0.35, 0.35)), rng.randf_range(3, 14), rng.randf_range(0.6, 1.8),
			Color(0.2, 0.12, 0.07).lerp(Color(0.7, 0.53, 0.35), light), 0.35)
	_save(im, "dirt")


## Leaves from edge to edge, for hedges and ivy.
func _hedge() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	im.fill(Color(0.14, 0.2, 0.12))
	for i in 2600:
		var light := clampf(float(i) / 2600.0 * 0.8 + rng.randf_range(-0.25, 0.25), 0.0, 1.0)
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(4, 9), rng.randf_range(1.2, 2.6),
			Color(0.18, 0.26, 0.14).lerp(Color(0.72, 0.9, 0.5), light), 0.85)
	_save(im, "hedge")


## Cut-out pictures on nothing: a tuft of grass, and a little bunch of flowers (tinted per bunch).
func _tuft(file: String, blooms: int) -> void:
	var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.2, 0.3, 0.12, 0.0))
	for i in 46:
		var x := rng.randf_range(30, 98)
		var lean := (x - 64) / 64.0 * 0.8 + rng.randf_range(-0.25, 0.25)
		var tall := rng.randf_range(45, 112) * (1.0 - absf(x - 64) / 90.0) * (0.6 if blooms > 0 else 1.0)
		var c := Color(0.12, 0.22, 0.08).lerp(Color(0.5, 0.7, 0.3), rng.randf())
		for s in int(tall * 2.0):
			var t := s / (tall * 2.0)
			var w := 3.2 * (1.0 - t) + 0.6
			for o in range(-4, 5):
				if absf(o) <= w:
					_dot(im, x + lean * t * t * tall + o, 127 - t * tall, c.darkened(0.45 * (1.0 - t)))
	for b in blooms:
		var at := Vector2(16.0 + 96.0 * (b + 0.5) / blooms, rng.randf_range(18, 46) if b % 2 == 0 else rng.randf_range(52, 84))
		for y in range(int(at.y), 127):  # its stem
			_dot(im, lerpf(at.x, 64.0, (y - at.y) / (127.0 - at.y) * 0.6), y, Color(0.22, 0.36, 0.13))
		for p in 5:
			var d := Vector2.from_angle(TAU * p / 5.0 + b) * 5.5
			for oy in range(-5, 6):
				for ox in range(-5, 6):
					if Vector2(ox, oy).length() <= 4.6:
						_dot(im, at.x + d.x + ox, at.y + d.y + oy, Color(1, 1, 1).darkened(0.22 * (Vector2(ox, oy).length() / 4.6)))
		for oy in range(-2, 3):
			for ox in range(-2, 3):
				_dot(im, at.x + ox, at.y + oy, Color(1.0, 0.75, 0.2))
	_save(im, file)


func _dot(im: Image, x: float, y: float, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(int(x), int(y), c)


func _stars() -> void:
	var im := Image.create(2048, 1024, false, Image.FORMAT_RGBA8)
	im.fill(Color(1, 1, 1, 0))
	for i in 1500:
		var x := rng.randi_range(1, 2046)
		var y := int(acos(rng.randf_range(0.0, 1.0)) / PI * 1023.0)
		var c := Color(1, 1, 1).lerp(Color(0.65, 0.75, 1.0), rng.randf())
		c.a = pow(rng.randf(), 2.5) * 0.9 + 0.1
		im.set_pixel(x, y, c)
		if rng.randf() < 0.12:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				im.set_pixel(x + d.x, clampi(y + d.y, 0, 1023), Color(c, c.a * 0.5))
	_save(im, "stars")


# --- The Black Forest (from the pictures of 2026-12-16) ---

## Warm bark in long cords, with deep dark cracks between them.
func _redwood() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var bend := (_noise(u, v, 3, 3, 201) - 0.5) * 0.16 + (_noise(u, v, 8, 6, 202) - 0.5) * 0.05
			var cord := absf(sin(PI * (u + bend) * 9.0))
			var fine := _fbm(u + bend, v, 34, 4, 203)
			var k := clampf(pow(cord, 0.7) * 0.75 + (fine - 0.5) * 0.9 + 0.08, 0.0, 1.0)
			var c := Color(0.07, 0.045, 0.035).lerp(Color(0.36, 0.23, 0.15), smoothstep(0.1, 0.7, k))
			c = c.lerp(Color(0.56, 0.4, 0.27), smoothstep(0.7, 1.0, k) * 0.8)
			im.set_pixel(x, y, c)
	for i in 420:
		var dark := rng.randf() < 0.55
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2(rng.randf_range(-0.12, 0.12), 1.0).normalized(), rng.randf_range(16, 60), rng.randf_range(0.5, 1.4),
			Color(0.06, 0.035, 0.03) if dark else Color(0.6, 0.44, 0.3), 0.5 if dark else 0.35)
	_save(im, "redwood")


## Forest floor: deep moss with sunny yellow-green patches.
func _moss() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			im.set_pixel(x, y, Color(0.05, 0.1, 0.04).lerp(Color(0.13, 0.23, 0.07), _fbm(float(x) / N, float(y) / N, 5, 5, 210)))
	for i in 5600:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		var patch := _fbm(at.x / N, at.y / N, 4, 4, 211)
		var light := clampf(i / 5600.0 * 0.55 + (patch - 0.5) * 1.5 + rng.randf_range(-0.12, 0.12), 0.0, 1.0)
		var c := Color(0.07, 0.14, 0.05).lerp(Color(0.27, 0.42, 0.13), light)
		if light > 0.72:
			c = c.lerp(Color(0.52, 0.58, 0.2), (light - 0.72) * 1.8)
		_stroke(im, at, Vector2.from_angle(rng.randf() * TAU), rng.randf_range(2, 7), rng.randf_range(0.8, 1.9), c, 0.7)
	_save(im, "moss")


## The trodden path: tan earth, worn into little plates, with old leaves in it.
func _forest_path() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var cells := 13
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var p := Vector2(u, v) * cells + Vector2(_noise(u, v, 16, 16, 220) - 0.5, _noise(u, v, 16, 16, 221) - 0.5) * 0.9
			var near := 9.0
			var second := 9.0
			var id := 0.0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var gx := floori(p.x) + ox
					var gy := floori(p.y) + oy
					var hx := posmod(gx, cells)
					var hy := posmod(gy, cells)
					var d := p.distance_to(Vector2(gx + _hash(hx, hy, 222), gy + _hash(hx, hy, 223)))
					if d < near:
						second = near
						near = d
						id = _hash(hx, hy, 224)
					else:
						second = minf(second, d)
			var big := _fbm(u, v, 4, 4, 225)
			var k := clampf(0.2 + id * 0.3 + big * 0.55 + (_fbm(u, v, 28, 28, 226) - 0.5) * 0.5, 0.0, 1.0)
			var c := Color(0.24, 0.17, 0.09).lerp(Color(0.6, 0.48, 0.28), k)
			c = c.lerp(Color(0.17, 0.12, 0.06), (1.0 - smoothstep(0.02, 0.16, second - near)) * 0.6)
			im.set_pixel(x, y, c)
	for i in 420:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(3, 7), rng.randf_range(0.7, 1.6),
			Color(0.3, 0.2, 0.1).lerp(Color(0.76, 0.62, 0.38), rng.randf()), 0.45)
	_save(im, "forest_path")


## A layer of leaves seen flat: dark inside, pale blue-green where the light falls.
func _canopy() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.06, 0.12, 0.08, 0.0))
	for i in 1150:
		var r := sqrt(rng.randf()) * 0.46
		var a := rng.randf() * TAU
		# Ragged clusters, not a ball.
		r *= 0.72 + 0.28 * _noise(a / TAU, 0.5, 11, 2, 230)
		var at := Vector2(0.5 + cos(a) * r, 0.5 + sin(a) * r) * N
		var clump := _fbm(at.x / N, at.y / N, 5, 5, 231)
		var light := clampf(i / 1150.0 * 0.6 + (clump - 0.5) * 1.6 + rng.randf_range(-0.15, 0.15), 0.0, 1.0)
		var c := Color(0.05, 0.12, 0.07).lerp(Color(0.27, 0.45, 0.25), light)
		if light > 0.7:
			c = c.lerp(Color(0.66, 0.78, 0.6), (light - 0.7) * 2.2)
		var dir := Vector2.from_angle(a + rng.randf_range(-0.9, 0.9))
		var long := rng.randf_range(8, 14)
		for s2 in ceili(long * 2.0):
			var t := s2 * 0.5 / long
			var w := 3.4 * sin(PI * t)
			for o2 in range(-8, 9):
				if absf(o2 * 0.5) <= w:
					var q := (at + dir * s2 * 0.5 + dir.orthogonal() * o2 * 0.5).round()
					if q.x >= 0 and q.y >= 0 and q.x < N and q.y < N:
						im.set_pixel(int(q.x), int(q.y), Color(c.darkened(0.15) if o2 > 0 else c, 1.0))
	_save(im, "canopy")


## One fern frond, its foot at the bottom.
func _fern() -> void:
	var w := 128
	var h := 256
	var im := Image.create(w, h, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.16, 0.3, 0.1, 0.0))
	for i in range(0, 19):
		var t := (i + 1.0) / 20.0  # 0 foot, 1 tip
		var y := h - 10.0 - t * (h - 20.0)
		var long := 54.0 * sin(PI * pow(t, 0.62)) + 3.0
		for side: float in [-1.0, 1.0]:
			var light := clampf(0.35 + 0.4 * t + rng.randf_range(-0.12, 0.22) + (0.12 if side > 0.0 else 0.0), 0.0, 1.0)
			var c := Color(0.1, 0.24, 0.08).lerp(Color(0.6, 0.78, 0.32), light)
			for s in int(long * 2.0):
				var k := s / (long * 2.0)
				var thick := 4.1 * sin(PI * (k * 0.86 + 0.14)) * (0.55 + 0.45 * sin(PI * t))
				for o in range(-5, 6):
					if absf(o) <= thick:
						_dot(im, w * 0.5 + side * k * long, y - k * long * 0.42 + o, c.darkened(0.3) if o > 1 else c.lightened(0.1 * k))
	for y in range(8, h):
		for o in range(-1, 2):
			_dot(im, w * 0.5 + o, y, Color(0.5, 0.6, 0.26))
	_save(im, "fern")


## Still water: deep blue with pale sky dragged across it.
func _pond() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var warp := (_fbm(u, v, 3, 3, 240) - 0.5) * 0.5
			var k := _fbm(u + warp, v + warp * 0.6, 3, 5, 241)
			var c := Color(0.05, 0.11, 0.27).lerp(Color(0.16, 0.32, 0.52), smoothstep(0.3, 0.62, k))
			im.set_pixel(x, y, c.lerp(Color(0.5, 0.66, 0.78), smoothstep(0.62, 0.82, k) * 0.7))
	for i in 170:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		var k := _fbm(at.x / N, at.y / N, 4, 4, 242)
		_stroke(im, at, Vector2(1.0, rng.randf_range(-0.3, 0.3)).normalized(), rng.randf_range(12, 42), rng.randf_range(0.8, 2.6),
			Color(0.62, 0.77, 0.86) if k > 0.5 else Color(0.06, 0.13, 0.32), 0.15)
	_save(im, "pond")


## The sawn top of a stump: wobbly rings.
func _rings() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var p := (Vector2(x, y) / N - Vector2(0.5, 0.5)) * 2.0
			var a := p.angle() / TAU + 0.5
			var r := p.length() + (_noise(a, 0.3, 7, 2, 250) - 0.5) * 0.16 + (_noise(a, 0.7, 19, 2, 251) - 0.5) * 0.04
			var ring := 0.5 + 0.5 * sin(r * 80.0 + _noise(a, r * 0.5, 5, 6, 252) * 4.0)
			var c := Color(0.3, 0.19, 0.09).lerp(Color(0.8, 0.64, 0.38), clampf(ring * 0.75 + (_fbm(float(x) / N, float(y) / N, 22, 22, 253) - 0.3) * 0.5, 0.0, 1.0))
			var split := absf(wrapf(a - 0.31, -0.5, 0.5)) * r * 2.4
			c = c.lerp(Color(0.16, 0.09, 0.04), (1.0 - smoothstep(0.0, 0.012, split)) * smoothstep(0.15, 0.4, r))
			im.set_pixel(x, y, c.lerp(Color(0.2, 0.12, 0.06), smoothstep(0.86, 0.98, r)))
	_save(im, "rings")


## Boulders: warm grey, with pale worn edges dragged over them and a little moss.
func _boulder() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := clampf(_fbm(u, v, 3, 3, 260, 5) * 1.5 - 0.3, 0.0, 1.0)
			im.set_pixel(x, y, Color(0.19, 0.19, 0.17).lerp(Color(0.52, 0.52, 0.46), k))
	for i in 700:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		var k := _fbm(at.x / N, at.y / N, 3, 3, 260)
		var pale := k + rng.randf_range(-0.12, 0.12) > 0.5
		_stroke(im, at, Vector2.from_angle(rng.randf_range(0.5, 1.2)), rng.randf_range(18, 60), rng.randf_range(2.0, 6.0), Color(0.68, 0.67, 0.58) if pale else Color(0.15, 0.15, 0.14), 0.1)
	for i in 260:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		if _fbm(at.x / N, at.y / N, 4, 4, 262) > 0.58:
			_stroke(im, at, Vector2.from_angle(rng.randf() * TAU), rng.randf_range(2, 7), rng.randf_range(1, 2.4), Color(0.3, 0.38, 0.17), 0.5)
	_save(im, "boulder")


## Warm brown bricks with pale joints.
func _brick() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var row := y / 32
			var px := posmod(x + (32 if row % 2 else 0), N)
			var brick := px / 64
			var dx := minf(px % 64, 63 - px % 64)
			var dy := minf(y % 32, 31 - y % 32)
			var grain := _fbm(float(x) / N, float(y) / N, 16, 16, 71, 3) - 0.5
			var c := Color(0.62, 0.36, 0.2).lerp(Color(0.8, 0.52, 0.29), _hash(brick, row, 72))
			c = c.lightened(0.16) if dy < 5.0 and y % 32 < 16 else (c.darkened(0.2) if dy < 5.0 or dx < 4.0 else c)
			c = c.lerp(Color(0.3, 0.17, 0.1) if grain < 0.0 else Color(1.0, 0.8, 0.55), absf(grain) * 0.6)
			if dx < 1.5 or dy < 1.5:
				c = Color(0.42, 0.27, 0.18)
			im.set_pixel(x, y, c)
	_save(im, "brick")


## Cream and red floor tiles.
func _checker() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var c := Color(0.98, 0.93, 0.8) if (x / 64 + y / 64) % 2 == 0 else Color(0.82, 0.16, 0.12)
			c = c.darkened(clampf(0.06 + (_fbm(float(x) / N, float(y) / N, 6, 6, 81) - 0.5) * 0.35, 0.0, 1.0))
			if mini(x % 64, 63 - x % 64) < 1 or mini(y % 64, 63 - y % 64) < 1:
				c = c.darkened(0.25)
			im.set_pixel(x, y, c)
	_save(im, "checker")


## Small white wall tiles, some a little darker.
func _tiles() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var c := Color(0.9, 0.92, 0.93).darkened(_hash(x / 32, y / 16, 91) * 0.14)
			if y % 16 < 3:
				c = c.lightened(0.3)
			c = c.darkened(clampf((_fbm(float(x) / N, float(y) / N, 5, 5, 92) - 0.45) * 0.4, 0.0, 1.0))
			if x % 32 < 2 or y % 16 == 15:
				c = Color(0.42, 0.44, 0.47)
			im.set_pixel(x, y, c)
	_save(im, "tiles")


## Fallen leaves that cover everything. Alpha: which leaves stay when they lie thinner (fallen_leaves.gdshader).
func _fallen_leaves() -> void:
	rng.seed = 33
	var n := 512
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.2, 0.1, 0.04, 1.0))
	var colors := [Color("c9711c"), Color("e0982a"), Color("a8481a"), Color("8a5a22"), Color("d8b23a"), Color("6e3a16")]
	for i in 1500:
		var at := Vector2(rng.randf(), rng.randf()) * n
		var dir := Vector2.from_angle(rng.randf() * TAU)
		var long := rng.randf_range(22.0, 38.0)
		var c: Color = colors[rng.randi_range(0, 5)].darkened(rng.randf_range(0.0, 0.4) * (1.0 - i / 1500.0))
		var keep := snappedf(rng.randf_range(0.04, 0.94), 0.02)
		for s in range(-2, int(long) + 1):
			var t := clampf(s / long, 0.0, 1.0)
			var w := long * 0.3 * pow(sin(PI * pow(t, 0.8)), 0.8) if s > 0 and s < long else 0.0
			for o in range(-12, 13):
				if absf(o) <= maxf(w, 0.6):
					var q := at + dir * s + dir.orthogonal() * o
					var shade := c.darkened(0.3) if absf(o) < 0.6 else (c.lightened(0.14) if o > 0 else c)
					if absf(o) > w - 1.4 and s >= 0:
						shade = shade.darkened(0.25)
					im.set_pixel(posmod(roundi(q.x), n), posmod(roundi(q.y), n), Color(shade, keep))
	_save(im, "fallen_leaves")


# --- The Orc Camps (GDD §33.1) ---

## Dark ash and earth with small stones in it.
func _ash() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 4, 4, 330, 5)
			var c := Color(0.15, 0.14, 0.13).lerp(Color(0.43, 0.41, 0.38), smoothstep(0.25, 0.75, k))
			im.set_pixel(x, y, c.lerp(Color(0.3, 0.23, 0.16), smoothstep(0.5, 0.75, _fbm(u, v, 3, 3, 331)) * 0.6))
	for i in 900:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(2, 9), rng.randf_range(0.6, 2.2),
			Color(0.1, 0.095, 0.09).lerp(Color(0.56, 0.54, 0.5), rng.randf()), 0.35)
	_save(im, "ash")


## Dry mud, cracked into plates.
func _cracked() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	var cells := 5
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var p := Vector2(u, v) * cells + Vector2(_noise(u, v, 18, 18, 340) - 0.5, _noise(u, v, 18, 18, 341) - 0.5) * 0.35
			var near := 9.0
			var second := 9.0
			var id := 0.0
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					var gx := floori(p.x) + ox
					var gy := floori(p.y) + oy
					var hx := posmod(gx, cells)
					var hy := posmod(gy, cells)
					var d := p.distance_to(Vector2(gx + _hash(hx, hy, 342), gy + _hash(hx, hy, 343)))
					if d < near:
						second = near
						near = d
						id = _hash(hx, hy, 344)
					else:
						second = minf(second, d)
			var k := clampf(_fbm(u, v, 8, 8, 345, 5) + (id - 0.5) * 0.3, 0.0, 1.0)
			var c := Color(0.2, 0.19, 0.17).lerp(Color(0.56, 0.53, 0.48), k)
			var gap := second - near
			c = c.lerp(Color(0.62, 0.6, 0.55), (1.0 - smoothstep(0.1, 0.2, gap)) * 0.25)  # the plates curl up at their edges
			c = c.lerp(Color(0.06, 0.055, 0.05), 1.0 - smoothstep(0.02, 0.08, gap))
			im.set_pixel(x, y, c)
	for i in 300:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf() * TAU), rng.randf_range(3, 12), rng.randf_range(0.5, 1.2), Color(0.16, 0.15, 0.13), 0.35)
	_save(im, "cracked")


## Wet, trampled mud: lumps with a shine, and puddly dark spots.
func _mud() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 7, 7, 350, 4)
			var lit := (k - _fbm(u - 2.0 / N, v - 3.0 / N, 7, 7, 350, 4)) * 6.0
			var c := Color(0.15, 0.1, 0.065).lerp(Color(0.43, 0.32, 0.22), clampf(smoothstep(0.25, 0.75, k) + lit * 0.5, 0.0, 1.0))
			im.set_pixel(x, y, c.lerp(Color(0.2, 0.18, 0.15), 1.0 - smoothstep(0.3, 0.4, k)))
	for i in 260:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(rng.randf_range(-0.5, 0.5)), rng.randf_range(4, 16), rng.randf_range(0.8, 2.6),
			Color(0.1, 0.07, 0.045) if rng.randf() < 0.6 else Color(0.52, 0.42, 0.31), 0.4)
	_save(im, "mud")


## Dark grey rock, worn in bands that run up and down.
func _cliff() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 9, 4, 360, 5) * 0.6 + _fbm(u, v, 3, 3, 361, 4) * 0.5
			im.set_pixel(x, y, Color(0.13, 0.135, 0.14).lerp(Color(0.5, 0.5, 0.49), smoothstep(0.25, 0.85, k)))
	for i in 620:
		var at := Vector2(rng.randf() * N, rng.randf() * N)
		_stroke(im, at, Vector2.from_angle(PI * 0.5 + rng.randf_range(-0.5, 0.5)), rng.randf_range(10, 44), rng.randf_range(0.8, 3.2),
			Color(0.09, 0.09, 0.1) if rng.randf() < 0.55 else Color(0.64, 0.64, 0.61), 0.22)
	_save(im, "cliff")


## Old grey wood without bark, split along its length.
func _dead_wood() -> void:
	var im := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := float(x) / N
			var v := float(y) / N
			var k := _fbm(u, v, 22, 3, 370, 4)
			im.set_pixel(x, y, Color(0.2, 0.16, 0.125).lerp(Color(0.6, 0.53, 0.44), smoothstep(0.25, 0.78, k)))
	for i in 420:
		_stroke(im, Vector2(rng.randf() * N, rng.randf() * N), Vector2.from_angle(PI * 0.5 + rng.randf_range(-0.07, 0.07)), rng.randf_range(20, 90), rng.randf_range(0.5, 1.6),
			Color(0.08, 0.06, 0.05) if rng.randf() < 0.6 else Color(0.7, 0.64, 0.55), 0.4)
	_save(im, "dead_wood")


## A clump of stiff reeds, grey-green, bent every way.
func _reeds() -> void:
	var im := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	im.fill(Color(0.25, 0.25, 0.19, 0.0))
	for i in 30:
		var x := rng.randf_range(34, 94)
		var lean := (x - 64) / 64.0 * 0.5 + rng.randf_range(-0.35, 0.35)
		var tall := rng.randf_range(50, 124)
		var c := Color(0.15, 0.16, 0.11).lerp(Color(0.55, 0.55, 0.42), rng.randf())
		for s in int(tall * 2.0):
			var t := s / (tall * 2.0)
			var w := 1.9 * (1.0 - t) + 0.5
			for o in range(-3, 4):
				if absf(o) <= w:
					_dot(im, x + lean * t * t * tall + o, 127 - t * tall, c.darkened(0.5 * (1.0 - t)))
	_save(im, "reeds")
