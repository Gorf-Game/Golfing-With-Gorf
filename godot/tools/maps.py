#!/usr/bin/env python3
"""Lays a course out from OpenStreetMap: tools/maps/<name>.json.gz is an Overpass answer ("out geom") with the golf course, streams, scrub, roads and buildings.
Writes scripts/<name>.gd, which Courses.ALL uses, and tools/maps/<name>.shape: for each corner of the ground how far it is from the fairway, a green and the scrub, which tools/bake.tscn reads.
Usage: python3 tools/maps.py <name>, then godot --headless tools/bake.tscn -- <its number>. Needs numpy and shapely.
The data is (c) OpenStreetMap contributors, under the ODbL: the game says so under How to play. Keep that credit."""
import gzip, json, math, pathlib, sys
import numpy as np, shapely
from shapely.geometry import LineString, Point, Polygon, box
import shapely.affinity
from shapely.ops import unary_union, polylabel, linemerge
HERE = pathlib.Path(__file__).resolve().parent
CELL = 1.5
OVAL = lambda x, z, a, b, turn=0.0: [(x + a * math.cos(k) * math.cos(turn) - b * math.sin(k) * math.sin(turn), z + a * math.cos(k) * math.sin(turn) + b * math.sin(k) * math.cos(turn)) for k in np.linspace(0, 2 * math.pi, 25)]
BLOB = lambda x, z, r, seed=0: [(x + r * f * math.cos(k), z + r * f * math.sin(k)) for k in np.linspace(0, 2 * math.pi, 29) for f in [1 + .22 * math.sin(3 * k + seed) + .14 * math.sin(5 * k + 2 * seed)]]
STRIP = lambda pts, wide: list(LineString(pts).buffer(wide).simplify(1).exterior.coords)
# at: the middle, latitude and longitude. turn: so that the course runs along the land. land: its corner, and cells across and down.
SPEC = {
    "auldmarram": dict(at=(56.352, -2.8135), turn=.5586, land=(-400, -1290, 384, 1728), course="Old Course",
        mine=lambda t, inside: t.get("name") and not t.get("golf:course:name"), roads=("Grannie Clark's Wynd", "The Links", "Old Station Road"), clubhouse="The Royal and Ancient",
        # the shore, tidied up from the map, and far out to sea
        sea=[[(4500, 1480), (509, 1480), (394, 1404), (285, 1344), (225, 1290), (204, 1186), (196, 1100), (170, 1030), (118, 985), (110, 916), (186, 664), (277, 311), (353, 72), (563, -547), (663, -927), (682, -1287), (626, -1678), (519, -1753), (312, -1540), (215, -1465), (86, -1406), (-38, -1268), (-150, -1153), (-287, -1022), (-420, -891), (-563, -779), (-676, -782), (-1002, -852), (-1500, -900), (-2500, -1200), (-4500, -1500), (-4500, -2300), (4500, -2300)]],
        open=70, burn=([], 0, None, [(160, 996)]), # carried on into the sea
        town=dict(area=[(-560, 1130), (-250, 1085), (-168, 1110), (-91, 1160), (30, 1240), (110, 1290), (330, 1420), (420, 1500), (380, 1900), (-700, 1900)], at=(-100, 1400), turn=.62, thin=900, spires=[(-60, 1370, 3.4, 6.0), (150, 1480, 4.2, 8.0), (-330, 1450, 3.0, 5.0)]),
        out=[(150, 1310), (100, 1262), (60, 1246), (30, 1226), (-2, 1206), (-91, 1149), (-168, 1099), (-192, 1104), (-216, 1080), (-245, 1052), (-271, 1026), (-298, 990), (-326, 954), (-347, 915), (-343, 904), (-324, 829), (-309, 777), (-294, 724), (-291, 707), (-300, 685), (-319, 643), (-338, 604), (-350, 600), (-410, 600), (-410, 1310)]),
    "saltcliff": dict(at=(36.565, -121.945), turn=-.7, land=(-735, -805, 1536, 640), course="Pebble Beach Golf Course", number=7, up=1.0, round=5000,
        mine=lambda t, inside: inside and not t.get("name"), clubhouse="Pebble Beach Golf Links", near=130, floors=(2, 1), sandy=True, fairways=95, joined=((3, 2, 1), (6, 7), (0,)), tracks=("cartpath", "path"), coast=[(9000, 6000), (-9000, 6000), (-9000, -2000)]),
    # stands: x, z, half width, half depth, turn (they look along their own +z), rows. round_: bends of its own for a hole, round a lake. round: how far the hills beyond go. grow: how much higher they stand than they are
    "emberrock": dict(at=(33.6398, -111.9155), turn=0.0, land=(-850, -566, 1088, 704), course="TPC Scottsdale Stadium Course", number=8, up=1.0, round=7600, grow=1.6, first=12.0,
        mine=lambda t, inside: inside, clubhouse="(none)", near=130, floors=(2, 1), sandy=True, fairways=95, joined=(), tracks=("cartpath", "path"), skip=[(614, -79)], round_={13: [(-520, -22), (-592, -132)]}, around=16),
    # river: the part of it that is sea to the game (it goes on beyond the land), and what of it lies above the falls. ref: how the map numbers the holes. pars: it does not say them.
    # not_near: another course on the same land, left out. more: what the map leaves out, from descriptions of the holes: metres east and south of the middle, before the turn
    "greyspire": dict(at=(51.1705, -115.5395), turn=.2618, land=(-1608, -760, 1984, 832), course="The Fairmont Banff Springs Golf Course", number=9, calm=(4, 17), up=1.0, round=11000, ref="{}/18", not_near="/9",
        mine=lambda t, inside: True, clubhouse="(none)", near=130, floors=(2, 1), sandy=True, fairways=95, joined=(), tracks=("path", "cartpath"), skip=[(94, -428)], pars=(4, 3, 5, 3, 4, 4, 5, 3, 5, 3, 4, 4, 3, 4, 4, 4, 4, 5),
        tracks_more=[[(-1398.7, 362.7), (-1394, 384), (-1392, 400), (-1398, 409), (-1404, 410), (-1428, 408), (-1458, 406), (-1470, 405), (-1482, 403), (-1498, 396), (-1509, 383), (-1512, 368), (-1506, 354), (-1497, 347)]], spans=[[-1403, 410, -1458, 406, 1.2, .8, 1]], castle=(-1560, 690, 62.0, 13.0, 9.0), river=((-2600, -2600, 3500, 1500), (-4000, -4000, -1440, -30), 9.0), lift=2.4, crags=430, grow=1.25,
        # raise: the public heights go in steps of whole metres and miss the bluffs: x, z, x, z, how wide the top is, how far down to the foot, how high. Before the turn
        raise_=[(-1560, 690, -1420, 700, 62, 95, 23), (-1575, 690, -1560, 695, 70, 60, 10), (930, -45, 965, 2, 14, 62, 19), (820, -40, 900, -110, 40, 130, 12), (-1650, 420, -1640, 330, 60, 80, 17), (-1370, 300, -1180, 230, 70, 110, 20), (1160, 330, 900, 420, 60, 220, 16),
            (430, -300, 760, -250, 40, 130, 9), (-420, 130, -250, 60, 20, 90, 5), (-1000, 800, -700, 620, 40, 130, 8), (300, -330, 330, -340, 8, 50, 2.5), (900, -230, 930, -190, 10, 60, 4), (1130, -130, 1150, -60, 8, 55, 3), (1120, -430, 1130, -470, 8, 60, 3), (-420, -90, -380, -170, 10, 60, 3), (-700, 470, -640, 420, 10, 50, 3)],
        more=[({"golf": "hole", "ref": "7/18"}, [(1150, -640), (950, -770), (800, -880), (700, -940)]), ({"golf": "hole", "ref": "8/18"}, [(655, -905), (545, -812)]),
            ({"golf": "hole", "ref": "9/18"}, [(525, -745), (400, -625), (270, -548), (155, -502)]), ({"golf": "hole", "ref": "10/18"}, [(195, -562), (-19, -502)]),
            ({"golf": "green"}, OVAL(1185, -588, 11.5, 10, 0)), ({"golf": "green"}, OVAL(700, -940, 19, 11, .7)), ({"golf": "green"}, OVAL(545, -812, 14, 11, .5)),
            ({"golf": "fairway"}, STRIP([(1010, -731), (950, -770), (850, -843), (780, -892), (728, -922)], 19)), ({"golf": "fairway"}, STRIP([(440, -663), (400, -625), (300, -565), (205, -522)], 17)),
            ({"golf": "tee"}, OVAL(1150, -640, 7, 5, -.6)), ({"golf": "tee"}, OVAL(655, -905, 7, 5, .7)), ({"golf": "tee"}, OVAL(525, -745, 7, 5, .7)), ({"golf": "tee"}, OVAL(195, -562, 7, 5, -.3))]
            + [({"golf": "bunker"}, BLOB(x, z, r, k)) for k, (x, z, r) in enumerate([(845, -876, 8), (829, -888, 9), (812, -900, 8), (760, -884, 6), (712, -915, 5), (674, -936, 6), (690, -966, 5), (985, -716, 7), (970, -725, 6),
                (560, -790, 5), (528, -790, 5), (540, -836, 5), (290, -588, 8), (274, -580, 9), (258, -570, 7), (180, -478, 5), (128, -522, 5), (430, -622, 6)])]),
    # calm: the holes whose fairways and greens are made gentler than the real land.
    # base: how high the lowest land really is, which is brought down to the game's water. gorges: paths cross their streams on long timber bridges, from rim to rim.
    # pool: a pond high above the rest is a broad bit of stream: its middle line, and half its width at each quarter
    "jadefall": dict(at=(21.3775, -157.799), turn=0.0, land=(-955, -475, 1216, 640), course="Ko'olau Golf Club", number=10, up=1.0, round=9000, base=64.0, gorges=True, calm=range(1, 19),
        mine=lambda t, inside: inside, clubhouse="(none)", near=130, floors=(2, 1), sandy=True, fairways=95, tracks=("cartpath", "path"), pool=([(-120, 226), (-90, 222), (-50, 226), (-8, 241), (28, 250)], [2, 19, 24, 20, 2]),
        more=[({"golf": "hole", "ref": "17", "par": "3"}, [(-88, 322), (84, 214)]), ({"golf": "green"}, OVAL(84, 214, 13, 11, .4)), ({"golf": "tee"}, OVAL(-88, 322, 7, 5, -.5)), ({"golf": "green"}, OVAL(431, 436, 14, 12, .5)), ({"golf": "green"}, OVAL(128, 121, 12, 11, 0))]
            + [({"golf": "bunker"}, BLOB(x, z, r, k)) for k, (x, z, r) in enumerate([(66, 200, 5), (98, 196, 5), (104, 232, 5), (410, 446, 6), (414, 418, 5), (452, 428, 6)])]),
    # theirs: which holes belong to another course on the same land. dunes: how high the ridges of sand between the holes are, which the public heights do not show
    "heatherdune": dict(at=(54.2235, -5.877), turn=-.6, land=(-432, -912, 576, 1216), course="Royal County Down Golf Course", number=11, calm=range(1, 19), up=1.0, round=7600, theirs=lambda t: t.get("golf:course:name") != "Championship", dunes=10.0, swell=3.6, shore_sand=True, tidy=True,
        mine=lambda t, inside: t.get("golf:course:name") == "Championship", clubhouse="Royal County Down", near=130, floors=(2, 1), sandy=True, fairways=110, tracks=("cartpath", "path"), coast=[(9000, -6700), (9000, 6300)], fine=3.5),
    "sakurane": dict(at=(34.948, 139.142), turn=0.0, land=(-432, -928, 640, 1152), course="富士コース", number=12, calm=range(1, 19), up=1.0, round=9000, inside_only=True, tidy=True,
        mine=lambda t, inside: inside, clubhouse="(none)", near=130, floors=(2, 1), sandy=True, fairways=95, tracks=("cartpath", "path"), coast=[(-5300, -12000), (12000, -12000), (12000, 7500)], made=True),
    # lakes: round the lakes on the map, and what of them is land: x, z, x, z, half width. river_wide: the river beside the course is wide and slow, and all of it lies at the level of the lakes
    "thornveld": dict(at=(-25.444, 31.536), turn=.5, land=(-1200, -480, 1728, 704), course="Championship Course", number=13, calm=range(1, 19), up=1.0, round=8000, river=((-7000, -7000, 8500, 7000), None, 0), swell=1.6, grand=1.35, homes=(9.5, 5.5), skip=[(22, -285)], dry=[[(-137, -190), (-134, -150), (-124, -110)]], theirs=lambda t: t.get("golf:course:name") != "Championship Course",
        mine=lambda t, inside: t.get("golf:course:name") == "Championship Course", clubhouse="(none)", near=130, floors=(1, 1), sandy=True, fairways=95, tracks=("cartpath", "path"), made=True,
        more=[({"golf": "green"}, OVAL(1031, -749, 14, 11, .4)), ({"golf": "green"}, OVAL(-137, -190, 14, 12, .1))]),
    # isles: islands on the map stay land. shores: other shores of the map, and how they are closed
    "northlight": dict(at=(68.341, 14.136), turn=0.0, land=(-640, -608, 960, 832), course="Lofoten Golf Links", number=14, calm=range(1, 19), up=1.0, round=8000, skip=[(-295, 62)], tees={4: (54, -426), 17: (31, -435)}, isles=True, lakes=True, dunes=5.0, swell=3.0, tidy=True,
        mine=lambda t, inside: True, clubhouse="(none)", near=130, floors=(2, 1), sandy=True, fairways=95, tracks=("cartpath", "path"), coast=[(575, 12000), (-12000, 12000), (-12000, -12000), (12000, -12000), (12000, 4559)], shores=[(1, [(-12000, -673), (-12000, 4559)])]),
    # bite: the sea is brought in to where the land is this high, so that the cliffs drop straight into it
    "shearwater": dict(at=(-39.653, 177.045), turn=-.7, land=(-672, -1248, 640, 1664), course="Cape Kidnappers Golf Course", number=15, calm=range(1, 19), up=1.0, round=8000, skip=[(-120, 244)], bite=80.0, homes=(6.0, 4.4), swell=2.4, tidy=True,
        mine=lambda t, inside: True, clubhouse="(none)", near=130, floors=(1, 1), sandy=True, fairways=95, tracks=("cartpath", "path"), coast=[(-14400, -14000), (16000, -14000), (16000, 16858)]),
    # after Darlington Golf Club, County Durham: the map has only its outline, three greens and a bunker. The rest was traced from Sentinel-2 satellite pictures and descriptions of the holes (README)
    "skerneside": dict(at=(54.5525, -1.5270), turn=0.0, land=(-672, -392, 896, 512), course="Darlington Golf Course", number=16, up=1.0, round=8000, lakes=True, swell=.8, homes=(9.5, 5.0), skip=[(-168, 132)], wooded=True,
        town=dict(area=[(345, 262), (470, 225), (590, 235), (660, 180), (900, 180), (900, 560), (130, 560), (130, 340), (285, 300)], at=(500, 400), turn=.22, thin=700, spires=[]),
        mine=lambda t, inside: True, clubhouse="(none)", near=130, floors=(2, 2), sandy=True, fairways=400, tracks=("cartpath", "path")),
}

def heights(name, s):
    """The real height of the land at any place, from what tools/heights.py put together."""
    a = np.load(HERE / f"maps/{name}.heights.npz"); la, lo = s["at"]; east = 111320 * math.cos(math.radians(la)); c, n = math.cos(s["turn"]), math.sin(s["turn"])
    def real(x, z, part):
        zoom, x0, y0 = a[part + "_at"]; h = a[part].astype("f4") / 10; e, v = x * c + z * n, z * c - x * n
        lat, lon = la - v / 111200, lo + e / east; N = 2 ** int(zoom)
        u = ((lon + 180) / 360 * N - x0) * 256 - .5; w = ((1 - np.arcsinh(np.tan(np.radians(lat))) / math.pi) / 2 * N - y0) * 256 - .5
        u, w = np.clip(u, 0, h.shape[1] - 1.01), np.clip(w, 0, h.shape[0] - 1.01); i, j = u.astype(int), w.astype(int); u, w = u - i, w - j
        return (h[j, i] * (1 - u) + h[j, i + 1] * u) * (1 - w) + (h[j + 1, i] * (1 - u) + h[j + 1, i + 1] * u) * w
    return real

def main(name):
    s = SPEC[name]; data = json.load(gzip.open(HERE / f"maps/{name}.json.gz"))["elements"]
    data += [dict(type="way", tags=t, geometry=[dict(x=x, z=z) for x, z in list(at) + ([at[0]] if t["golf"] != "hole" else [])]) for t, at in s.get("more", [])]
    la, lo = s["at"]; east = 111320 * math.cos(math.radians(la)); c, n = math.cos(s["turn"]), math.sin(s["turn"])
    def place(g):
        x, z = (g["x"], g["z"]) if "x" in g else ((g["lon"] - lo) * east, -(g["lat"] - la) * 111200)
        return x * c - z * n, x * n + z * c
    line = lambda e: [place(g) for g in e["geometry"]]
    tag = lambda e: e.get("tags", {})
    def shape(e):
        if e["type"] == "way": return Polygon(line(e)).buffer(0) if len(e["geometry"]) > 3 else Polygon()
        out = lambda role: unary_union(shapely.polygonize([shapely.node(shapely.MultiLineString([line(m) for m in e["members"] if m["type"] == "way" and m["role"] == role]))]))
        return out("outer").difference(out("inner"))
    x0, z0, nx, nz = s["land"]; land = box(x0, z0, x0 + nx * CELL, z0 + nz * CELL)
    course = unary_union([shape(e) for e in data if tag(e).get("leisure") == "golf_course" and (tag(e).get("name") == s["course"] or "inside_only" in s and s["course"] in tag(e).get("name", ""))])
    if s.get("coast"): # the sea: the shore on the map, closed far out
        shore = linemerge([LineString(line(e)) for e in data if tag(e).get("natural") == "coastline"]); every = list(getattr(shore, "geoms", [shore])); shore = max(every, key=lambda l: l.length)
        shore = shore.simplify(s.get("fine", 2.5)); s["sea"] = [[(round(x, 1), round(z, 1)) for x, z in list(shore.coords) + s["coast"]]]
        if "isles" in s: s["sea"] += [[(round(x, 1), round(z, 1)) for x, z in l.simplify(3).coords[:-1]] for l in every if l.is_ring and l is not max(every, key=lambda l: l.length) and Polygon(l).area >= 3000 and Point(0, 0).distance(l) < 7000]
        byl = sorted(every, key=lambda l: -l.length)
        for k, close in s.get("shores", ()): s["sea"].append([(round(x, 1), round(z, 1)) for x, z in list(byl[k].simplify(8).coords) + close])
        s["islets"] = [[round(l.centroid.x, 1), round(l.centroid.y, 1), round(math.sqrt(Polygon(l).area / math.pi), 1)] for l in every if l.is_ring and l is not shore and Polygon(l).area < 3000]
    if "isles" in s: sea = Polygon(s["sea"][0]).buffer(0).difference(unary_union([Polygon(q).buffer(0) for q in s["sea"][1:]])); s["islets"] = [q for q in s["islets"] if abs(q[0]) < 1500 and abs(q[1]) < 1500]
    else: sea = unary_union([Polygon(q).buffer(0) for q in s.get("sea", [])])
    if "bite" in s:
        X, Z = np.meshgrid(np.arange(x0 - 700, x0 + nx * CELL + 700, 6.0), np.arange(z0 - 700, z0 + nz * CELL + 700, 6.0)); h = heights(name, s)(X, Z, "fine")
        low = [box(X[j, a], Z[j, 0], X[j, b - 1] + 6, Z[j, 0] + 6) for j in range(h.shape[0]) for row in [np.concatenate([[0], (h[j] < s["bite"]).astype(int), [0]])] for a, b in zip(np.where(np.diff(row) == 1)[0], np.where(np.diff(row) == -1)[0])]
        low = unary_union(low).buffer(.1).intersection(sea.buffer(260)); low = max((g for g in getattr(low, "geoms", [low])), key=lambda g: g.area); sea = unary_union([sea, low]).buffer(12).buffer(-24).buffer(12); sea = max(getattr(sea, "geoms", [sea]), key=lambda g: g.area)
        sea = Polygon(sea.exterior).simplify(2.5); s["sea"] = [[(round(x, 1), round(z, 1)) for x, z in list(sea.exterior.coords)[:-1]]]
    if "river" in s: # islands are rings of their own, and what lies in two rings is dry
        water = unary_union([shape(e) for e in data if tag(e).get("natural") == "water" and tag(e).get("water") == "river"]); clean = lambda g: unary_union([Polygon(p.exterior, [i for i in p.interiors if Polygon(i).area > 900]) for p in getattr(g, "geoms", [g]) if p.area > 900])
        most, above = (box(*(b or (9e4, 9e4, 9e4 + 1, 9e4 + 1))) for b in s["river"][:2]); sea = clean(water.intersection(most).difference(above).simplify(2)); upper = clean(water.intersection(above).simplify(2)); rings = lambda g: [[(round(x, 1), round(z, 1)) for x, z in list(r.coords)[:-1]] for p in getattr(g, "geoms", [g]) for r in [p.exterior] + list(p.interiors)]
        s["sea"] = rings(sea)
        if s["river"][1]: lip = sea.intersection(upper.buffer(.5)).bounds; s["falls"] = [round(lip[0], 1), lip[3], round(lip[2], 1), lip[3], s["river"][2]]; s["above"] = upper; s["upper"] = rings(upper)
        runs = shapely.line_merge(shapely.MultiLineString([l for e in data if e["type"] == "way" and tag(e).get("waterway") == "river" for l in [LineString(line(e))]]), directed=True); s["flow"] = [[[round(v, 1) for v in q] for q in l.simplify(6).coords] for g in getattr(runs, "geoms", [runs]) for l in getattr(g.intersection(most), "geoms", [g.intersection(most)]) if l.length > 30]
    if "inside_only" in s: data = [e for e in data if "golf" not in tag(e) or course.distance(Point(line(e)[0]) if e["type"] == "way" else shape(e)) < 30]
    if "theirs" in s: s["not_near"] = 1
    if "not_near" in s: # leave out what belongs to the other course
        run = lambda other: unary_union([LineString(line(e)) for e in data if tag(e).get("golf") == "hole" and (s["theirs"](tag(e)) if "theirs" in s else tag(e).get("ref", "").endswith(s["not_near"])) == other]); theirs, ours = run(True), run(False)
        data = [e for e in data if tag(e).get("golf") not in ("fairway", "green", "bunker", "tee") or theirs.distance(shape(e).centroid) > min(ours.distance(shape(e).centroid), 45)]
    ponds = [shape(e) for e in data if ("first" in s or "river" in s or "lakes" in s) and tag(e).get("natural") == "water" and tag(e).get("water") != "river" and shape(e).distance(course) < 5 and shape(e).area > 200] # lakes with the shape they have on the map
    if "river" in s: ponds = [unary_union(ponds).buffer(2).buffer(-2)]
    if "dry" in s: ponds = [w.difference(unary_union([LineString([place(dict(x=x, z=z)) for x, z in l]).buffer(17) for l in s["dry"]])).buffer(-1).buffer(1) for w in ponds] # a green that reaches out into its lake
    ponds = [p for w in ponds for p in getattr(w.simplify(.8), "geoms", [w.simplify(.8)]) if p.area > 200]
    greens = [shape(e) for e in data if tag(e).get("golf") == "green"]
    holes, used = [], {}
    for i in range(1, 19):
        e = next(e for e in data if tag(e).get("golf") == "hole" and tag(e).get("ref") == s.get("ref", "{}").format(i) and s["mine"](tag(e), course.distance(Point(line(e)[0])) < 30))
        at = line(e); at[1:-1] = s.get("round_", {}).get(i, at[1:-1]); at[0] = s.get("tees", {}).get(i, at[0]); g = min(range(len(greens)), key=lambda k: greens[k].distance(Point(at[-1]))); used.setdefault(g, []).append(i); holes.append([s["pars"][i - 1] if "pars" in s else int(tag(e)["par"]), at, g])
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
    if "tidy" in s: ways = unary_union([LineString(at) for _, at, _ in holes]); fair = unary_union([p for p in getattr(fair, "geoms", [fair]) if p.distance(ways) < 12]) # not the practice ground
    if s.get("open"): # mown right up to the tees, and between fairways that nearly touch
        fair = fair.buffer(7).buffer(-7).intersection(course.buffer(3))
        gap = lambda l: LineString([l.coords[0], l.coords[1]]).intersection(fair).distance(Point(l.coords[0])) # from the tee to where the line comes to the fairway
        lines = [LineString(at) for par, at, g in holes if par > 3 and LineString(at[:2]).intersects(fair)]
        fair = unary_union([fair] + [l.intersection(Point(l.coords[0]).buffer(gap(l) + 6)).buffer(12) for l in lines if gap(l) < s["open"]])
    if s.get("fairways"): # where the map leaves one out: mown from this far beyond the tee
        for i, (par, at, g) in enumerate(holes):
            if par < 4: continue
            l = LineString(at); wide = lambda d: 15 + 3 * math.sin(d * .03 + i)
            bits = [l.interpolate(d).buffer(wide(d)) for d in np.arange(s["fairways"], l.length - 14, 5) if fair.distance(l.interpolate(d)) > 14]
            if bits: fair = unary_union([fair] + bits)
        fair = fair.buffer(5).buffer(-10).buffer(5).difference(sea.buffer(9)).difference(unary_union(ponds).buffer(4))
    if "made" in s: # few or no bunkers on the map: some are made up, beside where drives land and round the greens
        have = unary_union([shape(e) for e in data if tag(e).get("golf") == "bunker"]); rng = np.random.default_rng(s["number"]); wet = unary_union([sea] + ponds); new = []
        for i, (par, at, g) in enumerate(holes):
            l = LineString(at); end = np.array(at[-1]); a = np.array(l.interpolate(l.length - 25).coords[0]); d = (end - a) / np.hypot(*(end - a)); w = np.array([-d[1], d[0]]); turn = rng.choice([-1, 1])
            spots = [] if not have.is_empty and have.distance(greens[g]) < 14 else [(end + d * f + w * o * turn, r) for f, o, r in ((-9, 19, 5.2), (3, 21, 4.6), (6, -20, 5.0), (-16, -15, 4.4))[:int(rng.integers(3, 5))]]
            for k, o in ((225, 20), (243, 21), (l.length - 75, -19)) if par > 3 else ():
                if k > l.length - 60: continue
                p, q = np.array(l.interpolate(k).coords[0]), np.array(l.interpolate(k + 5).coords[0]); e = (q - p) / np.hypot(*(q - p))
                if have.is_empty or have.distance(Point(p)) > 45: spots.append((p + np.array([-e[1], e[0]]) * (o + rng.uniform(-2, 2)) * turn, 5.6))
            for p, r in spots:
                b = Polygon(BLOB(p[0], p[1], r * s.get("grand", 1) * rng.uniform(.9, 1.2), rng.uniform(0, 6)))
                for _ in range(8): # out of the green
                    if b.distance(mown) > 2.2: break
                    m = mown.centroid if mown.geom_type == "Polygon" else greens[g].centroid; v = np.array([b.centroid.x - m.x, b.centroid.y - m.y]); v = v / np.hypot(*v) * 1.5; b = shapely.affinity.translate(b, *v)
                if b.distance(mown) > 2 and (wet.is_empty or b.distance(wet) > 5) and all(b.distance(q) > 1.5 for q in new): new.append(b)
        print("bunkers made up:", len(new)); data += [dict(type="way", tags={"golf": "bunker"}, geometry=[dict(x=(x := q[0]) * c + q[1] * n, z=q[1] * c - x * n) for q in b.exterior.coords]) for b in new]
    pots = []; sand = Polygon()
    if s.get("gorges"): # no bunker on a slope that no ball would come to rest on, or get out of
        real = heights(name, s)
        def lean(p): b = p.bounds; q = [float(real(np.array([x]), np.array([z]), "fine")[0]) for x, z in ((b[0], p.centroid.y), (b[2], p.centroid.y), (p.centroid.x, b[1]), (p.centroid.x, b[3]))]; return math.hypot((q[1] - q[0]) / (b[2] - b[0]), (q[3] - q[2]) / (b[3] - b[1]))
        steep = [e for e in data if tag(e).get("golf") == "bunker" and shape(e).distance(land) == 0 and lean(shape(e)) > .22]; print("bunkers too steep:", [(round(shape(e).centroid.x), round(shape(e).centroid.y), round(lean(shape(e)), 2)) for e in steep]); data = [e for e in data if not any(e is q for q in steep) and not (tag(e).get("natural") == "sand" and any(shape(q).intersects(shape(e)) for q in steep))]
    if s.get("sandy"): sand = unary_union([shape(e).buffer(.6).buffer(-.3) for e in data if (tag(e).get("golf") == "bunker" or tag(e).get("natural") == "beach" and "shore_sand" not in s) and shape(e).distance(land) == 0]).difference(mown.buffer(.8)).difference(unary_union(ponds).buffer(1)); fair = fair.difference(sand.buffer(1.2))
    for e in data:
        if tag(e).get("golf") != "bunker" or s.get("sandy"): continue
        p = shape(e)
        if p.area < 4 or not course.buffer(6).contains(p.centroid) or not land.contains(p): continue
        q = list(p.minimum_rotated_rectangle.exterior.coords); u, v = [np.subtract(q[k + 1], q[k]) for k in (0, 1)]
        if np.hypot(*u) < np.hypot(*v): u, v = v, u
        long = min(max(np.hypot(*u) / np.hypot(*v), 1), 2.4); r = math.sqrt(p.area / math.pi / long); turn = math.atan2(u[1], u[0])
        if greens_near := mown.distance(p.centroid) < r + .8: r = max(1.5, mown.distance(p.centroid) - .8)
        pots.append([round(p.centroid.x, 1), round(p.centroid.y, 1), round(max(r, 1.5), 2), round(min(.95 + .05 * math.sqrt(p.area), 1.6), 2), round(long, 2), round(turn, 2)])
    pots.sort(key=lambda p: p[1])
    streams = [LineString(line(e)) for e in data if tag(e).get("waterway") == "stream" and ("gorges" in s or not tag(e).get("tunnel"))]
    streams = linemerge([l for l in streams if l.intersects(land.buffer(-20))]); streams = getattr(streams, "geoms", [streams])
    streams = [getattr(l.intersection(land.buffer(-24)), "geoms", [l.intersection(land.buffer(-24))])[0] for l in streams if l.distance(course) < 60]
    if "burn" in s: streams = [LineString(s["burn"][0] + list(l.coords)[s["burn"][1]:s["burn"][2]] + s["burn"][3]) for l in streams[:1]]
    streams = [[[round(v, 1) for v in q] for q in l.simplify(.7).coords] for l in streams if l.length > 40]
    paths = []
    for e in data:
        t = tag(e)
        if not (t.get("golf") in s.get("tracks", ("cartpath",)) or t.get("name") in s.get("roads", ())) or e["type"] != "way" or t.get("building"): continue
        for l in getattr(LineString(line(e)).intersection(land.buffer(-8)), "geoms", [LineString(line(e)).intersection(land.buffer(-8))]):
            if l.length > 12 and l.distance(course) < 40: paths.append([[round(v, 1) for v in q] for q in l.simplify(.4).coords])
    paths += s.get("tracks_more", [])
    if "joined" in s: streams = [sum((streams[k] for k in g), []) for g in s["joined"]]
    bridges = [] # where a path meets a stream: x, z, x, z, half width, hump
    for p in paths if "joined" in s else []:
        for q in streams:
            p_, q_ = LineString(p), LineString(q); x = p_.intersection(q_)
            for m in getattr(x, "geoms", [x]):
                if x.is_empty or m.geom_type != "Point" or any(math.hypot((b[0] + b[2]) / 2 - m.x, (b[1] + b[3]) / 2 - m.y) < 9 for b in bridges): continue
                k = p_.project(m); a, b = p_.interpolate(max(0, k - 5)), p_.interpolate(min(p_.length, k + 5)); d = math.hypot(b.x - a.x, b.y - a.y)
                if d > 8: bridges.append([round(v, 1) for v in (a.x, a.y, b.x, b.y)] + [.9, .25])
    if s.get("gorges"):
        real = heights(name, s); up = lambda p: float(real(np.array([p.x]), np.array([p.y]), "fine")[0]); i = 0
        while i < len(paths): # each path is cut in two where it goes over, and the rest of it looked at in its turn
            l = LineString(paths[i]); i += 1
            for q in streams:
                x = l.intersection(LineString(q)); m = next((m for m in getattr(x, "geoms", [x]) if not m.is_empty and m.geom_type == "Point" and all(math.hypot((b[0] + b[2]) / 2 - m.x, (b[1] + b[3]) / 2 - m.y) > 14 for b in bridges) and 7 < l.project(m) < l.length - 7), None)
                if m is None: continue
                k, y = l.project(m), up(m)
                def rim(way): # as far as it pays to go, by how much higher one gets
                    far = [d for d in np.arange(7, 46, 1.5) if 2 < k + way * d < l.length - 2]; return k + way * max(far, key=lambda d: up(l.interpolate(k + way * d)) - .20 * d) if far else k + way * 6.5
                a, b = rim(-1), rim(1); p0, p1 = l.interpolate(a), l.interpolate(b); long = p0.distance(p1)
                bridges.append([round(v, 1) for v in (p0.x, p0.y, p1.x, p1.y)] + [1.3, round(min(.3 + long * .012, .9), 2), 1, 1]); print("bridge", round(long), "m long,", round(max(up(p0), up(p1)) - y, 1), "m over the stream")
                cut = lambda f, t: [[round(v, 1) for v in q] for q in shapely.ops.substring(l, f, t).coords]
                paths[i - 1] = cut(0, a + .5); paths.append(cut(b - .5, l.length)); i -= 1; break
    bridges += s.get("spans", [])
    print("bridges", bridges)
    houses = []
    for e in data:
        t = tag(e)
        if not t.get("building"): continue
        p = shape(e)
        if p.is_empty or p.area < 45 or any(p.distance(Point(q)) < 9 for q in s.get("skip", ())) or p.centroid.distance(land) > 25 or s["clubhouse"] in t.get("name", "") or sea.contains(p.centroid): continue
        if "out" in s and not Polygon(s["out"]).buffer(-3).contains(p.centroid) or "out" not in s and (p.distance(course) > s["near"] or p.distance(unary_union([fair, mown] + [LineString(at) for _, at, _ in holes])) < 16): continue
        q = list(p.minimum_rotated_rectangle.exterior.coords); u, v = [np.subtract(q[k + 1], q[k]) for k in (0, 1)]
        m = p.minimum_rotated_rectangle.centroid; k = math.sqrt(max(p.area / p.minimum_rotated_rectangle.area, .6))
        houses.append([round(m.x, 1), round(m.y, 1), round(float(np.hypot(*u)) / 2 * k, 1), round(float(np.hypot(*v)) / 2 * k, 1), round(-math.atan2(u[1], u[0]), 3), float(t.get("building:levels", s.get("floors", (3, 2))[p.area < 250])), t.get("name", "")])
    if "town" in s: # the rest of the town, made up: rows of houses further back, fewer the further out
        rng = np.random.default_rng(4); water = unary_union([Polygon(q) for q in s.get("sea", [])]); t = s["town"]; c1, s1 = math.cos(t["turn"]), math.sin(t["turn"])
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
    if "homes" in s: # none larger than this, half its long side and half its short one: lodges, where the map has whole blocks
        for h in houses: k = 2 if h[2] >= h[3] else 3; h[k], h[5 - k] = min(h[k], s["homes"][0]), min(h[5 - k], s["homes"][1])
    if "castle" in s: # a great hotel, which looks over the course
        x, z, w, d, floors = s["castle"]; houses.append([round(v, 1) for v in (x * c - z * n, x * n + z * c)] + [w, d, 1.45, floors, 4])
    if "around" in s: # stands on either side of a short hole and behind its green, looking at it
        at = holes[s["around"] - 1][1]; a, b = np.array(at[0]), np.array(at[-1]); d = (b - a) / np.hypot(*(b - a)); w = np.array([-d[1], d[0]]); long = np.hypot(*(b - a))
        look = lambda v: round(math.atan2(v[0], v[1]), 3) # its own +z turned this way
        for side in (1, -1):
            for k in range(int(long // 25)): m = a + d * (20 + k * 25) + w * side * 32; houses.append([round(m[0], 1), round(m[1], 1), 12.3, 6.5, look(-w * side), 14.0, 3])
        for t in np.radians((-62, -31, 0, 31, 62)): v = d * math.cos(t) + w * math.sin(t); m = b + v * 38; houses.append([round(m[0], 1), round(m[1], 1), 10.4, 6.5, look(-v), 14.0, 3])
    scrub = unary_union([shape(e) for e in data if tag(e).get("natural") == "scrub"]).intersection(land)
    X, Z = np.meshgrid(x0 + np.arange(nx + 1) * CELL, z0 + np.arange(nz + 1) * CELL); P = shapely.points(X.ravel(), Z.ravel())
    def far(area, most=60):
        shapely.prepare(area); edge = area.boundary; shapely.prepare(edge)
        return np.clip(np.where(shapely.contains(area, P), -1, 1) * shapely.distance(P, edge), -20, most)
    short = far(fair)
    if "first" in s: # beyond the watered grass it is desert: there the distance starts from "first", however near the fairway is
        tees = unary_union([Point(at[0]).buffer(9) for _, at, _ in holes]); green = unary_union([shape(e) for e in data if tag(e).get("golf") in ("rough", "tee", "driving_range") or tag(e).get("landuse") == "grass"] + [fair.buffer(5), mown.buffer(6), tees]).buffer(2).buffer(-2); r = far(green)
        short = np.where(r > 0, s["first"] + r, np.maximum(np.minimum(short, s["first"] - 4.5), s["first"] + 3 * r))
    np.stack([short, far(mown), far(scrub), far(sand)], 1).astype("<f4").tofile(HERE / f"maps/{name}.shape")
    twins = [v for v in used.values() if len(v) > 1]
    rows = lambda a: "[\n\t" + ",\n\t".join(", ".join(json.dumps([float(u) for u in v]) for v in a[i:i + 6]) for i in range(0, len(a), 6)) + "]"
    text = f"class_name {name.capitalize()} extends RefCounted\n## Made by tools/maps.py from OpenStreetMap ((c) OpenStreetMap contributors, ODbL). Change it there.\nconst LAND := {list(s['land'])}\nconst PLAN := [\n" + ",\n".join(out) + "]\n"
    text += f"## Holes that share a green.\nconst TWINS := {twins}\nconst POTS := {rows(pots)}\nconst BURNS := {json.dumps(streams)}\nconst PATHS := {json.dumps(paths)}\nconst BRIDGES := {bridges}\n## Out of bounds: the town.\nconst OUT := {[[float(v) for v in q] for q in s.get('out', [])]}\n"
    if "pool" in s: text += f"const POOL := {[list(map(float, q)) for q in s['pool'][0]]}\nconst BROAD := {[float(v) for v in s['pool'][1]]}\n"
    if "sea" in s: text += f"const SEA := {[[[float(v) for v in q] for q in a] for a in s['sea']]}\n"
    if "river" in s and not s["river"][1]: text += f"## Which way the river runs.\nconst FLOW := {s['flow']}\n"
    elif "river" in s: text += f"## The river over its falls, and which way it runs.\nconst UPPER := {[[list(q) for q in a] for a in s['upper']]}\nconst FLOW := {s['flow']}\n## Where it goes over: from one bank to the other, and how high.\nconst FALLS := {s['falls']}\n"
    if ponds: text += f"const PONDS := {[[[round(v, 1) for v in q] for q in list(p.exterior.coords)[:-1]] for p in ponds]}\n"
    if s.get("islets"): text += f"const ISLETS := {s['islets']}\n"
    if "up" in s: relief(name, s, place, sea, east, ponds, [at for _, at, _ in holes], unary_union([fair, mown]), paths)
    if "wooded" in s: # where trees stand: the rings of each wood, the first its edge and the others clearings
        woods = [shape(e) for e in data if tag(e).get("natural") == "wood" and tag(e).get("source") == "sentinel-2"]; text += f"const WOODS := {[[[[round(v, 1) for v in q] for q in list(r.coords)[:-1]] for r in [p.exterior, *p.interiors]] for w in woods for p in getattr(w, 'geoms', [w])]}\n"
    text += "## Beside the course: middle, half width, half depth, turn, floors, and 2 for a church spire.\nconst HOUSES := " + rows(houses) + "\n"
    (HERE.parent / f"scripts/{name}.gd").write_text(text)
    print(len(pots), "bunkers,", len(streams), "streams,", len(paths), "paths,", len(houses), "houses, scrub", round(scrub.area), "m2; par", sum(h[0] for h in holes))

def calm(h, X, Z, step, blur, lines, play, which, most=.10, across=.06):
    """The land under the fairways and greens of these holes made gentle enough to play from: along the hole no steeper than most, and across it only a part of what it was. The land beside them keeps its cliffs."""
    P = shapely.points(X.ravel(), Z.ravel()); near = np.zeros(X.shape); total = np.zeros(X.shape); soft = blur(h, round(9 / step)); x0, z0 = X[0, 0], Z[0, 0]
    at = lambda x, z: soft[np.clip(np.round((z - z0) / step).astype(int), 0, h.shape[0] - 1), np.clip(np.round((x - x0) / step).astype(int), 0, h.shape[1] - 1)]
    mine = unary_union([l for l in getattr(play, "geoms", [play]) if any(l.distance(LineString(lines[k - 1])) < 12 and min(range(18), key=lambda j: l.centroid.distance(LineString(lines[j]))) == k - 1 for k in which)]) if len(which) < 18 else play
    for k in which:
        l = LineString(lines[k - 1]); q = np.array([l.interpolate(d).coords[0] for d in np.arange(0, l.length, 3)] + [l.coords[-1]])
        for _ in range(12): q[1:-1] = (q[:-2] + 2 * q[1:-1] + q[2:]) / 4 # rounder bends
        l = LineString(q); n = int(l.length / 2) + 1; t = np.linspace(0, l.length, n); q = np.array([l.interpolate(d).coords[0] for d in t]); d = np.gradient(q, axis=0); d /= np.hypot(*d.T)[:, None]; w = np.stack([-d[:, 1], d[:, 0]], 1)
        smooth = lambda a, r: np.convolve(np.pad(a, r, mode="edge"), np.hanning(2 * r + 3)[1:-1] / np.hanning(2 * r + 3)[1:-1].sum(), "valid")
        inside = shapely.distance(shapely.points(q), play) < 8; high = smooth(at(q[:, 0], q[:, 1]), 10); may = np.cumsum(np.where(inside, most, .7) * np.gradient(t)) # off the fairway it may climb and fall as it likes
        gap = np.abs(may[:, None] - may[None]); high = smooth(((high[None] + gap).min(1) + (high[None] - gap).max(1)) / 2, 6) # the nearest line that is nowhere steeper
        first = int(np.argmax(inside)) # no hill hides the fairway from the tee: what stands over the line to it is cut away, in a wide hollow
        if first > 5: far = shapely.distance(P, LineString(q[:first + 1])).reshape(X.shape); i = np.clip(shapely.line_locate_point(l, P) / l.length * (n - 1), 0, first).reshape(X.shape) / first; h = np.minimum(h, high[0] + (high[first] - high[0]) * i + np.clip(far - 12, 0, None) * .32 + np.clip(far - 60, 0, None))
        lean = (at(*(q + w * 18).T) - at(*(q - w * 18).T)) / 36; lean = smooth(np.clip(lean * .35, -across, across), 14)
        far = shapely.distance(P, l).reshape(X.shape); near_ = far < 75; p = P[near_.ravel()]; i = np.clip(shapely.line_locate_point(l, p) / l.length * (n - 1), 0, n - 1); xz = np.stack([X[near_], Z[near_]], 1); j = np.round(i).astype(int)
        side = np.clip(((xz - q[j]) * w[j]).sum(1), -45, 45); v = np.interp(i, np.arange(n), high) + side * np.interp(i, np.arange(n), lean); g = 1 / (far[near_] + 4) ** 2 * (1 - far[near_] / 75) ** 2
        near[near_] += v * g; total[near_] += g
    d = shapely.distance(P, mine).reshape(X.shape); r = np.clip((d - 4) / 38, 0, 1); r = np.where(total > 0, 1 - r * r * (3 - 2 * r), 0); to = np.where(total > 0, near / np.maximum(total, 1e-12), h)
    for _ in range(2): to = np.where(r > .02, blur(to, round(5 / step)), to) # no seams between one hole and the next
    return h * (1 - r) + to * r

def noise(X, Z, long, seed):
    """Soft noise between 0 and 1, with hills about this many metres apart."""
    g = np.random.default_rng(seed).random((256, 256)); u, w = X / long + 100, Z / long + 100; i, j = u.astype(int), w.astype(int); e, f = u - i, w - j; e, f = e * e * (3 - 2 * e), f * f * (3 - 2 * f)
    return (g[j % 256, i % 256] * (1 - e) + g[j % 256, (i + 1) % 256] * e) * (1 - f) + (g[(j + 1) % 256, i % 256] * (1 - e) + g[(j + 1) % 256, (i + 1) % 256] * e) * f

def dunes(X, Z, high, lines, play, paths, shore):
    """Ridges of sand beside and between the holes, which run through the valleys: nothing on the way from a tee to its fairway or on it, more the further from play."""
    P = shapely.points(X.ravel(), Z.ravel()); ways = [Point(l[0]).buffer(9) for l in lines]
    for l in lines: l = LineString(l); q = [l.interpolate(t) for t in np.arange(0, l.length, 4)]; k = next((k for k, p in enumerate(q) if play.distance(p) < 1), len(q)); ways.append(LineString(([p.coords[0] for p in q[:k + 1]] + [l.coords[0]])[:max(k + 1, 2)]).buffer(11))
    d = shapely.distance(P, unary_union([play] + ways)).reshape(X.shape); road = shapely.distance(P, shapely.MultiLineString([p for p in paths if len(p) > 1])).reshape(X.shape) if paths else 99
    e = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
    u = X + 26 * noise(X, Z, 90, 1); w = Z * .62 + 30 * noise(X, Z, 110, 2) # longer along the shore than across it
    turned = lambda a: (u * math.cos(a) - w * math.sin(a), u * math.sin(a) + w * math.cos(a)); n_ = noise(*turned(.5), 64, 3) * .6 + noise(*turned(1.2), 43, 9) * .4 # two nets at an angle, so that neither shows
    ridge = np.clip(1 - np.abs(n_ * 2 - 1) * 1.9, 0, 1) ** 1.3 * .8 + .2 * noise(*turned(.9), 25, 4); much = .45 + .75 * noise(X, Z, 210, 5)
    edge = np.minimum(np.minimum(X - X[0, 0], X[0, -1] - X), np.minimum(Z - Z[0, 0], Z[-1, 0] - Z))
    return high * ridge * much * e(5, 34, d) * (.35 + .65 * e(2, 12, road)) * e(30, 95, edge) * e(14, 50, shore)

def relief(name, s, place, sea, east, ponds=(), lines=(), play=None, paths=()):
    """assets/relief_<number>.bin: the real height of the land. Two nets, each: x, z, step, points across and down, then heights in twentieths of a metre over the game's water,
    and for the second, of the country all round, also how far from the sea each point is, in metres up to 127."""
    c, n = math.cos(s["turn"]), math.sin(s["turn"]); WATER = -1.3; real = heights(name, s)
    def blur(h, r): # a soft square, twice
        for _ in range(2):
            for ax in (0, 1): k = np.cumsum(np.concatenate([np.repeat(np.take(h, [0], ax), r + 1, ax), h, np.repeat(np.take(h, [-1], ax), r, ax)], ax), ax); m = h.shape[ax]; h = (np.take(k, np.arange(2 * r + 1, m + 2 * r + 1), ax) - np.take(k, np.arange(0, m), ax)) / (2 * r + 1)
        return h
    out = b""; x0, z0, nx, nz = s["land"]; levels = []
    for p in ponds: # in the game all water lies at one level, so the land is raised or lowered a little round each lake
        q = np.array([p.exterior.interpolate(t, normalized=True).coords[0] for t in np.linspace(0, 1, 40)]); levels.append((p, float(np.percentile(real(q[:, 0], q[:, 1], "fine"), 30)))); print("lake", [round(v) for v in p.bounds], round(levels[-1][1], 1))
    if "river" in s: q = np.array([g.exterior.interpolate(t, normalized=True).coords[0] for g in getattr(sea, "geoms", [sea]) for t in np.linspace(0, 1, 400)]); q = q[(abs(q[:, 0]) < 1500) & (abs(q[:, 1]) < 1500)]; levels.append((sea, float(np.percentile(real(q[:, 0], q[:, 1], "fine"), 30)))); print("river", round(levels[-1][1], 1))
    if "lakes" in s and not sea.is_empty: levels.append((sea, 0.0))
    def off(X, Z):
        if not levels: return s.get("base", 0)
        P = shapely.points(X.ravel(), Z.ravel()); w = [1 / (shapely.distance(P, p) + 25) ** 2 for p, _ in levels]; return (sum(a * l for a, (_, l) in zip(w, levels)) / sum(w)).reshape(X.shape)
    for part, step, lo_, hi in (("fine", 10.0, (x0 - 30, z0 - 30), (x0 + nx * CELL + 30, z0 + nz * CELL + 30)), ("wide", 60.0, (x0 - s["round"], z0 - s["round"]), (x0 + nx * CELL + s["round"], z0 + nz * CELL + s["round"]))):
        q = 5 if part == "fine" else 1; X, Z = np.meshgrid(np.arange(lo_[0], hi[0], step / q), np.arange(lo_[1], hi[1], step / q))
        h = real(X, Z, part)
        if not sea.is_empty: # what the land would be if it went on out over the water, so that its edge can be as high as it really is
            P = shapely.points(X.ravel(), Z.ravel()); shapely.prepare(sea); edge = sea.boundary; shapely.prepare(edge); wet = shapely.contains(sea, P); d = (np.where(wet, -1, 1) * shapely.distance(P, edge)).reshape(X.shape)
            w = (d > (5 if part == "fine" else 20)).astype("f4") * np.where(h > 1.5, 1, .02) + 1e-6; v = h * w
            for r in (1, 2, 4, 8, 16) if part == "fine" else (1, 2):
                miss = w < .02; bv, bw = blur(v, r), blur(w, r); v, w = np.where(miss, bv, v), np.where(miss, bw, w)
            h = np.where(w > 1e-5, v / w, 2)
        if part == "fine": h = blur(h, 2)
        h = (h - s["up"]) + WATER - off(X, Z) + (2 * s["up"] + .2 if levels else 0)
        if "calm" in s and part == "fine": h = calm(h, X, Z, step / q, blur, lines, play, s["calm"])
        if "dunes" in s and part == "fine": h = h + dunes(X, Z, s["dunes"], lines, play, paths, d)
        if "swell" in s and part == "fine": # the ground rolls a little everywhere but on the greens
            m = s["swell"] * ((noise(X * .9 + Z * .43, Z * .9 - X * .43, 105, 7) - .5) * 1.5 + (noise(X * .7 - Z * .7, Z * .7 + X * .7, 47, 8) - .5) * .5) * np.clip((np.minimum(np.minimum(X - X[0, 0], X[0, -1] - X), np.minimum(Z - Z[0, 0], Z[-1, 0] - Z)) - 30) / 60, 0, 1) * (np.clip((d - 8) / 40, 0, 1) if not sea.is_empty else 1); flat = m
            for l in lines: far = np.hypot(X - l[-1][0], Z - l[-1][1]); k = np.clip((40 - far) / 24, 0, 1); flat = flat + (m.flat[np.argmin(far)] - flat) * k * k * (3 - 2 * k)
            h = h + flat
        if "crags" in s and part == "wide": # ridges and gullies too small for the public heights, sharper the higher up
            rng = np.random.default_rng(3); a = np.clip((h - s["crags"]) / 420, 0, 1); a = a * a * (3 - 2 * a)
            for long, much in ((950, 150), (420, 85), (190, 40)):
                g = rng.random((400, 400)); u, w = (X * .86 + Z * .5 + 20000) / long, (Z * .86 - X * .5 + 20000) / long; i, j = u.astype(int), w.astype(int); e, f = u - i, w - j; e, f = e * e * (3 - 2 * e), f * f * (3 - 2 * f)
                n_ = (g[j % 400, i % 400] * (1 - e) + g[j % 400, (i + 1) % 400] * e) * (1 - f) + (g[(j + 1) % 400, i % 400] * (1 - e) + g[(j + 1) % 400, (i + 1) % 400] * e) * f; h = h + a * much * (1.15 - 3.2 * np.abs(n_ - .5))
        for ax, az, bx, bz, top, foot, high in s.get("raise_", ()):
            u, w = X * c + Z * n, Z * c - X * n; ex, ez = bx - ax, bz - az; t = np.clip(((u - ax) * ex + (w - az) * ez) / (ex * ex + ez * ez), 0, 1); r = np.clip((np.hypot(u - ax - t * ex, w - az - t * ez) - top) / foot, 0, 1); h = h + high * (1 - r * r * (3 - 2 * r))
        h = h + s.get("lift", 0)
        if "above" in s: # the bed and the banks of the river over its falls
            P = shapely.points(X.ravel(), Z.ravel()); shapely.prepare(s["above"]); d2 = (np.where(shapely.contains(s["above"], P), -1, 1) * shapely.distance(P, s["above"].boundary)).reshape(X.shape); y = WATER + s["river"][2]
            k = np.clip((d2 - 2) / 16, 0, 1); h = np.where(d2 < 120, np.maximum(h, y + 2.5 * np.clip((120 - d2) / 80, 0, 1)), h); h = np.where(d2 < 18, (y - 1.5) * (1 - k) + h * k, h)
        if levels or "base" in s: h = np.where(h < 1.6, 1.6 - .7 * (1 - np.exp(np.minimum(h - 1.6, 0) / .7)), h) # no dry ground under the level of the lakes
        if "grow" in s and part == "wide": m = np.hypot(X, Z); h = np.where(h > 0, h * (1 + (s["grow"] - 1) * np.clip((m - 1500) / 3000, 0, 1)), h)
        h = h[::q, ::q]; out += np.array([lo_[0], lo_[1], step, h.shape[1], h.shape[0]], "<f4").tobytes() + np.clip(np.round(h * 20), -32000, 32000).astype("<i2").tobytes()
        if part == "wide": out += (np.clip(np.round(d), -127, 127) if not sea.is_empty else np.full(h.shape, 127)).astype("i1").tobytes()
        print(part, h.shape, round(float(h.min()), 1), round(float(h.max()), 1))
    (HERE.parent / f"assets/relief_{s['number']}.bin").write_bytes(out)

main(sys.argv[1])
