"""Draws what clothes and skin are made of, close up: assets/textures/weave_<cloth>.png, skin.png and creases.png. Usage: python3 tools/weaves.py [names]   (needs numpy, scipy and Pillow)

Each picture repeats. Red and green: how steeply the surface rises to the right and upwards (a half is level, 0 and 1 are a slope of one in one), blue: how light it is there.
How wide a picture is in metres is in SPAN, and again in scripts/figure.gd and the shaders.
"""
import os
import sys

import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/textures/")
rng = np.random.default_rng(5)
SPAN = {"jersey": 0.016, "pique": 0.0144, "wool": 0.036, "twill": 0.0128, "tweed": 0.048, "leather": 0.024, "fleece": 0.030, "skin": 0.036, "creases": 0.50}


def grid(n):
    a = (np.arange(n) + 0.5) / n
    return np.meshgrid(a, 1 - a)  # x to the right, y up


def noise(n, size, seed=None):
    """Soft noise that repeats, lumps of about size pixels, spread of one."""
    r = rng if seed is None else np.random.default_rng(seed)
    a = gaussian_filter(r.normal(size=(n, n)), size, mode="wrap")
    return a / a.std()


def save(name, high, light):
    """high in metres"""
    n = len(high)
    px = SPAN[name] / n
    gx = (np.roll(high, -1, 1) - np.roll(high, 1, 1)) / (2 * px)
    gy = (np.roll(high, 1, 0) - np.roll(high, -1, 0)) / (2 * px)
    a = np.stack([gx * 0.5 + 0.5, gy * 0.5 + 0.5, light], -1)
    f = OUT + (name if name in ("skin", "creases") else "weave_" + name) + ".png"
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(f)
    print(name, "slopes", np.abs(gx).mean().round(3), np.abs(gy).mean().round(3), "light", light.min().round(2), light.max().round(2), os.path.getsize(f))


def stitches(n, across, up, fuzz):
    """Knitting: columns of V shapes."""
    x, y = grid(n)
    x = x + 0.10 / across * noise(n, n / across * 0.8) * 0.3
    u = x * across
    s = np.abs((u % 1) - 0.5) * 2  # 0 in the middle of a V, 1 between two
    v = (y * up - s * 0.62) % 1
    leg = np.sin(np.pi * s) ** 0.6
    yarn = leg * (0.35 + 0.65 * np.sin(np.pi * v) ** 0.7)
    return np.clip(yarn + fuzz * noise(n, 1.2), 0, 1.3)


def jersey():
    h = stitches(256, 16, 20, 0.05)
    save("jersey", h * 0.00013, 0.80 + 0.20 * h + 0.02 * noise(256, 6))


def pique():
    n = 256
    x, y = grid(n)
    u, v = x * 10, y * 12
    v2 = v + 0.5 * (np.floor(u) % 2)
    d = np.hypot((u % 1 - 0.5), (v2 % 1 - 0.5) * 0.9)
    pit = np.clip(1 - d / 0.42, 0, 1) ** 0.7
    h = 1 - pit + 0.10 * noise(n, 1.3)
    save("pique", h * 0.00022, np.clip(0.98 - 0.26 * pit + 0.025 * noise(n, 1.5), 0, 1))


def wool():
    n = 512
    h = stitches(n, 8, 10, 0.0)
    x, y = grid(n)
    # the yarn is two threads twisted round each other, with fluff
    twist = 0.5 + 0.5 * np.sin((y * 10 * 3.2 + np.abs((x * 8 % 1) - 0.5) * 7) * 2 * np.pi)
    fluff = gaussian_filter(rng.normal(size=(n, n)), (3.5, 0.7), mode="wrap") + gaussian_filter(rng.normal(size=(n, n)), (0.7, 3.5), mode="wrap")
    fluff /= fluff.std()
    h2 = h * (0.86 + 0.14 * twist) + 0.035 * fluff
    save("wool", h2 * 0.00085, np.clip(0.56 + 0.40 * h * (0.85 + 0.15 * twist) + 0.035 * fluff, 0, 1))


def twill():
    n = 256
    x, y = grid(n)
    a = (x * 16 + y * 16) % 1
    rib = np.sin(np.pi * a) ** 0.8
    step_ = 0.5 + 0.5 * np.sin((x * 32 - y * 32) * 2 * np.pi)
    h = rib * (0.75 + 0.25 * step_) + 0.06 * noise(n, 1.4)
    save("twill", h * 0.00012, np.clip(0.80 + 0.18 * h + 0.018 * noise(n, 1.0) + 0.012 * noise(n, 7), 0, 1))


def tweed():
    n = 512
    x, y = grid(n)
    col = x * 6
    zig = np.abs((col % 2) - 1) * 6  # herringbone: the ribs turn round at each column
    a = (y * 30 + zig * 1.0) % 1
    rib = np.sin(np.pi * a) ** 0.7
    fluff = noise(n, 1.0)
    h = rib + 0.16 * fluff
    dark = 0.55 + 0.45 * (a > 0.5)
    dark = gaussian_filter(dark, 1.0, mode="wrap")
    fleck = (noise(n, 1.6) > 2.7) * 1.0
    save("tweed", h * 0.00030, np.clip(dark * 0.86 + 0.045 * fluff + 0.3 * gaussian_filter(fleck, 0.7, mode="wrap"), 0, 1))


def cells(n, many, jitter=1.0):
    """Distance to the nearest line between scattered points, and which point is nearest; repeats."""
    k = int(np.sqrt(many))
    g = (np.stack(np.meshgrid(np.arange(k), np.arange(k)), -1).reshape(-1, 2) + 0.5 + rng.uniform(-0.5, 0.5, (k * k, 2)) * jitter) / k
    all_ = np.concatenate([g + [i, j] for i in (-1, 0, 1) for j in (-1, 0, 1)])
    x, y = grid(n)
    d, i = cKDTree(all_).query(np.stack([x, y], -1).reshape(-1, 2), k=2)
    return ((d[:, 1] - d[:, 0]) * k).reshape(n, n), (i[:, 0] % (k * k)).reshape(n, n), (d[:, 0] * k).reshape(n, n)


def leather():
    n = 512
    e, i, _ = cells(n, 900)
    e2, _, _ = cells(n, 5000)
    h = np.minimum(e * 3.2, 1) ** 0.7 * 0.75 + np.minimum(e2 * 2.5, 1) * 0.25 + 0.10 * noise(n, 10)
    save("leather", h * 0.00012, np.clip(0.84 + 0.15 * np.minimum(e * 4, 1) + 0.012 * noise(n, 14), 0, 1))


def fleece():
    n = 512
    h = 0.6 * noise(n, 6) + 0.55 * noise(n, 2.2) + 0.25 * noise(n, 1.0)
    save("fleece", h * 0.00014, np.clip(0.90 + 0.050 * h, 0, 1))


def skin():
    """The little lines between pores, pores, and unevenness; blue: how much blood shows."""
    n = 512
    e, _, _ = cells(n, 2300, 1.0)
    e2, _, d2 = cells(n, 520, 0.9)
    pore = np.clip(1 - d2 / 0.13, 0, 1) ** 1.5
    fine = np.minimum(e * 2.4, 1) ** 0.8
    soft = np.minimum(e2 * 1.6, 1)
    h = 0.50 * fine + 0.40 * soft - 0.9 * pore + 0.35 * noise(n, 9) + 0.55 * noise(n, 24)
    save("skin", h * 0.000075, np.clip(0.5 + 0.13 * noise(n, 30) + 0.10 * noise(n, 11) + 0.05 * noise(n, 3) - 0.22 * pore - 0.05 * (1 - fine), 0, 1))


def creases():
    """Folds of cloth that hangs on somebody: long soft ridges, sharper on top, that run into each other."""
    n = 512
    x, y = grid(n)
    h = np.zeros((n, n))
    for s, much, long_ in ((26, 1.0, 2.6), (13, 0.42, 2.2), (6.5, 0.13, 2.0)):
        for tilt in (0.75, -0.55):  # they run slantwise, both ways
            # noise stretched along a slant: shear, by whole turns so that it still repeats
            a = rng.normal(size=(n, n))
            a = gaussian_filter(a, (s, s * long_), mode="wrap")
            rows = np.round(np.arange(n) * np.sign(tilt)).astype(int)
            a = np.stack([np.roll(a[k], rows[k]) for k in range(n)])
            a /= a.std()
            b = 1 - np.abs(np.tanh(a * 1.1))  # a ridge where it passes nought
            where = np.clip(0.5 + 0.55 * noise(n, 46), 0, 1)
            h += much * gaussian_filter(b, s * 0.12, mode="wrap") ** 1.4 * where * s / 26
    h = gaussian_filter(h, 1.5, mode="wrap")
    h /= h.std()
    save("creases", h * 0.0021, np.clip(0.80 + 0.075 * h - 0.05 * np.clip(-(h - gaussian_filter(h, 10, mode="wrap")), 0, 2), 0, 1))


if __name__ == "__main__":
    for f in (jersey, pique, wool, twill, tweed, leather, fleece, skin, creases):
        if len(sys.argv) < 2 or f.__name__ in sys.argv[1:]:
            f()
