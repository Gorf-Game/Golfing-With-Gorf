"""Finds places for lakes beside chosen holes. Usage: python3 tools/water.py <plan file from route.py, or edited by hand> <picture.png> 18L,16R,...   (needs numpy and Pillow)

Each word is a hole, and the side of it the water should lie on: L, R, or B for either. In that order each gets the largest lake that fits between it and
its neighbours. Lakes already in the file stay. Prints the lakes as scripts/courses.gd wants them; the buggy path is best on the other side of the hole.
"""
import math, re, sys
import numpy as np
from PIL import Image, ImageDraw

text = open(sys.argv[1]).read()
H = [np.array(eval(m), float) for m in re.findall(r"at = (\[\[.*?\]\])", text)]
R = [float(m) for m in re.findall(r"\br = ([\d.]+)", text)]
lakes = eval(re.search(r"lakes = (\[.*\])", text).group(1))
house = np.array(eval(re.search(r"house = (\[.*\])", text).group(1))[:2])
rng = np.random.default_rng(4)
X0, Z0, X1, Z1 = -575.0, -576.0, 577.0, 480.0
T = np.linspace(0, 1, 60)[:, None]


def line(h):
    if len(h) == 2: return h[0] + (h[1] - h[0]) * T
    a, b, c = h
    m = b + 0.6 * ((2 * b - 0.5 * (a + c)) - b)
    return (1 - T) ** 2 * a + 2 * T * (1 - T) * m + T ** 2 * c


L = [line(h) for h in H]
rim = np.stack([np.cos(np.linspace(0, math.tau, 48)), np.sin(np.linspace(0, math.tau, 48))], 1)
walks = np.concatenate([np.linspace(H[i][-1], H[(i + 1) % 18][0], 10) for i in range(18)])


def edge(q, more=1.0):
    c, s = math.cos(q[4]), math.sin(q[4])
    p = rim * [q[2] * more, q[3] * more]
    return np.stack([q[0] + p[:, 0] * c - p[:, 1] * s, q[1] + p[:, 0] * s + p[:, 1] * c], 1)


def far(a, b): return np.hypot(a[:, None, 0] - b[None, :, 0], a[:, None, 1] - b[None, :, 1]).min()


def inside(q, p):
    c, s = math.cos(q[4]), math.sin(q[4])
    d = p - np.array(q[:2])
    return (np.hypot((d[:, 0] * c + d[:, 1] * s) / q[2], (d[:, 1] * c - d[:, 0] * s) / q[3]) < 1.15).any()


def fits(q, hole):
    r = edge(q)
    if r[:, 0].min() < X0 + 32 or r[:, 0].max() > X1 - 32 or r[:, 1].min() < Z0 + 32 or r[:, 1].max() > Z1 - 32: return False
    if np.hypot(*(r - house).T).min() < 32 or inside(q, walks) or far(r, walks) < 7: return False
    for i in range(18):
        if inside(q, L[i]) or far(r, L[i]) < (24 if i == hole else 30): return False
        if np.hypot(*(r - H[i][-1]).T).min() < R[i] + (9 if i == hole else 16) or np.hypot(*(r - H[i][0]).T).min() < 16: return False
    for o in lakes:
        if far(edge(o), r) < 20 or inside(o, r) or inside(q, edge(o)): return False
    return True


for word in sys.argv[3].split(","):
    hole, side = int(word[:-1]) - 1, word[-1]
    l = L[hole]
    best, size = None, 0
    for n in range(26000):
        k = int(rng.integers(12, 58))
        d = l[min(k + 1, 59)] - l[k - 1]
        d /= np.hypot(*d)
        s = {"L": -1, "R": 1, "B": rng.choice([-1, 1])}[side]
        across, along = rng.uniform(11, 30), rng.uniform(22, 80)
        if across > along or across * along <= size: continue
        off = across + rng.uniform(24, 32)
        at = l[k] + np.array([-d[1], d[0]]) * s * off
        q = [at[0], at[1], along, across, math.atan2(d[1], d[0]) + rng.normal(0, 0.12), min(across * 0.95, 20)]
        if fits(q, hole): best, size = q, across * along
    if best: lakes.append(best)
    print("#", word, "none fits" if not best else "%.0f by %.0f m" % (best[2] * 2, best[3] * 2))
print("lakes = [" + ", ".join("[%.1f, %.1f, %.1f, %.1f, %.2f, %.1f]" % tuple(q) for q in lakes) + "]")
img = Image.new("RGB", (576, 528), "#5b6240")
d = ImageDraw.Draw(img)
to = lambda p: ((p[0] - X0) / 2, (p[1] - Z0) / 2)
for q in lakes: d.polygon([to(p) for p in edge(q, 1.08)], fill="#4f7482")
for i in range(18):
    d.line([to(p) for p in L[i]], fill="#93a865", width=15)
    x, y = to(H[i][-1]); d.ellipse([x - 7, y - 7, x + 7, y + 7], fill="#d8f0a0")
for i in range(18):
    x, y = to(H[i][0]); d.rectangle([x - 7, y - 6, x + 7, y + 6], fill="#20281f"); d.text((x - 5, y - 6), str(i + 1), fill="white")
x, y = to(house); d.rectangle([x - 6, y - 4, x + 6, y + 4], fill="#c05030")
img.save(sys.argv[2])
