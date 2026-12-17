# First-person arm clips from the filmed POV videos: fists, spell, the bird, drinking.
#   python tools/pov_clips.py <anims folder> <model.glb>
# The films are too dark and blurred to track, so the poses and their timing were read off them by
# eye. Everything is written as you see it: a hand's place on the screen, how far away it is, which
# way its knuckles point and which way its palm faces. Change the numbers and run it again, once per
# body; then delete assets/characters/baked/*.res and run Godot with --import. Needs numpy.
import os
_here = os.path.dirname(os.path.abspath(__file__))
_sword = open(os.path.join(_here, "mocap_sword.py"), encoding="utf-8").read()
exec(_sword.split("def solve(")[0])   # the body, the small maths, the closed fist, the grips
exec("def write(" + _sword.split("def write(")[1].split("for name, (a, b) in CLIPS")[0])

# Only the arms are drawn, so the hidden body leans back: the shoulders are behind the camera and the
# cut end of the arm stays out of sight.
LEAN = turn(X, np.radians(-50))
# The camera in the body's own space (see FirstPersonArms.OFFSET), and half the view at 1 m (fov 75, 16:9).
EYE = np.array([0, 1.5, -0.35]); HALF = (1.364, 0.767)
OPEN, SHUT = [0.1, 0.05, 0.05, 0.08, 0.12], [1, 1, 1, 1, 1]
SPREAD, CUP = [0, 0.12, 0.06, 0.1, 0.16], [0.75, 0.72, 0.72, 0.74, 0.76]
BIRD = [1, 1, 0.0, 1, 1]

# One pose of a RIGHT hand: (across -1..1, up -1..1, metres away, knuckles point, palm faces, fingers)
# with directions as (right, up, away from you). The left hand is the same, mirrored.
GUARD = (0.38, -0.30, 0.46, (-0.30, 0.62, 0.72), (-0.80, -0.10, -0.55), SHUT)
PUNCH_MID = (0.36, -0.10, 0.48, (-0.34, 0.48, 0.80), (-0.60, -0.75, -0.10), SHUT)
PUNCH = (0.13, -0.15, 0.60, (-0.28, 0.40, 0.87), (0.0, -1.0, 0.0), SHUT)
PALM_UP = (0.50, -0.42, 0.42, (-0.45, 0.42, 0.78), (-0.10, 0.80, -0.55), OPEN)
PALM_TURN = (0.40, -0.05, 0.46, (-0.15, 0.97, 0.15), (-0.95, -0.10, 0.10), OPEN)
PUSH = (0.20, 0.02, 0.56, (-0.08, 0.93, 0.36), (-0.05, -0.36, 0.93), SPREAD)
BELOW = (0.45, -1.45, 0.36, (-0.30, 0.75, 0.55), (-0.50, 0.1, -0.85), SHUT)
BIRD_UP = (0.20, -0.22, 0.46, (-0.38, 0.90, 0.22), (0.05, 0.15, -0.98), BIRD)
BIRD_TOP = (0.20, -0.10, 0.46, (-0.36, 0.91, 0.20), (0.05, 0.15, -0.98), BIRD)
AWAY = (0.62, -1.25, 0.34, (-0.20, 0.55, 0.80), (-0.80, -0.10, -0.55), SHUT)
SIP_LOW = (0.50, -0.35, 0.42, (-0.60, 0.10, 0.80), (-0.78, 0.0, -0.60), CUP)
SIP_UP = (0.38, 0.10, 0.38, (-0.75, 0.20, 0.62), (-0.55, -0.50, -0.65), CUP)
SIP = (0.22, 0.42, 0.34, (-0.88, 0.25, 0.38), (-0.10, -0.92, 0.35), CUP)

# Clip -> (seconds, right hand, left hand); each hand is (second, pose) in order.
MOVES = {
    "fist_guard": (0.2, [(0, GUARD)], [(0, GUARD)]),
    "fist_right": (0.85, [(0, GUARD), (0.14, PUNCH_MID), (0.30, PUNCH), (0.42, PUNCH), (0.62, PUNCH_MID), (0.85, GUARD)], [(0, GUARD)]),
    "fist_left": (0.85, [(0, GUARD)], [(0, GUARD), (0.14, PUNCH_MID), (0.30, PUNCH), (0.42, PUNCH), (0.62, PUNCH_MID), (0.85, GUARD)]),
    "cast_guard": (0.2, [(0, PALM_UP)], [(0, AWAY)]),
    "cast": (1.05, [(0, PALM_UP), (0.16, PALM_TURN), (0.32, PUSH), (0.60, PUSH), (0.82, PALM_TURN), (1.05, PALM_UP)], [(0, AWAY)]),
    "bird": (1.75, [(0, BELOW), (0.30, BIRD_TOP), (0.42, BIRD_UP), (1.40, BIRD_UP), (1.75, BELOW)], [(0, AWAY)]),
    "drink_pov": (2.6, [(0, GUARD)], [(0, AWAY), (0.35, SIP_LOW), (0.70, SIP_LOW), (0.95, SIP_UP), (1.15, SIP), (1.95, SIP), (2.20, SIP_UP), (2.45, SIP_LOW), (2.6, SIP_LOW)]),
}


def pose(keys, t, side):
    """The hand at t: middle of the hand, where the knuckles point, where the palm faces, fingers."""
    ts = [k[0] for k in keys]
    rows = np.array([[p[0] * HALF[0] * p[2], p[1] * HALF[1] * p[2], p[2], *unit(np.array(p[3], float)), *unit(np.array(p[4], float)), *p[5]] for _, p in keys])
    if len(keys) == 1 or t <= ts[0]: r = rows[0]
    elif t >= ts[-1]: r = rows[-1]
    else:
        k = np.searchsorted(ts, t, side="right") - 1; h = ts[k + 1] - ts[k]; u = (t - ts[k]) / h
        def slope(i):   # runs through a pose, but comes to rest at a held one
            if i in (0, len(ts) - 1): return np.zeros(rows.shape[1])
            a, b = (rows[i] - rows[i - 1]) / (ts[i] - ts[i - 1]), (rows[i + 1] - rows[i]) / (ts[i + 1] - ts[i])
            return np.where(a * b > 0, 2 * a * b / np.where(a + b == 0, 1, a + b), 0)
        r = (2*u**3 - 3*u**2 + 1) * rows[k] + (u**3 - 2*u**2 + u) * h * slope(k) + (3*u**2 - 2*u**3) * rows[k + 1] + (u**3 - u**2) * h * slope(k + 1)
    m = np.array([-1, 1, 1]) if side == "Right" else np.array([1, 1, 1])   # (the body's x runs to its left)
    along = unit(r[3:6] * m); palm = r[6:9] * m; palm = unit(palm - along * np.dot(palm, along))
    return EYE + r[:3] * m, along, palm, np.clip(r[9:14], 0, 1)


FINGER = {"Thumb": 0, "Index": 1, "Middle": 2, "Ring": 3, "Pinky": 4}


def solve_pov(right, left, t):
    g, pos, curl = {}, {}, {}
    for i in order:
        if i == hips: g[i], pos[i] = LEAN @ rest[i], pos0[i]; continue
        p = parent[i]; g[i] = g[p] @ R0[i]; pos[i] = pos[p] + g[p] @ T[i]
    for s, keys in (("Right", right), ("Left", left)):
        mid, along, palm, curl[s] = pose(keys, t, s)
        across = np.cross(along, palm) if s == "Right" else np.cross(palm, along)
        a0, l0, off = GRIP[s]
        l0 = unit(l0 - a0 * np.dot(a0, l0))
        hand = frame(across, along) @ frame(a0, l0).T
        wrist = mid - hand @ off
        j = pos[idx[s + "Arm"]]; out = X if s == "Left" else -X
        a, c = np.linalg.norm(T[idx[s + "ForeArm"]]), np.linalg.norm(T[idx[s + "Hand"]])
        v = wrist - j; far = np.linalg.norm(v); L = np.clip(far, 0.12, (a + c) * 0.99); v = unit(v)
        miss.append(abs(far - L))
        m = (a * a - c * c + L * L) / (2 * L); r = np.sqrt(max(a * a - m * m, 0))
        pole = -Y + 0.55 * out - 0.2 * Z; pole = unit(pole - v * np.dot(pole, v))
        elbow = j + v * m + pole * r; end = j + v * L; fore = unit(end - elbow)
        h0 = np.cross(out, Z); hinge = unit(np.cross(elbow - j, end - elbow))
        ga = to_from(elbow - j, hinge, unit(P0(s + "ForeArm") - P0(s + "Arm")), h0) @ rest[idx[s + "Arm"]]
        gf = to_from(fore, hinge, unit(P0(s + "Hand") - P0(s + "ForeArm")), h0) @ rest[idx[s + "ForeArm"]]
        # The forearm shares the hand's twist, so the wrist doesn't wring.
        was = gf @ R0[idx[s + "Hand"]] @ a0; u1 = unit(was - fore * np.dot(was, fore)); u2 = unit(across - fore * np.dot(across, fore))
        gf = turn(fore, 0.6 * np.arctan2(np.dot(np.cross(u1, u2), fore), np.dot(u1, u2))) @ gf
        g[idx[s + "Arm"]], g[idx[s + "ForeArm"]], g[idx[s + "Hand"]] = ga, gf, hand
    q = []
    for i in order:
        name = N[i].get("name", "").replace("mixamorig:", "")
        if name in FIST:
            s = "Right" if name.startswith("Right") else "Left"
            finger = next(v for k, v in FINGER.items() if k in name)
            loc = R0[i] @ mix(np.eye(3), FIST[name], curl[s][finger])
        else: loc = g[i] if i == hips or parent[i] not in g else g[parent[i]].T @ g[i]
        if name in ("Neck", "Head") or (name not in FIST and "Hand" in name and name[-1].isdigit()): loc = R0[i]
        q.append(mat_q(loc))
    return np.array(q)


miss = []
for name, (length, right, left) in MOVES.items():
    miss.clear()
    q = np.array([solve_pov(right, left, f / FPS) for f in range(int(round(length * FPS)) + 1)])
    for f in range(1, len(q)):
        flip = np.sum(q[f] * q[f - 1], axis=1) < 0; q[f][flip] *= -1
    write(name, q)
    print("%s: %.2f s, short of its place by at most %.1f cm" % (name, length, 100 * max(miss)))
