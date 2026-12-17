# Turns a tracked video (MediaPipe pose points, 30 a second) into looping clips on the female body.
#   python tools/mocap_to_clip.py assets/characters/mocap/club_dance.json assets/characters/female/anims [--body model.glb] [names]
# pose.json: one {"n": 33 points in the picture, "w": 33 points in metres} per frame, whole body in
# view, filmed from the front by a camera that stands still. Needs Python with numpy.
import json, struct, sys, os
import numpy as np

FPS = 30
HERE = os.path.dirname(os.path.abspath(__file__))
BODY = os.path.join(HERE, "..", "assets", "characters", "female", "female.glb")
if "--body" in sys.argv:   # another model with the same Mixamo bone names
    at = sys.argv.index("--body"); BODY = sys.argv[at + 1]; del sys.argv[at:at + 2]
LOOP_SECONDS = (6.0, 13.0)   # how long a loop may be
SMOOTH = 1.6                 # frames; higher = calmer, lower = snappier
BLEND = 12                   # frames over which a loop's end melts into its start

# --- Small maths ---------------------------------------------------------------------------------
def unit(v): return v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)
def smooth(a, sigma):
    r = int(sigma * 3) + 1
    k = np.exp(-0.5 * (np.arange(-r, r + 1) / sigma) ** 2); k /= k.sum()
    p = np.pad(a, [(r, r)] + [(0, 0)] * (a.ndim - 1), mode="edge")
    return np.apply_along_axis(lambda c: np.convolve(c, k, "valid"), 0, p)
def median3(a, n=5):
    p = np.pad(a, [(n // 2, n // 2)] + [(0, 0)] * (a.ndim - 1), mode="edge")
    return np.median(np.stack([p[i:i + len(a)] for i in range(n)]), axis=0)
def q_mat(q):
    x, y, z, w = q
    return np.array([[1-2*(y*y+z*z), 2*(x*y-z*w), 2*(x*z+y*w)], [2*(x*y+z*w), 1-2*(x*x+z*z), 2*(y*z-x*w)], [2*(x*z-y*w), 2*(y*z+x*w), 1-2*(x*x+y*y)]])
def mat_q(m):
    K = np.array([[m[0,0]-m[1,1]-m[2,2], 0, 0, 0], [m[0,1]+m[1,0], m[1,1]-m[0,0]-m[2,2], 0, 0],
        [m[0,2]+m[2,0], m[1,2]+m[2,1], m[2,2]-m[0,0]-m[1,1], 0], [m[2,1]-m[1,2], m[0,2]-m[2,0], m[1,0]-m[0,1], m.trace()]]) / 3
    q = np.linalg.eigh(K, UPLO="L")[1][:, -1]
    return q if q[3] >= 0 else -q
def slerp(a, b, t):
    d = float(np.dot(a, b))
    if d < 0: b, d = -b, -d
    if d > 0.9995: q = a + (b - a) * t
    else:
        h = np.arccos(d); q = (np.sin((1 - t) * h) * a + np.sin(t * h) * b) / np.sin(h)
    return q / np.linalg.norm(q)
def mix(A, B, t): return q_mat(slerp(mat_q(A), mat_q(B), t))
def turn(axis, ang):
    a = axis / np.linalg.norm(axis) * np.sin(ang / 2)
    return q_mat(np.array([a[0], a[1], a[2], np.cos(ang / 2)]))
def frame(main, side):
    """A turned frame with its first axis along main and its second as near side as it can be."""
    a = unit(main); b = unit(side - a * np.dot(a, side)); return np.stack([a, b, np.cross(a, b)], axis=1)
def to_from(main, side, main0, side0): return frame(main, side) @ frame(main0, side0).T

# --- The body ------------------------------------------------------------------------------------
raw = open(BODY, "rb").read()
jl = struct.unpack_from("<I", raw, 12)[0]
G = json.loads(raw[20:20 + jl])
BIN = raw[20 + jl + 8:20 + jl + 8 + struct.unpack_from("<I", raw, 20 + jl)[0]]
N = G["nodes"]
parent = {c: i for i, n in enumerate(N) for c in n.get("children", [])}
idx = {n.get("name", "").replace("mixamorig:", ""): i for i, n in enumerate(N)}
hips = idx["Hips"]
order = []
def walk(i):
    order.append(i)
    for c in N[i].get("children", []): walk(c)
walk(hips)
T = {i: np.array(N[i].get("translation", [0, 0, 0]), float) for i in order}
R0 = {i: q_mat(np.array(N[i].get("rotation", [0, 0, 0, 1]), float)) for i in order}
rest, pos0 = {}, {}
for i in order:
    if i == hips: rest[i], pos0[i] = R0[i], T[i]
    else:
        p = parent[i]; rest[i] = rest[p] @ R0[i]; pos0[i] = pos0[p] + rest[p] @ T[i]
P0 = lambda name: pos0[idx[name]]

# --- The tracked points, in the body's space (x = her left, y = up, z = the way she faces) ---------
data = json.load(open(sys.argv[1]))
good = [k for k, f in enumerate(data) if f["n"] and f["w"]]
def track(key):
    a = np.array([data[k][key] for k in good])
    out = np.empty((len(data),) + a.shape[1:])
    for p in range(a.shape[1]):
        for c in range(a.shape[2]): out[:, p, c] = np.interp(np.arange(len(data)), good, a[:, p, c])
    return out
W = track("w")[:, :, :3] * [1, -1, -1]
S = track("n")[:, :, :2] * [1, -1]
W, S = smooth(median3(W), SMOOTH), smooth(median3(S), SMOOTH)
F = len(W)
print("frames", F, "lost", len(data) - len(good))
NOSE, EAR, SH, EL, WR, PK, IX, HP, KN, AN, HE, TO = 0, (7, 8), (11, 12), (13, 14), (15, 16), (17, 18), (19, 20), (23, 24), (25, 26), (27, 28), (29, 30), (31, 32)
SIDES = ("Left", "Right")

# Picture size -> metres on this body, from how long her legs and back look at their longest.
mid = lambda a, j: (a[:, j[0]] + a[:, j[1]]) / 2
seen = np.percentile(np.linalg.norm(mid(S, SH) - mid(S, HP), axis=1), 90) + np.percentile(np.linalg.norm(mid(S, HP) - mid(S, AN), axis=1), 90)
ours = (P0("LeftArm")[1] - P0("LeftUpLeg")[1]) + (P0("LeftUpLeg")[1] - P0("LeftFoot")[1])
scale = ours / seen
shin = {s: np.linalg.norm(P0(s + "Foot") - P0(s + "Leg")) for s in SIDES}
thigh = {s: np.linalg.norm(P0(s + "Leg") - P0(s + "UpLeg")) for s in SIDES}

# Where the ankles go: sideways and up from the picture, depth from the metres.
centre = np.median(mid(S, AN)[:, 0])
ankle = np.zeros((F, 2, 3))
for k in (0, 1):
    ankle[:, k, 0] = (S[:, AN[k], 0] - centre) * scale
    floor = np.percentile(S[:, AN[k], 1], 35)
    ankle[:, k, 1] = P0(SIDES[k] + "Foot")[1] + np.clip((S[:, AN[k], 1] - floor) * scale - 0.015, 0, 0.3)
    ankle[:, k, 2] = P0("LeftFoot")[2] + np.clip(0.6 * (W[:, AN[k], 2] - mid(W, AN)[:, 2]), -0.15, 0.15)
hip = np.zeros((F, 3))
hip[:, 0] = (mid(S, HP)[:, 0] - centre) * scale
hip[:, 2] = P0("Hips")[2] + np.clip(0.4 * smooth(-mid(W, AN)[:, 2] + np.median(mid(W, AN)[:, 2]), 4), -0.08, 0.08)
# Height: as high as the straighter leg allows (below), less the quick dips on the beat.
low = smooth(mid(S, HP)[:, 1], 2) - smooth(mid(S, HP)[:, 1], 15)
dip = 0.006 + np.clip(-low * scale, 0, 0.06)
hip[:, 1] = P0("Hips")[1] + 0.05 - dip

# A foot that stands still is nailed down, so it doesn't skate.
planted = np.zeros((F, 2), bool)
for k in (0, 1):
    speed = np.linalg.norm(np.gradient(smooth(ankle[:, k, :2], 2), axis=0), axis=1) * FPS
    still = speed < 0.16
    a = 0
    while a < F:
        if not still[a]: a += 1; continue
        b = a
        while b < F and still[b]: b += 1
        if b - a >= 5:
            at = np.median(ankle[a:b, k], axis=0); at[1] = P0(SIDES[k] + "Foot")[1]
            ankle[a:b, k] = at; planted[a:b, k] = True
        a = b
    ankle[:, k] = smooth(ankle[:, k], 1.5)

# One camera reads a steady twist into hips and shoulders that isn't there: take the middle out.
def yaw_off(j):
    d = W[:, j[0]] - W[:, j[1]]
    return np.median(np.arctan2(-d[:, 2], d[:, 0]))
HIP_YAW, SH_YAW = turn(np.array([0., 1, 0]), -yaw_off(HP)), turn(np.array([0., 1, 0]), -yaw_off(SH))
for k in (0, 1):   # the arms turn with the shoulders, and reach less far forward than it guesses
    for j in (EL, WR, IX, PK):
        W[:, j[k]] = W[:, SH[k]] + (W[:, j[k]] - W[:, SH[k]]) @ SH_YAW.T * [1, 1, 0.8]
HIP_TILT = 1.35   # hips read flatter than they are under clothes

# --- Every bone, every frame ---------------------------------------------------------------------
X, Y, Z = np.eye(3)
torso = unit(mid(W, SH) - mid(W, HP))
look = unit(W[:, NOSE] - mid(W, EAR))
nod = np.median(np.arcsin(np.clip(look[:, 1], -1, 1)))
HEAD_YAW = turn(Y, -np.median(np.arctan2(look[:, 0], look[:, 2])))
toe_dir = np.stack([unit((W[:, TO[k]] - W[:, HE[k]]) * [1, 0, 1]) for k in (0, 1)], 1)
toe_dir = unit(smooth(toe_dir, 4))
bend_axis = {}   # the elbow's hinge, calm where the arm is nearly straight
for k in (0, 1):
    h = np.cross(W[:, EL[k]] - W[:, SH[k]], W[:, WR[k]] - W[:, EL[k]])
    bend_axis[k] = unit(smooth(h, 3))
Q = np.zeros((F, len(order), 4)); HIP = np.zeros((F, 3)); JP = np.zeros((F, len(order), 3))
def solve(f):
    D = {}
    hx = unit(W[f, HP[0]] - W[f, HP[1]]); sx = unit(W[f, SH[0]] - W[f, SH[1]])
    # The picture knows the tilt of hips and shoulders better than the metres do.
    def tilt(v, j):
        d = S[f, j[0]] - S[f, j[1]]; flat = np.hypot(v[0], v[2])
        return unit(np.array([v[0], np.clip(d[1] / max(abs(d[0]), 0.02), -0.6, 0.6) * flat, v[2]]))
    hx, sx = HIP_YAW @ tilt(hx, HP), SH_YAW @ tilt(sx, SH)
    hx = unit(hx * [1, HIP_TILT, 1])
    up = torso[f] * [1, 1, 0.6]
    D["Hips"] = to_from(hx, 0.35 * up + 0.65 * Y, X, Y)
    D["Spine2"] = to_from(sx, up, X, Y)
    D["Spine"] = mix(D["Hips"], D["Spine2"], 0.33); D["Spine1"] = mix(D["Hips"], D["Spine2"], 0.67)
    ex = HEAD_YAW @ unit(W[f, EAR[0]] - W[f, EAR[1]]); ahead = turn(ex, nod) @ HEAD_YAW @ look[f]
    head = to_from(ahead, np.cross(ahead, ex), Z, Y)
    D["Head"] = mix(D["Spine2"], head, 0.85); D["Neck"] = mix(D["Spine2"], head, 0.4)
    for k, s in enumerate(SIDES):
        out = X if k == 0 else -X
        u = unit(W[f, EL[k]] - W[f, SH[k]]); l = unit(W[f, WR[k]] - W[f, EL[k]])
        h0 = np.cross(out, Z)
        u0 = unit(P0(s + "ForeArm") - P0(s + "Arm")); l0 = unit(P0(s + "Hand") - P0(s + "ForeArm"))
        chest = D["Spine2"]
        # Nearly straight: no hinge to see, so the arm just swings from the chest.
        sw = chest.T @ u; c = np.cross(u0, sw); ang = np.arccos(np.clip(np.dot(u0, sw), -1, 1))
        plain = chest @ (turn(c, ang) if np.linalg.norm(c) > 1e-5 else np.eye(3))
        bent = np.clip((np.linalg.norm(np.cross(u, l)) - 0.2) / 0.35, 0, 1)
        D[s + "Arm"] = mix(plain, to_from(u, bend_axis[k][f], u0, h0), bent)
        hinge = D[s + "Arm"] @ h0
        D[s + "ForeArm"] = to_from(l, hinge, l0, h0)
        lift = np.clip(np.dot(u, chest @ Y), 0, 1)
        D[s + "Shoulder"] = chest @ turn(Z if k == 0 else -Z, 0.35 * lift)
        hd = unit((W[f, IX[k]] + W[f, PK[k]]) / 2 - W[f, WR[k]])
        hd = unit(l + 0.5 * hd)
        D[s + "Hand"] = to_from(hd, hinge, l0, h0)
        curl = -Z if k == 0 else Z
        for fi, base in (("Index", 0.25), ("Middle", 0.32), ("Ring", 0.38), ("Pinky", 0.42)):
            for n in (1, 2, 3): D["%sHand%s%d" % (s, fi, n)] = D[s + "Hand"] @ turn(curl, base * n)
    # Legs: hip to ankle, knee pointing the way it was seen.
    Gm, Pm = {}, {}
    HIP[f] = hip[f]
    Gm[hips] = D["Hips"] @ rest[hips]
    for _ in range(3):  # sink until both feet can be reached
        for k, s in enumerate(SIDES):
            j = HIP[f] + Gm[hips] @ T[idx[s + "UpLeg"]]
            d = ankle[f, k] - j; most = (thigh[s] + shin[s]) * 0.995 - dip[f]
            flat = np.hypot(d[0], d[2])
            if np.linalg.norm(d) > most and flat < most: HIP[f, 1] -= max(0, -d[1] - np.sqrt(most ** 2 - flat ** 2))
    for k, s in enumerate(SIDES):
        j = HIP[f] + Gm[hips] @ T[idx[s + "UpLeg"]]
        d = ankle[f, k] - j; L = min(np.linalg.norm(d), (thigh[s] + shin[s]) * 0.999); d = unit(d)
        a, b = thigh[s], shin[s]
        along = (a * a - b * b + L * L) / (2 * L); off = np.sqrt(max(a * a - along * along, 0))
        seen_knee = W[f, KN[k]] - (W[f, HP[k]] + W[f, AN[k]]) / 2
        pole = toe_dir[f, k] * 0.12 + D["Hips"] @ Z * 0.06 + seen_knee
        pole = unit(pole - d * np.dot(pole, d))
        knee = j + d * along + pole * off
        t0 = unit(P0(s + "Leg") - P0(s + "UpLeg")); c0 = unit(P0(s + "Foot") - P0(s + "Leg"))
        D[s + "UpLeg"] = to_from(knee - j, pole, t0, Z)
        D[s + "Leg"] = to_from(j + d * L - knee, pole, c0, Z)
        fwd0 = unit((P0(s + "ToeBase") - P0(s + "Foot")) * [1, 0, 1])
        flatfoot = to_from(toe_dir[f, k], Y, fwd0, Y)
        raised = np.clip((ankle[f, k, 1] - P0(s + "Foot")[1]) / 0.12, 0, 1)
        D[s + "Foot"] = turn(np.cross(Y, toe_dir[f, k]), 0.5 * raised) @ flatfoot
    Dm = {}
    for n, i in enumerate(order):
        name = N[i].get("name", "").replace("mixamorig:", "")
        Dm[i] = D.get(name, Dm.get(parent.get(i)))
        Gm[i] = Dm[i] @ rest[i]
        Pm[i] = HIP[f] if i == hips else Pm[parent[i]] + Gm[parent[i]] @ T[i]
        Q[f, n] = mat_q(Gm[i] if i == hips else Gm[parent[i]].T @ Gm[i]); JP[f, n] = Pm[i]
for f in range(F): solve(f)
hip[:, 1] = smooth(HIP[:, 1], 2)   # calm the hips, then do the legs again
for f in range(F): solve(f)
for f in range(1, F):
    flip = np.sum(Q[f] * Q[f - 1], axis=1) < 0; Q[f][flip] *= -1
Q = smooth(Q, 0.8); Q /= np.linalg.norm(Q, axis=2, keepdims=True)

# --- Loops: stretches that end as they began -----------------------------------------------------
names = sys.argv[3:] or ["dance_1", "dance_2", "dance_3"]
key = [n for n, i in enumerate(order) if N[i].get("name", "").replace("mixamorig:", "") in ("Hips", "Head", "LeftHand", "RightHand", "LeftForeArm", "RightForeArm", "LeftFoot", "RightFoot", "LeftLeg", "RightLeg")]
feat = np.concatenate([JP[:, key].reshape(F, -1), np.gradient(JP[:, key].reshape(F, -1), axis=0) * FPS * 0.25], axis=1)
found = []
for a in range(6, F - int(LOOP_SECONDS[0] * FPS) - 6, 2):
    for b in range(a + int(LOOP_SECONDS[0] * FPS), min(F - 6, a + int(LOOP_SECONDS[1] * FPS)), 2):
        found.append((float(np.linalg.norm(feat[a] - feat[b])), a, b))
found.sort(); picks = []
for c in found:
    if all(c[2] <= p[1] or c[1] >= p[2] for p in picks): picks.append(c)
    if len(picks) == len(names): break
picks.sort(key=lambda c: c[1])

# --- Writing: the body without its pictures, plus the clip ----------------------------------------
def write(path, name, a, b):
    n = b - a
    q, h = Q[a:b + 1].copy(), HIP[a:b + 1].copy()
    if a >= BLEND:   # the last frames lean towards what came just before the first
        for e in range(BLEND + 1):
            t = e / BLEND; t = t * t * (3 - 2 * t); i, j = n - BLEND + e, a - BLEND + e
            h[i] = h[i] * (1 - t) + HIP[j] * t
            for m in range(q.shape[1]): q[i, m] = slerp(q[i, m], Q[j, m], t)
    h[:, 0] -= h[:, 0].mean(); h[:, 2] += pos0[hips][2] - h[:, 2].mean()
    g = json.loads(json.dumps(G)); blob = bytearray(BIN)
    for k in ("images", "textures", "samplers", "animations"): g.pop(k, None)
    g["materials"] = [{"name": "body"} for _ in g.get("materials", [])]
    g.pop("extensionsUsed", None); g.pop("extensionsRequired", None)
    # keep only the buffer pieces the mesh and skin still use
    use_acc = {v for m in g["meshes"] for p in m["primitives"] for v in list(p["attributes"].values()) + ([p["indices"]] if "indices" in p else [])} | {s["inverseBindMatrices"] for s in g["skins"]}
    blob, views, accs, amap = bytearray(), [], [], {}
    for i in sorted(use_acc):
        acc = dict(g["accessors"][i]); v = dict(g["bufferViews"][acc["bufferView"]]); o = v.get("byteOffset", 0)
        while len(blob) % 4: blob.append(0)
        v.update(buffer=0, byteOffset=len(blob)); blob += BIN[o:o + v["byteLength"]]
        acc["bufferView"] = len(views); views.append(v); amap[i] = len(accs); accs.append(acc)
    for m in g["meshes"]:
        for p in m["primitives"]:
            p["attributes"] = {k: amap[v] for k, v in p["attributes"].items()}
            if "indices" in p: p["indices"] = amap[p["indices"]]
    for s in g["skins"]: s["inverseBindMatrices"] = amap[s["inverseBindMatrices"]]
    def add(arr, kind, lim=False):
        arr = np.asarray(arr, "<f4")
        while len(blob) % 4: blob.append(0)
        views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes}); blob.extend(arr.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(arr), "type": kind}
        if lim: acc.update(min=[float(arr.min())], max=[float(arr.max())])
        accs.append(acc); return len(accs) - 1
    times = add(np.arange(n + 1) / FPS, "SCALAR", True)
    samplers, channels = [], []
    def chan(node, path_, acc):
        samplers.append({"input": times, "output": acc, "interpolation": "LINEAR"}); channels.append({"sampler": len(samplers) - 1, "target": {"node": node, "path": path_}})
    for m, i in enumerate(order):
        if N[i].get("name", "").startswith("mixamorig"): chan(i, "rotation", add(q[:, m], "VEC4"))
    chan(hips, "translation", add(h, "VEC3"))
    g["animations"] = [{"name": name, "samplers": samplers, "channels": channels}]
    while len(blob) % 4: blob.append(0)
    g["accessors"], g["bufferViews"], g["buffers"] = accs, views, [{"byteLength": len(blob)}]
    js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    with open(path, "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + blob)
for name, (score, a, b) in zip(names, picks):
    write(os.path.join(sys.argv[2], name + ".glb"), name, a, b)
    print("%s: frames %d-%d (%.1f s), seam %.2f, feet planted %d%%" % (name, a, b, (b - a) / FPS, score, 100 * planted[a:b].mean()))
