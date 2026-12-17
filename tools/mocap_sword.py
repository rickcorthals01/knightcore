# Two-handed sword clips for the arms, from the filmed swings (assets/characters/mocap/sword_swings.json).
#   python tools/mocap_sword.py <anims folder> <model.glb>
# The film gives where the hands and elbows go. The blade can't be tracked, so its direction was read
# off the film by eye (BLADE). He holds his left hand on top: everything is mirrored, so the game's
# right hand leads. Both fists are then fixed to the handle. Needs Python with numpy.
import json, struct, sys, os
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
OUT, BODY = sys.argv[1], sys.argv[2]
sys.argv = [sys.argv[0], "", "", "--body", BODY]
# The small maths and the body come from the dance tool (everything above its tracked points).
exec(open(os.path.join(HERE, "mocap_to_clip.py"), encoding="utf-8").read().split("# --- The tracked points")[0])

# Frame -> where the blade points in the film (right, up, towards the camera).
BLADE = {40: (-.3, .95, .25), 128: (.5, .8, .3), 132: (.6, .7, .2), 135: (.7, .55, -.2), 138: (.85, .25, -.5), 142: (.85, .2, -.5), 144: (.75, .5, -.2),
    146: (.4, .8, .45), 148: (-.45, .3, .85), 150: (-.8, -.15, .6), 153: (-.8, -.4, .45), 157: (-.7, .45, .5), 160: (-.4, .9, .2),
    163: (-.1, 1, .05), 166: (.1, 1, -.15), 170: (.3, .7, -.6), 174: (-.4, .8, -.4), 176: (-.85, .4, .35), 178: (.1, 0, 1),
    181: (.85, -.35, .4), 186: (.85, -.4, .35), 192: (.95, .1, .3)}
# Clip -> [first frame, last frame]. The guard is one held pose.
CLIPS = {"sword_right": (139, 158), "sword_left": (165, 190), "sword_guard": (128, 128), "sword_block": (128, 128)}
# Poses that aren't in the film: where the blade points and where the hands are, from between the
# shoulders (to your left, up, away from you). The block holds the blade across in front of you.
POSED = {"sword_block": ((0.88, 0.42, 0.22), (-0.15, 0.0, 0.31))}
HAND_GAP = 0.085           # metres between the two fists on the handle
# The film's hands go down to the hip, which your own eyes wouldn't see: the swing is drawn in around
# a point in front of the chest, and never closer than NEAR.
SQUEEZE = np.array([0.75, 0.36, 1.0]); LIFT = np.array([0, 0.025, 0.0]); NEAR = 0.27
# Your eyes are at the same height in every body, so the swing is too (the man's shoulders).
EYE_LINE = np.array([0, 1.425, -0.17])
X, Y, Z = np.eye(3)
# Only the arms are drawn, so the hidden body leans back: the shoulders are behind the camera and the
# cut end of the arm stays out of sight.
LEAN = turn(X, np.radians(-50))

d = json.load(open(os.path.join(HERE, "..", "assets", "characters", "mocap", "sword_swings.json")))
W = np.array([f["w"] for f in d])[:, :, :3] * [1, -1, -1]
W = smooth(median3(W, 3), 0.9)
# Mirror: flip sideways and swap left with right.
SWAP = [0, 4, 5, 6, 1, 2, 3, 8, 7, 10, 9] + [v for p in range(11, 33, 2) for v in (p + 1, p)]
W = W[:, SWAP] * [-1, 1, 1]
keys = sorted(BLADE); B = np.array([BLADE[k] for k in keys], float) * [-1, 1, 1]
def blade(f): return unit(np.array([np.interp(f, keys, unit(B)[:, c]) for c in range(3)]))

# Fists: how the fingers close, taken from the punch clip (the man's; the bones match by name).
def fist():
    raw = open(os.path.join(HERE, "..", "assets", "characters", "humblehero", "anims", "jab_right.glb"), "rb").read()
    n = struct.unpack_from("<I", raw, 12)[0]; g = json.loads(raw[20:20 + n]); b = raw[28 + n:]
    out, an = {}, g["animations"][0]
    for c in an["channels"]:
        name = g["nodes"][c["target"]["node"]].get("name", "").replace("mixamorig:", "")
        if c["target"]["path"] == "rotation" and "Hand" in name and name[-1].isdigit():
            a = g["accessors"][an["samplers"][c["sampler"]]["output"]]; v = g["bufferViews"][a["bufferView"]]
            q = np.frombuffer(b, "<f4", 4, v.get("byteOffset", 0) + a.get("byteOffset", 0)).astype(float)
            r = np.array(g["nodes"][c["target"]["node"]].get("rotation", [0, 0, 0, 1]), float)
            out[name] = q_mat(r).T @ q_mat(q)
    return out
FIST = fist()

# The grip in each hand (the same point as FirstPersonArms._grip).
GRIP = {}
for s in ("Left", "Right"):
    h = rest[idx[s + "Hand"]]; o = P0(s + "Hand")
    k, i, p = (h.T @ (P0(s + "Hand" + n) - o) for n in ("Middle1", "Index1", "Pinky1"))
    across = unit(i - p); along = unit(k); palm = unit(np.cross(along, across)) * (-1 if s == "Right" else 1)
    GRIP[s] = (across, along, k * 0.85 + palm * 0.035)

def solve(f, posed=None):
    """Global bone turns for the arms at film frame f."""
    sx = unit(W[f, 11] - W[f, 12])
    yaw = np.arctan2(-sx[2], sx[0]) - YAW0
    chest = turn(Y, 0.6 * yaw)
    g, pos = {}, {}
    for i in order:
        name = N[i].get("name", "").replace("mixamorig:", "")
        if i == hips: g[i], pos[i] = LEAN @ rest[i], pos0[i]; continue
        p = parent[i]; g[i] = g[p] @ R0[i]; pos[i] = pos[p] + g[p] @ T[i]
        share = {"Spine": 0.33, "Spine1": 0.67, "Spine2": 1.0}.get(name)
        if share: g[i] = turn(Y, 0.6 * yaw * share) @ LEAN @ rest[i]
    at = lambda n: pos[idx[n]]
    b = unit(np.array(posed[0], float)) if posed else blade(f)
    # Both hands' middle, from between the shoulders, scaled to these arms.
    mid_s, mid_w = (W[f, 11] + W[f, 12]) / 2, (W[f, 15] + W[f, 16]) / 2
    size = ARM / FILM_ARM
    way = turn(Y, -0.4 * yaw) @ (mid_w - mid_s) * size * SQUEEZE + LIFT
    way[2] = max(way[2], NEAR)
    if posed: way = np.array(posed[1], float)
    hold = (at("LeftArm") + at("RightArm")) / 2 * [1, 0, 0] + EYE_LINE + way
    def reach(s, sh, el, hold):
        """One arm to its place on the handle: elbow, wrist, forearm and hand turns, and how far it missed."""
        target = hold + b * HAND_GAP * (0.5 if s == "Right" else -0.5)
        j = at(s + "Arm"); across, along, off = GRIP[s]
        a, c = np.linalg.norm(T[idx[s + "ForeArm"]]), np.linalg.norm(T[idx[s + "Hand"]])
        wrist = target; seen = unit(W[f, el] - W[f, sh]); out = X if s == "Left" else -X
        for _ in range(30):
            v = wrist - j; L = np.clip(np.linalg.norm(v), 0.12, (a + c) * 0.995); v = unit(v)
            m = (a * a - c * c + L * L) / (2 * L); r = np.sqrt(max(a * a - m * m, 0))
            pole = seen + 0.5 * -Y + 0.35 * out; pole = unit(pole - v * np.dot(pole, v))
            elbow = j + v * m + pole * r; end = j + v * L
            fore = unit(end - elbow)
            hand = frame(b, fore) @ frame(across, along).T
            wrist = 0.6 * wrist + 0.4 * (target - hand @ off)   # (gently: the hand turns as the wrist moves)
        return j, elbow, end, fore, hand, out, across, target - (end + hand @ off)
    ARMS = (("Left", 11, 13), ("Right", 12, 14))
    for _ in range(40):   # bring the sword in until both hands stay on it
        off_by = [reach(*a, hold)[-1] for a in ARMS]
        hold = hold - 0.6 * (off_by[0] + off_by[1])
    for s, sh, el in ARMS:
        j, elbow, end, fore, hand, out, across, gap = reach(s, sh, el, hold)
        h0 = np.cross(out, Z)
        hinge = unit(np.cross(elbow - j, end - elbow))
        ga = to_from(elbow - j, hinge, unit(P0(s + "ForeArm") - P0(s + "Arm")), h0) @ rest[idx[s + "Arm"]]
        # The forearm shares the hand's twist, so the wrist doesn't wring.
        gf = to_from(fore, hinge, unit(P0(s + "Hand") - P0(s + "ForeArm")), h0) @ rest[idx[s + "ForeArm"]]
        carried = gf @ R0[idx[s + "Hand"]]
        tw = fore; u1 = unit(carried @ across - tw * np.dot(carried @ across, tw)); u2 = unit(b - tw * np.dot(b, tw))
        ang = np.arctan2(np.dot(np.cross(u1, u2), tw), np.dot(u1, u2))
        gf = turn(tw, 0.5 * ang) @ gf
        g[idx[s + "Arm"]], g[idx[s + "ForeArm"]], g[idx[s + "Hand"]] = ga, gf, hand
        miss.append(np.linalg.norm(gap))
    q = []
    for i in order:
        name = N[i].get("name", "").replace("mixamorig:", "")
        loc = R0[i] @ FIST[name] if name in FIST else (g[i] if i == hips else g[parent[i]].T @ g[i])
        if i != hips and name not in FIST and parent[i] in order and name in ("Neck", "Head") : loc = R0[i]
        q.append(mat_q(loc))
    return np.array(q)

miss = []
s0 = unit(W[:, 11] - W[:, 12]); YAW0 = float(np.median(np.arctan2(-s0[:, 2], s0[:, 0])))
FILM_ARM = np.median([np.linalg.norm(W[:, 13 + k] - W[:, 11 + k], axis=1) + np.linalg.norm(W[:, 15 + k] - W[:, 13 + k], axis=1) for k in (0, 1)])
ARM = np.linalg.norm(T[idx["LeftForeArm"]]) + np.linalg.norm(T[idx["LeftHand"]])

def write(name, q):
    n = len(q); g = json.loads(json.dumps(G))
    for k in ("images", "textures", "samplers", "animations", "extensionsUsed", "extensionsRequired"): g.pop(k, None)
    g["materials"] = [{"name": "body"} for _ in g.get("materials", [])]
    use = {v for m in g["meshes"] for p in m["primitives"] for v in list(p["attributes"].values()) + [p["indices"]]} | {s["inverseBindMatrices"] for s in g["skins"]}
    blob, views, accs, amap = bytearray(), [], [], {}
    for i in sorted(use):
        acc = dict(g["accessors"][i]); v = dict(g["bufferViews"][acc["bufferView"]]); o = v.get("byteOffset", 0)
        while len(blob) % 4: blob.append(0)
        v.update(buffer=0, byteOffset=len(blob)); blob += BIN[o:o + v["byteLength"]]
        acc["bufferView"] = len(views); views.append(v); amap[i] = len(accs); accs.append(acc)
    for m in g["meshes"]:
        for p in m["primitives"]:
            p["attributes"] = {k: amap[v] for k, v in p["attributes"].items()}; p["indices"] = amap[p["indices"]]
    for s in g["skins"]: s["inverseBindMatrices"] = amap[s["inverseBindMatrices"]]
    def add(arr, kind, lim=False):
        arr = np.asarray(arr, "<f4"); views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": arr.nbytes}); blob.extend(arr.tobytes())
        acc = {"bufferView": len(views) - 1, "componentType": 5126, "count": len(arr), "type": kind}
        if lim: acc.update(min=[float(arr.min())], max=[float(arr.max())])
        accs.append(acc); return len(accs) - 1
    while len(blob) % 4: blob.append(0)
    times = add(np.arange(n) / FPS, "SCALAR", True); sm, ch = [], []
    for m, i in enumerate(order):
        if N[i].get("name", "").startswith("mixamorig"):
            sm.append({"input": times, "output": add(q[:, m], "VEC4"), "interpolation": "LINEAR"})
            ch.append({"sampler": len(sm) - 1, "target": {"node": i, "path": "rotation"}})
    g["animations"] = [{"name": name, "samplers": sm, "channels": ch}]
    g["accessors"], g["bufferViews"], g["buffers"] = accs, views, [{"byteLength": len(blob)}]
    js = json.dumps(g, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4)
    with open(os.path.join(OUT, name + ".glb"), "wb") as fh:
        fh.write(struct.pack("<III", 0x46546C67, 2, 28 + len(js) + len(blob)) + struct.pack("<II", len(js), 0x4E4F534A) + js + struct.pack("<II", len(blob), 0x004E4942) + blob)

for name, (a, b) in CLIPS.items():
    miss.clear()
    q = np.array([solve(f, POSED.get(name)) for f in range(a, b + 1)])
    if len(q) == 1: q = np.repeat(q, 6, axis=0)
    for f in range(1, len(q)):
        flip = np.sum(q[f] * q[f - 1], axis=1) < 0; q[f][flip] *= -1
    write(name, q)
    print("%s: %.2f s, hands off the handle by at most %.1f cm" % (name, (len(q) - 1) / FPS, 100 * max(miss)))
    print("   ", " ".join("%.0f" % (100 * max(miss[2 * k:2 * k + 2])) for k in range(len(miss) // 2)))
