"""The hands, from the public-domain (CC0) human model of MakeHuman, bent round what they hold: a club, the scorecard, the rangefinder, or nothing.
Usage: python3 tools/hands.py <MakeHuman data folder> <folder>   then tools/figure.tscn with the same <folder>.
All are right hands; the left is a reflection. Prints where the wrist of each is: WRIST in scripts/figure.gd is that of "grip". Needs numpy and scipy.
"""
import json
import os
import sys

import numpy as np
from scipy.optimize import least_squares
from scipy.spatial.transform import Rotation as R

import figure as F
from heads import BASE, G, morph, person, normals, split, lin

D = os.path.join(sys.argv[1], "")
SIZE = 0.104  # metres to a decimetre of the model: a little large, as hands look small in gloves
SKEL = json.load(open(D + "rigs/default.mhskel"))
WEIGHTS = json.load(open(D + "rigs/default_weights.mhw"))["weights"]
v0 = morph(person((.6, .2, .2), .8, .3, 0, .3)) * [-1, 1, -1] * SIZE
joint = lambda n: v0[SKEL["joints"][n]].mean(0)
BONES = ["wrist.R"] + [f"metacarpal{i}.R" for i in range(1, 5)] + [f"finger{i}-{j}.R" for i in range(1, 6) for j in range(1, 4)]
FORE = ["lowerarm01.R", "lowerarm02.R"]
H = {b: joint(b + "____head") for b in BONES + FORE}
T = {b: joint(b + "____tail") for b in BONES + FORE}
W = np.zeros((len(v0), len(BONES)))
for i, b in enumerate(BONES):
    for k, w in WEIGHTS[b]:
        W[k, i] = w
arm = np.zeros(len(v0))
for b in FORE:
    for k, w in WEIGHTS[b]:
        arm[k] += w
quads = G["body"]
wrist0 = H["wrist.R"]
knuckle = [H[f"finger{i}-1.R"] for i in range(2, 6)]
unit = lambda a: a / np.linalg.norm(a, axis=-1, keepdims=True)
UP = unit(wrist0 - H["lowerarm02.R"])  # out along the arm
ACROSS = unit(knuckle[0] - knuckle[3])  # towards the first finger
BACK = unit(np.cross(ACROSS, knuckle[1] - wrist0))
near = ((v0 - wrist0) @ UP > -0.020) & ((W.sum(1) > 0.01) | (arm > 0.3)) & (v0[:, 0] > 0.3)
if (v0[SKEL["joints"]["finger3-3.R____tail"]].mean(0) - knuckle[1]) @ BACK > 0:  # relaxed fingers bend away from the back of the hand
    BACK = -BACK
quads = quads[near[quads].all(1)]
used, inv = np.unique(quads, return_inverse=True)
Q = inv.reshape(-1, 4)
P0 = v0[used]
WE = W[used]
WE[:, 0] += np.maximum(1 - WE.sum(1), 0)
WE /= WE.sum(1, keepdims=True)


def axes(i):
    """How a finger bends (towards the palm) and spreads."""
    b = unit(T[f"finger{i}-1.R"] - H[f"finger{i}-1.R"])
    bend = unit(np.cross(b, BACK))
    if np.dot(np.cross(bend, b), BACK) > 0:
        bend = -bend
    return bend, unit(np.cross(bend, b)), b


AX = {i: axes(i) for i in range(1, 6)}
# the thumb bends towards the palm, on the first finger's side
TH = unit(np.cross(unit(H["finger1-3.R"] - H["finger1-2.R"]), -BACK * 0.45 + ACROSS * -0.9))


def pose(x):
    """x: turn (3), shift (3), then for each finger: bend and spread at the knuckle, bend at the other two; the thumb has a turn of three at its root."""
    M = {}
    g = R.from_rotvec(x[:3]).as_matrix()
    root = lambda p: (p - wrist0) @ g.T + x[3:6]
    M["wrist.R"] = (g, x[3:6] - g @ wrist0)

    def child(parent, at, rot):
        A, t = M[parent]
        return A @ rot, A @ (at - rot @ at) + t
    for i in range(1, 5):  # the palm cups a little towards the little finger
        M[f"metacarpal{i}.R"] = child("wrist.R", H[f"metacarpal{i}.R"], R.from_rotvec(AX[i + 1][0] * x[6] * [0, 0, .12, .3][i - 1]).as_matrix())
    for i in range(2, 6):
        bend, spread, _ = AX[i]
        a = x[7 + (i - 2) * 4:11 + (i - 2) * 4]
        M[f"finger{i}-1.R"] = child(f"metacarpal{i - 1}.R", H[f"finger{i}-1.R"], (R.from_rotvec(spread * a[1]) * R.from_rotvec(bend * a[0])).as_matrix())
        for j in (2, 3):
            M[f"finger{i}-{j}.R"] = child(f"finger{i}-{j - 1}.R", H[f"finger{i}-{j}.R"], R.from_rotvec(bend * a[j]).as_matrix())
    a = x[23:28]
    M["finger1-1.R"] = child("wrist.R", H["finger1-1.R"], R.from_rotvec(a[:3]).as_matrix())
    for j in (2, 3):
        M[f"finger1-{j}.R"] = child(f"finger1-{j - 1}.R", H[f"finger1-{j}.R"], R.from_rotvec(TH * a[j + 1]).as_matrix())
    return M


def at(M, b, p):
    A, t = M[b]
    return A @ p + t


def joints(M, i):
    return np.array([at(M, f"finger{i}-1.R", H[f"finger{i}-1.R"]), at(M, f"finger{i}-2.R", H[f"finger{i}-2.R"]), at(M, f"finger{i}-3.R", H[f"finger{i}-3.R"]), at(M, f"finger{i}-3.R", T[f"finger{i}-3.R"])])


def skin(M, P, w):
    o = np.zeros_like(P)
    for k, b in enumerate(BONES):
        A, t = M[b]
        o += w[:, k:k + 1] * (P @ A.T + t)
    return o


LO = np.concatenate([np.full(6, -9), [0], np.tile([-0.2, -0.25, 0.0, 0.0], 4), [-1.1, -1.1, -1.1, -0.5, -0.3]])
HI = np.concatenate([np.full(6, 9), [1], np.tile([1.65, 0.25, 1.9, 1.35], 4), [1.1, 1.1, 1.1, 0.9, 1.2]])


def natural(x, much=1.0):
    f = x[7:23].reshape(4, 4)
    return np.concatenate([f[:, 1] * 0.012, (f[:, 3] - f[:, 2] * 0.62) * 0.006, np.diff(f[:, 0]) * 0.004, np.diff(f[:, 2]) * 0.004, x[23:26] * 0.004, x[26:28] * 0.002]) * much


def solve(cost, start):
    best = None
    for s in start:
        r = least_squares(cost, np.clip(s, LO + 1e-4, HI - 1e-4), bounds=(LO, HI), max_nfev=120)
        if best is None or r.cost < best.cost:
            best = r
    return best


def begin(frame, wrist, bent=0.8):
    """frame: where the first finger's side, the arm's far end and the back of the hand should point."""
    want = np.array(frame, float)
    have = np.stack([ACROSS, unit(knuckle[1] - wrist0), BACK])
    g = R.align_vectors(want, have)[0].as_rotvec()
    return np.concatenate([g, wrist, [0.5], np.tile([bent, 0, bent, bent * 0.6], 4), [0, 0, 0, 0.2, 0.2]])


ROUND = [(-0.030, -0.006), (-0.003, -0.032), (0.0215, -0.0175), (0.0225, 0.008)]  # the joints of a finger, seen down the club
RAD = 0.0128  # of the grip of a club


def grip_cost(x):
    M = pose(x)
    e = []
    ys = []
    for i in range(2, 6):
        J = joints(M, i)
        for k in range(4):
            e += list((J[k][[0, 2]] - np.array(ROUND[k]) * (0.93 if i == 5 else 1)) * [0.5, 0.8, 0.9, 0.7][k])
        for (a, b), r in zip(((1, 2), (2, 3)), (0.0092, 0.0080)):
            m = (J[a] + J[b]) / 2
            e.append(np.hypot(m[0], m[2]) - RAD - r * (0.88 if i == 5 else 1))
        ys.append(J[1][1])
    e.append(np.mean(ys))
    w = at(M, "wrist.R", wrist0)
    e.append((np.arctan2(w[0], w[2]) + 0.27) * 0.04)
    k = at(M, "wrist.R", knuckle[1])
    d = unit(w - k)
    e.append((np.arccos(np.clip(d[1], -1, 1)) - np.radians(44)) * 0.16)
    J = joints(M, 1)  # the thumb lies down the shaft, a little over to the far side
    m = (J[2] + J[3]) / 2
    e += [np.hypot(m[0], m[2]) - RAD - 0.0085, np.hypot(J[2][0], J[2][2]) - RAD - 0.0105, (np.arctan2(J[3][0], J[3][2]) - 0.35) * 0.012, (unit(J[3] - J[2])[1] + 0.97) * 0.02]
    v = skin(M, P0[::2], WE[::2])
    inside = np.maximum(RAD + 0.0002 - np.hypot(v[:, 0], v[:, 2]), 0) * (np.abs(v[:, 1]) < 0.12)
    return np.concatenate([np.array(e) * 1000, natural(x, 1000), inside * 700])


def points_cost(h):
    f = [np.array(p) for p, _ in (h["fingers"] if h is F.PINCH else h["fingers"][::-1])]  # HOLD begins with the little finger

    def cost(x):
        M = pose(x)
        e = []
        for i in range(2, 6):
            e.append((joints(M, i) - f[i - 2]) * np.array([0.5, 0.6, 1.0, 1.3])[:, None])
        e.append((joints(M, 1)[1:] - np.array(h["thumb"])[1:]) * np.array([0.3, 0.8, 1.3])[:, None])
        e.append((at(M, "wrist.R", wrist0) - h["wrist"])[None] * 0.25)
        return np.concatenate([np.concatenate(e).ravel() * 1000, natural(x, 600)])
    return cost


def rest(grip):
    """An empty hand: the fingers hang half open, more so towards the first."""
    x = grip.copy()
    x[7:23] = np.array([[.42, .02, .42, .25], [.52, 0, .52, .30], [.60, 0, .60, .34], [.66, -.03, .66, .36]]).ravel()
    x[23:28] = [0, 0, 0, .15, .25]
    return x


def carry(grip):
    """A club carried at your side in one hand: as "grip", but the thumb closes over the front to meet the fingers."""
    J = [joints(pose(grip), i) for i in (2, 3)]
    y = (J[0][3] + J[1][3])[1] / 2

    def whole(a):
        x = grip.copy()
        x[23:28] = a
        return x

    def cost(a):
        x = whole(a)
        M = pose(x)
        t = joints(M, 1)
        tip, last = t[3], t[2]
        e = [(tip - [0.0265, y, 0.0225]) * [1, 0.8, 1] * 1000, (last - [0.004, y - 0.004, 0.0310]) * [0.5, 0.4, 0.9] * 1000]
        v = skin(M, P0, WE)
        me = WE[:, BONES.index("finger1-3.R")] + WE[:, BONES.index("finger1-2.R")] > 0.5
        e.append(np.maximum(RAD + 0.0003 - np.hypot(v[me, 0], v[me, 2]), 0) * 700)
        for i in (0, 1):  # and it lies on the fingers, not in them
            for q in (J[i][3], (J[i][3] + J[i][2]) / 2):
                e.append(np.maximum(0.0078 - np.linalg.norm(v[me] - q, axis=1), 0) * 500)
        return np.concatenate([*e, a[:3] * 1.5, a[3:] * 1.0])
    best = min((least_squares(cost, s, bounds=(LO[23:28], HI[23:28]), max_nfev=200) for s in ([0, 0, 0, .3, .5], [.5, 0, .4, .4, .6], [-.5, .3, 0, .3, .6], [0, -.5, .5, .5, .5])), key=lambda r: r.cost)
    print("carry", round(best.cost, 2), best.x.round(2), joints(pose(whole(best.x)), 1).round(4).tolist())
    return whole(best.x)


def write(name, x, folder):
    M = pose(x)
    v = skin(M, P0, WE)
    w = at(M, "wrist.R", wrist0)
    out_ = M["wrist.R"][0] @ -UP  # back up the arm
    # the wrist goes over into the round end of the forearm
    s = (v - w) @ out_
    r = v - w - s[:, None] * out_
    size = np.linalg.norm(r, axis=1)
    f = F.step(-0.028, 0.004, s) * F.step(0.055, 0.04, size)
    round_ = np.interp(s, [-0.03, -0.004, 0.006, 0.030], [0.0262, 0.0234, 0.0212, 0.0150])
    v = v + r / np.maximum(size, 1e-6)[:, None] * ((round_ - size) * f)[:, None]
    # nails and warm places
    c = np.zeros((len(v), 3))
    for i in range(1, 6):
        b = f"finger{i}-3.R"
        J = joints(M, i)
        d = unit(H[b] - T[b])
        L = np.linalg.norm(T[b] - H[b])
        t = (P0 - H[b]) @ -d / L
        me = WE[:, BONES.index(b)] > 0.5
        c[:, 0] = np.maximum(c[:, 0], me * F.step(0.3, 1.0, t) * 0.55)
        for k in (0, 1, 2):
            c[:, 0] = np.maximum(c[:, 0], 0.5 * np.exp(-(np.linalg.norm(v - J[k], axis=1) / 0.011) ** 2))
    v, q, (e,) = split(v, Q)
    c = lin(c, Q, e)
    c[:, 2] = nails(lin(P0, Q, e), lin(WE, Q, e))
    n = normals(v, q)
    t = np.concatenate([q[:, [0, 1, 2]], q[:, [0, 2, 3]]])
    # outward is away from the nearest bone: judge by the volume
    vol = np.einsum("ij,ij->i", v[t[:, 0]] - v.mean(0), np.cross(v[t[:, 1]] - v.mean(0), v[t[:, 2]] - v.mean(0))).sum()
    if vol < 0:
        n = -n
    out = np.einsum("ij,ij->i", np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), n[t].sum(1)) > 0
    t = np.where(out[:, None], t[:, ::-1], t)
    o = {"v": v.round(5).ravel().tolist(), "n": n.round(3).ravel().tolist(), "t": t.ravel().tolist(), "c": np.clip(c, 0, 1).round(2).ravel().tolist()}
    if folder:
        json.dump(o, open(f"{folder}/hand_{name}.json", "w"))
    m = (at(M, "wrist.R", wrist0) + joints(M, 3)[0] * 2) / 3  # where a glove has its mark
    b = M["wrist.R"][0] @ BACK
    m = m + b * max((v[np.linalg.norm(np.cross(v - m, b), axis=1) < 0.006] - m) @ b)
    print("  mark", m.round(4).tolist(), b.round(3).tolist(), (-out_).round(3).tolist())
    k = joints(M, 3)[0]
    print(name, len(v), len(t), "wrist", w.round(4).tolist(), "arm", out_.round(3).tolist(), "knuckle", k.round(4).tolist(), "back", (M["wrist.R"][0] @ BACK).round(3).tolist())
    return v, t



def nails(p, w):
    """Which points of the straight hand are on a nail."""
    o = np.zeros(len(p))
    for i in range(1, 6):
        b = f"finger{i}-3.R"
        me = w[:, BONES.index(b)] > 0.6
        d = unit(T[b] - H[b])
        t = (p - H[b]) @ d
        top = t[me].max()
        side = AX[i][0] if i > 1 else TH
        side = unit(side - d * (side @ d))
        up = unit(np.cross(d, side))
        if up @ BACK < 0 and i > 1:
            up = -up
        q = p - H[b] - np.outer(t, d)
        wide = np.abs(q[me] @ side).max()
        long_ = top * (0.44 if i > 1 else 0.42)
        u = ((t - (top - long_ * 0.62)) / (long_ * 0.62)) ** 4 + (q @ side / (wide * 0.74)) ** 4
        o = np.maximum(o, me * (q @ up > 0) * np.clip((1.12 - u) * 3, 0, 1))
    return o


if __name__ == "__main__":
    # over the shaft from the outside: knuckles at -x, the thumb's side down the club, the arm up and forward
    g = solve(grip_cost, [begin([[0.1, -0.75, -0.6], [-0.35, -0.7, -0.7], [-0.9, 0.1, 0.3]], [-0.012, 0.075, 0.055], b) for b in (0.6, 0.95, 1.2)])
    print("grip", round(g.cost, 2))
    np.set_printoptions(precision=2, suppress=True)
    print(g.x)
    write("grip", g.x, sys.argv[2])
    write("rest", rest(g.x), sys.argv[2])
    write("carry", carry(g.x), sys.argv[2])
    for name, h, fr in (("pinch", F.PINCH, [[-0.3, 0.9, 0], [-0.6, 0.7, 0], [0.5, 0.3, -0.8]]), ("hold", F.HOLD, [[0, 0.1, 0.95], [0, 0.9, -0.3], [0.95, 0, 0.1]])):
        g = solve(points_cost(h), [begin(fr, h["wrist"], b) for b in (0.4, 0.8)])
        print(name, round(g.cost, 2))
        write(name, g.x, sys.argv[2])
