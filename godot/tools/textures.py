"""Makes the textures for gravel, sand and clouds. Usage: python3 tools/textures.py assets/textures   (needs numpy, scipy and Pillow)

gravel.png  colour of the stones, with their height in alpha. One tile is 1.2 m.
sand.png    red: height of the grains and lumps, green: how light the grain is. One tile is 1.1 m.
clouds.png  red: where the heaped clouds are, blue: high wisps.
lumps.png   the billows of the heaped clouds: a solid block, cut into 64 slices.
All of them repeat without a seam.
"""
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

rng = np.random.default_rng(18)


def level(a, low=0.5, high=99.5):
    lo, hi = np.percentile(a, [low, high])
    return np.clip((a - lo) / (hi - lo), 0, 1)


def noise(n, power, lowest=1, squash=1.0):
    """Noise that repeats, with its strength falling off by the given power of the frequency."""
    f = np.fft.fftfreq(n) * n
    x, y = np.meshgrid(f, f)
    r = np.hypot(x * squash, y)
    r[0, 0] = 1
    k = np.where(r >= lowest, r ** -power, 0)
    k[0, 0] = 0
    return level(np.fft.ifft2(np.fft.fft2(rng.standard_normal((n, n))) * k).real)


def cells(n, count):
    """The nearest and second nearest of some scattered points, and which was nearest."""
    pts = rng.random((count, 2)) * n
    y, x = np.mgrid[0:n, 0:n] + 0.5
    d, i = cKDTree(pts, boxsize=n).query(np.stack([y.ravel(), x.ravel()], 1), k=2, workers=2)
    return d[:, 0].reshape(n, n), d[:, 1].reshape(n, n), i[:, 0].reshape(n, n)


def gravel(n=1024):
    height = noise(n, 1.0, 12) * 0.16
    dust = noise(n, 1.2, 3)[..., None]
    colour = np.array([0.40, 0.335, 0.25]) * (0.72 + 0.4 * dust) * (0.85 + 0.3 * noise(n, 0.2, 60)[..., None])
    kinds = np.array([[0.56, 0.49, 0.39], [0.47, 0.42, 0.35], [0.64, 0.58, 0.48], [0.42, 0.39, 0.36], [0.53, 0.42, 0.30]])
    grit = noise(n, 0.5, 40)
    for count, keep, tall in ((9000, 0.75, 0.42), (2600, 0.62, 0.72), (900, 0.34, 1.0)):  # small stones first, bigger ones on top
        near, far, who = cells(n, count)
        size = n / np.sqrt(count)
        r = rng.random(count)
        edge = (far - near) / size  # nought at the join between two stones
        shape = np.clip((edge - 0.10) / 0.45, 0, 1)
        shape = np.sqrt(1 - (1 - shape) ** 2) * (0.75 + 0.25 * r[who])
        on = (rng.random(count) < keep)[who] & (edge > 0.10)
        stone = kinds[rng.integers(0, len(kinds), count)][who] * (0.8 + 0.4 * r[who])[..., None]
        stone = stone * (0.86 + 0.28 * grit)[..., None] * (0.62 + 0.38 * np.clip(shape * 1.6, 0, 1))[..., None]
        shade = gaussian_filter(on.astype(float), size * 0.10, mode="wrap")  # dark round the foot of each stone
        colour = np.where(on[..., None], stone, colour * (1 - 0.42 * shade)[..., None])
        height = np.where(on, np.maximum(height, 0.15 + tall * 0.8 * shape), height)
    return np.dstack([np.clip(colour, 0, 1), np.clip(height, 0.004, 1)])


def sand(n=512):
    grain = gaussian_filter(rng.standard_normal((n, n)), 0.7, mode="wrap")
    lumps = noise(n, 1.7, 3)
    height = level(level(grain) * 0.34 + lumps * 0.66)
    light = level(grain * 0.6 + gaussian_filter(rng.standard_normal((n, n)), 1.6, mode="wrap") * 1.2)
    light = np.where(rng.random((n, n)) > 0.997, 0.05, light * 0.7 + 0.3 * lumps)
    return np.dstack([height, light, np.zeros((n, n))])


def clouds(n=1024):
    # heaps: round cells of several sizes, laid over broad drifts
    heap = np.zeros((n, n))
    for count, much in ((60, 0.5), (260, 0.28), (1100, 0.15), (4600, 0.07)):
        near, _, _ = cells(n, count)
        heap += much * np.clip(1 - near / (n / np.sqrt(count)), 0, 1)
    base = level(level(heap) * 0.42 + noise(n, 1.9, 2) * 0.58)
    # wisps: noise drawn out along one way, then bent
    w = noise(n, 1.5, 2, 0.22)
    y, x = np.mgrid[0:n, 0:n].astype(float)
    a, b = noise(n, 2.4, 1), noise(n, 2.4, 1)
    w = map_coordinates(w, [y + (a - 0.5) * 150, x + (b - 0.5) * 150], order=1, mode="grid-wrap")
    return np.dstack([base, np.zeros((n, n)), level(w)])


def lumps(n=64):
    """Heaped balls of several sizes in a block of n by n by n, laid out as 8 by 8 slices."""
    at = np.stack(np.mgrid[0:n, 0:n, 0:n], -1).reshape(-1, 3) + 0.5
    o = np.zeros(n ** 3)
    for count, much in ((40, 0.55), (300, 0.30), (2200, 0.15)):
        d, _ = cKDTree(rng.random((count, 3)) * n, boxsize=n).query(at, workers=2)
        o += much * (1 - np.clip(d / (n / count ** (1 / 3)), 0, 1) ** 1.5)
    o = level(o).reshape(n, n, n)
    return o.reshape(8, 8, n, n).transpose(0, 2, 1, 3).reshape(8 * n, 8 * n)


for name, make in (("gravel", gravel), ("sand", sand), ("clouds", clouds), ("lumps", lumps)):
    Image.fromarray((make() * 255 + 0.5).astype(np.uint8)).save(f"{sys.argv[1]}/{name}.png")
