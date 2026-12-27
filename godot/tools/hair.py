"""Grows the hair and the beards: thin ribbons, each with a few dozen hairs drawn on it. Usage: python3 tools/hair.py <folder> [styles]   (needs numpy, scipy and Pillow; beards need the fuzz_*.json of tools/heads.py there; "beards" makes those of every face it finds)

Every ribbon starts on the scalp and walks along the way the hair is combed, keeping off the skull. Writes hair_<style>.json for tools/figure.tscn,
and with the word "strands" the picture assets/textures/strands.png.
"""
import json
import os
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import figure as F

rng = np.random.default_rng(7)
TEXTURES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../assets/textures/")
CROWN = np.array([0.012, 0.112, 0.040])


def unit(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def body(p):
    return np.minimum(F.skull(p), F.neck(p) - 0.004)


def grad(f, p, e=1e-3):
    return unit(np.stack([f(p + a) - f(p - a) for a in np.eye(3) * e], -1))


def flat(d, n):
    return unit(d - n * (d * n).sum(-1, keepdims=True))


def on_scalp(p):
    for _ in range(5):
        p = p - grad(F.skull, p) * F.skull(p)[:, None]
    return p


def roots(n, low=-0.045, front=0.056):
    """Points on the scalp where hair grows, evenly spread, thinning out at the edge."""
    d = unit(rng.normal(size=(n * 6, 3)))
    p = on_scalp(d * 0.09 + [0, 0.026, 0.008])
    h = F.hairline(p, front, low)
    ear = np.linalg.norm((p - np.array([0, -0.004, 0.012])) / [1, 0.030, 0.022] * [0, 1, 1], axis=1) < 1
    keep = (h > rng.exponential(0.0035, len(p)) - 0.0005) & ~ear
    p = p[keep]
    # best of a few: even spacing without a grid
    return p[:n]


def ribbons(p, way, length, steps, wide, lift, wild=0.15, fall=0.0, stay=0.0, curl=0.0, turns=5.0, clump=0.0, keep_in=None):
    """way(p, t): where the hair is combed to. lift(p, t): how far off the skull it lies. stay: how strongly it is held there."""
    n = len(p)
    length = np.broadcast_to(length, n) * rng.uniform(0.75, 1.12, n)
    e = unit(rng.normal(size=(n, 3)))
    layer = rng.random(n)
    pts = [p + grad(F.skull, p) * 0.0004]
    d = None
    q = pts[0]
    for k in range(steps):
        t = (k + 1) / steps
        nrm = grad(body, q)
        w = unit(way(q, t) + e * wild)
        w = unit(w + np.array([0, -1.0, 0]) * fall * t)
        d = w if d is None else unit(d * 0.45 + w * 0.55)
        q = q + d * (length / steps)[:, None]
        off = lift(q, t) * (0.40 + 0.60 * layer)
        s = body(q)
        nrm = grad(body, q)
        q = q + nrm * (np.maximum(off - s, 0) - stay * np.maximum(s - off, 0))[:, None]
        pts.append(q)
    c = np.stack(pts, 1)
    if curl:
        t = np.linspace(0, 1, steps + 1)[None, :, None]
        a = (t[..., 0] * turns * 2 * np.pi * rng.uniform(0.8, 1.2, n)[:, None] + rng.random(n)[:, None] * 6.3)
        s1 = grad(body, c)
        s2 = unit(np.cross(s1, np.gradient(c, axis=1)))
        r = curl * np.minimum(t * 4, 1)
        c = c + (s1 * np.cos(a)[..., None] + s2 * np.sin(a)[..., None]) * r
    return c, np.broadcast_to(wide, n) * rng.uniform(0.7, 1.3, n), layer


def mesh(parts, name, folder, soft=0.55, out=None, kinds=None, cols=(0, 8)):
    V, N, T, C, UV, TG, U2 = [], [], [], [], [], [], []
    k0 = 0
    for c, wide, layer, *own in parts:  # own: how far each point hangs loose from the tie, 0 to 1, for a tail; and for hair that is not to thin out, which way each point faces and the part of the drawn hairs to use
        n, m = c.shape[:2]
        U2.append(np.repeat(np.broadcast_to(own[0] if own else 0.0, (n, m)).ravel(), 2))
        own = own[1:]
        d = unit(np.gradient(c, axis=1))
        nrm = own[0] if own else grad(body, c, 0.004) if out is None else np.broadcast_to(out[:, None], c.shape)
        x = unit(np.cross(d, nrm))
        roll = rng.uniform(-0.55, 0.55, n)[:, None, None]  # ribbons do not lie quite flat
        x = unit(x + nrm * roll)
        t = np.linspace(0, 1, m)
        half = (wide[:, None] * (np.ones(m) if own else np.interp(t, [0, 0.15, 0.7, 1], [0.75, 1, 0.9, 0.45])) / 2)[..., None]
        v = np.stack([c - x * half, c + x * half], 2)
        face = unit(np.cross(x, d))
        face *= np.sign((face * nrm).sum(-1, keepdims=True) + 1e-9)
        nn = unit(nrm * soft + face * (1 - soft))
        nn = np.stack([unit(nn - x * 0.35), unit(nn + x * 0.35)], 2)  # rounded, not flat
        col = rng.integers(*cols, n)
        flip = rng.random(n) < 0.5
        u0 = (col + 0.02 + 0.96 * flip) / 8
        u1 = (col + 0.98 - 0.96 * flip) / 8
        uv = np.stack([np.stack([np.broadcast_to(u0[:, None], (n, m)), np.broadcast_to(t, (n, m))], -1), np.stack([np.broadcast_to(u1[:, None], (n, m)), np.broadcast_to(t, (n, m))], -1)], 2)
        if own:
            uv[..., 1] = own[1][0] + (own[1][1] - own[1][0]) * uv[..., 1]
        tone = rng.random(n)
        co = np.stack([np.broadcast_to(tone[:, None], (n, m)), np.broadcast_to(layer[:, None], (n, m)), np.broadcast_to(t, (n, m))], -1)
        V.append(v.reshape(-1, 3)); N.append(nn.reshape(-1, 3)); UV.append(uv.reshape(-1, 2)); C.append(np.repeat(co, 2, 1).reshape(-1, 3)); TG.append(np.repeat(d, 2, 1).reshape(-1, 3))
        i = (np.arange(n)[:, None] * m + np.arange(m - 1)).ravel() * 2 + k0
        T.append(np.concatenate([np.stack([i, i + 1, i + 2], -1), np.stack([i + 1, i + 3, i + 2], -1)]))
        k0 += n * m * 2
    V, N, T, C, UV, TG = (np.concatenate(a) for a in (V, N, T, C, UV, TG))
    o = {"v": V.round(5).ravel().tolist(), "n": N.round(3).ravel().tolist(), "t": T.ravel().tolist(), "c": C.round(2).ravel().tolist(), "uv": UV.round(4).ravel().tolist(), "along": TG.round(3).ravel().tolist()}
    loose = np.concatenate(U2)
    if loose.any():
        o["uv2"] = np.stack([loose, 0 * loose], -1).round(3).ravel().tolist()
    if kinds is not None:
        o["uv2"] = np.repeat(kinds, len(V) // len(kinds), 0).round(2).ravel().tolist()
    json.dump(o, open(f"{folder}/{name}.json", "w"))
    print(name, len(V), len(T))


def from_crown(p, t):
    return flat(p - CROWN, grad(F.skull, p))


def styles():
    st = F.step
    top = lambda p: st(0.045, 0.095, p[..., 1])

    edge = lambda p: 0.50 + 0.50 * st(0.0, 0.020, F.hairline(p))  # cut shorter towards the neck and the temples

    def short():
        p = roots(8500)
        def way(q, t):
            d = from_crown(q, t)
            up = top(q)[:, None]
            brow = st(-0.045, -0.080, q[:, 2:3])
            return d * (1 - 0.6 * up) + (np.array([0.75, 0.15, -0.45]) + brow * np.array([0.25, 0.75, 0.35])) * up + np.array([0, -0.5, 0.25]) * (1 - up)
        L = (0.015 + 0.030 * top(p)) * edge(p)
        return [ribbons(p, way, L, 4, 0.0034, lambda q, t: 0.0035 + (0.013 * top(q)) * t ** 0.7, wild=0.26, stay=0.4)]

    def parting():
        p = roots(6500, front=0.059)
        side = np.where(p[:, 0] > -0.036, 1.0, -1.0)
        def way(q, t):
            up = top(q)[:, None]
            brow = st(-0.040, -0.080, q[:, 2:3])
            back = np.array([0, 0, 1.0]) * (0.45 + 0.35 * t + 0.35 * brow)
            across = np.stack([side, 0 * side, 0 * side], -1)
            return (across + back) * up + np.array([0, -1.0, 0.75]) * (1 - up)
        L = (0.024 + 0.055 * top(p)) * edge(p)
        def lift(q, t):
            big = np.exp(-((q[:, 2] + 0.075) / 0.045) ** 2)
            return 0.0040 + top(q) * (0.006 + 0.009 * big * np.sin(np.pi * min(t * 0.9 + 0.1, 1)))
        return [ribbons(p, way, L, 5, 0.0045, lift, wild=0.10, stay=0.6)]

    def curly():
        p = roots(3600, front=0.054)
        out = lambda q, t: grad(F.skull, q) + from_crown(q, t) * 0.55 + np.array([0, -0.15, 0])
        L = 0.030 + 0.022 * top(p)
        return [ribbons(p, out, L, 9, 0.0044, lambda q, t: 0.002 + 0 * q[:, 0], wild=0.75, curl=0.0042, turns=2.6)]

    def long():
        p = roots(3000, low=-0.055, front=0.058)
        side = np.where(p[:, 0] > 0.004, 1.0, -1.0)
        def way(q, t):
            y = q[:, 1:2]
            up = st(0.02, 0.085, y)
            a = np.stack([side * 0.9, 0 * side - 0.25, 0.55 + 1.1 * st(-0.035, -0.075, q[:, 2])], -1)
            # hang down behind the ears, and close in a little at the ends
            behind = np.clip((0.012 - q[:, 2:3]) * 18, 0, 1.2)
            hang = np.concatenate([0 * y, 0 * y - 1, behind], -1)
            return a * up + hang * (1 - up)
        L = np.clip(0.135 + (p[:, 1] - 0.0) * 1.35, 0.09, 0.32)
        return [ribbons(p, way, L, 13, 0.0125, lambda q, t: 0.0050 + 0.013 * st(0.03, -0.03, q[:, 1]) + 0.004 * top(q), wild=0.10, stay=0.35, fall=0.4, curl=0.0016, turns=1.5)]

    def to_point(at, n, front, over=0.0):
        """Combed to one place. over: hair from the front goes that much higher first, not across the forehead."""
        aim = lambda q: at + np.array([0, 1.0, 0]) * over * st(0.045, -0.050, q[:, 2:3])
        p = roots(n, low=-0.05, front=front)
        L = np.linalg.norm(p - at, axis=1) * (1.13 + (0.22 * st(0.045, -0.050, p[:, 2]) if over else 0))
        c, w, l = ribbons(p, lambda q, t: flat(aim(q) - q, grad(F.skull, q)) * 1.0 + (at - q) * 4 * t * (1 - st(0.045, -0.050, q[:, 2:3]) * (over > 0)), L, 7, 0.0095, lambda q, t: 0.0045 + 0.002 * np.sin(np.pi * t), wild=0.035, stay=0.8)
        w8 = np.linspace(0, 1, c.shape[1])[None, :, None] ** 3
        c = c * (1 - w8) + (at + (c - at) * 0.12) * w8
        return c, w, l

    def ponytail():
        at = np.array([0, 0.045, 0.121])
        n = 420
        a = rng.random(n) * 6.283
        r = np.sqrt(rng.random(n))
        t = np.linspace(0, 1, 13)
        path = np.stack([0 * t, np.interp(t, [0, 0.12, 0.3, 1], [0.0, 0.004, -0.024, -0.195]), np.interp(t, [0, 0.12, 0.3, 0.7, 1], [0, 0.020, 0.038, 0.034, 0.018])], -1) + at
        thick = np.interp(t, [0, 0.2, 0.55, 0.85, 1], [0.008, 0.021, 0.024, 0.016, 0.005])
        c = path[None] + np.stack([np.cos(a)[:, None] * r[:, None] * thick, 0 * a[:, None] * t, np.sin(a)[:, None] * r[:, None] * thick], -1)
        c += rng.normal(0, 0.0012, (n, 1, 3)) * t[None, :, None] * 3 + 0.002 * np.sin(t[None, :, None] * 9 + a[:, None, None]) * t[None, :, None]
        c = c[:, :, :] * 1.0
        c[:, 1:] = c[:, 1:] + (c[:, 1:] - c[:, :-1]) * 0
        return [to_point(at, 3000, 0.058), (c, rng.uniform(0.007, 0.012, n), r, st(0, 0.3, t))]

    def bun():
        at = np.array([0, 0.090, 0.104])
        n = 620
        ax = unit(rng.normal(size=(n, 3)) * [0.5, 0.35, 0.5] + unit(np.array([0, 0.3, 0.95])) * 1.0)
        s = unit(np.cross(ax, rng.normal(size=(n, 3))))
        u = np.cross(ax, s)
        t = np.linspace(0, 1, 11)
        r = 0.028 + 0.007 * rng.random(n)
        tilt = rng.uniform(-0.6, 0.6, n)
        an = t * 3.6
        c = (s[:, None] * np.cos(an)[None, :, None] + u[:, None] * np.sin(an)[None, :, None]) * (r * np.cos(tilt))[:, None, None] + (ax * (r * np.sin(tilt))[:, None])[:, None]
        c = c * [1.05, 0.95, 0.95] + at + np.array([0, 0.006, 0.010])
        return [to_point(at, 3000, 0.058), (c, rng.uniform(0.006, 0.010, n), (r - 0.028) / 0.007)]

    def bob():
        """To the jaw, with a fringe swept to one side, turned in at the ends."""
        p = roots(3400, low=-0.052, front=0.058)
        side = np.where(p[:, 0] > -0.030, 1.0, -1.0)
        def way(q, t):
            y = q[:, 1:2]
            up = st(0.015, 0.085, y)
            a = np.stack([side * 1.0, 0 * side - 0.30, 0.30 + 0.9 * st(-0.045, -0.080, q[:, 2])], -1)
            behind = np.clip((0.000 - q[:, 2:3]) * 16, 0, 1.0)
            hang = np.concatenate([-np.sign(q[:, 0:1]) * 0.9 * st(-0.06, -0.10, y), 0 * y - 1, behind], -1)
            return a * up + hang * (1 - up)
        L = np.clip(0.082 + p[:, 1] * 1.28, 0.028, 0.225)
        return [ribbons(p, way, L, 12, 0.0120, lambda q, t: 0.0055 + 0.016 * st(0.04, -0.03, q[:, 1]) * st(-0.13, -0.09, q[:, 1]) + 0.005 * top(q), wild=0.06, stay=0.40, fall=0.3)]

    def waves():
        """Over the shoulders, in waves."""
        p = roots(2500, low=-0.055, front=0.058)
        side = np.where(p[:, 0] > 0.022, 1.0, -1.0)
        def way(q, t):
            y = q[:, 1:2]
            up = st(0.02, 0.085, y)
            a = np.stack([side * 0.9, 0 * side - 0.25, 0.50 + 1.1 * st(-0.035, -0.075, q[:, 2])], -1)
            behind = np.clip((0.018 - q[:, 2:3]) * 18, 0, 1.2)
            return a * up + np.concatenate([0 * y, 0 * y - 1, behind], -1) * (1 - up)
        L = np.clip(0.165 + p[:, 1] * 1.40, 0.10, 0.36)
        c, w, l = ribbons(p, way, L, 16, 0.0130, lambda q, t: 0.0060 + 0.018 * st(0.03, -0.04, q[:, 1]) + 0.004 * top(q), wild=0.08, stay=0.35, fall=0.4)
        t = np.linspace(0, 1, c.shape[1])[None, :]
        a = np.arctan2(p[:, 0], p[:, 2])[:, None]  # neighbours wave together
        wave = 0.0075 * np.clip(t * 2.2 - 0.6, 0, 1) * np.sin(c[..., 1] * 95 + 1.7 * np.sin(a * 3))
        out = unit(c * [1, 0, 1])
        c = c + out * (wave + 0.004 * np.clip(t * 2.2 - 0.6, 0, 1))[..., None]
        return [(c, w, l)]

    def tail(path, thick, n, wide=(0.007, 0.012), loose=None):
        a, r = rng.random(n) * 6.283, np.sqrt(rng.random(n))
        c = path[None] + np.stack([np.cos(a)[:, None] * r[:, None] * thick, 0 * a[:, None] * thick, np.sin(a)[:, None] * r[:, None] * thick], -1)
        t = np.linspace(0, 1, len(path))
        c += rng.normal(0, 0.0012, (n, 1, 3)) * t[None, :, None] * 3 + 0.002 * np.sin(t[None, :, None] * 9 + a[:, None, None]) * t[None, :, None]
        return c, rng.uniform(*wide, n), r, st(0, 0.2, t) if loose is None else loose

    def low():
        """A long ponytail from the nape: under every hat."""
        at = np.array([0, -0.026, 0.112])
        t = np.linspace(0, 1, 15)
        path = np.stack([0 * t, np.interp(t, [0, 0.08, 0.25, 1], [0.0, -0.002, -0.040, -0.300]), np.interp(t, [0, 0.10, 0.3, 0.5, 0.7, 1], [0, 0.011, 0.018, 0.032, 0.047, 0.064])], -1) + at
        return [to_point(at, 3000, 0.058, 0.13), tail(path, np.interp(t, [0, 0.12, 0.5, 0.85, 1], [0.009, 0.019, 0.022, 0.015, 0.005]), 440)]

    def plait():
        """Three strands laid over each other, tied, with a tuft at the end."""
        at = np.array([0, -0.022, 0.110])
        m = 46
        t = np.linspace(0, 1, m)
        path = np.stack([0 * t, np.interp(t, [0, 0.06, 0.2, 1], [0.0, -0.004, -0.036, -0.250]), np.interp(t, [0, 0.08, 0.25, 0.45, 0.7, 1], [0, 0.009, 0.013, 0.023, 0.040, 0.057])], -1) + at
        o = [to_point(at, 3000, 0.058, 0.13)]
        slim = np.interp(t, [0, 0.08, 0.6, 0.93, 1], [0.60, 1, 0.88, 0.66, 0.36])

        def rope(mid, r, n, wide, v):
            """Hairs all round a line, facing away from it, over a denser inside."""
            d = unit(np.gradient(mid, axis=0))
            s1 = unit(np.cross(d, [0, 0, 1.0]))
            s2 = np.cross(d, s1)
            a = (np.arange(n) + rng.uniform(-0.3, 0.3, n)) / n * 2 * np.pi
            face = np.cos(a)[:, None, None] * s1 + np.sin(a)[:, None, None] * s2
            deep = np.where(np.arange(n) % 3 == 0, 0.72, rng.uniform(0.93, 1.06, n))
            return mid + face * (r * deep[:, None])[..., None], np.full(n, wide) * np.where(deep < 0.8, 1.6, 1.0), np.where(deep < 0.8, 0.25, deep - 0.1), st(0, 0.2, t), face, v

        for k in range(3):
            a = t * 2 * np.pi * 3.5 + k * 2 * np.pi / 3
            mid = path + np.stack([0.0130 * np.sin(a) * slim, 0 * t, 0.0080 * np.sin(2 * a) * slim], -1)
            o.append(rope(mid, 0.0098 * slim, 48, 0.0048, (0.02, 0.36)))
        s = np.linspace(0, 2 * np.pi, 13)
        for y in np.linspace(-0.004, 0.005, 6):  # tied with a lock of its own
            ring = np.stack([np.cos(s), 0 * s, np.sin(s)], -1)
            o.append(((path[-1] + [0, y, 0] + ring * 0.0072)[None], np.array([0.0035]), np.array([0.5]), 1.0, ring[None], (0.02, 0.3)))
        s = np.linspace(0, 1, 12)
        end = path[-1] + np.stack([0 * s, 0.004 - 0.060 * s, 0.010 * s], -1)
        o.append(tail(end, np.interp(s, [0, 0.10, 0.5, 1], [0.005, 0.007, 0.012, 0.005]), 130, (0.005, 0.008), 1.0))
        return o

    def knot():
        """A bun low on the back of the head: under every hat."""
        at = np.array([0, -0.030, 0.108])
        n = 620
        ax = unit(rng.normal(size=(n, 3)) * [0.4, 0.3, 0.4] + unit(np.array([0, -0.15, 1.0])))
        s = unit(np.cross(ax, rng.normal(size=(n, 3))))
        u = np.cross(ax, s)
        t = np.linspace(0, 1, 11)
        r, tilt, an = 0.026 + 0.007 * rng.random(n), rng.uniform(-0.6, 0.6, n), t * 3.6
        c = (s[:, None] * np.cos(an)[None, :, None] + u[:, None] * np.sin(an)[None, :, None]) * (r * np.cos(tilt))[:, None, None] + (ax * (r * np.sin(tilt))[:, None])[:, None]
        return [to_point(at, 3000, 0.058, 0.13), (c * [1.15, 0.95, 0.85] + at + np.array([0, 0.0, 0.013]), rng.uniform(0.006, 0.010, n), (r - 0.026) / 0.007)]

    return {"short": short, "parting": parting, "curly": curly, "long": long, "ponytail": ponytail, "bun": bun, "bob": bob, "waves": waves, "low": low, "plait": plait, "knot": knot}


def beard(i, folder, n=2900):
    """One beard for each face. Of each ribbon it is noted whether it also belongs to a goatee (x) and to a moustache (y)."""
    d = json.load(open(f"{folder}/fuzz_{i}.json"))
    v, nr, uv = (np.array(d[k]).reshape(-1, w) for k, w in (("v", 3), ("n", 3), ("uv", 2)))
    t = np.array(d["t"]).reshape(-1, 3)
    m = np.asarray(Image.open(TEXTURES + "beard.png").convert("RGB")).astype(float) / 255
    area = np.linalg.norm(np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]), axis=1)
    pick = t[rng.choice(len(t), n * 8, p=area / area.sum())]
    w = rng.dirichlet([1, 1, 1], n * 8)[..., None]
    p, nn, q = (v[pick] * w).sum(1), unit((nr[pick] * w).sum(1)), (uv[pick] * w).sum(1)
    g = m[np.clip((q[:, 1] * m.shape[0]).astype(int), 0, m.shape[0] - 1), np.clip((q[:, 0] * m.shape[1]).astype(int), 0, m.shape[1] - 1)]
    ok = (g.max(1) > rng.uniform(0.10, 0.70, len(g)))
    p, nn, g = p[ok][:n], nn[ok][:n], g[ok][:n]
    lip = (g[:, 2] > 0.35)[:, None]
    down = np.where(lip, np.stack([np.sign(p[:, 0]) * np.clip(np.abs(p[:, 0]) * 45, 0.15, 1.0), 0 * p[:, 0] - 0.8, 0 * p[:, 0]], -1), np.array([0, -1.0, -0.10]))
    way = unit(flat(down, nn) + rng.normal(0, 0.16, p.shape))
    L = (np.where(lip[:, 0], 0.0085, 0.0105) * rng.uniform(0.7, 1.2, len(p)))[:, None, None]
    s = np.linspace(0, 1, 3)[None, :, None]
    layer = rng.random(len(p))
    c = p[:, None] + nn[:, None] * (0.0003 + (0.0022 + 0.0030 * layer[:, None, None]) * np.sin(s * 2.2)) + way[:, None] * L * s
    mesh([(c, rng.uniform(0.0012, 0.0025, len(p)), layer)], f"beard_{i}", folder, 0.65, nn, (g[:, 1:] > 0.3) * 1.0, (4, 8))


def strands(path):
    """Eight ribbons side by side, root above and tip below. Red: how light each hair is, green: how high it lies, alpha: where there is hair."""
    W, H, k = 1024, 1024, 2
    a = Image.new("L", (W * k, H * k), 0)
    c = Image.new("RGB", (W * k, H * k), (110, 90, 0))
    da, dc = ImageDraw.Draw(a), ImageDraw.Draw(c)
    w = W * k // 8
    for i in range(8):
        n = [30, 26, 22, 19, 16, 14, 11, 9][i]
        order = np.argsort(rng.random(n))
        for j in range(n):
            x = i * w + w * (0.07 + 0.86 * rng.random())
            end = rng.uniform(0.40, 1.0) if rng.random() < 0.8 else 1.0
            wave, ph, sl = rng.uniform(1, 7), rng.random() * 6.3, rng.uniform(-14, 14)
            y = np.linspace(0, end, 40)
            xs = np.clip(x + sl * y + wave * np.sin(y * rng.uniform(3, 8) + ph), i * w + 5, (i + 1) * w - 5)
            tone = int(np.clip(rng.normal(140, 42), 40, 250))
            high = int(60 + 190 * j / n)
            for q in range(39):
                fat = max(1, round(rng.choice([3, 4, 5]) * (1 - 0.65 * (y[q] / end) ** 2)))
                line = [(xs[q], y[q] * H * k), (xs[q + 1], y[q + 1] * H * k + 1)]
                da.line(line, fill=255, width=fat)
                dc.line(line, fill=(tone, high, 0), width=fat + 1)
    a = a.resize((W, H), Image.LANCZOS)
    c = c.resize((W, H), Image.BOX)
    c.putalpha(a)
    c.save(path)


if __name__ == "__main__":
    out, want = sys.argv[1], sys.argv[2:]
    if not want or "strands" in want:  # the picture
        strands(TEXTURES + "strands.png")
    for k, f in styles().items():
        if not want or k in want:
            mesh(f(), "hair_" + k, out)
    if not want or "beards" in want:
        for i in range(99):
            if os.path.exists(f"{out}/fuzz_{i}.json"):
                beard(i, out)
