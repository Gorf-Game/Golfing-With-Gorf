"""Models the animals: each is a solid described by how far any point is from its surface, turned into a mesh whose points follow the nearest bones.
Usage: python3 tools/wild.py <folder> [names]   then   godot --headless tools/wild.tscn -- <folder>
Needs numpy, scikit-image and fast-simplification. An animal stands at the origin looking along -z. Metres.
"""
import json
import sys

import fast_simplification
import numpy as np
from skimage.measure import marching_cubes

from figure import ball, egg, join, rod


def V(*a): return np.array(a, float)
def ss(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def mix(a, b, t): return a + (b - a) * np.asarray(t)[..., None]
def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255


def noise(p, f, seed=1):
    """Soft blotches between -1 and 1."""
    r = np.random.RandomState(seed)
    o = 0
    for i in range(6):
        d = r.normal(size=3) * f * (1 + i * .5)
        o = o + np.sin(p @ d + r.rand() * 7)
    return o / 3.2


class Animal:
    def __init__(self, step, k, faces):
        self.step, self.k, self.faces = step, k, faces
        self.bones, self.parts, self.extra = [], [], []

    def bone(self, name, parent, at):
        self.bones.append([name, parent, [float(x) for x in at]])

    def add(self, bone, f, k=None):
        self.parts.append((bone, f, self.k if k is None else k))

    def sides(self, bone, f, k=None):
        """The same on the left and the right: f takes the sign of x."""
        for s, n in ((-1, "_l"), (1, "_r")):
            self.add(bone.replace("*", n), (lambda s: lambda p: f(p, s))(s), k)

    def solid(self, lo, hi, colour, eyes=()):
        s = self.step
        g = np.stack(np.meshgrid(*[np.arange(a - 3 * s, b + 4 * s, s) for a, b in zip(lo, hi)], indexing="ij"), -1)
        d = None
        for _, f, k in self.parts:
            e = f(g)
            d = e if d is None else join(d, e, k)
        v, t, _, _ = marching_cubes(d, 0)
        v = v * s + g[0, 0, 0]
        if len(t) > self.faces:
            v, t = fast_simplification.simplify(v.astype(np.float32), t.astype(np.int32), target_count=self.faces)
        v = np.asarray(v, float)
        e = s * .4

        def whole(p):
            o = None
            for _, f, k in self.parts:
                q = f(p)
                o = q if o is None else join(o, q, k)
            return o
        n = np.stack([whole(v + np.eye(3)[i] * e) - whole(v - np.eye(3)[i] * e) for i in range(3)], -1)
        n /= np.linalg.norm(n, axis=1, keepdims=True) + 1e-9
        c = np.clip(colour(v, n, self), 0, 1)
        a, b, q = (v[t[:, i]] for i in range(3))
        if np.einsum("ij,ij->i", np.cross(b - a, q - a), n[t[:, 0]]).mean() > 0: t = t[:, ::-1] # clockwise from outside
        self.mesh = [v, n, c, np.asarray(t), *self.weights(v)]
        for bone, at, r in eyes:
            for sx in (-1, 1): self.eye(bone, V(sx * at[0], at[1], at[2]), r)

    def near(self, bone, p):
        return np.min([f(p) for b, f, _ in self.parts if b == bone], axis=0)

    def weights(self, v):
        names = [b[0] for b in self.bones]
        d = np.stack([self.near(n, v) if any(b == n for b, _, _ in self.parts) else np.full(len(v), 9.0) for n in names], -1)
        w = np.exp(-(d - d.min(1, keepdims=True)) / (self.k * .30))
        top = np.argsort(-w, 1)[:, :4]
        if top.shape[1] < 4: top = np.pad(top, ((0, 0), (0, 4 - top.shape[1])))
        x = np.take_along_axis(w, top, 1)
        if len(names) < 4: x[:, len(names):] = 0
        x[x < .04] = 0
        return top, x / x.sum(1, keepdims=True)

    def join(self, v, n, c, t, bone):
        """Adds a piece that follows one bone."""
        i = [b[0] for b in self.bones].index(bone)
        b = np.zeros((len(v), 4), int); b[:, 0] = i
        w = np.zeros((len(v), 4)); w[:, 0] = 1
        m = self.mesh
        t = np.asarray(t) + len(m[0])
        self.mesh = [np.vstack([m[0], v]), np.vstack([m[1], n]), np.vstack([m[2], c]), np.vstack([m[3], t]), np.vstack([m[4], b]), np.vstack([m[5], w])]

    def eye(self, bone, at, r):
        a = np.linspace(0, 2 * np.pi, 9)[:-1]
        v, t = [V(0, 1, 0)], []
        for h in (.6, -.1, -.7): v += [V(np.cos(x) * np.sqrt(1 - h * h), h, np.sin(x) * np.sqrt(1 - h * h)) for x in a]
        v.append(V(0, -1, 0))
        for i in range(8):
            j = (i + 1) % 8
            t.append([0, 1 + i, 1 + j])
            for k in (0, 1): t += [[1 + k * 8 + i, 9 + k * 8 + i, 9 + k * 8 + j], [1 + k * 8 + i, 9 + k * 8 + j, 1 + k * 8 + j]]
            t.append([17 + i, 25, 17 + j])
        v = np.array(v)
        c = np.tile(V(.02, .015, .01), (len(v), 1))
        c[1 + (6 if at[0] > 0 else 5)] = .55 # a glint
        self.join(v * r + at, v, c, self.turned(v, np.array(t), v), bone)

    @staticmethod
    def turned(v, t, n):
        a, b, q = (v[t[:, i]] for i in range(3))
        f = np.einsum("ij,ij->i", np.cross(b - a, q - a), n[t].sum(1)) > 0
        t = t.copy(); t[f] = t[f][:, ::-1]
        return t

    def sheet(self, bone, line, c, thick=.002, up=V(0, 1, 0)):
        """A thin flat piece, such as a tail or part of a wing: its outline, seen from both sides. c is a colour for each point."""
        line = np.array(line, float)
        mid = line.mean(0)
        m = len(line)
        c = np.asarray(c, float)
        if c.ndim == 1: c = np.tile(c, (m, 1))
        for s in (1, -1):
            v = np.vstack([mid + up * thick * s, line])
            n = np.tile(up * s, (m + 1, 1))
            t = np.array([[0, 1 + i, 1 + (i + 1) % m] for i in range(m)])
            self.join(v, n, np.vstack([c.mean(0), c]) * (1 if s > 0 else .8), self.turned(v, t, n), bone)

    def tube(self, bone, pts, rs, c, seg=6):
        pts = [np.asarray(p, float) for p in pts]
        v, n, t = [], [], []
        for i, p in enumerate(pts):
            d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
            d /= np.linalg.norm(d)
            x = np.cross(d, V(0, 0, 1) if abs(d[2]) < .8 else V(1, 0, 0)); x /= np.linalg.norm(x)
            y = np.cross(d, x)
            for a in range(seg):
                o = x * np.cos(a * 2 * np.pi / seg) + y * np.sin(a * 2 * np.pi / seg)
                v.append(p + o * rs[i]); n.append(o)
        for i in range(len(pts) - 1):
            for a in range(seg):
                b = (a + 1) % seg
                t += [[i * seg + a, i * seg + seg + a, i * seg + seg + b], [i * seg + a, i * seg + seg + b, i * seg + b]]
        v, n = np.array(v), np.array(n)
        self.join(v, n, np.tile(c, (len(v), 1)), self.turned(v, np.array(t), n), bone)

    def save(self, path):
        v, n, c, t, b, w = self.mesh
        json.dump({"bones": self.bones, "v": np.round(v, 4).ravel().tolist(), "n": np.round(n, 3).ravel().tolist(), "c": np.round(c, 3).ravel().tolist(),
                   "t": np.asarray(t).ravel().tolist(), "b": b.ravel().tolist(), "w": np.round(w, 3).ravel().tolist()}, open(path, "w"))
        print(path.split("/")[-1], len(t), "triangles")


# ---------- on four legs ----------
def deer(antlers):
    o = Animal(.0125, .07, 5200)
    o.bone("body", "", V(0, .82, 0))
    o.bone("neck", "body", V(0, .90, -.42)); o.bone("head", "neck", V(0, 1.25, -.70))
    for s, n in ((-1, "_l"), (1, "_r")):
        o.bone("ear" + n, "head", V(s * .045, 1.33, -.70))
        o.bone("arm" + n, "body", V(s * .095, .76, -.36)); o.bone("fore" + n, "arm" + n, V(s * .10, .47, -.34))
        o.bone("thigh" + n, "body", V(s * .10, .82, .42)); o.bone("shin" + n, "thigh" + n, V(s * .11, .60, .33)); o.bone("foot" + n, "shin" + n, V(s * .10, .40, .55))
    o.bone("tail", "body", V(0, .93, .60))
    o.add("body", lambda p: egg(p, (0, .79, -.28), (.155, .215, .27)))
    o.add("body", lambda p: rod(p, (0, .80, -.22), (0, .84, .36), .175, .155, (0, .92)))
    o.add("body", lambda p: egg(p, (0, .85, .42), (.155, .175, .20)))
    o.add("neck", lambda p: rod(p, (0, .88, -.44), (0, 1.22, -.69), .128, .076, (0, .78)), .10)
    o.add("head", lambda p: egg(p, (0, 1.285, -.755), (.066, .075, .100)), .04)
    o.add("head", lambda p: rod(p, (0, 1.262, -.80), (0, 1.205, -.955), .046, .029), .04)
    o.sides("ear*", lambda p, s: join(rod(p, (s * .045, 1.330, -.70), (s * .110, 1.400, -.685), .016, .038, (2, .55)), rod(p, (s * .110, 1.400, -.685), (s * .175, 1.475, -.68), .038, .006, (2, .55)), .01), .02)
    o.sides("arm*", lambda p, s: rod(p, (s * .085, .78, -.36), (s * .10, .47, -.34), .078, .034), .07)
    o.sides("fore*", lambda p, s: join(rod(p, (s * .10, .48, -.34), (s * .097, .11, -.35), .030, .018), rod(p, (s * .097, .10, -.352), (s * .097, .018, -.385), .021, .022), .02), .03)
    o.sides("thigh*", lambda p, s: rod(p, (s * .085, .82, .43), (s * .11, .60, .34), .125, .062, (0, .62)), .08)
    o.sides("shin*", lambda p, s: rod(p, (s * .11, .62, .35), (s * .10, .40, .545), .056, .026), .04)
    o.sides("foot*", lambda p, s: join(rod(p, (s * .10, .41, .55), (s * .097, .11, .50), .026, .018), rod(p, (s * .097, .10, .497), (s * .097, .018, .465), .021, .022), .02), .025)
    o.add("tail", lambda p: rod(p, (0, .93, .59), (0, .76, .665), .030, .022, (2, .6)), .03)

    def colour(p, n, o):
        y = p[:, 1]
        c = mix(rgb("86664a"), rgb("5a4231"), ss(.1, .9, n[:, 1]) * ss(.8, 1.0, y) * .8)
        pale = rgb("e6d9c2")
        under = ss(-.35, -.85, n[:, 1]) * ss(.55, .66, y) * (np.abs(p[:, 0]) < .13)
        c = mix(c, pale, under * .9)
        c = mix(c, pale, ss(.13, .07, np.linalg.norm((p - V(0, 1.10, -.70)) * V(1, .8, 1), axis=1)) * ss(.0, -.6, n[:, 2] + n[:, 1] * .6) * .8) # throat
        c = mix(c, pale, ss(.06, .02, o.near("tail", p)) * ss(.0, .5, n[:, 2]) * .9)
        c = mix(c, pale, ss(.50, .60, p[:, 2]) * ss(.12, .06, np.abs(p[:, 0])) * ss(.70, .78, y) * ss(.2, .8, n[:, 2]) * .85) # rump
        c = mix(c, rgb("c9ad8a"), ss(.035, .0, np.abs(np.linalg.norm(p - V(0, 1.215, -.90), axis=1) - .05) ) * .55)
        ear = np.minimum(o.near("ear_l", p), o.near("ear_r", p))
        c = mix(c, rgb("d9c4ae"), (ear < .01) * ss(.0, -.6, n[:, 2]) * .8)
        c = mix(c, rgb("6e523b"), ss(.5, .3, y) * .35)
        c = mix(c, rgb("1a1512"), ss(.050, .042, y))
        c = mix(c, rgb("17120f"), ss(.030, .020, np.linalg.norm((p - V(0, 1.213, -.982)) * V(1, 1.1, 1), axis=1)))
        return c * (1 + .07 * noise(p, 45) + .05 * noise(p, 150, 2))[:, None]
    o.solid((-.2, 0, -1.0), (.2, 1.50, .71), colour, [("head", (.055, 1.300, -.785), .0135)])
    if antlers:
        bone = rgb("b9a283")
        for s in (-1, 1):
            beam = [V(s * .035, 1.335, -.735), V(s * .070, 1.41, -.690), V(s * .150, 1.50, -.665), V(s * .205, 1.60, -.72), V(s * .200, 1.68, -.82)]
            o.tube("head", beam, [.0155, .0130, .0115, .0090, .0030], bone)
            for a, b in ((V(s * .072, 1.412, -.690), V(s * .060, 1.50, -.76)), (V(s * .150, 1.50, -.665), V(s * .140, 1.64, -.68)), (V(s * .200, 1.59, -.715), V(s * .215, 1.71, -.72))):
                o.tube("head", [a, (a + b) / 2 + V(s * .008, 0, .006), b], [.0095, .0075, .0025], bone * 1.1)
    return o


def rabbit(c1="83705a", c2="574838"):
    o = Animal(.0052, .028, 2200)
    o.bone("body", "", V(0, .11, .02)); o.bone("rump", "body", V(0, .12, .05)); o.bone("head", "body", V(0, .165, -.085))
    for s, n in ((-1, "_l"), (1, "_r")): o.bone("ear" + n, "head", V(s * .016, .232, -.105))
    o.bone("arms", "body", V(0, .095, -.075)); o.bone("legs", "rump", V(0, .085, .115)); o.bone("feet", "legs", V(0, .018, .125))
    o.add("body", lambda p: egg(p, (0, .115, -.02), (.056, .070, .105)))
    o.add("rump", lambda p: egg(p, (0, .112, .085), (.068, .084, .100)), .05)
    o.add("head", lambda p: rod(p, (0, .145, -.07), (0, .188, -.115), .042, .036), .04)
    o.add("head", lambda p: egg(p, (0, .200, -.130), (.034, .037, .050)))
    o.add("head", lambda p: egg(p, (0, .188, -.168), (.021, .020, .022)), .02)
    o.sides("ear*", lambda p, s: join(rod(p, (s * .016, .225, -.105), (s * .026, .290, -.080), .008, .0165, (2, .42)), rod(p, (s * .026, .290, -.080), (s * .034, .345, -.062), .0165, .004, (2, .42)), .006), .012)
    o.add("arms", lambda p: np.minimum(*[join(rod(p, (s * .030, .10, -.075), (s * .028, .018, -.105), .021, .0115), rod(p, (s * .028, .013, -.10), (s * .028, .011, -.130), .0115, .0105), .01) for s in (-1, 1)]), .02)
    o.add("legs", lambda p: np.minimum(*[egg(p, (s * .050, .078, .095), (.030, .060, .064)) for s in (-1, 1)]), .02)
    o.add("feet", lambda p: np.minimum(*[rod(p, (s * .054, .014, .135), (s * .050, .012, .020), .0135, .0115, (1, .85)) for s in (-1, 1)]), .02)
    o.add("rump", lambda p: ball(p, (0, .128, .190), .026), .008)

    def colour(p, n, o):
        c = mix(rgb(c1), rgb(c2), ss(-.1, .9, n[:, 1]) * .75)
        pale = rgb("e9e2d6")
        c = mix(c, pale, ss(-.3, -.8, n[:, 1]) * ss(.03, .05, p[:, 1]) * .9)
        c = mix(c, pale, ss(.034, .026, np.linalg.norm(p - V(0, .126, .194), axis=1)))
        ear = np.minimum(o.near("ear_l", p), o.near("ear_r", p))
        c = mix(c, rgb("c99a88"), (ear < .004) * ss(-.1, -.7, n[:, 2]) * .8)
        c = mix(c, rgb(c2) * .5, (ear < .004) * ss(.325, .342, p[:, 1]))
        c = mix(c, pale, ss(.022, .012, np.abs(np.linalg.norm(p - V(np.sign(1) * .0, .205, -.140), axis=1) - .034)) * ss(.75, .95, np.abs(n[:, 0])) * .35)
        c = mix(c, rgb("a8756a"), ss(.010, .006, np.linalg.norm(p - V(0, .193, -.190), axis=1)))
        return c * (1 + .10 * noise(p, 130) + .08 * noise(p, 420, 2))[:, None]
    o.solid((-.09, 0, -.2), (.09, .355, .225), colour, [("head", (.0315, .206, -.142), .0078)])
    return o


def squirrel(back, belly, tail):
    o = Animal(.0036, .018, 2200)
    o.bone("body", "", V(0, .06, .05)); o.bone("chest", "body", V(0, .062, .0)); o.bone("head", "chest", V(0, .080, -.055))
    o.bone("arms", "chest", V(0, .055, -.040)); o.bone("legs", "body", V(0, .050, .075))
    o.bone("tail1", "body", V(0, .062, .105)); o.bone("tail2", "tail1", V(0, .078, .185)); o.bone("tail3", "tail2", V(0, .160, .235))
    o.add("chest", lambda p: rod(p, (0, .066, -.040), (0, .064, .020), .027, .031))
    o.add("body", lambda p: egg(p, (0, .064, .060), (.036, .038, .060)), .03)
    o.add("head", lambda p: rod(p, (0, .072, -.050), (0, .094, -.075), .022, .021), .02)
    o.add("head", lambda p: egg(p, (0, .099, -.088), (.0205, .0205, .028)), .012)
    o.add("head", lambda p: ball(p, (0, .092, -.111), .0095), .012)
    o.add("head", lambda p: np.minimum(*[rod(p, (s * .012, .112, -.076), (s * .017, .139, -.070), .0068, .0022, (2, .6)) for s in (-1, 1)]), .006)
    o.add("arms", lambda p: np.minimum(*[join(rod(p, (s * .020, .058, -.040), (s * .023, .012, -.052), .0115, .0065), rod(p, (s * .023, .008, -.050), (s * .023, .006, -.070), .0062, .0050), .006) for s in (-1, 1)]), .010)
    o.add("legs", lambda p: np.minimum(*[join(egg(p, (s * .029, .044, .070), (.017, .031, .036)), rod(p, (s * .031, .008, .088), (s * .031, .006, .042), .0078, .0055), .012) for s in (-1, 1)]), .012)
    pts, rs = [V(0, .062, .105), V(0, .070, .150), V(0, .100, .205), V(0, .160, .235), V(0, .222, .225), V(0, .258, .185)], [.013, .024, .033, .036, .032, .011]
    for i, b in enumerate(("tail1", "tail1", "tail2", "tail3", "tail3")):
        o.add(b, (lambda i: lambda p: rod(p, pts[i], pts[i + 1], rs[i], rs[i + 1], (0, .85)))(i), .022)

    def colour(p, n, o):
        c = mix(rgb(back), rgb(back) * .72, ss(.0, .9, n[:, 1]) * .8)
        on = np.min([o.near(b, p) for b in ("tail1", "tail2", "tail3")], axis=0) < np.min([o.near(b, p) for b in ("body", "legs")], axis=0)
        c = mix(c, rgb(belly), ss(-.2, -.7, n[:, 1]) * ss(.018, .032, p[:, 1]) * ~on)
        c = mix(c, rgb(belly), ss(.05, .03, np.linalg.norm(p - V(0, .055, -.075), axis=1)) * ss(-.2, -.8, n[:, 2]) * ~on)
        c = mix(c, rgb(tail) * (1 + .22 * noise(p, 260, 5))[:, None], on * .85)
        c = mix(c, rgb("2a1a14"), ss(.0065, .004, np.linalg.norm(p - V(0, .094, -.120), axis=1)))
        return c * (1 + .08 * noise(p, 200) + .08 * noise(p, 600, 2))[:, None]
    o.solid((-.05, 0, -.125), (.05, .272, .275), colour, [("head", (.0185, .103, -.094), .0048)])
    return o


# ---------- with wings ----------
def wing(o, s, root, span, wide, c_in, c_out, tips, back=0.0):
    """Two parts, so that it can bend in the middle. The feathers are notches in the hind edge."""
    n = "_l" if s < 0 else "_r"
    x0, y, z = root
    half = span * .45
    at = lambda x, zz: V(s * (x0 + x), y, z + zz)
    line = [at(0, 0), at(half, -wide * .22)]
    cs = [c_in, c_in]
    for i in range(6):
        u = 1 - i / 6
        line += [at(half * u, wide * (.86 - .02 * i)), at(half * (u - .08), wide * (.78 - .02 * i))]
        cs += [c_out, c_in * .5 + c_out * .5]
    o.sheet("wing" + n, line, cs, .010 * wide / .2)
    line, cs = [at(half, -wide * .22), at(half + (span - half) * .55, -wide * .12 + back * .4)], [c_in, c_in]
    for i in range(7): # the long feathers at the end, spread like fingers
        u = i / 6
        tip = at(half + (span - half) * (1 - .62 * u * u), wide * (.05 + .80 * u ** .8) + back * (1 - u))
        gap = at(half + (span - half) * (.80 - .50 * u), wide * (.18 + .58 * u))
        line += [tip, gap]
        cs += [tips, c_out]
    line.append(at(half, wide * .84)); cs.append(c_out)
    o.sheet("hand" + n, line, cs, .006 * wide / .2)


def bird(size, look, fly, web=False):
    """size is how long it is from beak to tail. look: colours for the back, breast, head, beak, wing, tips, and how long the neck and the beak are."""
    L = size
    o = Animal(L * .017, L * .09, 1300 if L < .3 else 1800)
    legs = L * look.get("legs", .20)
    y = legs + L * .16 if not web else L * .09 # a duck sits in the water
    if fly: y = 0
    neck = look.get("neck", .0)
    tilt = 0 if fly or web else look.get("tilt", .10) # it stands a little upright
    lift = lambda zz: -zz * tilt * 4
    head = V(0, y + L * (.115 + neck * .9) + lift(-.26) * L * (0 if fly else 1), -L * (.30 + neck * .25)) if not fly else V(0, L * .02, -L * (.33 + neck))
    o.bone("body", "", V(0, y, 0)); o.bone("head", "body", V(0, (y + head[1]) / 2, head[2] * .72)); o.bone("tail", "body", V(0, y + lift(.24) * L, L * .24))
    P = lambda x, yy, zz: (x * L, y + (yy + lift(zz)) * L, zz * L)
    o.add("body", lambda p: rod(p, P(0, .0, -.12), P(0, -.005, .10), L * .150, L * .115))
    o.add("body", lambda p: rod(p, P(0, .0, .10), P(0, .02, .30), L * .105, L * .035), L * .08)
    r = L * look.get("skull", .095)
    o.add("head", lambda p: rod(p, P(0, .03, -.19), head, L * .095, r * .86), L * .10)
    o.add("head", lambda p: egg(p, head, (r * .92, r, r * 1.12)), L * .05)
    if not fly: # the wings lie along its sides
        for s in (-1, 1): o.add("body", (lambda s: lambda p: egg(p, P(s * .105, .035, .07), (L * .050, L * .090, L * .215)))(s), L * .02)
    c = {k: rgb(look[k]) for k in ("back", "breast", "head", "wing", "tips", "beak")}
    white = rgb("f2efe6")

    def colour(p, n, o):
        q = (p - V(0, y, 0)) / L
        up = q[:, 1] - lift(q[:, 2])
        k = mix(c["back"], c["breast"], ss(.02, -.05, up) * ss(.32, .10, q[:, 2]))
        if not fly:
            side = np.min([egg(p, P(s * .105, .035, .07), (L * .050, L * .090, L * .215)) for s in (-1, 1)], axis=0) < L * .004
            bar = np.sin(q[:, 2] * 70 + up * 40) > .55
            k = mix(k, c["wing"] * np.where(bar, .8, 1.0)[:, None], side * 1.0)
            k = mix(k, c["tips"], side * ss(.17, .25, q[:, 2]))
            if "flash" in look: k = mix(k, rgb(look["flash"]), side * (np.abs(q[:, 2] - .13) < .032) * (up < .055))
        hd = np.linalg.norm(p - head, axis=1)
        k = mix(k, c["head"], ss(r * look.get("hood", 1.35), r * look.get("hood", 1.35) * .85, hd))
        if "ring" in look: k = mix(k, white, (np.abs(hd - r * 1.75) < r * .16) * (q[:, 2] < -.1))
        return k * (1 + .07 * noise(p / L, 30) + .05 * noise(p / L, 90, 2))[:, None]
    o.solid((-L * .2, min(0, y - L * .2) if not web else -L * .1, head[2] - r * 1.4), (L * .2, max(head[1] + r * 1.3, y + L * .2), L * .36), colour, [("head", (r * .80, head[1] + r * .22, head[2] - r * .42), r * look.get("eye", .19))])
    b = look.get("bill", .10) * L
    if web: # a flat bill
        for dy, k in ((0, 1.0), (-.022, .8)):
            o.sheet("head", [head + V(s * L * w, L * (dy - .012), -r - b * z) for s, w, z in ((-1, .030, -.35), (-1, .026, .5), (-1, .034, .85), (-1, .018, 1.05), (1, .018, 1.05), (1, .034, .85), (1, .026, .5), (1, .030, -.35))], c["beak"] * k, L * .010)
    else: o.tube("head", [head + V(0, -r * .10, -r * .85), head + V(0, -r * .16, -r - b * .55), head + V(0, -r * (.30 if look.get("hook") else .2), -r - b)], [r * .30, r * .20, r * .03], c["beak"])
    w = look.get("fan", .075)
    z0, z1 = .20, .20 + look.get("tail", .30)
    fan = [V(s * u * L, y + L * (.025 + lift(zz) if not fly else .012), zz * L) for s, u, zz in ((-1, .03, z0), (-1, w, z1 * .97), (-1, w * .5, z1), (0, 0, z1 * .985), (1, w * .5, z1), (1, w, z1 * .97), (1, .03, z0))]
    o.sheet("tail", fan, [c["back"], c["tips"], c["tips"], c["tips"], c["tips"], c["tips"], c["back"]], L * .010)
    if fly:
        for s, n in ((-1, "_l"), (1, "_r")):
            root = V(L * .085, y + L * .05, -L * .15)
            span, wide = L * look.get("span", .75), L * look.get("wide", .33)
            o.bone("wing" + n, "body", V(s * root[0], root[1], root[2] + wide * .3)); o.bone("hand" + n, "wing" + n, V(s * (root[0] + span * .45), root[1], root[2] + wide * .2))
            wing(o, s, root, span, wide, c["wing"], c["tips"] * .6 + c["wing"] * .4, c["tips"], look.get("swept", .10) * L)
    elif not web:
        for s, n in ((-1, "_l"), (1, "_r")):
            leg = c["beak"] * .7 if "leg" not in look else rgb(look["leg"])
            foot = V(s * L * .055, .002, L * .0)
            o.bone("leg" + n, "body", V(s * L * .05, y - L * .08, L * .03))
            o.tube("leg" + n, [V(s * L * .05, y - L * .09, L * .03), V(s * L * .055, legs * .5, L * .045), foot], [L * .022, L * .012, L * .010], leg, 5)
            for a in (-.5, 0, .5, np.pi): o.tube("leg" + n, [foot, foot + V(np.sin(a), 0, -np.cos(a)) * L * .10], [L * .009, L * .005], leg, 4)
    return o


def fish(c1, c2):
    L = .46
    o = Animal(.0075, .04, 900)
    o.bone("body", "", V(0, 0, 0)); o.bone("back", "body", V(0, 0, .04)); o.bone("fin", "back", V(0, 0, .15))
    o.add("body", lambda p: egg(p, (0, 0, -.06), (.036, .062, .165)))
    o.add("back", lambda p: rod(p, (0, 0, .02), (0, .002, .165), .048, .016, (0, .55)), .06)

    def colour(p, n, o):
        c = mix(rgb(c2), rgb(c1), ss(-.35, .55, n[:, 1]))
        c = c * (1 - .35 * ((np.sin(p[:, 2] * 420) * np.sin(p[:, 1] * 420) > .72) & (p[:, 1] > -.01)))[:, None]
        return mix(c, rgb(c1) * .8, (np.abs(p[:, 2] + .145) < .004) * .7)
    o.solid((-.05, -.08, -.24), (.05, .08, .2), colour, [("body", (.024, .012, -.175), .0075)])
    f = rgb(c1) * .8
    side = V(1, 0, 0)
    o.sheet("fin", [V(0, .010, .150), V(0, .075, .245), V(0, .055, .235), V(0, .0, .205), V(0, -.052, .235), V(0, -.072, .245), V(0, -.010, .150)], f, .002, side)
    o.sheet("body", [V(0, .050, -.06), V(0, .098, -.02), V(0, .088, .02), V(0, .040, .05)], f, .002, side)
    o.sheet("back", [V(0, -.030, .05), V(0, -.075, .10), V(0, -.045, .105), V(0, -.020, .11)], f, .002, side)
    for s in (-1, 1): o.sheet("body", [V(s * .030, -.020, -.12), V(s * .075, -.045, -.06), V(s * .055, -.045, -.045), V(s * .032, -.028, -.09)], f, .002)
    return o


ROBIN = dict(back="5e564c", breast="b05a2e", head="3a3632", wing="5a544b", tips="38342f", beak="c9a13c", leg="4a3a30", hood=1.15, tail=.32, eye=.2, bill=.085, tilt=.12)
CROW = dict(back="1b1c20", breast="17181b", head="16171a", wing="1d1f25", tips="101114", beak="1a1a1c", hood=1.2, tail=.28, eye=.15, bill=.13, span=.98, wide=.40, legs=.17, skull=.088)
DRAKE = dict(back="8b8378", breast="a39b90", head="1f5a3c", wing="7d7468", tips="4b443c", beak="c9a531", ring=1, flash="2f4f9c", neck=.10, skull=.082, hood=1.55, tail=.24, bill=.11, eye=.15, span=.80, wide=.26, fan=.06)
DUCK = dict(DRAKE, back="7a6248", breast="96795a", head="8a7052", wing="6f5a43", tips="4a3c2e", beak="a8742e"); DUCK.pop("ring")
HAWK = dict(back="5c4433", breast="cdb594", head="6b5240", wing="5f4836", tips="2e251e", beak="2b2b2b", hood=1.2, tail=.34, fan=.16, bill=.05, hook=1, span=1.18, wide=.42, skull=.082, swept=.0)
ALL = {
    "deer": lambda: deer(False), "stag": lambda: deer(True), "rabbit": rabbit,
    "squirrel": lambda: squirrel("8a4526", "e6dccb", "94492a"), "squirrel_grey": lambda: squirrel("77726b", "e8e4dc", "8b8781"),
    "robin": lambda: bird(.25, ROBIN, False), "robin_fly": lambda: bird(.25, ROBIN, True),
    "crow": lambda: bird(.46, CROW, False), "crow_fly": lambda: bird(.46, CROW, True),
    "drake": lambda: bird(.56, DRAKE, False, True), "drake_fly": lambda: bird(.56, DRAKE, True),
    "duck": lambda: bird(.54, DUCK, False, True), "duck_fly": lambda: bird(.54, DUCK, True),
    "hawk_fly": lambda: bird(.54, HAWK, True), "fish": lambda: fish("5f6b4a", "cfd0bd")}

if __name__ == "__main__":
    for n in sys.argv[2:] or ALL: ALL[n]().save(f"{sys.argv[1]}/{n}.json")
