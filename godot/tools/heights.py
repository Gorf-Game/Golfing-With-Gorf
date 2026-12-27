#!/usr/bin/env python3
"""Puts together elevation tiles for tools/maps.py: one fine picture of the course and one coarse one of the country round it.
Tiles: https://s3.amazonaws.com/elevation-tiles-prod/terrarium/<zoom>/<x>/<y>.png, saved in a folder as <zoom>_<x>_<y>.png.
Usage: python3 tools/heights.py <folder> <name>. Writes tools/maps/<name>.heights.npz. Needs numpy and pillow.
The data is from Mapzen's terrain tiles, made from public surveys (3DEP and SRTM courtesy of the U.S. Geological Survey, CDEM of Natural Resources Canada and others). Keep that credit."""
import pathlib, sys
import numpy as np
from PIL import Image
folder, name = pathlib.Path(sys.argv[1]), sys.argv[2]
sets, out = {}, {}
for f in folder.glob("*_*_*.png"):
    z, x, y = map(int, f.stem.split("_")); sets.setdefault(z, {})[x, y] = f
for part, z in (("fine", max(sets)), ("wide", min(sets))):
    t = sets[z]; x0, y0 = min(x for x, _ in t), min(y for _, y in t); x1, y1 = max(x for x, _ in t), max(y for _, y in t)
    a = np.zeros(((y1 - y0 + 1) * 256, (x1 - x0 + 1) * 256), "f4")
    for (x, y), f in t.items(): a[(y - y0) * 256:(y - y0 + 1) * 256, (x - x0) * 256:(x - x0 + 1) * 256] = np.asarray(Image.open(f).convert("RGB")).astype("f4") @ np.array([256, 1, 1 / 256], "f4") - 32768
    out[part] = np.round(np.clip(a, -20, 3200) * 10).astype("i2"); out[part + "_at"] = np.array([z, x0, y0]); print(part, z, a.shape, a.min(), a.max())
np.savez_compressed(pathlib.Path(__file__).parent / f"maps/{name}.heights.npz", **out)
