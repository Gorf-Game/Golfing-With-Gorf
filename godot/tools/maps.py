#!/usr/bin/env python3
"""Lays a course out from OpenStreetMap: tools/maps/<name>.json.gz is an Overpass answer ("out geom") with the golf course, streams, scrub, roads and buildings.
Writes scripts/<name>.gd, which Courses.ALL uses, and tools/maps/<name>.shape: for each corner of the ground how far it is from the fairway, a green and the scrub, which tools/bake.tscn reads.
Usage: python3 tools/maps.py <name>, then godot --headless tools/bake.tscn -- <its number>. Needs numpy and shapely.
The data is (c) OpenStreetMap contributors, under the ODbL: the game says so under How to play. Keep that credit."""
import gzip, json, math, pathlib, sys
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union, polylabel, linemerge
HERE = pathlib.Path(__file__).resolve().parent
CELL = 1.5
# at: the middle, latitude and longitude. turn: so that the course runs along the land. land: its corner, and cells across and down.
SPEC = {
    "auldmarram": dict(at=(56.352, -2.8135), turn=.5586, land=(-400, -1290, 384, 1728), course="Old Course",
        mine=lambda t: t.get("name") and not t.get("golf:course:name"), roads=("Grannie Clark's Wynd", "The Links", "Old Station Road"), clubhouse="The Royal and Ancient",
        # the shore, tidied up from the map, and far out to sea
        sea=[[(4500, 1480), (509, 1480), (394, 1404), (285, 1344), (225, 1290), (204, 1186), (196, 1100), (170, 1030), (118, 985), (110, 916), (186, 664), (277, 311), (353, 72), (563, -547), (663, -927), (682, -1287), (626, -1678), (519, -1753), (312, -1540), (215, -1465), (86, -1406), (-38, -1268), (-150, -1153), (-287, -1022), (-420, -891), (-563, -779), (-676, -782), (-1002, -852), (-1500, -900), (-2500, -1200), (-4500, -1500), (-4500, -2300), (4500, -2300)]],
        open=70, burn=([], 0, None, [(160, 996)]), # carried on into the sea
        town=dict(area=[(-560, 1130), (-250, 1085), (-168, 1110), (-91, 1160), (30, 1240), (110, 1290), (330, 1420), (420, 1500), (380, 1900), (-700, 1900)], at=(-100, 1400), turn=.62, thin=900, spires=[(-60, 1370, 3.4, 6.0), (150, 1480, 4.2, 8.0), (-330, 1450, 3.0, 5.0)]),
        out=[(150, 1310), (100, 1262), (60, 1246), (30, 1226), (-2, 1206), (-91, 1149), (-168, 1099), (-192, 1104), (-216, 1080), (-245, 1052), (-271, 1026), (-298, 990), (-326, 954), (-347, 915), (-343, 904), (-324, 829), (-309, 777), (-294, 724), (-291, 707), (-300, 685), (-319, 643), (-338, 604), (-350, 600), (-410, 600), (-410, 1310)]),
}

def main(name):
    s = SPEC[name]; data = json.load(gzip.open(HERE / f"maps/{name}.json.gz"))["elements"]
    la, lo = s["at"]; east = 111320 * math.cos(math.radians(la)); c, n = math.cos(s["turn"]), math.sin(s["turn"])
    def place(g):
        x, z = (g["lon"] - lo) * east, -(g["lat"] - la) * 111200
        return x * c - z * n, x * n + z * c
    line = lambda e: [place(g) for g in e["geometry"]]
    tag = lambda e: e.get("tags", {})
    def shape(e):
        if e["type"] == "way": return Polygon(line(e)).buffer(0) if len(e["geometry"]) > 3 else Polygon()
        out = lambda role: unary_union([p for m in e["members"] if m["type"] == "way" and m["role"] == role for p in shapely.polygonize([LineString(line(m))]).geoms])
        return out("outer").difference(out("inner"))
    x0, z0, nx, nz = s["land"]; land = box(x0, z0, x0 + nx * CELL, z0 + nz * CELL)
    course = next(shape(e) for e in data if tag(e).get("leisure") == "golf_course" and tag(e).get("name") == s["course"])
    greens = [shape(e) for e in data if tag(e).get("golf") == "green"]
    holes, used = [], {}
    for i in range(1, 19):
        e = next(e for e in data if tag(e).get("golf") == "hole" and tag(e).get("ref") == str(i) and s["mine"](tag(e)))
        at = line(e); g = min(range(len(greens)), key=lambda k: greens[k].distance(Point(at[-1]))); used.setdefault(g, []).append(i); holes.append([int(tag(e)["par"]), at, g])
    out = []
    for i, (par, at, g) in enumerate(holes): # its middle: well inside its own end of the green
        mine = greens[g]; others = [holes[k - 1][1][-1] for k in used[g] if k != i + 1]; end = Point(at[-1])
        if others: # a shared green is halved between its two flags
            o = np.array(others[0]); a = np.array(at[-1]); m = (a + o) / 2; d = (a - o) / np.hypot(*(a - o)); w = np.array([-d[1], d[0]])
            half = Polygon([m + w * 200, m - w * 200, m - w * 200 + d * 400, m + w * 200 + d * 400]); mine = max(getattr(mine.intersection(half), "geoms", [mine.intersection(half)]), key=lambda p: p.area)
        best = polylabel(mine, .5); r = mine.exterior.distance(best); p = best
        for t in np.linspace(0, 1, 21): # as near the flag on the map as there is room
            q = Point(end.x + (best.x - end.x) * t, end.y + (best.y - end.y) * t)
            if mine.contains(q) and mine.exterior.distance(q) > min(r * .92, 11): p = q; break
        at[-1] = (p.x, p.y); r = min(mine.exterior.distance(p) * 1.08, 16)
        out.append(f"\t{{par = {par}, at = {[[round(v, 1) for v in q] for q in at]}, r = {r:.1f}, path = 1, traps = []}}"); print(i + 1, "par", par, round(LineString(at).length * 1.0936), "yd, green", round(greens[g].area), "m2, room", round(r, 1))
    fair = unary_union([shape(e) for e in data if tag(e).get("golf") == "fairway"]).intersection(course.buffer(3)); mown = unary_union([greens[g] for g in used])
    if s.get("open"): # mown right up to the tees, and between fairways that nearly touch
        fair = fair.buffer(7).buffer(-7).intersection(course.buffer(3))
        gap = lambda l: LineString([l.coords[0], l.coords[1]]).intersection(fair).distance(Point(l.coords[0])) # from the tee to where the line comes to the fairway
        lines = [LineString(at) for par, at, g in holes if par > 3 and LineString(at[:2]).intersects(fair)]
        fair = unary_union([fair] + [l.intersection(Point(l.coords[0]).buffer(gap(l) + 6)).buffer(12) for l in lines if gap(l) < s["open"]])
    pots = []
    for e in data:
        if tag(e).get("golf") != "bunker": continue
        p = shape(e)
        if p.area < 4 or not course.buffer(6).contains(p.centroid) or not land.contains(p): continue
        q = list(p.minimum_rotated_rectangle.exterior.coords); u, v = [np.subtract(q[k + 1], q[k]) for k in (0, 1)]
        if np.hypot(*u) < np.hypot(*v): u, v = v, u
        long = min(max(np.hypot(*u) / np.hypot(*v), 1), 2.4); r = math.sqrt(p.area / math.pi / long); turn = math.atan2(u[1], u[0])
        if greens_near := mown.distance(p.centroid) < r + .8: r = max(1.5, mown.distance(p.centroid) - .8)
        pots.append([round(p.centroid.x, 1), round(p.centroid.y, 1), round(max(r, 1.5), 2), round(min(.95 + .05 * math.sqrt(p.area), 1.6), 2), round(long, 2), round(turn, 2)])
    pots.sort(key=lambda p: p[1])
    streams = [LineString(line(e)) for e in data if tag(e).get("waterway") == "stream" and not tag(e).get("tunnel")]
    streams = linemerge([l for l in streams if l.intersects(land.buffer(-20))]); streams = getattr(streams, "geoms", [streams])
    streams = [getattr(l.intersection(land.buffer(-24)), "geoms", [l.intersection(land.buffer(-24))])[0] for l in streams if l.distance(course) < 60]
    if "burn" in s: streams = [LineString(s["burn"][0] + list(l.coords)[s["burn"][1]:s["burn"][2]] + s["burn"][3]) for l in streams[:1]]
    streams = [[[round(v, 1) for v in q] for q in l.simplify(.7).coords] for l in streams if l.length > 40]
    paths = []
    for e in data:
        t = tag(e)
        if not (t.get("golf") in ("cartpath",) or t.get("name") in s["roads"]) or e["type"] != "way" or t.get("building"): continue
        for l in getattr(LineString(line(e)).intersection(land.buffer(-8)), "geoms", [LineString(line(e)).intersection(land.buffer(-8))]):
            if l.length > 12 and l.distance(course) < 40: paths.append([[round(v, 1) for v in q] for q in l.simplify(.4).coords])
    houses = []
    for e in data:
        t = tag(e)
        if not t.get("building"): continue
        p = shape(e)
        if p.is_empty or p.area < 45 or not Polygon(s["out"]).buffer(-3).contains(p.centroid) or p.centroid.distance(land) > 25 or s["clubhouse"] in t.get("name", ""): continue
        q = list(p.minimum_rotated_rectangle.exterior.coords); u, v = [np.subtract(q[k + 1], q[k]) for k in (0, 1)]
        m = p.minimum_rotated_rectangle.centroid; k = math.sqrt(max(p.area / p.minimum_rotated_rectangle.area, .6))
        houses.append([round(m.x, 1), round(m.y, 1), round(float(np.hypot(*u)) / 2 * k, 1), round(float(np.hypot(*v)) / 2 * k, 1), round(-math.atan2(u[1], u[0]), 3), float(t.get("building:levels", 3 if p.area > 250 else 2)), t.get("name", "")])
    if "town" in s: # the rest of the town, made up: rows of houses further back, fewer the further out
        rng = np.random.default_rng(4); water = unary_union([Polygon(q) for q in s["sea"]]); t = s["town"]; c1, s1 = math.cos(t["turn"]), math.sin(t["turn"])
        area = Polygon(t["area"]).difference(water.buffer(60)).difference(course.buffer(75)); taken = unary_union([Point(h[0], h[1]).buffer(max(h[2], h[3]) + 9) for h in houses])
        a = np.arange(-900, 900, 1.0)
        for v in np.arange(-900, 900, 27):
            u = -900.0
            while u < 900:
                w = rng.uniform(5, 11); u += w * 2 + (0.0 if rng.random() < .55 else rng.uniform(4, 22)); x = t["at"][0] + (u - w) * c1 + v * s1; z = t["at"][1] - (u - w) * s1 + v * c1; p = Point(x, z)
                if not area.contains(p) or taken.intersects(p.buffer(w)) or rng.random() < p.distance(course) / t["thin"]: continue
                houses.append([round(x, 1), round(z, 1), round(w, 1), round(rng.uniform(3.8, 5.4), 1), round(t["turn"], 3), float(rng.choice([2, 2, 2, 3, 3])), ""])
        for x, z, r, floors in t["spires"]: houses.append([x, z, r, r, t["turn"], floors, "", 2])
    houses = [h[:6] + h[7:] for h in houses]
    scrub = unary_union([shape(e) for e in data if tag(e).get("natural") == "scrub"]).intersection(land)
    X, Z = np.meshgrid(x0 + np.arange(nx + 1) * CELL, z0 + np.arange(nz + 1) * CELL); P = shapely.points(X.ravel(), Z.ravel())
    def far(area, most=60):
        shapely.prepare(area); edge = area.boundary; shapely.prepare(edge)
        return np.clip(np.where(shapely.contains(area, P), -1, 1) * shapely.distance(P, edge), -20, most)
    np.stack([far(fair), far(mown), far(scrub)], 1).astype("<f4").tofile(HERE / f"maps/{name}.shape")
    twins = [v for v in used.values() if len(v) > 1]
    rows = lambda a: "[\n\t" + ",\n\t".join(", ".join(json.dumps([float(u) for u in v]) for v in a[i:i + 6]) for i in range(0, len(a), 6)) + "]"
    text = f"class_name {name.capitalize()} extends RefCounted\n## Made by tools/maps.py from OpenStreetMap ((c) OpenStreetMap contributors, ODbL). Change it there.\nconst LAND := {list(s['land'])}\nconst PLAN := [\n" + ",\n".join(out) + "]\n"
    text += f"## Holes that share a green.\nconst TWINS := {twins}\nconst POTS := {rows(pots)}\nconst BURNS := {json.dumps(streams)}\nconst PATHS := {json.dumps(paths)}\n## Out of bounds: the town.\nconst OUT := {[[float(v) for v in q] for q in s['out']]}\n"
    if "sea" in s: text += f"const SEA := {[[[float(v) for v in q] for q in a] for a in s['sea']]}\n"
    text += "## Beside the course: middle, half width, half depth, turn, floors, and 2 for a church spire.\nconst HOUSES := " + rows(houses) + "\n"
    (HERE.parent / f"scripts/{name}.gd").write_text(text)
    print(len(pots), "bunkers,", len(streams), "streams,", len(paths), "paths,", len(houses), "houses, scrub", round(scrub.area), "m2; par", sum(h[0] for h in holes))

main(sys.argv[1])
