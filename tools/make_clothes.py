# Clothes you can see (GDD §44), first pieces: cut from each body. For both bodies.
#   blender -b --factory-startup -P tools/make_clothes.py
# Each is cut from the body itself, pushed out a little, and keeps the body's skin weights, so it bends
# exactly like the body. Saved with the skeleton to assets/characters/clothes/<item id>_<body>.glb.
# Rough for now (systems before polish): the real shapes come later.
import bpy, bmesh, os
from mathutils import Vector

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets", "characters", "clothes")
# Item id -> which piece it is.
ITEMS = {}  # (cut from the body: the first rough test; everything is built now)
# Gloves with their own low-poly shape and pixel texture (PS2 look; designs in clothes/originals/*_ps2_2.png).
GLOVES = {"knight_gauntlets": "gauntlet", "leather_gloves": "leather"}
# Built from rings measured around the body (a tube bends with the bones): designs *_reference_ps2.png.
TUBES = {"rag_chestpiece": "shirt", "broken_boots": "boots"}
# Hard pieces made elsewhere (Meshy), fitted over the head and put on the head bone:
# item id -> [file in clothes/originals, width x, depth y, height z over the head (times the head's size)].
FITTED = {"knight_helmet": ["knight_helmet_meshy.glb", 1.32, 1.22, 1.18]}
TEXTURE_SIZE = 128  # pixel look (GDD §30)
os.makedirs(OUT, exist_ok=True)
BODIES = {"male": "humblehero/humblehero.glb", "female": "female/female.glb"}
HEAD = ("Head", "HeadTop_End", "headfront", "Bone_0")


def region(name):  # the same rule as CharacterModel._region_for
    b = name.replace("mixamorig:", "")
    if b.startswith("Spine") or b.endswith("Shoulder") or b in ("LeftArm", "RightArm"): return "chest"
    if b.endswith("ForeArm"): return "forearm"
    if "Hand" in b: return "hands"
    if b == "Hips" or b.endswith("UpLeg") or b in ("LeftLeg", "RightLeg"): return "legs"
    if b.endswith(("Foot", "ToeBase", "Toe_End")): return "feet"
    if b.replace("mixamorig:", "").startswith(HEAD): return "head"
    return "skin"


def fit(body, item_id, arm, src):
    """A hard piece over the head: scaled to the head's size, all on the head bone, its own pixel texture."""
    file, sx, sy, sz = FITTED[item_id]
    names = {g.index: g.name for g in src.vertex_groups}
    head = [src.matrix_world @ v.co for v in src.data.vertices
            if v.groups and region(names[max(v.groups, key=lambda g: g.weight).group]) == "head"]
    lo = Vector((min(p.x for p in head), min(p.y for p in head), min(p.z for p in head)))
    hi = Vector((max(p.x for p in head), max(p.y for p in head), max(p.z for p in head)))
    size = hi - lo
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(OUT, "originals", file))
    ob = next(o for o in bpy.data.objects if o not in before and o.type == "MESH")
    for o in set(bpy.data.objects) - before:
        if o != ob: bpy.data.objects.remove(o)
    ob.parent = None
    bpy.context.view_layer.update()
    me = ob.data
    me.transform(ob.matrix_world)
    ob.matrix_world.identity()
    vs = [v.co for v in me.vertices]
    a = Vector((min(p.x for p in vs), min(p.y for p in vs), min(p.z for p in vs)))
    b = Vector((max(p.x for p in vs), max(p.y for p in vs), max(p.z for p in vs)))
    m = b - a
    want = Vector((size.x * sx, size.y * sy, size.z * sz))
    # Centred on the head across, its top a little over the head's top.
    centre = Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, hi.z + 0.02 - want.z / 2))
    for v in me.vertices:
        t = (v.co - a)
        v.co = centre + Vector(((t.x / m.x - 0.5) * want.x, (t.y / m.y - 0.5) * want.y, (t.z / m.z - 0.5) * want.z))
    ob.name = f"{body}_{item_id}"
    ob.vertex_groups.clear()
    ob.vertex_groups.new(name="mixamorig:Head").add(range(len(me.vertices)), 1.0, "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    ob.parent = arm
    for mat in me.materials:
        for n in (mat.node_tree.nodes if mat and mat.use_nodes else []):
            if n.type == "TEX_IMAGE" and n.image and max(n.image.size) > TEXTURE_SIZE:
                n.image.scale(TEXTURE_SIZE, TEXTURE_SIZE)
                n.interpolation = "Closest"
    return ob


def _noise(x, y, seed):
    h = (x * 374761393 + y * 668265263 + seed * 982451653) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return (h & 0xFFFF) / 65535.0


def paint(me, part_of_face, colors, name, size=64):
    """A small pixel texture in the body's UVs: each face painted its part's colour, with blotchy noise."""
    import numpy as np
    img = np.zeros((size, size, 4), np.float32)
    img[...] = (*colors["base"], 1.0)
    uv = me.uv_layers.active.data
    for poly in me.polygons:
        c = np.array(colors[part_of_face[poly.index]], np.float32)
        pts = [uv[li].uv for li in poly.loop_indices]
        for i in range(1, len(pts) - 1):
            tri = [pts[0], pts[i], pts[i + 1]]
            xs = [p.x * size for p in tri]; ys = [p.y * size for p in tri]
            for py in range(max(0, int(min(ys)) - 1), min(size, int(max(ys)) + 2)):
                for px in range(max(0, int(min(xs)) - 1), min(size, int(max(xs)) + 2)):
                    # inside the triangle (a pixel of slack so seams don't show)
                    x, y = px + 0.5, py + 0.5
                    d = (ys[1] - ys[2]) * (xs[0] - xs[2]) + (xs[2] - xs[1]) * (ys[0] - ys[2])
                    if abs(d) < 1e-9: continue
                    a = ((ys[1] - ys[2]) * (x - xs[2]) + (xs[2] - xs[1]) * (y - ys[2])) / d
                    b = ((ys[2] - ys[0]) * (x - xs[2]) + (xs[0] - xs[2]) * (y - ys[2])) / d
                    if min(a, b, 1 - a - b) < -0.25: continue
                    n = 0.82 + 0.3 * (_noise(px // 2, py // 2, 7) * 0.6 + _noise(px, py, 3) * 0.4)
                    img[py, px, :3] = np.clip(c * n, 0, 1)
    im = bpy.data.images.new(name, size, size)
    im.pixels = img.ravel()
    im.pack()
    return im


# Gloves are built from simple blocks, one per bone, like PS2-era games did: a box per finger segment, a
# few plates on the back of the hand, a palm, and an eight-sided cuff. Each block moves with exactly
# one bone, so fingers bend cleanly. Faces are flat and each shows one cell of a small pixel atlas with
# a dark outline, which reads as separate plates. (Cut from the body's own hand they came out lumpy and
# noisy: tried and dropped 2026-12-18.)
ATLAS = 64
CELL = 16


def _atlas(colors, name, plain=()):
    """A 64 px texture: a 16 px cell per part, its colour with blotchy noise, a light top edge and a dark rim."""
    import numpy as np
    img = np.zeros((ATLAS, ATLAS, 4), np.float32)
    img[..., 3] = 1
    cells = {}
    for n, (part, c) in enumerate(colors.items()):
        cx, cy = (n % 4) * CELL, (n // 4) * CELL
        cells[part] = (cx, cy)
        for y in range(CELL):
            for x in range(CELL):
                k = 0.86 + 0.24 * (_noise((cx + x) // 2, (cy + y) // 2, 5) * 0.6 + _noise(cx + x, cy + y, 9) * 0.4)
                if y >= CELL - 2 and part not in plain: k *= 1.22  # light top edge
                if part not in plain and (x in (0, CELL - 1) or y in (0, 1)): k *= 0.45  # dark outline
                img[cy + y, cx + x, :3] = np.clip(np.array(c) * k, 0, 1)
    im = bpy.data.images.new(name, ATLAS, ATLAS)
    im.pixels = img.ravel()
    im.pack()
    return im, cells


def build_glove(body, item_id, kind, arm, src):
    import math
    j = {b.name.replace("mixamorig:", ""): (arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local) for b in arm.data.bones}
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new()
    dl = bm.verts.layers.deform.new()
    groups = []
    parts = []
    def group(bone):
        name = "mixamorig:" + bone
        if name not in groups: groups.append(name)
        return groups.index(name)

    def block(a, b, up, w0, h0, w1, h1, bone, part, sides=4, cap=True, lift=0.0):
        """A tapered block from a to b: sides=4 a box, 8 a cuff. w/h are half sizes at each end."""
        ax = (b - a).normalized()
        u = (up - ax * up.dot(ax)).normalized()
        r = ax.cross(u)
        a = a + u * lift; b = b + u * lift
        rings = []
        for p, w, h in ((a, w0, h0), (b, w1, h1)):
            ring = []
            for k in range(sides):
                ang = (k + 0.5) / sides * 2 * math.pi
                v = bm.verts.new(p + r * math.cos(ang) * w + u * math.sin(ang) * h)
                v[dl][group(bone)] = 1.0
                ring.append(v)
            rings.append(ring)
        faces = []
        for k in range(sides):
            k2 = (k + 1) % sides
            faces.append(bm.faces.new((rings[0][k], rings[0][k2], rings[1][k2], rings[1][k])))
        if cap:
            faces.append(bm.faces.new(list(reversed(rings[0]))))
            faces.append(bm.faces.new(rings[1]))
        for fc in faces:
            parts.append((fc, part))

    up = Vector((0, 0, 1))  # T-pose: the back of the hand faces up
    body_pts = [src.matrix_world @ v.co for v in src.data.vertices]
    def arm_radius(side, t):
        """How thick the forearm is at t (0 elbow, 1 wrist): the 90th percentile distance from its axis."""
        e, w = j[side + "ForeArm"][0], j[side + "Hand"][0]
        ax = w - e; L2 = ax.length_squared
        d = []
        for p in body_pts:
            tt = (p - e).dot(ax) / L2
            if abs(tt - t) < 0.05:
                r = (p - (e + ax * tt)).length
                if r < 0.09: d.append(r)
        d.sort()
        return d[int(len(d) * 0.9)] if d else 0.03
    gaunt = kind == "gauntlet"
    for side in ("Left", "Right"):
        fa, hand = j[side + "ForeArm"], j[side + "Hand"]
        wrist = hand[0]
        along = (wrist - fa[0]).normalized()
        k1 = j[side + "HandMiddle1"][0]
        spread = (j[side + "HandIndex1"][0] - j[side + "HandPinky1"][0]).length
        fw = spread / 3 * 0.5 + (0.0035 if gaunt else 0.002)   # half width of a finger
        th = spread * 0.2 + (0.004 if gaunt else 0.002)        # half thickness of the hand
        # Fingers: a box per segment, the last one stretched to the tip.
        for f in ("Index", "Middle", "Ring", "Pinky", "Thumb"):
            for n in (1, 2, 3):
                a = j[f"{side}Hand{f}{n}"][0]
                b = j[f"{side}Hand{f}{n + 1}"][0]
                if n == 3: b = b + (b - a) * 0.6
                d = (b - a)
                a = a - d * 0.18  # overlap the next block, so a bent finger shows no gap
                if n < 3: b = b + d * 0.12
                s = 0.92 if f == "Pinky" else 1.0
                block(a, b, up, fw * s, fw * 0.95 * s, fw * 0.9 * s, fw * 0.85 * s, f"{side}Hand{f}{n}",
                      "finger" if gaunt else "leather")
        # The hand: palm block wrist -> knuckles, plates on the back.
        mid = (j[side + "HandIndex1"][0] + j[side + "HandPinky1"][0]) / 2
        hw = spread / 2 + fw * 1.1
        # (starts inside the cuff, so no wrist skin shows between them)
        block(wrist - along * 0.025, mid, up, hw * 0.8, th, hw, th * 0.9, side + "Hand", "palm" if gaunt else "leather")
        if gaunt:
            for q, (t0, t1) in enumerate(((0.0, 0.42), (0.34, 0.74), (0.66, 1.02))):  # shingled plates
                a = wrist.lerp(mid, t0); b = wrist.lerp(mid, t1)
                block(a, b, up, hw * (0.82 + 0.06 * q), th * 0.35, hw * (0.9 + 0.06 * q), th * 0.35, side + "Hand", "plate",
                      lift=th * (0.95 + 0.12 * q))
            block(mid - (mid - wrist).normalized() * fw, mid + (mid - wrist).normalized() * fw * 1.4, up,
                  hw * 1.05, th * 0.5, hw * 1.05, th * 0.5, side + "Hand", "knuckle", lift=th * 1.05)
        else:
            a = wrist.lerp(mid, 0.25); b = wrist.lerp(mid, 0.8)
            block(a, b, up, hw * 0.55, th * 0.2, hw * 0.6, th * 0.2, side + "Hand", "patch", lift=th * 0.95)
        # The cuff: eight sides, from just past the wrist back along the forearm.
        # Sized from the arm itself (an eight-sided ring's flat sides sit at cos(22.5) of its corners).
        flat = 1 / math.cos(math.pi / 8)
        r_wrist = arm_radius(side, 0.95) * flat
        L = (wrist - fa[0]).length
        if gaunt:
            r_end = arm_radius(side, 0.5) * flat
            end = wrist - along * L * 0.4
            block(wrist + along * 0.012, end, up, r_wrist + 0.008, r_wrist + 0.008, r_end + 0.022, r_end + 0.022,
                  side + "ForeArm", "cuff", sides=8, cap=False)
            block(end + along * 0.006, end - along * 0.012, up, r_end + 0.023, r_end + 0.023, r_end + 0.03, r_end + 0.03,
                  side + "ForeArm", "rim", sides=8, cap=False)
        else:
            r_end = arm_radius(side, 0.8) * flat
            end = wrist - along * L * 0.2
            block(wrist + along * 0.012, end, up, r_wrist + 0.016, r_wrist + 0.016, r_end + 0.02, r_end + 0.02,
                  side + "ForeArm", "wool", sides=8)
    if gaunt:
        colors = {"cuff": (0.62, 0.64, 0.67), "rim": (0.78, 0.8, 0.82), "plate": (0.68, 0.7, 0.73), "knuckle": (0.75, 0.77, 0.8),
                  "finger": (0.6, 0.62, 0.65), "palm": (0.3, 0.21, 0.13)}
    else:
        colors = {"leather": (0.46, 0.3, 0.17), "patch": (0.22, 0.15, 0.1), "wool": (0.88, 0.82, 0.66)}
    tex, cells = _atlas(colors, f"{item_id}_{body}")
    corners = ((0.5, 0.5), (CELL - 0.5, 0.5), (CELL - 0.5, CELL - 0.5), (0.5, CELL - 0.5))
    for fc, part in parts:
        cx, cy = cells[part]
        n = len(fc.loops)
        for li, loop in enumerate(fc.loops):
            if n == 4:
                x, y = corners[li]
            else:  # caps: the cell's middle
                ang = li / n * 2 * math.pi
                x, y = CELL / 2 + math.cos(ang) * (CELL / 2 - 1), CELL / 2 + math.sin(ang) * (CELL / 2 - 1)
            loop[uvl].uv = ((cx + x) / ATLAS, (cy + y) / ATLAS)
    me = bpy.data.meshes.new(f"{body}_{item_id}_built")
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False
    ob = bpy.data.objects.new(f"{body}_{item_id}_built", me)
    bpy.context.collection.objects.link(ob)
    for g in groups: ob.vertex_groups.new(name=g)
    mat = bpy.data.materials.new(f"{item_id}_{body}"); mat.use_nodes = True
    nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
    node = nt.nodes.new("ShaderNodeTexImage"); node.image = tex; node.interpolation = "Closest"
    nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    me.materials.append(mat)
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    ob.parent = arm
    return ob

def build_tube(body, item_id, kind, arm, src):
    """Shirt or boots from rings: each ring is measured around the body (per angle, the 92nd percentile
    distance from the bone's axis, plus a gap), and weighted to the bones at its place."""
    import math
    j = {b.name.replace("mixamorig:", ""): arm.matrix_world @ b.head_local for b in arm.data.bones}
    pts = [src.matrix_world @ v.co for v in src.data.vertices]
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new()
    dl = bm.verts.layers.deform.new()
    groups = []
    faces = []
    def gi(bone):
        n = "mixamorig:" + bone
        if n not in groups: groups.append(n)
        return groups.index(n)

    def frame(a, b, up):
        ax = (b - a).normalized()
        u = (up - ax * up.dot(ax)).normalized()
        return ax, ax.cross(u), u

    def measure(a, b, t, up, n, gap, keep=lambda p: True, reach=0.2):
        ax, r, u = frame(a, b, up)
        c = a.lerp(b, t)
        L = (b - a).length
        sect = [[] for _ in range(n)]
        for p in pts:
            d = p - c
            along = d.dot(ax)
            if abs(along) > 0.015 + 0.02 * L or not keep(p): continue
            x, y = d.dot(r), d.dot(u)
            rad = math.hypot(x, y)
            if rad > reach: continue
            k = int(((math.atan2(y, x) / (2 * math.pi)) % 1.0) * n) % n
            sect[k].append(rad)
        out = []
        for k in range(n):
            v = sorted(sect[k])
            out.append(v[int(len(v) * 0.92)] if v else None)
        known = [x for x in out if x]
        avg = sum(known) / len(known) if known else 0.05
        return c, [(x if x else avg) + gap for x in out]

    def ring(c, a, b, up, radii, weights, drop=None):
        ax, r, u = frame(a, b, up)
        n = len(radii)
        vs = []
        for k in range(n):
            ang = (k + 0.5) / n * 2 * math.pi
            p = c + (r * math.cos(ang) + u * math.sin(ang)) * radii[k]
            if drop: p = p + drop(k)
            v = bm.verts.new(p)
            tot = sum(weights.values())
            for bone, w in weights.items(): v[dl][gi(bone)] = w / tot
            vs.append(v)
        return vs

    def connect(r0, r1, part):
        n = len(r0)
        for k in range(n):
            k2 = (k + 1) % n
            fc = bm.faces.new((r0[k], r0[k2], r1[k2], r1[k]))
            faces.append([fc, part(k) if callable(part) else part])

    def cap(rv, part, flip=False):
        fc = bm.faces.new(list(reversed(rv)) if flip else rv)
        faces.append([fc, part])

    up_z = Vector((0, 0, 1))
    fwd = Vector((0, -1, 0))  # the bodies face -Y in Blender
    if kind == "shirt":
        N = 16
        hips, sp, sp1, sp2, neck = j["Hips"], j["Spine"], j["Spine1"], j["Spine2"], j["Neck"]
        arm_x = min(abs(j["LeftArm"].x), abs(j["RightArm"].x))
        torso = lambda p: abs(p.x) < arm_x * 0.92
        bot, top = hips - Vector((0, 0, 0.13)), neck
        def tw(z):  # spine bones by height
            chain = [("Hips", hips.z), ("Spine", sp.z), ("Spine1", sp1.z), ("Spine2", sp2.z), ("Neck", neck.z)]
            for (b0, z0), (b1, z1) in zip(chain, chain[1:]):
                if z <= z1:
                    t = max(0.0, min(1.0, (z - z0) / (z1 - z0)))
                    return {b0: 1 - t + 1e-4, b1: t + 1e-4}
            return {"Neck": 1.0}
        rings = []
        hts = [0.0, 0.12, 0.28, 0.45, 0.62, 0.78, 0.9]
        for h in hts:
            c, rad = measure(bot, top, h, fwd, N, 0.014, torso)
            rings.append(ring(c, bot, top, fwd, rad, tw(c.z)))
        # the torn hem: every other point hangs lower
        c, rad = measure(bot, top, 0.0, fwd, N, 0.018, torso)
        hem = ring(c, bot, top, fwd, rad, tw(c.z), drop=lambda k: Vector((0, 0, -0.035 if k % 2 else -0.008)))
        connect(hem, rings[0], "linen")
        for a_, b_ in zip(rings, rings[1:]):
            connect(a_, b_, "linen")
        # shoulders up to a collar around the neck
        c, rad = measure(neck, j["Head"], 0.05, fwd, N, 0.012, reach=0.09)
        collar = ring(c, neck, j["Head"], fwd, rad, {"Neck": 1, "Spine2": 1})
        connect(rings[-1], collar, lambda k: "trim" if k in (11, 12, 13) else "linen")  # the laced V at the front
        # short torn sleeves, open at the end
        for side in ("Left", "Right"):
            a, b = j[side + "Arm"], j[side + "ForeArm"]
            sl = []
            for t in (-0.15, 0.25, 0.6):
                arm_only = lambda p, ax_=abs(a.x): abs(p.x) > ax_ - 0.01  # not the chest beside it
                c, rad = measure(a, b, max(t, 0.0) if t >= 0 else 0.0, up_z, 8, 0.012, arm_only, reach=0.12)
                if t < 0: c = a + (a - b).normalized() * 0.012
                wts = {side + "Shoulder": 1.0} if t < 0 else ({side + "Arm": 1.0} if t > 0.3 else {side + "Arm": 0.7, side + "Shoulder": 0.3})
                sl.append(ring(c, a, b, up_z, rad, wts))
            c, rad = measure(a, b, 0.85, up_z, 8, 0.016, reach=0.12)
            ax = (b - a).normalized()
            sl.append(ring(c, a, b, up_z, rad, {side + "Arm": 1.0}, drop=lambda k, ax=ax: ax * (0.03 if k % 2 else 0.0)))
            for a_, b_ in zip(sl, sl[1:]):
                connect(a_, b_, "linen")
        # patches: two front faces of the middle rings
        fronts = [f for f in faces if f[1] == "linen" and f[0].calc_center_median().y < -0.0 and abs(f[0].calc_center_median().x) < arm_x * 0.6]
        fronts.sort(key=lambda f: (round(f[0].calc_center_median().z, 2), f[0].calc_center_median().x))
        if len(fronts) > 6:
            fronts[len(fronts) // 3][1] = "patch"
            fronts[2 * len(fronts) // 3 + 1][1] = "patch"
        colors = {"linen": (0.8, 0.65, 0.44), "trim": (0.88, 0.78, 0.6), "patch": (0.32, 0.22, 0.13)}
        plain = ("linen",)
    else:
        for side in ("Left", "Right"):
            knee, ankle, toe, end = j[side + "Leg"], j[side + "Foot"], j[side + "ToeBase"], j[side + "Toe_End"]
            down = (ankle - knee).normalized()
            foot = lambda p, s=side: (p.x * j[s + "Foot"].x) > 0 and p.z < ankle.z + 0.2
            # the shaft: from 15 cm above the ankle down to it
            shaft = []
            for t, wts in ((0.62, {side + "Leg": 1}), (0.82, {side + "Leg": 1}), (0.97, {side + "Leg": 0.6, side + "Foot": 0.4})):
                c, rad = measure(knee, ankle, t, fwd, 8, 0.012, foot, reach=0.1)
                shaft.append(ring(c, knee, ankle, fwd, rad, wts))
            for a_, b_ in zip(shaft, shaft[1:]):
                connect(a_, b_, "leather")
            # the folded-over rim: out and down from the top
            c0 = shaft[0]
            topc = sum((v.co for v in c0), Vector()) / len(c0)
            fold = [bm.verts.new(topc + (v.co - topc) * 1.3 - down * -0.035) for v in c0]
            for v, w in zip(fold, c0):
                for g, x in w[dl].items(): v[dl][g] = x
            lip = [bm.verts.new(topc + (v.co - topc) * 1.12 + down * -0.012) for v in c0]
            for v, w in zip(lip, c0):
                for g, x in w[dl].items(): v[dl][g] = x
            connect(lip, c0, "rim")
            connect(fold, lip, "rim")
            # the strap around the ankle
            c, rad = measure(knee, ankle, 0.9, fwd, 8, 0.02, foot, reach=0.1)
            s0 = ring(c - down * 0.012, knee, ankle, fwd, rad, {side + "Leg": 1})
            s1 = ring(c + down * 0.012, knee, ankle, fwd, rad, {side + "Leg": 1})
            connect(s0, s1, "strap")
            # the foot: heel to toe, then the toe cap
            heel = ankle + (ankle - toe) * 0.3
            fr = []
            for t, wts in ((0.0, {side + "Foot": 1}), (0.35, {side + "Foot": 1}), (0.75, {side + "Foot": 1}), (1.0, {side + "ToeBase": 0.5, side + "Foot": 0.5})):
                c, rad = measure(heel, toe, t, up_z, 8, 0.012, foot, reach=0.09)
                fr.append(ring(c, heel, toe, up_z, rad, wts))
            cap(fr[0], "leather", flip=True)
            sole = lambda k: "sole" if math.sin((k + 1) / 8 * 2 * math.pi) < -0.3 and math.sin(k / 8 * 2 * math.pi) < -0.3 else "leather"
            for a_, b_ in zip(fr, fr[1:]):
                connect(a_, b_, sole)
            tr = []
            for t in (0.5, 1.0):
                c, rad = measure(toe, end, t, up_z, 8, 0.012, foot, reach=0.08)
                tr.append(ring(c, toe, end, up_z, rad, {side + "ToeBase": 1}))
            connect(fr[-1], tr[0], sole)
            connect(tr[0], tr[1], sole)
            cap(tr[1], "split" if side == "Left" else "leather")
            # the sole: the bottom faces of the foot, dark (a separate slab stuck out like a platform)
        colors = {"leather": (0.36, 0.22, 0.11), "rim": (0.42, 0.27, 0.14), "strap": (0.5, 0.36, 0.2),
                  "sole": (0.13, 0.1, 0.08), "split": (0.04, 0.03, 0.03)}
        plain = ("leather",)
    tex, cells = _atlas(colors, f"{item_id}_{body}", plain)
    corners = ((0.5, 0.5), (CELL - 0.5, 0.5), (CELL - 0.5, CELL - 0.5), (0.5, CELL - 0.5))
    for fc, part in faces:
        cx, cy = cells[part]
        n = len(fc.loops)
        for li, loop in enumerate(fc.loops):
            if n == 4:
                x, y = corners[li]
            else:
                ang = li / n * 2 * math.pi
                x, y = CELL / 2 + math.cos(ang) * (CELL / 2 - 1), CELL / 2 + math.sin(ang) * (CELL / 2 - 1)
            loop[uvl].uv = ((cx + x) / ATLAS, (cy + y) / ATLAS)
    me = bpy.data.meshes.new(f"{body}_{item_id}_built")
    bm.normal_update()
    bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = False
    ob = bpy.data.objects.new(f"{body}_{item_id}_built", me)
    bpy.context.collection.objects.link(ob)
    for g in groups: ob.vertex_groups.new(name=g)
    mat = bpy.data.materials.new(f"{item_id}_{body}"); mat.use_nodes = True
    nt = mat.node_tree; bsdf = nt.nodes["Principled BSDF"]
    node = nt.nodes.new("ShaderNodeTexImage"); node.image = tex; node.interpolation = "Closest"
    nt.links.new(node.outputs["Color"], bsdf.inputs["Base Color"])
    me.materials.append(mat)
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    ob.parent = arm
    return ob


def make(body, item, arm, src):
    """A copy of the body with only the item's part left, pushed out along its normals."""
    names = {g.index: g.name for g in src.vertex_groups}
    joint = {b.name: arm.matrix_world @ b.head_local for b in arm.data.bones}
    def best(v):
        g = max(v.groups, key=lambda g: g.weight, default=None)
        return names[g.group] if g else ""
    ankle = min(joint["mixamorig:LeftFoot"].z, joint["mixamorig:RightFoot"].z)
    head_z = joint["mixamorig:Head"].z
    keep = {
        "shirt": lambda v, n: region(n) == "chest" or (n == "mixamorig:Hips" and v.co.z > joint["mixamorig:Hips"].z - 0.02),
        "glove": lambda v, n: region(n) == "hands",
        "boot": lambda v, n: region(n) == "feet" or (n in ("mixamorig:LeftLeg", "mixamorig:RightLeg") and v.co.z < ankle + 0.16),
        "helmet": lambda v, n: region(n) == "head" and v.co.z > head_z + 0.075,
    }[item]
    push = {"shirt": 0.012, "glove": 0.004, "boot": 0.012, "helmet": 0.0}[item]
    ob = src.copy(); ob.data = src.data.copy(); ob.name = f"{body}_{item}"
    bpy.context.collection.objects.link(ob)
    ob.modifiers.clear()
    me = ob.data
    inside = [keep(v, best(v)) for v in me.vertices]
    bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not all(inside[v.index] for v in f.verts)], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bm.normal_update()
    if item == "helmet":  # a round cap over the head, all on the head bone
        mid = sum((v.co for v in bm.verts), Vector()) / len(bm.verts)
        for v in bm.verts:
            v.co = mid + (v.co - mid) * Vector((1.16, 1.16, 1.1)) + Vector((0, 0, 0.012))
    else:
        for v in bm.verts:
            v.co += v.normal * push
    bm.to_mesh(me); bm.free()
    if item == "helmet":
        for g in list(ob.vertex_groups):
            if g.name != "mixamorig:Head": ob.vertex_groups.remove(g)
        ob.vertex_groups["mixamorig:Head"].add(range(len(me.vertices)), 1.0, "REPLACE")
    ob.modifiers.new("Armature", "ARMATURE").object = arm
    ob.parent = arm
    me.materials.clear()
    return ob


for body, file in BODIES.items():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "characters", file))
    arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    src = next(o for o in bpy.data.objects if o.type == "MESH" and o.vertex_groups)
    for item_id, item in ITEMS.items():
        ob = make(body, item, arm, src)
        bpy.ops.object.select_all(action="DESELECT")
        arm.select_set(True); ob.select_set(True)
        bpy.context.view_layer.objects.active = arm
        path = os.path.join(OUT, f"{item_id}_{body}.glb")
        bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_animations=False, export_skins=True,
                                  export_materials="NONE", export_yup=True)
        print(f"{item_id}_{body}: {len(ob.data.vertices)} vertices")
        bpy.data.objects.remove(ob)
    for item_id in list(FITTED) + list(GLOVES) + list(TUBES):
        if item_id in FITTED: ob = fit(body, item_id, arm, src)
        elif item_id in GLOVES: ob = build_glove(body, item_id, GLOVES[item_id], arm, src)
        else: ob = build_tube(body, item_id, TUBES[item_id], arm, src)
        bpy.ops.object.select_all(action="DESELECT")
        arm.select_set(True); ob.select_set(True)
        bpy.context.view_layer.objects.active = arm
        path = os.path.join(OUT, f"{item_id}_{body}.glb")
        bpy.ops.export_scene.gltf(filepath=path, use_selection=True, export_animations=False, export_skins=True,
                                  export_materials="EXPORT", export_image_format="AUTO", export_yup=True)
        print(f"{item_id}_{body}: {len(ob.data.vertices)} vertices, {len(ob.data.polygons)} faces, own texture")
        bpy.data.objects.remove(ob)
