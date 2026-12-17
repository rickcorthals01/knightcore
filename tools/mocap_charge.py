# The sword's heavy blow, from the filmed "Charged attack.mp4": drawn back over the right shoulder while
# you hold the button (sword_charge), then one wide cut that ends far on your left (sword_heavy).
#   python tools/mocap_charge.py <anims folder> <model.glb>
# The film is too blurred to track at the cut, so the poses and their timing were read off it by eye.
# Change the numbers and run it again, once per body; then delete assets/characters/baked/*.res and run
# Godot with --import. Needs numpy.
import os
_src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "mocap_sword.py"), encoding="utf-8").read()
exec(_src.split("for name, (a, b) in CLIPS")[0])

# The guard, as sword_guard has it (film frame 128).
_yaw = np.arctan2(-unit(W[128, 11] - W[128, 12])[2], unit(W[128, 11] - W[128, 12])[0]) - YAW0
_way = turn(Y, -0.4 * _yaw) @ ((W[128, 15] + W[128, 16]) / 2 - (W[128, 11] + W[128, 12]) / 2) * (ARM / FILM_ARM) * SQUEEZE + LIFT
_way[2] = max(_way[2], NEAR)
GUARD = (tuple(blade(128)), tuple(_way))
# (where the blade points, where the hands are from between the shoulders): to your left, up, away from you
BACK = ((0.22, 0.90, -0.30), (-0.30, 0.03, 0.27))
# Clip -> [(second, pose), ...]
MOVES = {
    "sword_charge": [(0, GUARD), (0.14, ((-0.10, 0.97, -0.05), (-0.22, 0.01, 0.31))), (0.30, BACK)],
    "sword_heavy": [(0, BACK), (0.07, ((-0.45, 0.70, -0.50), (-0.28, 0.06, 0.28))), (0.14, ((-0.90, 0.32, 0.25), (-0.17, 0.05, 0.33))),
        (0.20, ((-0.45, 0.10, 0.88), (-0.04, 0.01, 0.37))), (0.26, ((0.50, -0.10, 0.85), (0.10, -0.04, 0.35))),
        (0.34, ((0.90, -0.10, 0.42), (0.21, -0.09, 0.29))), (0.52, ((0.92, 0.12, 0.35), (0.23, -0.10, 0.28))),
        (0.68, ((0.55, 0.75, 0.30), (0.12, -0.05, 0.29))), (0.85, GUARD)],
}


def at_time(keys, t):
    ts = [k[0] for k in keys]
    rows = np.array([[*unit(np.array(p[0], float)), *p[1]] for _, p in keys])
    k = min(max(np.searchsorted(ts, t, side="right") - 1, 0), len(ts) - 2); h = ts[k + 1] - ts[k]; u = np.clip((t - ts[k]) / h, 0, 1)
    def slope(i):   # runs through a pose, at rest at both ends
        if i in (0, len(ts) - 1): return np.zeros(6)
        a, b = (rows[i] - rows[i - 1]) / (ts[i] - ts[i - 1]), (rows[i + 1] - rows[i]) / (ts[i + 1] - ts[i])
        return np.where(a * b > 0, 2 * a * b / np.where(a + b == 0, 1, a + b), 0)
    r = (2*u**3 - 3*u**2 + 1) * rows[k] + (u**3 - 2*u**2 + u) * h * slope(k) + (3*u**2 - 2*u**3) * rows[k + 1] + (u**3 - u**2) * h * slope(k + 1)
    return unit(r[:3]), r[3:]


for name, keys in MOVES.items():
    miss.clear()
    q = np.array([solve(128, at_time(keys, f / FPS)) for f in range(int(round(keys[-1][0] * FPS)) + 1)])
    for f in range(1, len(q)):
        flip = np.sum(q[f] * q[f - 1], axis=1) < 0; q[f][flip] *= -1
    write(name, q)
    print("%s: %.2f s, hands off the handle by at most %.1f cm" % (name, (len(q) - 1) / FPS, 100 * max(miss)))
