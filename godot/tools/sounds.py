#!/usr/bin/env python3
"""Makes every sound in the game. The clubs, the crack of a perfect shot, the birds and the ball's splash are recordings (tools/recordings). The rest is made here: struck things are built from the notes they ring at and how fast those die away,
and wind, water, sand and grass from shaped noise. Needs numpy, scipy and ffmpeg. Usage: python3 tools/sounds.py [names]"""
import subprocess, sys, pathlib
import numpy as np
from scipy.signal import butter, sosfilt, sosfiltfilt, fftconvolve
SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "assets/sounds"
R = np.random.default_rng(11)

def noise(n): return R.standard_normal(n)
def t(s): return np.arange(int(s * SR)) / SR
def band(x, lo, hi, order=2):
    lo, hi = max(lo, 12), min(hi, SR * .47)
    return sosfilt(butter(order, [lo, hi], "band", fs=SR, output="sos"), x)
def low(x, f, order=2): return sosfilt(butter(order, f, "low", fs=SR, output="sos"), x)
def high(x, f, order=2): return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x)
def ring(s, modes):
    """modes: [pitch, seconds to fade to a thousandth, loudness]"""
    x = t(s); y = np.zeros(len(x))
    for f, d, a in modes: y += a * np.sin(2 * np.pi * f * x * (1 + .004 * np.exp(-x * 60)) + R.uniform(0, .5)) * np.exp(-6.9 * x / d)
    return y * np.minimum(1, x / .0004)
def puff(s, lo, hi, fade, rise=.0005, order=2):
    x = t(s); return band(noise(len(x)), lo, hi, order) * np.minimum(1, x / rise) * np.exp(-6.9 * x / fade)
def norm(x): return x / (np.sqrt(np.mean(np.sort(np.abs(x))[-max(200, len(x) // 50):] ** 2)) + 1e-9)
def add(*parts):
    """parts: (sound, loudness[, seconds late])"""
    n = max(len(p[0]) + int((p[2] if len(p) > 2 else 0) * SR) for p in parts); y = np.zeros(n)
    for p in parts:
        i = int((p[2] if len(p) > 2 else 0) * SR); y[i:i + len(p[0])] += norm(p[0]) * p[1]
    return y
def thud(hi, lo, fade, drive=2.2):
    """The weight behind a hit: a low note that falls from hi to lo, as a drum does. Driven hard, so its overtones carry it on small speakers too."""
    x = t(fade * 1.6); f = lo + (hi - lo) * np.exp(-x / (fade * .16)); y = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-5.2 * x / fade)
    return low(np.tanh(y * drive) * np.exp(-2.0 * x / fade), 1100) * np.minimum(1, x / .0012)
def outdoors(x, wet=.05):
    """Open air: a faint slap back from the trees, no room."""
    n = int(.55 * SR); ir = low(noise(n), 2600) * np.exp(-6.9 * np.arange(n) / SR / .5) * (np.arange(n) > .035 * SR); ir /= np.sqrt(np.sum(ir ** 2))
    y = np.concatenate([x, np.zeros(n)]); w = fftconvolve(x, ir); y[:len(w)] += wet * w[:len(y)]; return y
def grass(s, loud=1.0): # blades brushing past: many tiny ticks inside a hiss
    n = int(s * SR); g = high(noise(n), 1800) * (.35 + low(np.abs(noise(n)), 60) * 1.2); x = np.arange(n) / SR
    return g * np.minimum(1, x / .008) * np.exp(-5.5 * x / s) * loud
def grains(s, rate, lo, hi): # sand or leaves: thousands of separate little hits
    n = int(s * SR); x = np.zeros(n); k = R.integers(0, n, int(rate * s)); x[k] = R.standard_normal(len(k)) * R.random(len(k)) ** 2
    return band(x, lo, hi)
def loop(x, over=1.5):
    n = int(over * SR); a = np.linspace(0, np.pi / 2, n); y = x[:-n].copy(); y[:n] = x[:n] * np.sin(a) + x[-n:] * np.cos(a); return y
def slow(n, period): # a smooth wander between 0 and 1
    k = int(n / SR / period) + 4; p = R.random(k); i = np.arange(n) / SR / period; j = i.astype(int); f = i - j; f = f * f * (3 - 2 * f); return p[j] * (1 - f) + p[j + 1] * f

def thin(v): # caught off the middle: harsh, clanky, no thump
    f = 1 + v * .02
    return outdoors(add((puff(.010, 2500, 14000, .004), .8), (ring(.3, [[2870 * f, .14, 1], [4390 * f, .12, .8], [6120 * f, .07, .5], [1190 * f, .05, .8]]), .75), (puff(.09, 300, 1500, .05), .3), (grass(.2), .2, .01)), .05)
def sand(v): # the club thumps into the bunker, then sand showers down
    s = .75; x = t(s); spray = grains(s, 26000, 900, 9000) * np.minimum(1, x / .012) * np.exp(-6.9 * x / .55)
    return outdoors(add((thud(190, 52, .24), 1.35), (low(puff(.2, 35, 170, .13, .003), 190), .7), (puff(.22, 180, 1500, .13, .003), .62), (spray, .40, .010), (grains(.7, 1500, 1800, 9000) * np.exp(-5 * t(.7) / .7), .14, .22), (puff(.006, 1200, 6000, .003), .22)), .03)
def rough(v): # grass ripping round the club
    x = t(.42); return add((grass(.42) * (1 + .8 * np.sin(np.pi * np.minimum(1, x / .12))), .8), (grains(.3, 5000, 500, 4000) * np.exp(-6.9 * t(.3) / .22), .5), (low(puff(.16, 40, 220, .10, .003), 240), .5))
def land(v): # a ball landing on turf
    return add((thud(200 + 14 * v, 70, .12), 1.0), (low(puff(.13, 45, 260 + 25 * v, .07, .0015), 330), .7), (puff(.05, 260, 1100, .025), .30), (grass(.09), .12, .004))
def plug(v): return add((thud(170, 60, .13), 1.0), (low(puff(.12, 45, 220, .06, .0015), 260), .6), (grains(.3, 14000, 900, 7000) * np.exp(-6.9 * t(.3) / .2), .42, .004))
def cup(v): # the ball drops in, knocks from side to side and settles
    out, at, gap, loud = [], .0, .085, 1.0
    for i in range(6 + v % 2):
        f = R.uniform(.94, 1.06)
        out.append((add((ring(.12, [[690 * f, .045, 1], [1240 * f, .035, .8], [2130 * f, .022, .5], [330 * f, .05, .6]]), .9), (puff(.008, 900, 6000, .004), .4)), loud, at)); at += gap * R.uniform(.85, 1.15); gap *= .74; loud *= .66
    return add(*out)
def pole(v): return outdoors(add((puff(.006, 1500, 9000, .003), .5), (ring(.7, [[1480, .35, 1], [2790, .28, .7], [4610, .2, .4], [620, .3, .5]]), .8)), .04)
def leaves(v):
    x = t(.8); return add((grains(.8, 9000, 1500, 9000) * np.minimum(1, x / .02) * np.exp(-6.9 * x / .7), .9), (high(noise(len(x)), 2200) * np.exp(-6.9 * x / .5), .25), (ring(.06, [[420 + 60 * v, .04, 1]]), .25))
def trunk(v): f = 1 + v * .05; return outdoors(add((puff(.007, 700, 5000, .004), .5), (ring(.2, [[310 * f, .07, 1], [540 * f, .055, .8], [930 * f, .035, .5], [1610 * f, .02, .3]]), 1)), .07)
def splash(v): # a slap, a burst of spray, then bubbles closing over
    x = t(1.3); y = [(thud(210, 62, .22), 1.0), (puff(.05, 200, 2500, .03), .8), (band(noise(len(x)), 500, 7000) * np.minimum(1, x / .02) * np.exp(-6.9 * x / .75), .55), (grains(1.2, 900, 1500, 8000) * np.exp(-6.9 * t(1.2)), .25, .15)]
    for i in range(9):
        b = t(.09); f = R.uniform(260, 900); y.append((np.sin(2 * np.pi * np.cumsum(f * (1 + b * R.uniform(3, 8))) / SR) * np.sin(np.pi * b / .09) ** 2, R.uniform(.12, .4), .05 + .55 * R.random() ** 1.3))
    return outdoors(add(*y), .04)
def step(v): x = t(.2); return add((grass(.2) * np.sin(np.pi * np.minimum(1, x / .16)), .5), (low(puff(.1, 40, 180, .06, .006), 200), .5), (grass(.12), .3, .05))
def stepsand(v): return add((grains(.24, 9000, 700, 6000) * np.sin(np.pi * t(.24) / .24), .8), (low(puff(.1, 40, 200, .06, .006), 220), .4))
def bump(v): return add((low(puff(.25, 40, 260, .14, .002), 300), 1), (ring(.25, [[180, .1, 1], [410, .07, .6], [760, .05, .35]]), .5), (puff(.05, 500, 3000, .03), .22))
def paper(v): x = t(.22); return add((high(noise(len(x)), 2500) * low(np.abs(noise(len(x))), 45) * np.sin(np.pi * x / .22), 1), (puff(.02, 1500, 7000, .012), .3, .09))
def click(v): return add((puff(.006, 1500, 8000, .003), .6), (ring(.03, [[2400, .012, 1], [900, .015, .6]]), .6))
def chime(v): # somebody has holed out: a small wooden bar
    return add((ring(.5, [[784, .35, 1], [3135, .08, .2]]), .8), (ring(.6, [[1047, .45, 1], [4188, .08, .15]]), .8, .13))
def flutter(v): # wings beating as a bird goes up: soft puffs, close together, that thin out as it leaves
    parts = []; at = 0; step_ = .052 + v * .012
    for i in range(11):
        s = R.uniform(.045, .06); x = band(noise(int(s * SR)), 260 + 40 * v, 2300 - 90 * i, 1) * np.sin(np.pi * np.linspace(0, 1, int(s * SR))) ** 1.6
        parts.append((x, min(1, .5 + i * .3) * np.exp(-i * .24) * R.uniform(.8, 1.1), at)); at += step_ * R.uniform(.93, 1.07)
    return outdoors(add(*parts), .08)

# ---- long ones, which run all the time and must not sound like they repeat ----
def wind(v): # air moving past your ears: no steady hiss, only gusts that swell, brighten and fall away
    n = int((37 + 1.5) * SR); x = noise(n); g = slow(n, 2.7) * .6 + slow(n, .8) * .25 + slow(n, 7.5) * .55; g = np.clip(g - .28, .03, None) ** 1.5
    return loop(low(band(x, 28, 160, 1), 220) * g * 1.0 + band(noise(n), 140, 520, 1) * g ** 1.7 * .42 + band(noise(n), 520, 1500, 1) * g ** 2.6 * .10)
def trees(v): # leaves stirring in the gusts, heard from a distance
    n = int((29 + 1.5) * SR); g = np.clip(slow(n, 2.1) * .7 + slow(n, 6.1) * .6 - .35, .02, None) ** 1.4
    return loop(band(noise(n), 1500, 6500, 1) * (.6 + .5 * low(np.abs(noise(n)), 14)) * g + band(noise(n), 500, 1500, 1) * g * .35)
def brook(v): # water running over stones: a soft rush, and in it hundreds of little hollow notes, which are bubbles closing
    n = int((23 + 1.5) * SR); y = band(noise(n), 350, 1500, 1) * (.35 + .3 * slow(n, .5)) + band(noise(n), 1500, 6000, 1) * .10 * (.4 + slow(n, .23)); y = norm(y) * .30
    for i in range(1500):
        s = R.uniform(.02, .075); b = t(s); f = R.choice([1, 1, 1, 1.9]) * R.uniform(380, 1250); a = np.sin(2 * np.pi * np.cumsum(f * (1 + b * R.uniform(1, 7))) / SR) * np.exp(-4.5 * b / s) * np.minimum(1, b / .003)
        k = R.integers(0, n - len(b)); y[k:k + len(b)] += a * R.uniform(.05, .5) ** 1.7
    return low(loop(y), 7000)
def motor(v): # an electric buggy: a soft gear whine over a low hum, with nothing pure enough to beep
    n = int(5 * SR); x = np.arange(n) / SR; w = np.cumsum(1 + .006 * (slow(n, .13) - .5)) / SR; y = np.zeros(n)
    for f, a in [(55, .8), (110, 1), (165, .35), (220, .4), (440, .12), (660, .10), (883, .05)]: y += a * np.sin(2 * np.pi * f * w + f)
    return loop(low(y * (1 + .15 * low(noise(n), 25) * 8), 1300) + band(noise(n), 200, 1100, 1) * .55, .5)
def tyres(v): n = int(7 * SR); return loop(band(noise(n), 90, 700, 1) * (.8 + .4 * slow(n, .11)) + grains(n / SR, 2600, 700, 5000)[:n] * 1.6, .5)
def horn(v): # the buggy's: two small steel discs a major third apart, buzzing in a short trumpet that favours 1 to 3 kHz. A second of it, in whole hertz, so that it runs on without a seam
    x = np.arange(SR) / SR; y = np.zeros(SR)
    for f, loud in [(420, 1), (525, .85)]:
        for k in range(1, 22): y += loud / k ** .55 * (.35 + np.exp(-(np.log2(f * k / 1700) / .75) ** 2)) * np.exp(-(f * k / 6500) ** 2) * np.sin(2 * np.pi * f * k * x + R.uniform(0, 2 * np.pi))
    return y * (1 + .10 * np.sin(2 * np.pi * 35 * x))

ALL = dict(thin=(thin, 2), sand=(sand, 3), rough=(rough, 3), land=(land, 4), plug=(plug, 2), cup=(cup, 2), pole=(pole, 1), leaves=(leaves, 2), trunk=(trunk, 2),
    splash=(splash, 2), step=(step, 4), stepsand=(stepsand, 2), bump=(bump, 2), paper=(paper, 1), click=(click, 1), chime=(chime, 1), flutter=(flutter, 2), wind=(wind, 1), trees=(trees, 1), brook=(brook, 1), motor=(motor, 1), tyres=(tyres, 1), horn=(horn, 1))
RECORDED = dict(driver="golf-1", wood="golf-3", iron="golf-9")

def save(name, x, q=5): subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", str(q), str(OUT / f"{name}.ogg")], input=np.asarray(x).astype("<f4").tobytes(), check=True)
def recorded(name, file):
    """Cuts a recording just before the club meets the ball, so that the swing can lead into the strike whenever it comes."""
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(pathlib.Path(__file__).parent / "recordings" / (file + ".mp3")), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
    x = np.tanh(x / np.abs(x).max() * 2.2) / np.tanh(2.2) * .89; hit = np.nonzero(np.abs(x) > .35 * np.abs(x).max())[0][0] - int(.003 * SR); f = int(.002 * SR)
    to, on = x[:hit + f].copy(), x[hit:hit + int(.42 * SR)].copy(); to[-f:] *= np.linspace(1, 0, f); on[:f] *= np.linspace(0, 1, f); m = min(len(on), int(.05 * SR)); on[-m:] *= np.linspace(1, 0, m)
    save(f"to{name}_0", to); save(f"hit{name}_0", on); print(name, "the swing before it:", round(hit / SR, 3), "s, the hit:", round(len(on) / SR, 2), "s")

def putter(): # the hit alone: what comes before and after it is only the noise of the place
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(pathlib.Path(__file__).parent / "recordings/golf-putt.wav"), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
    x = high(x, 130, 2); hit = np.nonzero(np.abs(x) > .3 * np.abs(x).max())[0][0] - int(.003 * SR); y = x[hit:hit + int(.11 * SR)].copy(); n = np.arange(len(y)) / SR
    y *= np.minimum(1, n / .002) * np.exp(-np.maximum(0, n - .012) / .022); y[-400:] *= np.linspace(1, 0, 400); save("hitputt_0", np.tanh(y / np.abs(y).max() * 1.8) / np.tanh(1.8) * .89); print("putter", round(len(y) / SR, 2), "s")

def heard(file): return np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(pathlib.Path(__file__).parent / "recordings" / (file + ".ogg")), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
def even(x, to): # sets how loud the loud parts are, and rounds off what would clip
    e = np.convolve(high(x, 300) ** 2, np.ones(2205) / 2205, "same"); return .89 * np.tanh(x / np.sqrt(np.mean(np.sort(e)[-len(e) // 10:])) * to / .89)
def ends(x, a, b): x = x.copy(); n, m = int(a * SR), int(b * SR); x[:n] *= np.linspace(0, 1, n); x[-m:] *= np.linspace(1, 0, m) ** 2; return x
BIRDS = [("blackbird-1", 1200), ("robin-1", 1800), ("great-tit-1", 1500), ("wood-pigeon", 250), ("blackbird-2", 1200), ("robin-2", 1800), ("great-tit-2", 2000), ("blackbird-3", 1200), ("robin-3", 1800)] # and the pitch under which there is only the noise of the place
def birds():
    for v, (file, lo) in enumerate(BIRDS):
        x = high(heard(file), lo, 4); e = np.sqrt(np.convolve(x ** 2, np.ones(1323) / 1323, "same")) # the hiss between the notes is hushed
        x *= np.convolve(np.clip((e / (np.percentile(e, 15) * 3 + 1e-9)) ** 1.5, .12, 1), np.ones(1764) / 1764, "same"); save(f"bird_{v}", even(ends(x, .06, .35), .42), 3)
    print("bird", len(BIRDS), "songs")
def plunge(): # the ball going into water. The small splashes of feet and ducks are made above.
    for v in range(3):
        x = high(heard(f"rock-{v + 1}"), 40, 2); hit = max(0, np.nonzero(np.abs(x) > .2 * np.abs(x).max())[0][0] - int(.004 * SR)); save(f"plunge_{v}", even(ends(x[hit:], .003, .3), .2), 4)
    print("plunge 3 splashes")

def perfect(): # what a perfect shot adds, dry and with nothing low in it: two snooker balls meeting for the driver and the woods, a finger snap for the rest
    for name, file, lo, hold, fade, drive in [("clack", "snooker", 400, .06, .04, 1.30), ("snap", "finger-snap", 500, .05, .04, 1.33)]:
        x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", str(pathlib.Path(__file__).parent / "recordings" / (file + ".mp3")), "-ac", "1", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True).stdout, np.float32).astype(float)
        x = high(x, lo, 2); hit = max(0, np.nonzero(np.abs(x) > .3 * np.abs(x).max())[0][0] - int(.002 * SR)); y = x[hit:]; n = np.arange(len(y)) / SR
        y = high(y * np.minimum(1, n / .0015) * np.exp(-np.maximum(0, n - hold) / fade), 220, 2); y = .89 * np.tanh(y / np.abs(y).max() * drive)
        y = y[:np.nonzero(np.abs(y) > np.abs(y).max() * .003)[0][-1] + 1].copy(); y[-1200:] *= np.linspace(1, 0, 1200); save(name + "_0", y, 6); print(name, round(len(y) / SR, 2), "s")

LONG = ("wind", "trees", "brook", "motor", "tyres", "horn")

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (make, many) in ALL.items():
        if len(sys.argv) > 1 and name not in sys.argv[1:]: continue
        for v in range(many):
            x = np.asarray(make(v)); x = high(x, 25, 1) if name not in LONG else x
            if name not in LONG: # trim silence, and fade the end
                k = np.nonzero(np.abs(x) > np.abs(x).max() * .002)[0][-1] + 1; x = x[:k].copy(); f = min(600, k); x[-f:] *= np.linspace(1, 0, f)
            k = 3.2 if name in ("thin", "rough", "sand", "cup") else 2.2 if name in ("land", "plug", "splash", "trunk") else 1.15 # squash the first click, so the body of the strike is heard
            x = np.tanh(x / np.abs(x).max() * k) / np.tanh(k) * .89
            save(f"{name}_{v}", x, 5 if name in ("rough", "sand", "land", "thin") else 3)
        print(name, round(len(x) / SR, 2), "s")
    for name, file in RECORDED.items():
        if len(sys.argv) < 2 or name in sys.argv[1:]: recorded(name, file)
    if len(sys.argv) < 2 or "putter" in sys.argv[1:]: putter()
    if len(sys.argv) < 2 or "bird" in sys.argv[1:]: birds()
    if len(sys.argv) < 2 or "plunge" in sys.argv[1:]: plunge()
    if len(sys.argv) < 2 or "perfect" in sys.argv[1:]: perfect()
