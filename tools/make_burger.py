# Makes the burger (assets/models/burger/burger.glb) in Blender: few flat faces, big painted pixels.
#   blender --background --factory-startup --python tools/make_burger.py -- [preview.png]
# Every face gets its own piece of one picture, at the same pixel size, and each pixel's colour is
# worked out from where it lies on the burger. Change a colour or a ring below and run it again.
import bpy, math, os, sys
from mathutils import Vector

PX = 26.0        # pixels per unit (the burger is about 2 units wide)
RADIUS = 0.062   # metres per unit in the game
SIZE = 256       # the picture
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "models", "burger", "burger.glb")

def rgb(h): return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
def rnd(*a):
    h = 2166136261
    for v in a:
        h = ((h ^ (int(v) & 0xFFFF)) * 16777619) & 0xFFFFFFFF
        h ^= h >> 13
    return (h & 0xFFFF) / 65536
def pick(colors, r): return rgb(colors[min(int(r * len(colors)), len(colors) - 1)])
def dash(u, v, long, seed):  # short flat stripes, like brush strokes
    return rnd((u + rnd(v, seed) * 9) // long, v, seed)

BUN = ["d98b3e", "df9645", "df9645", "e6a352"]
def top_bun(u, v, p, f):
    if p.z < 0.49: return pick(["f3d08c", "f7dca0", "efc57c"], dash(u, v, 5, f))
    if p.z < 0.57 + 0.05 * rnd(u // 3, f): return pick(["e9b062", "eebb70"], dash(u, v, 4, f))
    if p.z > 0.70 and rnd(u // 2, v // 1, f, 5) > 0.955: return rgb("fbeabb")   # sesame
    return pick(BUN, dash(u, v, 6, f))
def bottom_bun(u, v, p, f):
    if p.z > -0.27: return pick(["f9e3ae", "f5d896"], dash(u, v, 5, f))
    if p.z < -0.47: return pick(["cf8038", "d98b3e"], dash(u, v, 6, f))
    return pick(["efc57c", "f3d08c", "eebb70"], dash(u, v, 6, f))
def patty(u, v, p, f):
    return pick(["3a1d16", "4b261b", "4b261b", "5d3222", "6e3d29"], rnd(u // 2, v // 2, f))
def cheese(u, v, p, f):
    return pick(["f6b73c", "f9c24c", "f9c24c", "fbcb5c"], dash(u, v, 7, f))
def tomato(u, v, p, f):
    return pick(["a81e1c", "c22a22", "c22a22", "d8463a"], dash(u, v, 4, f))
def lettuce(u, v, p, f):
    return pick(["2f6b25", "3f8530", "559c3a", "7cb84c", "a5cf68"], rnd(u // 2, v // 2, f) * 0.75 + 0.25 * min(1, max(0, (p.xy.length - 0.8) * 2)))

faces = []  # (corners, paint, both sides)
def ring(r, z, n, turn=0.0): return [Vector((math.cos(math.tau * (i + turn) / n) * r, math.sin(math.tau * (i + turn) / n) * r, z)) for i in range(n)]
def stack(rings, paint, bottom=True, top=True):
    for a, b in zip(rings, rings[1:]):
        for i in range(len(a)):
            j = (i + 1) % len(a)
            faces.append(([a[i], a[j], b[j], b[i]], paint, False))
    if bottom: faces.append((rings[0][::-1], paint, False))
    if top: faces.append((rings[-1], paint, False))

stack([ring(0.86, -0.56, 8, .5), ring(0.97, -0.44, 8, .5), ring(0.97, -0.20, 8, .5)], bottom_bun)
stack([ring(0.98, -0.20, 10, .2), ring(1.05, -0.06, 10, .2), ring(1.0, 0.13, 10, .2)], patty)
stack([ring(1.06, 0.165, 10, .1), ring(1.10, 0.205, 10, .1), ring(1.02, 0.25, 10, .1)], tomato)
# The cheese: a flat sheet with four corners hanging down over the patty.
flat = []
for k in range(4):
    m = math.tau * (k + 0.35) / 4
    side = [Vector((math.cos(m + s) * 1.12, math.sin(m + s) * 1.12, 0.15)) for s in (-0.55, 0.0, 0.55)]
    flat += side
    tip = Vector((math.cos(m) * 1.17, math.sin(m) * 1.17, -0.24 + 0.06 * (k % 2)))
    faces += [([side[0], tip, side[1]], cheese, True), ([side[1], tip, side[2]], cheese, True)]
faces.append((flat, cheese, True))
# The lettuce: a wavy leaf all round, sticking out under the bun.
N = 20
inner = ring(0.72, 0.37, N)
mid = [Vector((p.x, p.y, 0.35 + (0.05 if i % 2 else -0.04))) for i, p in enumerate(ring(1.0, 0, N))]
outer = []
for i in range(N):
    r = 1.16 + 0.08 * rnd(i, 3) + (0.03 if i % 2 else -0.03)
    a = math.tau * i / N
    outer.append(Vector((math.cos(a) * r, math.sin(a) * r, 0.27 + (0.17 if i % 2 else 0.0) - 0.05 * rnd(i, 8))))
for a, b in ((inner, mid), (mid, outer)):
    for i in range(N):
        j = (i + 1) % N
        faces.append(([a[i], b[i], b[j]], lettuce, True)); faces.append(([a[i], b[j], a[j]], lettuce, True))
stack([ring(0.93, 0.40, 8, .5), ring(1.06, 0.50, 8, .5), ring(1.03, 0.68, 8, .5), ring(0.82, 0.92, 8, .5), ring(0.42, 1.07, 8, .5)], top_bun)

# Lay every face flat on the picture and paint it.
verts, polys, uvs, rects = [], [], [], []
for n, (c, paint, both) in enumerate(faces):
    normal = (c[1] - c[0]).cross(c[2] - c[0]).normalized()
    up = Vector((0, 0, 1)) - normal * normal.z
    up = up.normalized() if up.length > 0.05 else Vector((0, 1, 0))
    right = up.cross(normal).normalized()
    flat2 = [(p.dot(right) * PX, p.dot(up) * PX) for p in c]
    x0, y0 = math.floor(min(q[0] for q in flat2)) - 1, math.floor(min(q[1] for q in flat2)) - 1
    w, h = math.ceil(max(q[0] for q in flat2)) + 1 - x0, math.ceil(max(q[1] for q in flat2)) + 1 - y0
    base = c[0] - right * c[0].dot(right) - up * c[0].dot(up)
    rects.append((h, w, n, flat2, x0, y0, right, up, base))
pixels = [0.5, 0.3, 0.1, 1.0] * (SIZE * SIZE)
place, x, y, row = {}, 0, 0, 0
for h, w, n, flat2, x0, y0, right, up, base in sorted(rects, reverse=True, key=lambda r: (r[0], r[1], r[2])):
    if x + w > SIZE: x, y, row = 0, y + row, 0
    row = max(row, h)
    assert y + h <= SIZE, "the picture is too small"
    for i in range(w):
        for j in range(h):
            p = base + right * ((x0 + i + 0.5) / PX) + up * ((y0 + j + 0.5) / PX)
            k = ((y + j) * SIZE + x + i) * 4
            pixels[k:k + 3] = faces[n][1](x0 + i + 500, y0 + j + 500, p, n)
    place[n] = [((x - x0 + q[0]) / SIZE, (y - y0 + q[1]) / SIZE) for q in flat2]
    x += w
print("BURGER picture filled to row", y + row, "of", SIZE)
for n, (c, paint, both) in enumerate(faces):
    for back in ([False, True] if both else [False]):
        i = len(verts)
        verts += [p * RADIUS for p in c]
        order = list(range(len(c)))
        if back: order.reverse()
        polys.append([i + k for k in order]); uvs += [place[n][k] for k in order]

bpy.ops.wm.read_factory_settings(use_empty=True)
mesh = bpy.data.meshes.new("Burger"); mesh.from_pydata(verts, [], polys)
layer = mesh.uv_layers.new(name="UV")
for i, q in enumerate(uvs): layer.data[i].uv = q
img = bpy.data.images.new("burger", SIZE, SIZE); img.pixels = pixels; img.pack()
mat = bpy.data.materials.new("Burger"); mat.use_nodes = True
nodes = mat.node_tree.nodes; tex = nodes.new("ShaderNodeTexImage"); tex.image = img; tex.interpolation = "Closest"
bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED"); bsdf.inputs["Roughness"].default_value = 1.0
mat.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"]); mat.use_backface_culling = True
mesh.materials.append(mat)
ob = bpy.data.objects.new("Burger", mesh); bpy.context.collection.objects.link(ob)
bpy.ops.export_scene.gltf(filepath=os.path.abspath(OUT), export_format="GLB")
print("BURGER", len(polys), "faces")

if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    s = bpy.context.scene
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam")); s.collection.objects.link(cam); s.camera = cam
    cam.location = (0.16, -0.36, 0.2); cam.rotation_euler = (Vector((0, 0, 0.012)) - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 85
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN")); s.collection.objects.link(sun); sun.data.energy = 2.2; sun.rotation_euler = (0.7, 0.3, 0.3)
    world = bpy.data.worlds.new("W"); s.world = world; world.use_nodes = True
    world.node_tree.nodes["Background"].inputs[0].default_value = (1.0, 0.9, 0.7, 1); world.node_tree.nodes["Background"].inputs[1].default_value = 0.75
    s.view_settings.view_transform = "Standard"
    s.render.resolution_x = s.render.resolution_y = 800
    s.render.filepath = sys.argv[sys.argv.index("--") + 1]
    bpy.ops.render.render(write_still=True)
