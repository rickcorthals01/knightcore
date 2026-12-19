class_name Loot
extends Interactable
## What a beaten enemy has on it (GDD §47). It lies on the body: look at it and press E, and LootUI shows
## what's there. What you leave stays, until the body goes. With too many bodies around, or if one falls
## somewhere you can't reach, it turns into a small sack.

signal changed

## Only the E key sees it: nothing bumps into it and no attack hits it.
const LAYER := 1 << 9
## Seconds a body with something on it stays, and after you emptied it.
const STAYS := 120.0
const EMPTY_STAYS := 4.0
const MOST_BODIES := 15
## A body that ends up this far below where it fell is out of reach.
const FELL := 2.5

static var _bodies: Array[Loot] = []
static var _star: ImageTexture

var title := ""
var silver := 0
## [item id, how many].
var things: Array[Array] = []
var left := STAYS
## The window is open: the body waits.
var is_open := false

var _npc: NPC
var _fell_at := Vector3.ZERO
var _glint: MeshInstance3D
var _time := 0.0


## An enemy went down: what it has, lying on it. Null if it has nothing.
static func leave(npc: NPC) -> Loot:
	var list := list_of(npc)
	if list == null:
		return null
	var got := roll(list)
	if got.silver == 0 and (got.things as Array).is_empty():
		return null
	var l := Loot.new()
	l.name = "Loot"
	l.title = npc.display_name
	l.silver = got.silver
	l.things.assign(got.things)
	l._npc = npc
	npc.add_child(l)
	_bodies = _bodies.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())
	_bodies.append(l)
	if _bodies.size() > MOST_BODIES:
		for b: Loot in _bodies.duplicate():
			if not b.is_open:
				_bodies.erase(b)
				b.to_sack.call_deferred()  # (not while the physics is busy)
				break
	return l


## A story enemy by its own id, an animal by its kind.
static func list_of(npc: NPC) -> LootData:
	var list := Database.get_loot(npc.npc_id)
	return list if list else Database.get_loot(npc.creature)


## Decided once, when it dies: {"silver": n, "things": [[id, how many], ...]}.
static func roll(list: LootData) -> Dictionary:
	var out: Array[Array] = []
	for id: String in list.always:
		out.append([id, int(list.always[id])])
	for id: String in list.maybe:
		if randf() < float(list.maybe[id]):
			out.append([id, 1])
	return {"silver": randi_range(list.silver_min, list.silver_max), "things": out}


func _ready() -> void:
	collision_layer = LAYER
	collision_mask = 0
	top_level = true
	reach = 3.0
	prompt = "Loot " + title
	var col := CollisionShape3D.new()
	var ball := SphereShape3D.new()
	ball.radius = 0.75 * maxf(1.0, _size())
	col.shape = ball
	add_child(col)
	_glint = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.34
	_glint.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.albedo_texture = _star_picture()
	_glint.material_override = mat
	_glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glint.visibility_range_end = 30.0
	_glint.position.y = 0.45 * _size()
	add_child(_glint)
	_fell_at = _npc.global_position if _npc else global_position
	_follow()


func _size() -> float:
	if _npc == null:
		return 1.0
	return float(_npc._form_node.scale.x) if _npc.creature != "" and is_instance_valid(_npc._form_node) else _npc.size


func _physics_process(delta: float) -> void:
	_time += delta
	# A short twinkle every second and a half.
	var t := fposmod(_time, 1.5)
	_glint.scale = Vector3.ONE * maxf(0.01, sin(clampf(t / 0.6, 0.0, 1.0) * PI))
	if _npc:
		_follow()
		if _fell_at.y - global_position.y > FELL:
			to_sack()
	if not is_open:
		left -= delta
	if left <= 0.0:
		_go()


## Stays on the body while it tumbles.
func _follow() -> void:
	var lies := _npc.global_position + Vector3.UP * 0.4
	if is_instance_valid(_npc._ragdoll):
		lies = Mannequin.ragdoll_position(_npc._ragdoll)
	global_position = lies


func _go() -> void:
	if _npc:
		_npc.body_goes()
	else:
		queue_free()


func is_empty() -> bool:
	return silver == 0 and things.is_empty()


func can_interact(_player: Node) -> bool:
	return not is_empty() and not is_open


func interact(player: Node) -> void:
	LootUI.of(player).open(self)


## Puts line i in your bag.
func take(i: int) -> void:
	if i < 0 or i >= things.size():
		return
	var thing: Array = things.pop_at(i)
	Inventory.add(thing[0], thing[1])
	_taken()


func take_silver() -> void:
	if silver > 0:
		PlayerStats.earn(silver)
		silver = 0
		_taken()


func take_all() -> void:
	for thing: Array in things:
		Inventory.add(thing[0], thing[1])
	things.clear()
	if silver > 0:
		PlayerStats.earn(silver)
		silver = 0
	_taken()


func _taken() -> void:
	if is_empty():
		_glint.visible = false
		left = minf(left, EMPTY_STAYS)
	changed.emit()


## The body goes, what was on it stays in a little sack where it fell.
func to_sack() -> void:
	if _npc == null:
		return
	var npc := _npc
	_npc = null
	_bodies.erase(self)
	reparent(npc.get_parent())
	npc.body_goes()
	global_position = _fell_at + Vector3.UP * 0.2
	_glint.position.y = 0.45
	var cloth := StandardMaterial3D.new()
	cloth.albedo_color = Color(0.45, 0.34, 0.2)
	cloth.roughness = 1.0
	var rope := StandardMaterial3D.new()
	rope.albedo_color = Color(0.75, 0.62, 0.38)
	rope.roughness = 1.0
	_piece(0.2, 0.15, 0.24, -0.08, cloth)
	_piece(0.07, 0.2, 0.1, 0.09, cloth)
	_piece(0.08, 0.08, 0.04, 0.05, rope)
	_piece(0.13, 0.06, 0.08, 0.17, cloth)


func _piece(top: float, bottom: float, height: float, y: float, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	c.radial_segments = 7
	c.rings = 0
	m.mesh = c
	m.material_override = mat
	m.position.y = y
	add_child(m)


## A small gold star in big pixels.
static func _star_picture() -> ImageTexture:
	if _star == null:
		var img := Image.create_empty(15, 15, false, Image.FORMAT_RGBA8)
		for y in 15:
			for x in 15:
				var dx := absi(x - 7)
				var dy := absi(y - 7)
				var far := maxi(dx, dy)
				if mini(dx, dy) == 0 or (mini(dx, dy) == 1 and far <= 3):
					img.set_pixel(x, y, Color(1.0, 0.96, 0.78) if far < 4 else Color(1.0, 0.8, 0.3, 0.8))
		_star = ImageTexture.create_from_image(img)
	return _star
