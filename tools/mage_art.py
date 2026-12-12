r"""Draws Wildring's three orc mage looks into art/mage_<spec>/ (12 Dec 2026).

Luke: an orc mage, a look for each talent tree. Agreed in chat: Fire is blackened iron and leather stitched with embers,
Frost is frost-rimed wolf hide and bone, Arcane is carved bone with violet war-paint runes. Raw material: MOSS-Image
renders (Apache-2.0) from moss_mage.py in <WILDRING_MOCKUPS>\mage_ring\raw: a strip, a medallion and a charm a look.
The drawing is priest_art.py's (keying, the ring warp, the save), with each look's own light laid over the ring:

- branch.tga (1024): the strip round the ring. Fire smoulders orange with a few sparks outward; Frost has a pale
  blue rime with short ice spikes; Arcane a violet glow with small runes of light outside it.
- moonflower.tga, sprig_leaf.tga (64): the medallion and the charm, set round the ring at rest.
- leaf_open_w.tga, leaf_curl_w.tga (128): a long buff's medallion, whole and tilted away, pale so the addon tints it.
- bud_scar.tga (128): a missing buff, priest_art.py's ring of stitches (leather thongs, here).

  uv run --no-project --with pillow --with numpy python tools/mage_art.py [preview.png]
"""
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).parent))
import priest_art as pa  # noqa: E402

RAW = pa.MOCKUPS / "mage_ring" / "raw"
MAGE = {
    "fire": {"raw": "fire", "bg": "white", "solid": True, "ring": 430, "half": 28, "glow": (255, 120, 30), "tile": True,
             "stretch": 0},
    "frost": {"raw": "frost", "bg": "black", "solid": True, "ring": 430, "half": 28, "glow": (170, 215, 255), "tile": True,
              "stretch": 0},
    "arcane": {"raw": "arcane", "bg": "white", "solid": True, "ring": 430, "half": 28, "glow": (170, 90, 255), "tile": True,
               "stretch": 0},
}
pa.SPECS.update(MAGE)   # ring() reads its spec from priest_art's table by name


def light(im, name):
    """Each look's own light over its ring: embers, rime or runes."""
    s, c, R = MAGE[name], pa.N / 2, MAGE[name]["ring"]   # Wildring.lua's SKINS.<look>.ring must match
    rnd = random.Random({"fire": 31, "frost": 32, "arcane": 33}[name])
    over = Image.new("RGBA", im.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    if name == "fire":                                   # sparks lifting off the outer edge
        for _ in range(70):
            a, rr = rnd.uniform(0, 2 * math.pi), R + s["half"] + rnd.uniform(2, 26)
            x, y, k = c + rr * math.cos(a), c - rr * math.sin(a), rnd.uniform(1.2, 2.8)
            d.ellipse((x - k, y - k, x + k, y + k), fill=(255, rnd.randint(150, 220), 60, rnd.randint(150, 240)))
        im = pa.glow_under(im, s["glow"], 7, 0.9)
    elif name == "frost":                                # short ice spikes outward, uneven like rime
        for k in range(90):
            a = 2 * math.pi * k / 90 + rnd.uniform(-0.01, 0.01)
            long_ = rnd.choice((6, 10, 16, 22))
            p0 = (c + (R + s["half"] - 2) * math.cos(a), c - (R + s["half"] - 2) * math.sin(a))
            p1 = (c + (R + s["half"] + long_) * math.cos(a), c - (R + s["half"] + long_) * math.sin(a))
            d.line([p0, p1], fill=(225, 242, 255, 210), width=2)
        over = over.filter(ImageFilter.GaussianBlur(0.6))
        im = pa.glow_under(im, s["glow"], 6, 0.8)
    else:                                                # small runes of violet light just outside the band
        for k in range(24):
            a = 2 * math.pi * (k + 0.5) / 24
            x, y = c + (R + s["half"] + 13) * math.cos(a), c - (R + s["half"] + 13) * math.sin(a)
            g = rnd.choice(("bar", "fork", "eye"))
            col = (215, 170, 255, 230)
            if g == "bar":
                d.line([(x - 5, y - 5), (x + 5, y + 5)], fill=col, width=2)
                d.line([(x - 5, y + 5), (x, y)], fill=col, width=2)
            elif g == "fork":
                d.line([(x, y + 6), (x, y - 6)], fill=col, width=2)
                d.line([(x, y), (x - 5, y - 6)], fill=col, width=2)
                d.line([(x, y), (x + 5, y - 6)], fill=col, width=2)
            else:
                d.ellipse((x - 5, y - 3, x + 5, y + 3), outline=col, width=2)
        over = pa.glow_under(over, s["glow"], 4, 1.2)
        im = pa.glow_under(im, s["glow"], 7, 0.9)
    im = Image.alpha_composite(over, im)
    # the same fade at the top and bottom joins and the same edge rule as priest_art.ring()
    yy, xx = np.mgrid[0:pa.N, 0:pa.N]
    deg = np.degrees(np.arctan2(pa.N / 2 - yy, xx - pa.N / 2)) % 180
    t = np.clip(np.abs(deg - 90) / pa.ENDS, 0, 1)
    px = np.array(im)
    px[..., 3] = (px[..., 3] * (t * t * (3 - 2 * t))).astype(np.uint8)
    beyond = px[..., 3][np.hypot(xx - pa.N / 2, yy - pa.N / 2) > pa.EDGE].max()
    assert beyond < 8, f"{name}: ink reaches the texture's edge (alpha {beyond})"
    return Image.fromarray(px)


def spec_set(name):
    """Every file of one look; returns them by name for the preview."""
    s, files = MAGE[name], {}
    strip = pa.key(RAW / f"{s['raw']}_strip.png", s["bg"], s["solid"])
    files["branch"] = light(pa.ring(strip, s, name), name)
    medal = pa.crop_square(pa.to_img(pa.key(RAW / f"{s['raw']}_medal.png", s["bg"], s["solid"])))
    charm = pa.crop_square(pa.to_img(pa.key(RAW / f"{s['raw']}_charm.png", s["bg"], s["solid"])))
    files["moonflower"] = pa.glow_under(medal, s["glow"], 12, 0.9).resize((64, 64), Image.LANCZOS)
    files["sprig_leaf"] = pa.glow_under(charm, s["glow"], 12, 0.9).resize((64, 64), Image.LANCZOS)
    open_ = pa.pale(pa.grey(medal))
    files["leaf_open_w"] = open_.resize((128, 128), Image.LANCZOS)
    w = open_.size[0]
    tilt = open_.resize((int(w * 0.6), int(w * 0.85)), Image.LANCZOS)     # closing: turned away from you
    canvas = Image.new("RGBA", open_.size, (0, 0, 0, 0))
    canvas.paste(tilt, ((w - tilt.size[0]) // 2, (w - tilt.size[1]) // 2))
    files["leaf_curl_w"] = canvas.rotate(-14, resample=Image.BICUBIC).resize((128, 128), Image.LANCZOS)
    files["bud_scar"] = pa.stitch_scar((205, 170, 130))                    # leather thongs, not thread
    for f, im in files.items():
        pa.save(im, f"mage_{name}", f)
    return files


def flower(kind):
    """A mage's short buff, a shape of its own so none differs by colour alone (Clearcasting keeps the druid's)."""
    s = 512
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = s / 2
    if kind == "presence_of_mind":                       # an hourglass: time held still
        col = (205, 175, 255)
        d.polygon([(c - 150, c - 200), (c + 150, c - 200), (c, c), (c + 150, c + 200), (c - 150, c + 200), (c, c)],
                  fill=(*col, 110), outline=(*col, 255), width=14)
        d.line([(c - 170, c - 205), (c + 170, c - 205)], fill=(*col, 255), width=18)
        d.line([(c - 170, c + 205), (c + 170, c + 205)], fill=(*col, 255), width=18)
    elif kind == "arcane_power":                         # a cut crystal
        col = (190, 120, 255)
        pts = [(c, c - 220), (c + 150, c - 60), (c + 90, c + 210), (c - 90, c + 210), (c - 150, c - 60)]
        d.polygon(pts, fill=(*col, 200), outline=(240, 220, 255, 255), width=10)
        d.line([(c, c - 220), (c, c + 210)], fill=(240, 220, 255, 160), width=6)
    elif kind == "missile_barrage":                      # three bolts, one behind another
        col = (220, 160, 255)
        for k in (-120, 0, 120):
            d.polygon([(c + k - 40, c + 180), (c + k + 40, c + 180), (c + k, c - 200)], fill=(*col, 230))
    elif kind in ("combustion", "hot_streak"):           # a flame; Hot Streak's is a pair, one inside the other
        col = (255, 140, 40) if kind == "combustion" else (255, 200, 70)
        def flame(scale, fill):
            pts = []
            for i in range(81):
                t = 2 * math.pi * i / 80
                pts.append((c + scale * 140 * math.sin(t) * math.sin(t / 2) ** 1.6, c + 20 - scale * 200 * math.cos(t)))
            d.polygon(pts, fill=fill)
        flame(1.0, (*col, 235))
        if kind == "hot_streak":
            flame(0.55, (255, 245, 200, 255))
    elif kind == "fingers_of_frost":                     # a six-armed frost star
        col = (200, 235, 255)
        for k in range(6):
            a = math.pi / 2 + k * math.pi / 3
            p1 = (c + 210 * math.cos(a), c - 210 * math.sin(a))
            d.line([(c, c), p1], fill=(*col, 255), width=22)
            for side in (-1, 1):
                q0 = (c + 120 * math.cos(a), c - 120 * math.sin(a))
                q1 = (q0[0] + 70 * math.cos(a + side * 0.7), q0[1] - 70 * math.sin(a + side * 0.7))
                d.line([q0, q1], fill=(*col, 255), width=14)
    else:                                                # ice_block: a block of ice, a square in a square
        col = (170, 220, 255)
        d.rectangle((c - 180, c - 180, c + 180, c + 180), fill=(*col, 120), outline=(235, 248, 255, 255), width=16)
        d.rectangle((c - 90, c - 90, c + 90, c + 90), outline=(235, 248, 255, 200), width=10)
    im = pa.glow_under(im, col, 22, 1.2)
    return im.resize((128, 128), Image.LANCZOS)


FLOWERS = ("presence_of_mind", "arcane_power", "missile_barrage", "combustion", "hot_streak", "fingers_of_frost",
           "ice_block")


def preview(sets, path):
    """The three rings side by side on a dark ground, with each look's tokens under it."""
    W = 3 * 520
    sheet = Image.new("RGBA", (W, 700), (22, 26, 20, 255))
    for i, (name, files) in enumerate(sets.items()):
        sheet.alpha_composite(files["branch"].resize((500, 500), Image.LANCZOS), (i * 520 + 10, 10))
        for j, f in enumerate(("moonflower", "sprig_leaf", "leaf_open_w", "leaf_curl_w", "bud_scar")):
            sheet.alpha_composite(files[f].resize((90, 90), Image.LANCZOS), (i * 520 + 10 + j * 100, 560))
    sheet.save(path)


def main():
    for k in FLOWERS:
        pa.save(flower(k), "", f"flower_{k}")
    if "--flowers" in sys.argv:
        return
    sets = {name: spec_set(name) for name in MAGE}
    if len(sys.argv) > 1:
        preview(sets, sys.argv[1])


if __name__ == "__main__":
    main()
