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
