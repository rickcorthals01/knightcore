"""Makes a Meshy body a smooth doll to dress: the built-in underwear becomes plain skin.
The skeleton, the bone weights and the UVs stay as they are, so every animation still fits.

    python tools/make_doll_body.py male|female <original.glb> <out.glb>

Always start from the original Meshy file (git show 125b57d:assets/characters/...), not from a doll.
Afterwards delete assets/characters/baked/*.res and run Godot with --import.
Needs numpy and Pillow.
"""
import io, json, struct, sys
import numpy as np
from PIL import Image

which, src, out = sys.argv[1:4]
# Heights in metres. hem: where the shorts' edge sticks out. top: where it blends into the hips.
# thigh: how much muscle to put back on the thighs (0.16 = 16% thicker). seat: the same for the
# backside, in metres. smooth: the band whose shape is smoothed (low, high, rounds).
BODY = {
    "male": dict(hem=0.62, top=0.80, smooth=[(0.46, 1.06, 14)], thigh=0.16, seat=0.022),
    "female": dict(hem=0.82, top=0.95, smooth=[(0.74, 0.92, 14)], thigh=0.0, seat=0.0),
}[which]

raw = open(src, "rb").read()
n = struct.unpack_from("<I", raw, 12)[0]
g = json.loads(raw[20:20 + n]); blob = raw[28 + n:]
views = [bytearray(blob[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]) for v in g["bufferViews"]]
prim = g["meshes"][0]["primitives"][0]


def read(i):
    a = g["accessors"][i]
    t = {5126: "f4", 5125: "u4", 5123: "u2"}[a["componentType"]]
    c = {"SCALAR": 1, "VEC2": 2, "VEC3": 3}[a["type"]]
    return np.frombuffer(bytes(views[a["bufferView"]]), t, a["count"] * c, a.get("byteOffset", 0)).reshape(-1, c).copy()


def write(i, data):
    a = g["accessors"][i]; o = a.get("byteOffset", 0); b = data.astype("f4").tobytes()
    views[a["bufferView"]][o:o + len(b)] = b


at = prim["attributes"]
V = read(at["POSITION"]).astype(float); N = read(at["NORMAL"]).astype(float); UV = read(at["TEXCOORD_0"]).astype(float)
I = read(prim["indices"]).reshape(-1, 3).astype(int)
# Points on a UV seam are doubled: treat them as one.
P, weld = np.unique(np.round(V, 5), axis=0, return_inverse=True); weld = weld.ravel(); F = weld[I]
P0 = P.copy()

# --- The shape -----------------------------------------------------------------------------------
legs = np.abs(P[:, 0]) < 0.35
hem, top = BODY["hem"], BODY["top"]
for side in (-1, 1):
    leg = legs & (P[:, 0] * side > 0)
    def ring(lo, hi):
        q = P0[leg & (P0[:, 1] > lo) & (P0[:, 1] < hi)]
        c = (q.max(0) + q.min(0)) / 2
        return c, (q.max(0) - q.min(0)) / 2
    cu, ru = ring(hem + 0.005, hem + 0.07); cl, rl = ring(hem - 0.08, hem - 0.012)
    print("leg", side, "above", ru.round(3), "below", rl.round(3))
    for i in np.where(leg & (P0[:, 1] > hem - 0.008) & (P0[:, 1] < top))[0]:
        t = np.clip((P0[i, 1] - hem) / (top - hem), 0, 1); t = t * t * (3 - 2 * t)
        for k in (0, 2):
            s = min(1.0, rl[k] / ru[k] * 1.03)
            P[i, k] = cu[k] + (cl[k] - cu[k]) * (1 - t) * 0.5 + (P0[i, k] - cu[k]) * (s + (1 - s) * t)
E_ = np.unique(np.sort(np.concatenate([F[:, [0, 1]], F[:, [1, 2]], F[:, [2, 0]]]), 1), axis=0); E_ = E_[E_[:, 0] != E_[:, 1]]
deg = np.bincount(E_.ravel(), minlength=len(P))[:, None].clip(1)


def mean_of_neighbours(q):
    s = np.zeros_like(q); np.add.at(s, E_[:, 0], q[E_[:, 1]]); np.add.at(s, E_[:, 1], q[E_[:, 0]])
    return s / deg


for lo, hi, rounds in BODY["smooth"]:
    edge = np.clip(np.minimum(P0[:, 1] - lo, hi - P0[:, 1]) / 0.05, 0, 1)[:, None] * legs[:, None]
    for _ in range(rounds):  # (a smoothing step, then a slightly smaller swelling one, so it keeps its size)
        P = P + 0.6 * edge * (mean_of_neighbours(P) - P)
        P = P - 0.61 * edge * (mean_of_neighbours(P) - P) * 0.9
# Muscle back where the shorts were.
axis = {}
for side in (-1, 1):
    q = P[legs & (P[:, 0] * side > 0) & (P0[:, 1] > 0.55) & (P0[:, 1] < 0.72)]
    axis[side] = (q.max(0) + q.min(0)) / 2
for i in np.where(legs & (P0[:, 1] > 0.5) & (P0[:, 1] < 1.0))[0]:
    y = P0[i, 1]; side = 1 if P[i, 0] > 0 else -1
    swell = BODY["thigh"] * np.exp(-((y - 0.71) / 0.085) ** 2)
    d = P[i] - axis[side]
    outer = 1.0 if d[0] * side > 0 else 0.35  # (less between the legs)
    P[i, 0] += d[0] * swell * outer; P[i, 2] += d[2] * swell
    if BODY["seat"]:
        P[i, 2] -= BODY["seat"] * np.exp(-((y - 0.88) / 0.065) ** 2 - ((abs(P[i, 0]) - 0.085) / 0.065) ** 2) * (P[i, 2] < -0.02)
if which == "female":
    # The top was stretched across between the breasts: press that bridge back to the breastbone.
    front = (P[:, 2] > 0.02) & (P0[:, 1] > 1.18) & (P0[:, 1] < 1.40) & (np.abs(P[:, 0]) < 0.06)
    mid = front & (np.abs(P[:, 0]) < 0.02)
    hi_, lo_ = P[mid & (P0[:, 1] > 1.34)].mean(0), P[mid & (P0[:, 1] < 1.235)].mean(0)
    for i in np.where(front)[0]:
        bone = np.interp(P[i, 1], [lo_[1], hi_[1]], [lo_[2], hi_[2]]) - 0.004
        pull = np.exp(-(P[i, 0] / 0.026) ** 2) * np.clip((P[i, 1] - 1.205) / 0.05, 0, 1) * np.clip((1.37 - P[i, 1]) / 0.03, 0, 1)
        P[i, 2] -= max(0.0, P[i, 2] - bone) * pull
    soft = (np.exp(-(P[:, 0] / 0.045) ** 2 - ((P0[:, 1] - 1.245) / 0.035) ** 2) * (P[:, 2] > 0.02))[:, None]
    for _ in range(4):
        P = P + 0.5 * soft * (mean_of_neighbours(P) - P)
moved = np.linalg.norm(P - P0, axis=1)
print("moved", (moved > 1e-4).sum(), "points, at most %.1f cm" % (moved.max() * 100))
fn = np.cross(P[F[:, 1]] - P[F[:, 0]], P[F[:, 2]] - P[F[:, 0]])
wn = np.zeros_like(P)
for k in range(3): np.add.at(wn, F[:, k], fn)
wn /= np.linalg.norm(wn, axis=1, keepdims=True).clip(1e-12)
near = moved > 1e-4
for k in range(3): near[F[near[F].any(1)][:, k]] = True
V2 = np.where((moved > 1e-4)[weld][:, None], P[weld], V); N2 = np.where(near[weld][:, None], wn[weld], N)

# --- The skin picture ----------------------------------------------------------------------------
iv = g["images"][0]["bufferView"]
img = np.asarray(Image.open(io.BytesIO(bytes(views[iv]))).convert("RGB")).astype(float)
H, W = img.shape[:2]
where = np.full((H, W, 3), np.nan)  # where on the body each pixel is
now = np.zeros((H, W, 3)); facing = np.zeros((H, W, 3))  # the same on the new shape, and which way it faces
for f in I:
    uv = UV[f] * [W, H] - 0.5
    x0, y0 = np.floor(uv.min(0)).astype(int) - 1; x1, y1 = np.ceil(uv.max(0)).astype(int) + 2
    x0, y0, x1, y1 = max(x0, 0), max(y0, 0), min(x1, W), min(y1, H)
    a, b, c = uv; d = (b[0] - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (b[1] - a[1])
    if abs(d) < 1e-9 or x1 <= x0 or y1 <= y0: continue
    xx, yy = np.meshgrid(np.arange(x0, x1), np.arange(y0, y1))
    v = ((xx - a[0]) * (c[1] - a[1]) - (c[0] - a[0]) * (yy - a[1])) / d
    w = ((b[0] - a[0]) * (yy - a[1]) - (xx - a[0]) * (b[1] - a[1])) / d
    u = 1 - v - w; inside = (u > -0.02) & (v > -0.02) & (w > -0.02)
    for into, val in ((where, V), (now, V2), (facing, N2)):
        into[yy[inside], xx[inside]] = u[inside][:, None] * val[f[0]] + v[inside][:, None] * val[f[1]] + w[inside][:, None] * val[f[2]]
on = ~np.isnan(where[..., 0]); X, Y, Z = np.nan_to_num(where, nan=-9).transpose(2, 0, 1)


def grow(m, r):
    m = m.copy()
    for _ in range(r):
        q = m.copy(); q[1:] |= m[:-1]; q[:-1] |= m[1:]; q[:, 1:] |= m[:, :-1]; q[:, :-1] |= m[:, 1:]; m = q
    return m


if which == "male":
    paint = (np.abs(X) < 0.4) & (((Y > 0.525) & (Y < 1.045)) | (Y < 0.175))
    paint |= (Z > 0) & ((np.abs(X) - 0.165) ** 2 + (Y - 1.307) ** 2 < 0.04 ** 2)
else:
    warm = img[..., 0] - img[..., 2]  # the cloth is bluish and dark, the skin isn't
    cloth = on & (np.abs(X) < 0.24) & (Y > 1.15) & (Y < 1.5) & (img.mean(2) < 125) & (warm < 6)
    paint = ((np.abs(X) < 0.3) & (Y > 0.79) & (Y < 1.10)) | grow(cloth, 14)
paint &= on
# The new skin fades into the old over a wide edge, so no line shows.
FADE = 48
core = paint; blend = core.astype(float); m = core
for k in range(1, FADE):
    q = grow(m, 1) & on; blend[q & ~m] = 1 - k / FADE; m = q
paint = m
skin = on & ~grow(core, 10)
rng = np.random.default_rng(1)


def pick(mask, count):
    ys, xs = np.where(mask); k = rng.choice(len(ys), min(count, len(ys)), replace=False)
    return np.hstack([where[ys[k], xs[k]], facing[ys[k], xs[k]] * 0.12]), img[ys[k], xs[k]]


body = skin & (np.abs(X) < (0.3 if which == "male" else 0.22)) & (Y < (1.4 if which == "male" else 1.5))
SP, SC = pick(body, 3000)
SP = SP.astype("f4"); SC = SC.astype("f4"); SQ = (SP ** 2).sum(1)
ys, xs = np.where(paint); new = np.zeros((len(ys), 3)); pts = np.hstack([where[ys, xs], facing[ys, xs] * 0.12])
for s in range(0, len(ys), 4000):
    a_ = pts[s:s + 4000].astype("f4"); d2 = ((a_ ** 2).sum(1)[:, None] + SQ - 2 * a_ @ SP.T).clip(0)
    w = 1 / (d2 + 0.0008) ** 2
    new[s:s + 4000] = (w @ SC) / w.sum(1, keepdims=True)
done = img.copy(); a_ = blend[ys, xs][:, None]; done[ys, xs] = new * a_ + img[ys, xs] * (1 - a_)

# --- Muscles where the cloth was -----------------------------------------------------------------
# Soft dark lines between the muscles and light on top of them, painted from the front and the back.
# Lines: (points as (x, height), width, depth), mirrored left and right. Lights: (x, height, rx, ry, how light).
MUSCLE = {
    "male": dict(
        front=[([(0, 1.26), (0, 0.95)], 0.007, 0.20), ([(0.008, 1.21), (0.045, 1.218), (0.075, 1.205)], 0.007, 0.17),
               ([(0.008, 1.15), (0.045, 1.157), (0.078, 1.145)], 0.007, 0.17), ([(0.008, 1.085), (0.045, 1.09), (0.08, 1.08)], 0.007, 0.15),
               ([(0.085, 1.25), (0.09, 1.10), (0.082, 1.00), (0.06, 0.92)], 0.010, 0.17),
               ([(0.145, 1.02), (0.115, 0.955), (0.075, 0.885), (0.035, 0.83)], 0.014, 0.27),
               ([(0.155, 0.93), (0.125, 0.85), (0.095, 0.76), (0.09, 0.66)], 0.010, 0.20),
               ([(0.165, 0.86), (0.178, 0.75), (0.178, 0.66), (0.168, 0.58)], 0.009, 0.22),
               ([(0.125, 0.74), (0.133, 0.66), (0.148, 0.59)], 0.009, 0.22),
               ([(0.105, 0.61), (0.118, 0.565), (0.142, 0.552)], 0.009, 0.20), ([(0.195, 0.60), (0.182, 0.56), (0.165, 0.552)], 0.009, 0.16)],
        back=[([(0, 1.25), (0, 0.97)], 0.011, 0.24), ([(0, 0.95), (0, 0.80)], 0.009, 0.42), ([(0.015, 0.96), (0.05, 0.99), (0.10, 1.00)], 0.012, 0.12),
              ([(0.012, 0.79), (0.06, 0.765), (0.11, 0.768), (0.155, 0.80)], 0.011, 0.34), ([(0.155, 0.80), (0.165, 0.88), (0.15, 0.95)], 0.016, 0.16),
              ([(0.125, 0.75), (0.14, 0.66), (0.152, 0.56)], 0.010, 0.24), ([(0.185, 0.76), (0.188, 0.66), (0.178, 0.57)], 0.011, 0.16),
              ([(0.06, 1.22), (0.065, 1.08), (0.04, 1.00)], 0.014, 0.12)],
        front_light=[(0.152, 0.74, 0.022, 0.075, 0.13), (0.118, 0.625, 0.016, 0.035, 0.12), (0.197, 0.70, 0.014, 0.07, 0.08), (0.04, 1.185, 0.024, 0.02, 0.09),
                     (0.04, 1.12, 0.024, 0.02, 0.09), (0.04, 1.045, 0.026, 0.026, 0.08), (0.12, 1.04, 0.02, 0.05, 0.07)],
        back_light=[(0.08, 0.875, 0.045, 0.045, 0.15), (0.115, 0.68, 0.016, 0.06, 0.10), (0.165, 0.68, 0.016, 0.06, 0.10), (0.03, 1.10, 0.016, 0.08, 0.08)]),
    "female": dict(
        front=[([(0, 1.20), (0, 1.12)], 0.008, 0.08), ([(0, 1.094), (0, 1.084)], 0.005, 0.9), ([(0.11, 1.07), (0.085, 0.985), (0.045, 0.915)], 0.012, 0.13),
               ([(0.055, 1.22), (0.06, 1.12), (0.05, 1.02)], 0.013, 0.08), ([(0.02, 1.262), (0.06, 1.25), (0.10, 1.265)], 0.011, 0.16),
               ([(0.0, 1.36), (0.0, 1.28)], 0.011, 0.16), ([(0.115, 0.92), (0.09, 0.82), (0.085, 0.72)], 0.014, 0.10), ([(0.13, 0.84), (0.135, 0.72)], 0.013, 0.07)],
        back=[([(0, 1.42), (0, 1.06)], 0.012, 0.17), ([(0, 1.02), (0, 0.885)], 0.008, 0.34), ([(0.012, 0.872), (0.055, 0.855), (0.10, 0.865)], 0.011, 0.22),
              ([(0.05, 1.40), (0.065, 1.33), (0.10, 1.30)], 0.014, 0.13), ([(0.09, 0.84), (0.095, 0.70)], 0.015, 0.08)],
        front_light=[(0.06, 1.31, 0.032, 0.03, 0.07), (0.105, 0.78, 0.022, 0.08, 0.06), (0.0, 0.99, 0.04, 0.04, 0.04), (0.07, 1.05, 0.02, 0.03, 0.04)],
        back_light=[(0.065, 0.955, 0.04, 0.042, 0.09), (0.035, 1.15, 0.018, 0.09, 0.05), (0.09, 1.36, 0.025, 0.03, 0.06)]),
}[which]
fresh = blend
if which == "male":  # (his own stomach is nearly flat too: carry the muscles on up to the chest)
    fresh = np.maximum(blend, np.clip((1.27 - Y) / 0.03, 0, 1) * ((Y > 1.0) & (np.abs(X) < 0.16) & on))
ys, xs = np.where(fresh > 0)
q = now[ys, xs]; away = facing[ys, xs][:, 2]
ax_, hy = np.abs(q[:, 0]), q[:, 1]
tone = np.zeros(len(ys))
for side, lines, lights in ((1, MUSCLE["front"], MUSCLE["front_light"]), (-1, MUSCLE["back"], MUSCLE["back_light"])):
    seen = np.clip((away * side - 0.05) / 0.4, 0, 1); t_ = np.zeros(len(ys))
    for line, width, depth in lines:
        far = np.full(len(ys), 9.0); p = np.array(line, float); total = len(p) - 1; along = np.zeros(len(ys))
        for k in range(total):
            d = p[k + 1] - p[k]; t = np.clip(((ax_ - p[k, 0]) * d[0] + (hy - p[k, 1]) * d[1]) / (d @ d), 0, 1)
            e = np.hypot(ax_ - p[k, 0] - t * d[0], hy - p[k, 1] - t * d[1]); near_ = e < far
            far = np.where(near_, e, far); along = np.where(near_, (k + t) / total, along)
        fade = np.clip(np.minimum(along, 1 - along) / 0.25, 0.25, 1)  # (the ends die away)
        # A thin dark core in a wide soft shade, like the painted muscles on the rest of him.
        t_ -= depth * fade * (0.55 * np.exp(-(far / width) ** 2) + 0.45 * np.exp(-(far / (width * 2.6)) ** 2))
    for x, y, rx, ry, how in lights:
        t_ += how * np.exp(-((ax_ - x) / rx) ** 2 - ((hy - y) / ry) ** 2)
    tone += t_ * seen
tone = tone * fresh[ys, xs]
# Shadows go redder and lights paler, as on the rest of the skin.
done[ys, xs] *= np.exp(tone[:, None] * np.where(tone[:, None] < 0, [0.75, 1.1, 1.35], [0.8, 1.0, 1.2]))
# Bleed the new skin a little past the edges of its pieces, so no old cloth shows in the seams.
full = on.copy(); full_paint = paint.copy()
for _ in range(10):
    s = np.zeros_like(done); c = np.zeros((H, W, 1)); m = full_paint[..., None]
    for ax, st in ((0, 1), (0, -1), (1, 1), (1, -1)):
        s += np.roll(done * m, st, ax); c += np.roll(m, st, ax)
    ring_ = (c[..., 0] > 0) & ~full
    done[ring_] = (s / c.clip(1))[ring_]; full |= ring_; full_paint |= ring_
buf = io.BytesIO(); Image.fromarray(done.clip(0, 255).astype("u1")).save(buf, "PNG", optimize=True)
views[iv] = bytearray(buf.getvalue())
print("repainted %d%% of the skin" % (100 * paint.sum() / on.sum()))

# --- Write it ------------------------------------------------------------------------------------
write(at["POSITION"], V2); write(at["NORMAL"], N2)
acc = g["accessors"][at["POSITION"]]; acc["min"] = V2.astype("f4").min(0).tolist(); acc["max"] = V2.astype("f4").max(0).tolist()
data = bytearray()
for v, b in zip(g["bufferViews"], views):
    data += b"\0" * (-len(data) % 4); v["byteOffset"] = len(data); v["byteLength"] = len(b); data += b
data += b"\0" * (-len(data) % 4); g["buffers"][0]["byteLength"] = len(data)
j = json.dumps(g, separators=(",", ":")).encode(); j += b" " * (-len(j) % 4)
with open(out, "wb") as f:
    f.write(struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(data)) + struct.pack("<I4s", len(j), b"JSON") + j
            + struct.pack("<I4s", len(data), b"BIN\0") + data)
