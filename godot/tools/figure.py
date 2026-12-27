"""Models the golfer: body, clothes, hats and shoes. (Heads come from tools/heads.py, hands from tools/hands.py, hair and beards from tools/hair.py.) Each part is described as a solid by how far any point is from its surface,
then turned into a mesh. Usage: python3 tools/figure.py <folder> [names]   then   godot --headless tools/figure.tscn -- <folder>
Needs numpy, scikit-image and fast-simplification.

The golfer stands with the feet at the origin, looking along -z, with the right hand on the +x side. Metres.
"""
import json
import sys

import fast_simplification
import numpy as np
from scipy.interpolate import PchipInterpolator
from skimage.measure import marching_cubes

BONES = ["trunk", "head", "upper_l", "fore_l", "upper_r", "fore_r", "thigh_l", "shin_l", "foot_l", "thigh_r", "shin_r", "foot_r"]
HIP, HEAD = 0.941, 1.663
SHOULDER = np.array([0.185, HIP + 0.485, 0])
ARM = np.array([0.4226, -0.9063, 0])
ELBOW = SHOULDER + ARM * 0.29
HAND = ELBOW + ARM * 0.27
LEG = np.array([[0.088, 0.911, 0], [0.094, 0.493, 0], [0.100, 0.075, 0]])


# ---------- shapes ----------
def ball(p, c, r):
    return np.linalg.norm(p - np.asarray(c), axis=-1) - r


def egg(p, c, r):
    q = (p - np.asarray(c)) / np.asarray(r)
    a = np.linalg.norm(q, axis=-1)
    b = np.linalg.norm(q / np.asarray(r), axis=-1)
    return a * (a - 1) / np.maximum(b, 1e-6)


def rod(p, a, b, ra, rb=None, flat=None):
    """A limb from a to b. flat squashes it: (axis, how much)."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    rb = ra if rb is None else rb
    ab = b - a
    t = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1)
    d = p - a - t[..., None] * ab
    if flat:
        d = d.copy()
        d[..., flat[0]] /= flat[1]
    return np.linalg.norm(d, axis=-1) - (ra + (rb - ra) * t)


def chain(p, pts, rs, k=0.006, flat=None):
    o = rod(p, pts[0], pts[1], rs[0], rs[1], flat)
    for i in range(1, len(pts) - 1):
        o = join(o, rod(p, pts[i], pts[i + 1], rs[i], rs[i + 1], flat), k)
    return o


def join(a, b, k):
    h = np.maximum(k - np.abs(a - b), 0) / k
    return np.minimum(a, b) - h * h * k / 4


def cut(a, b, k=0.002):
    """a without b"""
    h = np.maximum(k - np.abs(-b - a), 0) / k
    return np.maximum(a, -b) + h * h * k / 4


def both(a, b, k=0.002):
    return cut(a, -b, k)


def mix(a, b, t):
    return a + (b - a) * np.asarray(t)[..., None] if np.ndim(a) else a + (b - a) * t


def step(lo, hi, x):
    t = np.clip((x - lo) / (hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def side(p):
    """The same on both sides: works on the right half only."""
    q = p.copy()
    q[..., 0] = np.abs(q[..., 0])
    return q


def bumps(p, size, seed=0):
    """Soft noise between -1 and 1."""
    r = np.random.default_rng(seed)
    o = 0
    for i in range(7):
        w = r.normal(size=3)
        w /= np.linalg.norm(w)
        o = o + np.sin((p @ w) * 6.283 / size * r.uniform(0.7, 1.4) + r.uniform(0, 6.28))
    return o / 4


# ---------- the body ----------
def outline(p, rows, deep):
    """A trunk: rows of (height above the hip, half width, middle depth), rounded off."""
    y = p[..., 1] - HIP
    rows = np.array(rows, float)
    fine = np.linspace(rows[0, 0], rows[-1, 0], 200)
    rows = np.column_stack([fine] + [PchipInterpolator(rows[:, 0], rows[:, i])(fine) for i in range(1, rows.shape[1])])  # no ridges where rows meet
    w = np.interp(y, rows[:, 0], rows[:, 1])
    z = np.interp(y, rows[:, 0], rows[:, 2])
    dp = np.interp(y, rows[:, 0], rows[:, 3]) if rows.shape[1] > 3 else w * deep
    x = np.abs(p[..., 0])
    n = 2.35
    q = ((x / w) ** n + (np.abs(p[..., 2] - z) / dp) ** n) ** (1 / n)
    d = (q - 1) * np.minimum(w, dp) * 0.92
    return np.maximum(d, np.maximum(rows[0, 0] - y, y - rows[-1, 0]))


CHEST = [(-0.02, 0.150, 0.0, 0.108), (0.06, 0.146, 0.0, 0.102), (0.16, 0.140, -0.002, 0.096), (0.27, 0.152, -0.004, 0.106), (0.36, 0.164, -0.004, 0.112), (0.43, 0.160, 0.002, 0.100),
         (0.49, 0.128, 0.008, 0.078), (0.53, 0.080, 0.012, 0.060), (0.57, 0.050, 0.014, 0.050)]
HIPS = [(-0.15, 0.100, 0.004, 0.085), (-0.09, 0.158, 0.006, 0.112), (-0.02, 0.164, 0.006, 0.116), (0.05, 0.152, 0.0, 0.106), (0.10, 0.146, 0.0, 0.100)]


def torso(p, more=0.0, cap=True):
    """cap: with the round of the shoulders, for a sleeve to join on to."""
    q = side(p)
    d = outline(p, CHEST, 0.66)
    d = join(d, rod(q, (0.05, HIP + 0.525, 0.014), SHOULDER + ([-0.012, -0.012, 0.004] if cap else [-0.034, -0.004, 0.004]), 0.040, 0.052 if cap else 0.040), 0.05)
    return d - more


def arm(p, loose_top, loose_end, k=0.02):
    q = side(p)
    bicep = rod(q, SHOULDER + [0, -0.006, 0], ELBOW, 0.050 + loose_top, 0.039 + loose_top)
    return join(bicep, rod(q, ELBOW, HAND - ARM * 0.055, 0.038 + loose_end, 0.025 + loose_end), k)


def bare_arm(p):
    q = side(p)
    d = rod(q, SHOULDER, ELBOW, 0.046, 0.036)
    d = join(d, rod(q, SHOULDER + ARM * 0.08 + [0, 0, -0.008], ELBOW - ARM * 0.07 + [0, 0, -0.006], 0.038, 0.034), 0.03)
    d = join(d, rod(q, ELBOW, HAND - ARM * 0.055, 0.034, 0.0225), 0.02)
    return join(d, rod(q, ELBOW + ARM * 0.03, ELBOW + ARM * 0.10, 0.037, 0.033), 0.03)


def bare_leg(p):
    q = side(p)
    d = rod(q, LEG[0], LEG[1], 0.078, 0.050)
    d = join(d, rod(q, LEG[1], LEG[2], 0.046, 0.031), 0.03)
    d = join(d, egg(q, LEG[1] + [0.002, -0.13, 0.022], (0.042, 0.105, 0.040)), 0.04)
    return join(d, ball(q, LEG[1] + [0, 0.006, -0.016], 0.037), 0.02)


def along(p, a, b):
    """How far past a, on the way to b."""
    d = np.asarray(b) - np.asarray(a)
    return (side(p) - a) @ (d / np.linalg.norm(d))


# ---------- the head, round its own middle ----------
def skull(p):
    """The shape hair and hats are made for; tools/heads.py fits every head to it from the brow up."""
    q = side(p)
    d = egg(q, (0, 0.026, 0.008), (0.077, 0.089, 0.100))
    d = join(d, egg(q, (0, -0.034, -0.026), (0.056, 0.072, 0.060)), 0.035)
    d = join(d, rod(q, (0, -0.090, -0.060), (0.012, -0.090, -0.056), 0.017), 0.03)
    d = join(d, rod(q, (0.018, -0.086, -0.050), (0.044, -0.054, 0.0), 0.016), 0.036)
    d = join(d, ball(q, (0.041, -0.018, -0.056), 0.021), 0.030)
    return join(d, rod(q, (0.010, 0.022, -0.078), (0.040, 0.024, -0.064), 0.011), 0.018)


def neck(p):
    d = rod(p, (0, -0.05, 0.016), (0, -0.20, 0.034), 0.049, 0.054)
    d = join(d, rod(side(p), (0.045, -0.20, 0.02), (0.11, -0.235, 0.012), 0.040, 0.034), 0.05)
    return d


def shell(p, thick, noise=0.0, size=0.02, seed=1):
    return skull(p) - thick - (noise * bumps(p, size, seed) if noise else 0)


def hairline(p, front=0.052, low=-0.045):
    """Above nought where hair grows: over the forehead, round the ears and down to the neck."""
    q = side(p)
    y = np.interp(p[..., 2], [-0.10, -0.062, -0.045, -0.018, -0.008, 0.028, 0.040, 0.10], [front, front - 0.004, front - 0.022, -0.004, 0.020, 0.024, low, low])
    return p[..., 1] - y + 0.004 * np.cos(q[..., 0] * 60) * (p[..., 2] < -0.05)


def cropped(p):
    """Hair cut to stubs, and what shows between longer hair, which tools/hair.py grows."""
    return both(shell(p, 0.0005), -hairline(p, 0.060), 0.0015)


# ---------- hats ----------
def hat(kind):
    def f(p):
        q = side(p)
        x, y, z = p[..., 0], p[..., 1], p[..., 2]
        crown = egg(p, (0, 0.030, 0.009), (0.0920, 0.106, 0.1145))
        seams = 0.0009 * np.exp(-((np.abs(np.sin(np.arctan2(x, z - 0.012) * 3)) * np.hypot(x, z - 0.012)) / 0.0016) ** 2)
        lean = y - 0.040 - 0.10 * (0.0 - z) * 0.35  # the band sits a little higher in front
        if kind == "cap":
            d = both(np.maximum(crown, -(crown + 0.004)) + seams, -lean, 0.002)
            d = np.minimum(d, egg(p, (0, 0.137, 0.012), (0.008, 0.004, 0.008)))
            d = cut(d, np.maximum(egg(p, (0, 0.053, 0.120), (0.032, 0.029, 0.060)), 0.0525 - y), 0.002)  # open at the back, over the strap
            return np.minimum(d, bill(p))
        if kind == "visor":
            d = both(np.maximum(crown, -(crown + 0.004)), np.maximum(-lean, lean - 0.036), 0.003)
            return np.minimum(d, bill(p))
        if kind == "bucket":
            r = np.hypot(x / 0.092, (z - 0.012) / 0.108)
            wall = (r - np.interp(y, [0.03, 0.115], [1.03, 0.86])) * 0.09
            top = both(np.maximum(wall, -(wall + 0.004)), np.maximum(0.034 - y, y - 0.116), 0.004)
            lid = both(wall, np.maximum(0.111 - y, y - 0.116), 0.006)
            out = (r - 1.0) * 0.1
            brim = np.maximum(np.abs(y - 0.040 + out * 0.62) - 0.0028, np.maximum(out - 0.052, -out - 0.002))
            rows = 0.0006 * np.cos(np.clip(out, 0, 1) * 900)
            return np.minimum(np.minimum(top, lid), brim * 0.8 - rows * (out > 0.004))
        if kind == "beanie":
            d = both(egg(p, (0, 0.036, 0.010), (0.0955, 0.113, 0.1170)), 0.036 - y - z * 0.06, 0.004)
            a = np.arctan2(x, z - 0.014)
            cuff = both(egg(p, (0, 0.036, 0.010), (0.1000, 0.118, 0.1215)), np.maximum(0.030 - y - z * 0.06, y - 0.070 + z * 0.06), 0.008)
            d = d + 0.0010 * np.cos(a * 46)
            return np.minimum(np.minimum(d, cuff + 0.0013 * np.cos(a * 46)), ball(p, (0, 0.160, 0.014), 0.021) + 0.003 * bumps(p, 0.008, 4))
        if kind == "flat":
            u = p.copy()
            u[..., 1] = y - 0.20 * z - 1.2 * np.maximum(z - 0.02, 0) ** 2  # slopes down to the peak
            d = egg(u, (0, 0.072, 0.000), (0.1010, 0.0530, 0.1220)) - 0.0022 * bumps(p * [1, 0.6, 1], 0.075, 3) - 0.0008 * bumps(p, 0.03, 8)
            d = join(d, both(crown, np.maximum(0.036 - y, y - 0.075), 0.004), 0.010)
            d = both(d, 0.036 - y - 0.012 * step(-0.02, -0.10, z), 0.003)
            d = np.maximum(d, -(crown + 0.004))
            out = np.hypot(x / 0.071, (z + 0.066) / 0.080) - 1  # a short stiff peak
            sheet = np.abs(y - 0.0345 + 3.6 * x * x + 0.10 * (-z - 0.09)) - 0.0026
            b = np.maximum(np.maximum(sheet * 0.85, out * 0.07), z + 0.072 - 4.0 * x * x)
            d = np.minimum(join(d, b, 0.004), egg(p, (0, 0.126, 0.004), (0.0075, 0.0035, 0.0075)))
            return d
    return f


def bill(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    out = np.hypot(x / 0.080, (z + 0.075) / 0.082) - 1
    sheet = np.abs(y - 0.047 + 5.2 * x * x + 0.16 * (-z - 0.09)) - 0.0021
    return np.maximum(np.maximum(sheet * 0.85, out * 0.075), z + 0.074 - 5.0 * x * x)


def glasses(p):
    q = side(p)
    r = q - [0.032, 0.002, -0.1035]
    r = r + np.stack([np.zeros_like(q[..., 0]), np.zeros_like(q[..., 0]), -q[..., 0] ** 2 * 4.0], -1)
    k = ((np.abs(r[..., 0]) / 0.0245) ** 3 + (np.abs(r[..., 1]) / 0.0185) ** 3) ** (1 / 3) - 1
    rim = np.hypot(k * 0.0205, r[..., 2]) - 0.0017
    d = np.minimum(rim, chain(p, [(-0.009, 0.006, -0.1035), (0, 0.0085, -0.1045), (0.009, 0.006, -0.1035)], [0.0015] * 3))
    return np.minimum(d, chain(q, [(0.0565, 0.006, -0.0910), (0.0600, 0.0065, -0.0885), (0.0625, 0.0068, -0.0830)], [0.0018, 0.0021, 0.0020], 0.003))


def lenses(p):
    q = side(p)
    r = q - [0.032, 0.002, -0.1035]
    k = ((np.abs(r[..., 0]) / 0.0238) ** 3 + (np.abs(r[..., 1]) / 0.0178) ** 3) ** (1 / 3) - 1
    return np.maximum(k * 0.018, np.abs(r[..., 2] - q[..., 0] ** 2 * 4.0) - 0.0011)


# ---------- clothes ----------
def folds(p, d, how=0.0022):
    return d + how * bumps(p * [1, 0.45, 1], 0.12, 7) + how * 0.5 * bumps(p, 0.055, 9)


def collar(p, tall=0.046, thick=0.0060, out=0.018, gap=True, down=0.055):
    y = p[..., 1] - (HIP + 0.548) - (p[..., 2] - 0.014) * 0.30
    r = np.hypot(p[..., 0] / 1.0, (p[..., 2] - 0.013) / 0.96)
    low = 0.012 + down * step(0.0, 0.055, p[..., 2])  # at the back it goes on down into the shirt, or there is a slit under it; shaders/cloth.gdshader gives that part the shirt's colour
    ring = np.maximum(np.abs(r - 0.064 - out * step(tall, 0, y)) - thick, np.maximum(-y - low, y - tall))
    if gap:
        ring = cut(ring, np.maximum(np.abs(p[..., 0]) - 0.012 - 0.5 * np.maximum(y, 0), p[..., 2] + 0.02), 0.004)
    return ring


SKIRT = [(-0.40, 0.226, 0.004, 0.176), (-0.28, 0.208, 0.004, 0.158), (-0.15, 0.188, 0.005, 0.138), (-0.06, 0.172, 0.006, 0.122), (0.0, 0.162, 0.005, 0.114), (0.06, 0.150, 0.0, 0.104), (0.12, 0.143, 0.0, 0.098)]
HEM = 0.590


def skirt(p, loose, up):
    """A skirt with pleats, and the shorts under it. up: where it ends above the hip."""
    q = side(p)
    y = p[..., 1] - HIP
    a = np.arctan2(p[..., 0] / 0.17, p[..., 2] / 0.125)
    f = (a * 11 / np.pi) % 1
    pleat = np.minimum(f / 0.22, (1 - f) / 0.78)  # each lies over the next
    d = outline(p, SKIRT, 0.7) - loose + (0.0085 * pleat - 0.004) * step(-0.05, -0.20, y)
    d = np.maximum(d, -(d + 0.0080 + 0.03 * step(-0.10, -0.04, y)))
    d = both(d, HEM - p[..., 1], 0.003)
    return np.minimum(both(d, y - up, 0.003), shorts(p))


def shorts(p):
    q = side(p)
    return both(join(rod(q, LEG[0], LEG[1], 0.088, 0.062), outline(p, HIPS, 0.7), 0.04), np.maximum(HEM + 0.060 - p[..., 1], p[..., 1] - HIP + 0.02), 0.004)


def top(kind):
    def f(p):
        q = side(p)
        loose = {"sleeveless": 0.008, "fitted": 0.008, "dress": 0.008, "tee": 0.014, "polo": 0.013, "long": 0.013, "jumper": 0.022, "vest": 0.019, "hoodie": 0.026}[kind]
        bare = kind in ("sleeveless", "dress")
        more = 0.0
        if kind in ("sleeveless", "fitted", "dress"):  # a tight shirt needs room at the back of the neck
            more = 0.010 * np.exp(-((p[..., 1] - HIP - 0.505) / 0.050) ** 2 - (p[..., 0] / 0.075) ** 2) * step(0.0, 0.05, p[..., 2])
        d = torso(p, loose + more, not bare)
        t = along(p, SHOULDER, ELBOW)
        if kind in ("tee", "polo"):
            end = 0.185 if kind == "tee" else 0.170
            s = rod(q, SHOULDER + [0, -0.004, 0], ELBOW, 0.052 + loose * 0.9, 0.050 + loose)
            s = both(s, t - end, 0.004)
            if kind == "polo":
                s = np.minimum(s, both(rod(q, SHOULDER, ELBOW, 0.054 + loose * 0.9, 0.052 + loose), np.maximum(t - end - 0.004, end - 0.020 - t), 0.003))
        elif bare:
            s = both(rod(q, SHOULDER + [-0.02, 0, 0], ELBOW, 0.050, 0.050), t - 0.010, 0.006)
        elif kind == "fitted":
            s = both(rod(q, SHOULDER + [0, -0.004, 0], ELBOW, 0.056, 0.053), t - 0.105, 0.004)
            s = np.minimum(s, both(rod(q, SHOULDER, ELBOW, 0.0585, 0.0555), np.maximum(t - 0.108, 0.094 - t), 0.003))
        elif kind == "vest":
            s = both(rod(q, SHOULDER + [0, -0.004, 0], ELBOW, 0.052 + 0.011, 0.050 + 0.012), t - 0.170, 0.004)
        else:
            e = loose * 0.55
            s = arm(p, loose * 0.75, e)
            far = along(p, ELBOW, HAND)
            s = both(s, far - 0.205, 0.004)
            s = np.minimum(s, both(rod(q, ELBOW, HAND - ARM * 0.055, 0.040 + e, 0.0265 + e * 0.95), np.maximum(far - 0.212, 0.180 - far), 0.004))
        low = -0.075 if kind in ("jumper", "hoodie") else -0.030 if kind == "vest" else 0.030
        d = folds(p, join(d, s, 0.035))
        y = p[..., 1] - HIP
        # the shirt hangs over the hips, or is tucked in at the belt
        if low < 0:
            d = join(d, folds(p, outline(p, [(low - 0.02, 0.166, 0.005, 0.118), (0.0, 0.166, 0.004, 0.118), (0.10, 0.156, 0.002, 0.110), (0.24, 0.110, 0, 0.070)], 0.66) - loose * 0.6), 0.03)
            rib = both(outline(p, [(low - 0.02, 0.160, 0.005, 0.113), (0.1, 0.160, 0.004, 0.113)], 0.66) - loose * 0.72, np.maximum(low - y, y - low - 0.045), 0.004)
            d = np.minimum(both(d, low + 0.004 - y, 0.004), rib)
        elif kind == "dress":
            d = both(d, 0.07 - y, 0.003)
            d = np.minimum(join(d, both(skirt(p, 0.007, 0.115), -y - 0.05, 0.002), 0.02), skirt(p, 0.007, 0.115))
        else:
            d = both(d, low - y, 0.004)
        # room for the neck
        d = both(d, p[..., 1] - HIP - 0.548 - (p[..., 2] - 0.014) * 0.30, 0.004)
        hole = rod(p, (0, HIP + 0.50, 0.010), (0, HIP + 0.68, 0.020), 0.058)
        d = cut(d, hole, 0.004)
        if kind == "vest":
            d = cut(d, egg(q, (0.0, HIP + 0.545, -0.115), (0.050, 0.120, 0.075)), 0.004)
            under = torso(p, 0.008)
            under = both(cut(under, hole), np.maximum(HIP + 0.30 - p[..., 1], q[..., 0] - 0.10), 0.003)
            d = np.minimum(np.minimum(d, under), collar(p))
        elif kind in ("polo", "long", "sleeveless", "fitted", "dress"):
            d = np.minimum(d, collar(p, down=0.055))
            d = np.minimum(d, both(torso(p, loose + 0.0025), np.maximum(np.maximum(q[..., 0] - 0.014, HIP + 0.40 - p[..., 1]), np.maximum(p[..., 2], p[..., 1] - HIP - 0.535)), 0.002))
        elif kind == "tee":
            d = np.minimum(d, collar(p, 0.010, 0.0045, 0.006, False))
        elif kind == "jumper":
            d = np.minimum(d, collar(p, 0.018, 0.006, 0.006, False))
        elif kind == "hoodie":
            hood = join(egg(p, (0, HIP + 0.560, 0.070), (0.098, 0.050, 0.070)), rod(q, (0.070, HIP + 0.555, 0.04), (0.030, HIP + 0.485, -0.105), 0.026, 0.016), 0.03)
            hood = cut(hood, egg(p, (0, HIP + 0.615, 0.030), (0.062, 0.070, 0.070)), 0.012)
            d = np.minimum(d, hood)
            d = np.minimum(d, both(torso(p, loose + 0.006), np.maximum(np.maximum(q[..., 0] - 0.105, np.abs(p[..., 1] - HIP - 0.10) - 0.062), p[..., 2]), 0.005))
        return d
    return f


def ink(d, margin=0.002):
    """A colour's strength from the distance to its edge: the shader draws the line where it passes a half, so it comes out smooth."""
    return np.clip(0.5 - (d - margin) / 0.016, 0, 1)


def second_colour(kind):
    """Collars, cuffs and hems."""
    def f(p):
        t = along(p, SHOULDER, ELBOW)
        far = along(p, ELBOW, HAND)
        out = side(p)[..., 0]
        d = np.full(p.shape[:-1], 1.0)
        if kind in ("polo", "long", "vest", "sleeveless", "fitted", "dress"):
            d = np.minimum(d, collar(p, down=0.055))
        if kind == "fitted":
            d = np.minimum(d, np.maximum(0.094 - t, 0.2 - out))
        if kind == "tee":
            d = np.minimum(d, collar(p, 0.010, 0.0045, 0.006, False))
        if kind == "jumper":
            d = np.minimum(d, collar(p, 0.018, 0.006, 0.006, False))
        if kind == "polo":
            d = np.minimum(d, np.maximum(0.152 - t, 0.2 - out))
        if kind == "long":
            d = np.minimum(d, np.maximum(0.180 - far, 0.3 - out))
        if kind == "vest":
            d = np.minimum(d, np.maximum(np.maximum(0.085 - t, 0.19 - out), rod(side(p), SHOULDER, ELBOW, 0.085)))  # the sleeves of the shirt below, not the hips
            d = np.minimum(d, np.maximum(egg(side(p), (0.0, HIP + 0.545, -0.115), (0.050, 0.120, 0.075)), p[..., 2]))
        return ink(d)
    return f


FORK = 0.80  # where the legs of trousers part


def bottom(kind):
    def f(p):
        q = side(p)
        y = p[..., 1]
        hips = outline(p, HIPS, 0.7) - 0.006
        wide = {"trousers": (0.090, 0.066, 0.052), "slim": (0.086, 0.058, 0.040), "shorts": (0.094, 0.080, 0.07), "plus": (0.094, 0.088, 0.05)}[kind]
        legs = join(rod(q, LEG[0], LEG[1], wide[0], wide[1]), rod(q, LEG[1], LEG[2] + [0, -0.01, 0], wide[1], wide[2]), 0.02)
        end = {"trousers": 0.062, "slim": 0.088, "shorts": 0.545, "plus": 0.385}[kind]
        if kind == "plus":
            legs = join(rod(q, LEG[0], LEG[1], 0.094, 0.080), egg(q, LEG[1] + [0.002, 0.0, 0.004], (0.092, 0.125, 0.092)), 0.03)
        if kind == "slim":
            legs = join(legs, egg(q, LEG[1] + [0.002, -0.13, 0.018], (0.050, 0.11, 0.050)), 0.03)
        crease = 0.0024 * np.exp(-((q[..., 0] - 0.094) / 0.004) ** 2) * (kind == "trousers") * (y < 0.85)
        d = join(hips, legs, 0.045)
        d = folds(p, d, 0.0026) - crease
        if kind in ("trousers", "slim"):
            d = d + 0.0022 * np.sin(y * 210 + 3 * bumps(p, 0.1, 3)) * step(0.26, 0.10, y)  # gathers above the shoe
        d = both(d, np.minimum(0.006 - np.abs(p[..., 0]), FORK - y), 0.004)  # never joined below the fork, or cloth stretches from leg to leg
        d = both(d, end - y, 0.004)
        if kind == "plus":  # a band that lies over the top of the sock
            d = np.minimum(d, both(bare_leg(p) - 0.0115, np.maximum(0.366 - y, y - 0.42), 0.004))
        d = both(d, y - HIP - 0.052, 0.003)
        belt = both(outline(p, HIPS, 0.7) - 0.0165, np.abs(y - HIP - 0.040) - 0.016, 0.003)
        buckle = np.maximum(np.maximum(np.abs(p[..., 0]) - 0.022, np.abs(y - HIP - 0.040) - 0.014), np.abs(p[..., 2] + 0.121) - 0.004)
        return np.minimum(np.minimum(d, belt), buckle)
    return f


def skort(p):
    d = folds(p, skirt(p, 0.007, 0.052), 0.0012)
    return np.minimum(d, both(outline(p, HIPS, 0.7) - 0.0145, np.abs(p[..., 1] - HIP - 0.036) - 0.018, 0.003))  # its waistband


def belt_colour(p):
    y = np.abs(p[..., 1] - HIP - 0.040)
    o = np.maximum(0.0125 - outline(p, HIPS, 0.7), y - 0.0165)
    b = np.maximum(np.maximum(np.abs(p[..., 0]) - 0.0225, y - 0.0145), p[..., 2] + 0.1175)
    return np.stack([np.zeros_like(y), ink(o, 0.0005), ink(b, 0.0005)], -1)


def sock(high):
    def f(p):
        q = side(p)
        d = np.maximum(bare_leg(p) - 0.0035 - (0.001 * np.cos(np.arctan2(q[..., 0] - 0.097, p[..., 2]) * 30)), p[..., 1] - high)
        return np.minimum(d, both(bare_leg(p) - 0.006, np.abs(p[..., 1] - high + 0.012) - 0.012, 0.003))
    return f


def shoe(kind, part=0):
    def f(p):
        q = side(p)
        x, y, z = q[..., 0] - 0.103 - 0.10 * np.maximum(-q[..., 2] - 0.02, 0) * 0.35, q[..., 1], q[..., 2]
        half = np.interp(z, [-0.205, -0.19, -0.15, -0.10, -0.03, 0.03, 0.065, 0.082], [0.006, 0.028, 0.043, 0.047, 0.038, 0.035, 0.029, 0.006])
        plan = np.maximum(np.abs(x + 0.004 * step(-0.08, -0.2, z)) - half, np.maximum(-0.198 - z, z - 0.076)) * 0.9
        thick = 0.028 if kind == "trainer" else 0.020
        sole = both(plan - 0.003, np.maximum(-y, y - thick - 0.012 * step(0.0, 0.07, z) * (kind == "trainer")), 0.006)
        if kind == "golf":
            sole = np.minimum(sole, np.maximum(plan + 0.006, np.maximum(-0.0005 - y, y - 0.010)))
        height = np.interp(z, [-0.20, -0.17, -0.11, -0.05, 0.0, 0.08], [0.030, 0.056, 0.070, 0.096, 0.104, 0.104])
        d = join(egg(np.stack([x, y, z], -1), (0, 0.022, -0.118), (0.0475, 0.046, 0.084)), rod(np.stack([x, y, z], -1), (0, 0.040, 0.030), (0, 0.046, -0.085), 0.0385, 0.036), 0.03)
        d = join(d, rod(np.stack([x, y, z], -1), (0, 0.045, 0.020), (0, 0.092, 0.006), 0.040, 0.040), 0.03)
        if kind == "boot":
            d = join(d, rod(np.stack([x, y, z], -1), (0, 0.07, 0.010), (-0.001, 0.150, 0.002), 0.041, 0.044), 0.02)
            height = height + 0.055 * step(-0.09, -0.03, z)
        d = both(d, np.maximum(y - height, 0.006 - y), 0.004)
        d = cut(d, rod(np.stack([x, y, z], -1), (0, 0.075, 0.004), (0, 0.20, 0.002), 0.0335, 0.036), 0.003)
        if part:  # what sort of stuff is here
            seam = np.maximum(np.abs(z + 0.060 + 0.25 * (y - 0.06)) - 0.026, thick - y)
            return np.maximum(sole - 0.002, y - thick - 0.004 - 0.012 * step(0.0, 0.07, z) * (kind == "trainer")), laces(np.stack([x, y, z], -1), height), seam
        d = np.minimum(d, laces(np.stack([x, y, z], -1), height))
        return np.minimum(d, sole)
    return f


def laces(p, height):
    o = np.full(p.shape[:-1], 9.0)
    for i in range(4):
        z = -0.112 + i * 0.019
        top = np.interp(z, [-0.17, -0.11, -0.05], [0.0615, 0.0765, 0.0925])
        o = np.minimum(o, chain(p, [(-0.020, top - 0.010, z), (0, top, z - 0.003), (0.020, top - 0.010, z)], [0.0028] * 3, 0.004))
    return o


def shoe_colour(kind):
    def f(p):
        sole, lace, saddle = shoe(kind, 1)(p)
        return np.stack([ink(sole, 0), ink(saddle, 0) if kind == "golf" else np.zeros_like(sole), ink(lace, 0.001)], -1)
    return f


# ---------- what hands hold: where the joints of each finger go, and how thick they are; tools/hands.py bends the hands to it ----------
PINCH = {  # a card lies in the x y plane, to the left; the thumb is on its near side, +z
    "wrist": (0.064, -0.088, 0.010), "stub": (0.092, -0.140, 0.045),
    "fingers": [([(0.044, -0.016, -0.017), (0.018, 0.012, -0.022), (-0.004, 0.024, -0.0150), (-0.023, 0.029, -0.0130)], 0.0088), ([(0.050, -0.032, -0.025), (0.018, -0.008, -0.032), (-0.008, 0.003, -0.0210), (-0.030, 0.006, -0.0135)], 0.0092),
                ([(0.050, -0.050, -0.028), (0.018, -0.030, -0.036), (-0.008, -0.020, -0.0250), (-0.028, -0.017, -0.0135)], 0.0087), ([(0.046, -0.067, -0.026), (0.020, -0.051, -0.033), (0.000, -0.043, -0.0250), (-0.016, -0.039, -0.0140)], 0.0076)],
    "thumb": [(0.056, -0.074, 0.012), (0.042, -0.046, 0.0225), (0.018, -0.021, 0.0205), (-0.007, -0.002, 0.0125)], "nail": (0.10, 0.05, 1), "nails": [(0, 0, -1)] * 4}
HOLD = {  # wrapped over the rangefinder from the right: fingers across its top, thumb underneath
    "wrist": (0.054, -0.052, 0.062), "stub": (0.078, -0.105, 0.105),
    "fingers": [([(0.046, 0.022, -0.026), (0.036, 0.050, -0.040), (0.010, 0.0535, -0.040), (-0.010, 0.0495, -0.036)], 0.0076), ([(0.049, 0.022, -0.006), (0.038, 0.052, -0.016), (0.008, 0.0540, -0.016), (-0.016, 0.0490, -0.014)], 0.0087),
                ([(0.049, 0.018, 0.014), (0.038, 0.049, 0.008), (0.010, 0.0530, 0.007), (-0.012, 0.0480, 0.007)], 0.0092), ([(0.046, 0.010, 0.032), (0.037, 0.040, 0.030), (0.015, 0.0490, 0.028), (-0.004, 0.0470, 0.026)], 0.0088)],
    "thumb": [(0.052, -0.040, 0.050), (0.040, -0.050, 0.024), (0.016, -0.0525, 0.004), (-0.010, -0.0500, -0.010)], "nail": (0, -1, 0), "nails": [(0, 1, 0)] * 4}



# ---------- which bones move what ----------
def weights(p, arms=True, legs=True):
    n = len(p)
    o = np.zeros((n, len(BONES)))
    q = side(p)
    right = p[:, 0] > 0
    y = p[:, 1]
    trunk = np.ones(n)
    if arms:
        t = (q - SHOULDER) @ ARM
        near = rod(q, SHOULDER, HAND, 0.0)
        in_arm = 1 - step(0.075, 0.13, near) if arms != "only" else np.ones(n)
        # the shoulder gives gradually, from inside the chest to a hand's width down the sleeve
        a = step(-0.045, 0.075, t + (q[:, 0] - SHOULDER[0]) * 0.55) * np.maximum(in_arm, step(0.02, 0.08, q[:, 0] - 0.20))
        b = step(-0.045, 0.045, (q - ELBOW) @ ARM)
        for s, m in (("l", ~right), ("r", right)):
            o[m, BONES.index("upper_" + s)] = (a * (1 - b))[m]
            o[m, BONES.index("fore_" + s)] = (a * b)[m]
        trunk = trunk - a
    if legs:
        a = step(0.965, 0.835, y) * (trunk > 0.5)
        b = step(LEG[1][1] + 0.055, LEG[1][1] - 0.055, y)
        c = step(LEG[2][1] + 0.035, LEG[2][1] - 0.005, y)
        r = step(-0.035, 0.035, p[:, 0])
        r = r * step(0.73, FORK, y) + (p[:, 0] > 0) * (1 - step(0.73, FORK, y))
        for s, m in (("l", 1 - r), ("r", r)):
            o[:, BONES.index("thigh_" + s)] = a * m * (1 - b)
            o[:, BONES.index("shin_" + s)] = a * m * b * (1 - c)
            o[:, BONES.index("foot_" + s)] = a * m * b * c
        trunk = trunk - a
    o[:, 0] = np.maximum(trunk, 0)
    return o


def swing(p, top):
    """A skirt goes along with both legs, more with the nearer one; the shorts under it like any others."""
    o = weights(p, top, False)
    s = step(0.955, 0.80, p[:, 1]) * (o[:, 0] > 0.5)
    r = np.where(np.abs(shorts(p)) < 0.003, step(-0.02, 0.02, p[:, 0]), step(-0.055, 0.055, p[:, 0]))
    o[:, BONES.index("thigh_l")], o[:, BONES.index("thigh_r")] = s * (1 - r), s * r
    o[:, 0] -= s
    return o


def feet(p):
    o = np.zeros((len(p), len(BONES)))
    c = step(0.085, 0.13, p[:, 1])
    for s, m in (("l", p[:, 0] <= 0), ("r", p[:, 0] > 0)):
        o[m, BONES.index("foot_" + s)] = (1 - c)[m]
        o[m, BONES.index("shin_" + s)] = c[m]
    return o


def on_neck(p):  # p is round the head's middle
    o = np.zeros((len(p), len(BONES)))
    a = step(-0.185, -0.085, p[:, 1])
    o[:, 1] = a
    o[:, 0] = 1 - a
    return o


# ---------- making the meshes ----------
def parts():
    H = ((-0.12, -0.27, -0.20), (0.12, 0.20, 0.20))
    A = ((-0.50, 0.93, -0.09), (0.50, 1.52, 0.09))
    T = ((-0.48, 0.84, -0.20), (0.48, 1.62, 0.20))
    B = ((-0.24, 0.03, -0.19), (0.24, 1.02, 0.19))
    F = ((-0.19, -0.012, -0.22), (0.19, 0.18, 0.10))
    yield "hair_buzz", cropped, H, 0.0026, 9000, None, lambda p: np.stack([step(0.0, 0.009, hairline(p)), 0 * p[:, 0], 0 * p[:, 0]], -1)  # red: how far in from the edge
    for k in ("cap", "visor", "bucket", "beanie", "flat"):
        yield "hat_" + k, hat(k), ((-0.17, 0.005, -0.18), (0.17, 0.19, 0.18)), 0.0018, 7000, None, (lambda p: np.stack([np.zeros(len(p)), ink(bill(p)), np.zeros(len(p))], -1)) if k in ("cap", "visor") else None
    yield "glasses", glasses, ((-0.10, -0.03, -0.12), (0.10, 0.035, 0.04)), 0.0011, 5000, None, None
    yield "lenses", lenses, ((-0.065, -0.025, -0.115), (0.065, 0.028, -0.080)), 0.0008, 1200, None, None
    yield "arms", bare_arm, A, 0.004, 4000, lambda p: weights(p, "only", False), None
    yield "legs", bare_leg, ((-0.19, 0.05, -0.10), (0.19, 0.93, 0.10)), 0.005, 4000, lambda p: weights(p, False), None
    for k in ("tee", "polo", "long", "jumper", "vest", "hoodie"):
        c = second_colour(k)
        yield "top_" + k, top(k), T, 0.0036, 15000, lambda p: weights(p, True, False), lambda p, c=c: np.stack([np.zeros(len(p)), c(p), np.zeros(len(p))], -1)
    for k in ("sleeveless", "fitted", "dress"):
        c = second_colour(k)
        yield "top_" + k, top(k), ((-0.48, 0.55, -0.22), (0.48, 1.62, 0.22)) if k == "dress" else T, 0.0036, 21000 if k == "dress" else 15000, (lambda p: swing(p, True)) if k == "dress" else lambda p: weights(p, True, False), lambda p, c=c: np.stack([np.zeros(len(p)), c(p), np.zeros(len(p))], -1)
    yield "bottom_skort", skort, ((-0.27, 0.55, -0.22), (0.27, 1.02, 0.22)), 0.0038, 12000, lambda p: swing(p, False), None
    for k in ("trousers", "slim", "shorts", "plus"):
        yield "bottom_" + k, bottom(k), B, 0.0042, 11000, lambda p: weights(p, False), belt_colour
    yield "socks_short", sock(0.165), ((-0.17, 0.05, -0.07), (0.17, 0.18, 0.09)), 0.003, 1600, feet, None
    yield "socks_long", sock(0.40), ((-0.17, 0.05, -0.08), (0.17, 0.42, 0.10)), 0.003, 3000, lambda p: weights(p, False), None
    for k in ("golf", "trainer", "boot"):
        yield "shoes_" + k, shoe(k), F, 0.0025, 9000, feet, shoe_colour(k)


def build(f, box, size, tris, paint):
    lo, hi = np.array(box[0], float), np.array(box[1], float)
    n = np.ceil((hi - lo) / size).astype(int) + 1
    vol = np.empty(n, np.float32)
    ys, zs = lo[1] + np.arange(n[1]) * size, lo[2] + np.arange(n[2]) * size
    for i in range(0, n[0], 16):
        xs = lo[0] + np.arange(i, min(i + 16, n[0])) * size
        vol[i:i + 16] = f(np.stack(np.meshgrid(xs, ys, zs, indexing="ij"), -1))
    vol[[0, -1]] = np.maximum(vol[[0, -1]], size)
    vol[:, [0, -1]] = np.maximum(vol[:, [0, -1]], size)
    vol[:, :, [0, -1]] = np.maximum(vol[:, :, [0, -1]], size)
    v, t, _, _ = marching_cubes(vol, 0.0, spacing=(size,) * 3)
    v = v.astype(np.float32)
    if len(t) > tris:
        v, t = fast_simplification.simplify(v, t.astype(np.int32), target_count=tris, agg=5)
    v = np.asarray(v, float) + lo
    e = size * 0.6
    g = np.stack([f(v + e * a) - f(v - e * a) for a in np.eye(3)], -1)
    g /= np.maximum(np.linalg.norm(g, axis=-1, keepdims=True), 1e-9)
    # Godot wants the corners of a triangle clockwise from outside
    c = v[t]
    out = np.einsum("ij,ij->i", np.cross(c[:, 1] - c[:, 0], c[:, 2] - c[:, 0]), g[t].sum(1)) > 0
    t = np.where(out[:, None], t[:, ::-1], t)
    return v, g, t, np.clip(paint(v), 0, 1) if paint else np.zeros((len(v), 3))


if __name__ == "__main__":
    want = sys.argv[2:]
    for name, f, box, size, tris, bones, paint in parts():
        if want and name not in want:
            continue
        v, n, t, c = build(f, box, size, tris, paint)
        o = {"v": v.round(5).ravel().tolist(), "n": n.round(3).ravel().tolist(), "t": t.ravel().tolist(), "c": c.round(2).ravel().tolist()}
        if bones:
            w = bones(v)
            top4 = np.argsort(-w, 1)[:, :4]
            k = np.take_along_axis(w, top4, 1)
            k /= k.sum(1, keepdims=True)
            o["b"], o["w"] = top4.ravel().tolist(), k.round(3).ravel().tolist()
        json.dump(o, open(f"{sys.argv[1]}/{name}.json", "w"))
        print(name, len(v), len(t))
