"""Finds room for eighteen holes on the course's land. Usage: python3 tools/route.py <seed> <picture.png> 4,5,4,3,...   (needs numpy and Pillow)

Shuffles the holes about until none crowds another, each tee is a short walk from the last green, and the first tee and the last green are
by the clubhouse. Then it looks for places for lakes: one to carry on some short holes, the rest beside the way to the green.
Prints the plan, the lakes and the clubhouse as scripts/courses.gd wants them. Look at the picture and try more seeds until you like one.
"""
import json, math, sys
import numpy as np
from PIL import Image, ImageDraw

X0, Z0, X1, Z1 = -575.0, -576.0, 577.0, 480.0
seed, pic = int(sys.argv[1]), sys.argv[2]
PARS = [int(p) for p in sys.argv[3].split(",")]
rng = np.random.default_rng(seed)
LONG = {3: (125, 185), 4: (290, 395), 5: (455, 525)}
want = np.array([rng.uniform(*LONG[p]) for p in PARS])
T = np.linspace(0, 1, 11)[:, None]
house = np.array([rng.uniform(-250, 250), rng.uniform(-200, 150)])


def line(h):  # the same smooth bend as scripts/course.gd makes
    a, b, c = h
    m = b + 0.6 * ((2 * b - 0.5 * (a + c)) - b)
    return (1 - T) ** 2 * a + 2 * T * (1 - T) * m + T ** 2 * c


def random_hole(i):
    a = np.array([rng.uniform(X0 + 60, X1 - 60), rng.uniform(Z0 + 60, Z1 - 60)])
    t = rng.uniform(0, math.tau)
    c = a + want[i] * np.array([math.cos(t), math.sin(t)])
    return np.array([a, (a + c) / 2, c])


H = np.array([random_hole(i) for i in range(18)])
L = np.array([line(h) for h in H])


def alone(i, h, l):
    e = 0.0
    lo, hi = np.array([X0 + 62, Z0 + 62]), np.array([X1 - 62, Z1 - 62])
    e += 0.5 * (np.maximum(lo - l, 0) ** 2 + np.maximum(l - hi, 0) ** 2).sum()
    length = np.hypot(*np.diff(l, axis=0).T).sum()
    e += 1.5 * (length - want[i]) ** 2
    u, v = h[1] - h[0], h[2] - h[1]
    nu, nv = np.hypot(*u), np.hypot(*v)
    turn = abs(math.atan2(u[0] * v[1] - u[1] * v[0], u @ v))
    most = 0.03 if PARS[i] == 3 else 0.75
    least = 0.0 if PARS[i] == 3 else 0.18
    e += 9e4 * max(turn - most, 0) ** 2 + 2e4 * max(least - turn, 0) ** 2
    e += 0.3 * max(0.38 * want[i] - min(nu, nv), 0) ** 2
    d = np.hypot(*(l - house).T).min()
    e += 3 * max(52 - d, 0) ** 2
    if i == 0: e += 3 * max(np.hypot(*(h[0] - house)) - 60, 0) ** 2
    if i == 17: e += 3 * max(np.hypot(*(h[2] - house)) - 70, 0) ** 2
    if i in (8, 9): e += 0.02 * max(np.hypot(*(h[2 if i == 8 else 0] - house)) - 110, 0) ** 2
    return e


def crowd(l, others, room):
    d = np.hypot(l[:, None, 0] - others[None, :, 0], l[:, None, 1] - others[None, :, 1])
    return 2.0 * (np.maximum(room - d, 0) ** 2).sum()


ROOM = 74.0


def cost(i, h, l):
    e = alone(i, h, l)
    rest = [k for k in range(18) if abs(k - i) > 1]
    e += crowd(l, L[rest].reshape(-1, 2), ROOM)
    for k, end, start in ((i - 1, None, h[0]), (i + 1, h[2], None)):
        if k < 0 or k > 17: continue
        walk = np.hypot(*((H[k][2] - start) if end is None else (end - H[k][0])))
        e += 2.0 * max(walk - 62, 0) ** 2 + 6.0 * max(48 - walk, 0) ** 2
        # neighbours in the order of play may only be close where one ends and the other begins
        if end is None: e += crowd(l[2:], L[k], ROOM) + crowd(l[:2], L[k][:-1], 62)
        else: e += crowd(l, L[k][2:], ROOM) + crowd(l[:-1], L[k][:2], 62)
    return e


N = 700000
now = np.array([cost(i, H[i], L[i]) for i in range(18)])
for n in range(N):
    hot = 6000 * (1 - n / N) ** 3 + 0.5
    big = 160 * (1 - n / N) ** 1.5 + 1.5
    i = int(rng.integers(18))
    h = H[i].copy()
    q = rng.random()
    if q < 0.3: h += rng.normal(0, big, 2)
    elif q < 0.75: h[rng.integers(3)] += rng.normal(0, big, 2)
    elif q < 0.9:
        t = rng.normal(0, 1.5 * big / 160 + 0.02)
        m = h[rng.integers(3)].copy()
        r = np.array([[math.cos(t), -math.sin(t)], [math.sin(t), math.cos(t)]])
        h = (h - m) @ r.T + m
    elif n < N * 0.7: h = random_hole(i)
    else: h[1] += rng.normal(0, big, 2)
    l = line(h)
    was, e = cost(i, H[i], L[i]), cost(i, h, l)
    if e < was or rng.random() < math.exp(min(0, (was - e) / hot)): H[i], L[i] = h, l
total = sum(cost(i, H[i], L[i]) for i in range(18))

# lakes
R = [13 + (i * 7 % 5) * 0.5 for i in range(18)]
fine = [np.array([l[int(k)] * (1 - k % 1) + l[min(int(k) + 1, 10)] * (k % 1) for k in np.linspace(0, 10, 61)]) for l in L]
every = np.concatenate(fine)
rim = np.stack([np.cos(np.linspace(0, math.tau, 40)), np.sin(np.linspace(0, math.tau, 40))], 1)


def edge(q):
    c, s = math.cos(q[4]), math.sin(q[4])
    p = rim * [q[2], q[3]]
    return np.stack([q[0] + p[:, 0] * c - p[:, 1] * s, q[1] + p[:, 0] * s + p[:, 1] * c], 1)


lakes = []
walks = np.concatenate([np.linspace(H[i][2], H[(i + 1) % 18][0], 8) for i in range(18)])
for i in [k for k in range(18) if PARS[k] == 3][:: 2]:  # water to carry
    a, c = H[i][0], H[i][2]
    u = (c - a) / np.hypot(*(c - a))
    n = np.hypot(*(c - a))
    s0, s1 = 34, n - R[i] - 14
    m = a + u * (s0 + s1) / 2
    lakes.append([m[0], m[1], (s1 - s0) / 2, 24.0, math.atan2(u[1], u[0]), 20.0])
for n in range(60000):
    if len(lakes) >= 8: break
    q = [rng.uniform(X0 + 60, X1 - 60), rng.uniform(Z0 + 60, Z1 - 60), rng.uniform(15, 36), rng.uniform(22, 62), rng.uniform(-1.5, 1.5), 0]
    if n > 30000: q[2] *= 0.7; q[3] *= 0.7
    r = edge(q)
    if r[:, 0].min() < X0 + 35 or r[:, 0].max() > X1 - 35 or r[:, 1].min() < Z0 + 35 or r[:, 1].max() > Z1 - 35: continue
    if any(np.hypot(q[0] - o[0], q[1] - o[1]) < 150 for o in lakes): continue
    d = np.hypot(r[:, None, 0] - every[None, :, 0], r[:, None, 1] - every[None, :, 1]).min()
    if d < 29 or d > 36 or np.hypot(*(r - house).T).min() < 45: continue
    if np.hypot(r[:, None, 0] - walks[None, :, 0], r[:, None, 1] - walks[None, :, 1]).min() < 12: continue
    if np.hypot(*(every - q[:2]).T).min() < 34 + min(q[2], q[3]) * 0.9: continue
    if min(np.hypot(*(r - h[k]).T).min() for h in H for k in (0, 2)) < 30: continue
    q[5] = min(q[2], q[3]) * 0.95
    lakes.append(q)

side = []
for i in range(18):  # the buggy path runs on the side of the next tee
    h, nx = H[i], H[(i + 1) % 18]
    u, v = h[2] - h[1], nx[0] - h[2]
    side.append(1 if u[0] * v[1] - u[1] * v[0] > 0 else -1)
plan = []
for i in range(18):
    pts = [H[i][0], H[i][2]] if PARS[i] == 3 else list(H[i])
    plan.append("\t\t{par = %d, at = [%s], r = %.1f, path = %d}" % (PARS[i], ", ".join("[%d, %d]" % (round(p[0]), round(p[1])) for p in pts), R[i], side[i]))
print("cost", round(total))
print(",\n".join(plan))
print("lakes = [" + ", ".join("[%.1f, %.1f, %.1f, %.1f, %.2f, %.1f]" % tuple(q) for q in lakes) + "]")
print("house = [%.1f, %.1f]" % tuple(house))
img = Image.new("RGB", (576, 528), "#5b6240")
d = ImageDraw.Draw(img)
to = lambda p: ((p[0] - X0) / 2, (p[1] - Z0) / 2)
for q in lakes: d.polygon([to(p) for p in edge(q)], fill="#4f7482")
for i in range(18):
    d.line([to(p) for p in fine[i]], fill="#93a865", width=15)
    x, y = to(H[i][2]); d.ellipse([x - 7, y - 7, x + 7, y + 7], fill="#d8f0a0")
for i in range(18):
    x, y = to(H[i][0]); d.rectangle([x - 7, y - 6, x + 7, y + 6], fill="#20281f"); d.text((x - 5, y - 6), str(i + 1), fill="white")
x, y = to(house); d.rectangle([x - 6, y - 4, x + 6, y + 4], fill="#c05030")
img.save(pic)
