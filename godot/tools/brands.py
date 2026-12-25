"""Draws the made-up clothing brands. Usage: python3 tools/brands.py assets/textures/brands.png   (needs Pillow and the Inter and DejaVu fonts)

Three columns: Gorf, Thistlewick, Skelpit. Above the badge, below the name. Red: the brand's own colour, green: pale, blue: dark, alpha: where there is anything.
"""
import math
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

BIG, OUT = 1536, 384  # drawn four times too large, then shrunk
RED, PALE, DARK = (255, 0, 0, 255), (0, 255, 0, 255), (0, 0, 255, 255)
INTER, SERIF = "/usr/share/fonts/opentype/inter/Inter-ExtraBold.otf", "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"


def sheet():
    im = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def oval(d, x, y, rx, ry, c):
    d.ellipse([x - rx, y - ry, x + rx, y + ry], fill=c)


def rim(im, wide):
    """A pale edge round everything, as on a sewn badge."""
    a = im.getchannel("A").resize((OUT, OUT))
    n = max(3, wide // 4 * 2 + 1)
    a = a.filter(ImageFilter.MaxFilter(n)).filter(ImageFilter.GaussianBlur(2)).resize((BIG, BIG), Image.BICUBIC).point(lambda v: 255 if v > 127 else 0)
    o = Image.new("RGBA", im.size, (0, 0, 0, 0))
    o.paste(Image.new("RGBA", im.size, PALE), (0, 0), a)
    o.alpha_composite(im)
    return o


def frog():
    im, d = sheet()
    for s in (-1, 1):
        oval(d, 768 + s * 330, 480, 235, 235, RED)
    oval(d, 768, 870, 640, 430, RED)
    for s in (-1, 1):
        oval(d, 768 + s * 330, 470, 160, 160, PALE)
        oval(d, 768 + s * 330 + 25, 480, 82, 82, DARK)
        oval(d, 768 + s * 85, 745, 24, 30, DARK)
    d.arc([768 - 440, 540, 768 + 440, 1120], 22, 158, fill=DARK, width=46)
    return rim(im, 60)


def thistle():
    im, d = sheet()
    d.line([(768, 1330), (768, 900)], fill=DARK, width=60)
    for s in (-1, 1):  # leaves
        d.polygon([(768, 1250), (768 + s * 170, 1130), (768 + s * 200, 1030), (768 + s * 290, 1040), (768 + s * 370, 900), (768 + s * 400, 1090), (768 + s * 300, 1190), (768 + s * 170, 1270)], fill=DARK)
    for i in range(11):  # the flower
        a = math.radians(-90 + (i - 5) * 11.5)
        t = (768 + math.cos(a) * 600, 830 + math.sin(a) * 640)
        n = (-math.sin(a) * 52, math.cos(a) * 52)
        d.polygon([(768 + n[0], 830 + n[1]), t, (768 - n[0], 830 - n[1])], fill=RED)
    d.polygon([(560, 700), (976, 700), (900, 560), (636, 560)], fill=RED)
    oval(d, 768, 810, 235, 195, DARK)
    for r in range(3):
        for i in range(-3 + r // 2, 4 - r // 2):
            x, y = 768 + i * 88 + (r % 2) * 44, 735 + r * 78
            if ((x - 768) / 205) ** 2 + ((y - 810) / 165) ** 2 < 0.95:
                d.line([(x - 26, y - 20), (x, y + 18), (x + 26, y - 20)], fill=PALE, width=16)
    return rim(im, 60)


def burst():
    im, d = sheet()
    pts = []
    for i in range(24):
        a = i * math.tau / 24 - 0.15
        r = [700, 370, 560, 370][i % 4] * (1.0 if i % 8 else 1.02)
        pts.append((768 + math.cos(a) * r, 768 + math.sin(a) * r))
    d.polygon(pts, fill=RED)
    oval(d, 768, 768, 290, 290, PALE)
    f = ImageFont.truetype(INTER, 500)
    d.text((760, 768), "S", font=f, fill=DARK, anchor="mm")
    return rim(im, 48)


def word(text, font, space=0.0, slant=0.0):
    im, d = sheet()
    f = ImageFont.truetype(font, 600)
    x, spots = 0.0, []
    for c in text:
        spots.append(x)
        x += f.getlength(c) + 600 * space
    w = Image.new("L", (int(x) + 400, 900), 0)
    dw = ImageDraw.Draw(w)
    for c, at in zip(text, spots):
        dw.text((200 + at, 700), c, font=f, fill=255, anchor="ls")
    if slant:
        w = w.transform(w.size, Image.AFFINE, (1, slant, -slant * 450, 0, 1, 0), Image.BICUBIC)
    w = w.crop(w.getbbox())
    # names are drawn to fill a band half as high as it is wide; the game keeps them in shape
    wide = 1470
    w = w.resize((wide, min(700, round(wide * w.height / w.width))), Image.LANCZOS)
    im.paste(Image.new("RGBA", w.size, RED), ((BIG - wide) // 2, (BIG - w.height) // 2), w)
    return im


if __name__ == "__main__":
    o = Image.new("RGBA", (OUT * 3, OUT * 2), (0, 0, 0, 0))
    for i, (badge, name) in enumerate([(frog(), word("GORF", INTER, -0.02)), (thistle(), word("Thistlewick", SERIF, 0.01)), (burst(), word("SKELPIT", INTER, -0.03, 0.28))]):
        for j, im in enumerate((badge, name)):
            im = im.convert("RGBa").resize((OUT, OUT), Image.BOX).convert("RGBA")
            o.paste(im, (OUT * i, OUT * j))
    o.save(sys.argv[1])
