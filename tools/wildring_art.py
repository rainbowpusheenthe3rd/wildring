r"""Draws Wildring's textures as TGA files in art/.

- branch.tga (1024): the braided branch as a full circle (two twisting strands, oak leaves on the golden angle).
  The addon shows it whole in combat and as its two halves (texture coordinates) at rest.
- bloom.tga (1024): the moonflowers that open on the branch out of combat, on the same circle.
- bellflower.tga, bell_glow.tga: the settings light, a nodding bellflower hanging off the branch by the moon, and
  the soft light round its mouth (tinted and pulsed by the addon).
- rim.tga, glow.tga, dot.tga: a token's silver rim, a proc's soft glow, one bead of the health and power arcs.
- The branch's living parts and the summoning tokens are copied from the mockup's drawings
  (<WILDRING_MOCKUPS>\druid_ring\icons, drawn by icons.py and buffart.py there): buff leaves, buff
  flowers, debuff thorns, the bud scar and the moon. The utility tokens (map, quests, bags, character, spellbook,
  game menu, and the moon's face) are drawn by utility_icons.py.

  uv run --no-project --with pillow python tools/wildring_art.py [preview.png]
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"
MOCK = Path(r"<WILDRING_MOCKUPS>\druid_ring\icons")
LEAF = Path(r"D:\wow_addons\Shando\drift\leaf_oak.tga")
N = 1024
C = N / 2
RING = 470           # the branch's radius in branch.tga, px; the addon scales the texture to fit its ring
BEATS = 48           # leaf, flower, leaf, flower... evenly round the branch: 24 of each


def save(im, name, size=None):
    """Writes an RGBA image as an uncompressed TGA, resized if asked."""
    if size:
        im = im.resize((size, size), Image.LANCZOS)
    im.save(ART / f"{name}.tga")


def leaf_img():
    """Shan'do's oak leaf, as RGBA."""
    return Image.open(LEAF).convert("RGBA")


def branch():
    """The braided branch: two strands twisting six times round, leaves alternating in and out."""
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for k, ph, w in ((0, 0.0, 6), (1, math.pi, 4)):
        pts = []
        for i in range(721):
            a = math.radians(i / 2)
            r = RING + 8 * math.sin(a * 6 + ph)
            pts.append((C + r * math.cos(a), C - r * math.sin(a)))
        shade = (150, 140, 150, 255) if k == 0 else (120, 112, 128, 255)
        d.line(pts, fill=shade, width=w, joint="curve")
    # an even rhythm, leaf then flower round the branch (28 Nov: Luke, "alternate one leaf or flower"): leaves on the
    # even beats here, the flowers (bloom.tga, shown at rest) on the odd beats between them
    rnd = random.Random(5)
    src = leaf_img()
    for i in range(BEATS // 2):
        ang = i * 2 * 360 / BEATS
        side = 1 if i % 2 else -1
        a = math.radians(ang)
        size = int(40 + rnd.random() * 6)
        lf = src.resize((size, size), Image.LANCZOS)
        tint = (int(40 + rnd.random() * 20), int(90 + rnd.random() * 30), int(50 + rnd.random() * 14))
        r, g, b, al = lf.split()
        lf = Image.merge("RGBA", (r.point(lambda v: v * tint[0] // 255), g.point(lambda v: v * tint[1] // 255),
                                  b.point(lambda v: v * tint[2] // 255), al))
        lf = lf.rotate(ang + 90 * side + rnd.uniform(-25, 25), resample=Image.BICUBIC, expand=True)
        x = C + (RING + side * 14) * math.cos(a) - lf.width / 2
        y = C - (RING + side * 14) * math.sin(a) - lf.height / 2
        im.alpha_composite(lf, (int(x), int(y)))
    save(im, "branch")


def bloom():
    """Moonflowers along the branch, for when you're at rest."""
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    flower = Image.open(MOCK / "moonflower.png").convert("RGBA")
    rnd = random.Random(11)
    for i in range(BEATS // 2):                          # the odd beats, between the leaves
        ang = (i * 2 + 1) * 360 / BEATS
        a = math.radians(ang)
        size = int(38 + rnd.random() * 6)
        fl = flower.resize((size, size), Image.LANCZOS).rotate(rnd.random() * 72, resample=Image.BICUBIC)
        rr = RING
        im.alpha_composite(fl, (int(C + rr * math.cos(a) - size / 2), int(C - rr * math.sin(a) - size / 2)))
    save(im, "bloom")


def small():
    """A token's rim, a proc glow, and one bead of an arc."""
    s = 128
    rim = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(rim)
    d.ellipse((4, 4, s - 4, s - 4), outline=(214, 222, 240, 255), width=6)
    d.ellipse((12, 12, s - 12, s - 12), outline=(214, 222, 240, 90), width=2)
    save(rim, "rim")
    glow = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(glow).ellipse((14, 14, s - 14, s - 14), outline=(255, 255, 255, 255), width=14)
    glow = glow.filter(ImageFilter.GaussianBlur(8))
    save(glow, "glow")
    dot = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    ImageDraw.Draw(dot).ellipse((6, 6, 26, 26), fill=(255, 255, 255, 255))
    save(dot.filter(ImageFilter.GaussianBlur(1.5)), "dot")


def professions():
    """The Professions token: a mortar and pestle on the same indigo paper disc as the other tokens."""
    s = 256
    c = s / 2
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, s - 8, s - 8), fill=(24, 22, 52, 255))
    d.ellipse((8, 8, s - 8, s - 8), outline=(214, 222, 240, 255), width=7)
    silver = (214, 222, 240, 255)
    d.pieslice((c - 70, c - 40, c + 70, c + 90), 0, 180, fill=silver)                 # the bowl
    d.rectangle((c - 76, c + 18, c + 76, c + 28), fill=silver)                        # its rim
    d.line((c + 10, c + 10, c + 62, c - 72), fill=(200, 170, 140, 255), width=16)    # the pestle
    d.ellipse((c + 48, c - 86, c + 76, c - 58), fill=(200, 170, 140, 255))
    leaf = leaf_img().resize((60, 60), Image.LANCZOS).rotate(30, resample=Image.BICUBIC)
    im.alpha_composite(leaf, (int(c - 70), int(c - 70)))                              # a herb going in
    save(im, "professions", 128)


def menu():
    """The moon's new face: a 2x2 of what it opens (map, bags, character, spellbook) on the token disc, so it
    reads as "your things are in here" (28 Nov: the plain moon didn't say so)."""
    s = 256
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, s - 8, s - 8), fill=(24, 22, 52, 255))
    d.ellipse((8, 8, s - 8, s - 8), outline=(214, 222, 240, 255), width=7)
    for name, (x, y) in (("map", (52, 52)), ("bags", (132, 52)), ("character", (52, 132)), ("spellbook", (132, 132))):
        g = Image.open(MOCK / f"{name}.png").convert("RGBA").resize((74, 74), Image.LANCZOS)
        im.alpha_composite(g, (x - 2, y - 2))
    save(im, "menu", 128)


def keyring():
    """The Key ring token: a key on the token disc."""
    s = 256
    c = s / 2
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse((8, 8, s - 8, s - 8), fill=(24, 22, 52, 255))
    d.ellipse((8, 8, s - 8, s - 8), outline=(214, 222, 240, 255), width=7)
    gold = (236, 206, 120, 255)
    d.ellipse((c - 76, c - 34, c - 8, c + 34), outline=gold, width=16)              # the bow
    d.rectangle((c - 10, c - 8, c + 74, c + 8), fill=gold)                           # the shaft
    d.rectangle((c + 40, c + 6, c + 52, c + 34), fill=gold)                          # the teeth
    d.rectangle((c + 60, c + 6, c + 72, c + 26), fill=gold)
    save(im, "keyring", 128)


def extra_thorns():
    """Magic, disease and untyped thorns, each its own shape: a diamond spike, a knobbled one, a plain one."""
    s = 256
    c = s / 2
    shapes = {}
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(c - 30, c + 90), (c + 30, c + 90), (c, c - 70)], fill=(110, 160, 255, 255))
    d.polygon([(c, c - 120), (c + 22, c - 80), (c, c - 40), (c - 22, c - 80)], fill=(180, 210, 255, 255))
    shapes["thorn_magic"] = im
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.polygon([(c - 30, c + 90), (c + 30, c + 90), (c, c - 90)], fill=(176, 140, 80, 255))
    for y, r in ((40, 18), (-10, 14), (-50, 10)):
        d.ellipse((c - r - 14, c + y - r, c + r - 14, c + y + r), fill=(150, 118, 64, 255))
    shapes["thorn_disease"] = im
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(im).polygon([(c - 28, c + 90), (c + 28, c + 90), (c, c - 90)], fill=(190, 190, 200, 255))
    shapes["thorn_plain"] = im
    for name, img in shapes.items():
        save(img, name, 128)


def _bezier(p0, p1, p2, n=40):
    """Points along a quadratic Bezier curve."""
    out = []
    for i in range(n + 1):
        u = i / n
        out.append(((1 - u) ** 2 * p0[0] + 2 * (1 - u) * u * p1[0] + u * u * p2[0],
                    (1 - u) ** 2 * p0[1] + 2 * (1 - u) * u * p1[1] + u * u * p2[1]))
    return out


def bellflower(preview=None):
    """The settings light (28 Nov: Luke, "a bellflower hanging off the wreath glowing with bioluminescence").

    bellflower.tga: a nodding Campanula bell on a short curved stem. The stem starts at the texture's top centre,
    which the addon pins to the branch; the bell hangs below it, pale lavender with a fine darker outline, its mouth
    lit pale teal from inside. bell_glow.tga: a soft white light round the bell's mouth on the same canvas, for the
    addon to tint blue-green and pulse slowly with an ADD blend.

    Args:
        preview: If given, a path to write a preview PNG: the bell on a dusk-dark ground with a piece of branch, at
            its resting size and four times larger, the glow at mid pulse.
    """
    s = 512                                                # drawn at 4x, saved at 128
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    stem_c, line_c = (122, 128, 110, 255), (104, 96, 136, 255)
    # the stem: out from the branch, arching over and down so the bell nods
    top, tip = (256, 8), (312, 178)
    stem = _bezier(top, (344, 18), tip)
    d.line(stem, fill=stem_c, width=11, joint="curve")
    # the bell, built hanging straight down from (0, 0) at the stem's tip and turned to nod a little
    nod = math.radians(10)
    L = 200                                                # the bell's length to the bottom of the lobes' notches

    def put(x, y):
        """A point of the upright bell, turned about the stem's tip."""
        return (tip[0] + x * math.cos(nod) - y * math.sin(nod), tip[1] + x * math.sin(nod) + y * math.cos(nod))

    def half(u):
        """The bell's half-width a share u of the way down: a round shoulder, near-straight sides, a slight flare."""
        return 70 * math.sin(min(u / 0.22, 1) * math.pi / 2) ** 0.7 + 24 * u ** 2.2

    right = [(half(i / 24), L * i / 24) for i in range(25)]
    w1 = half(1)
    # the mouth: five pointed lobes, three seen from the side; the outer two curl outward and up a little
    mouth = []
    mouth += _bezier((w1, L), (w1 + 8, L + 10), (w1 + 20, L + 2), 6)                 # right lobe tip, recurved
    mouth += _bezier((w1 + 20, L + 2), (w1 * 0.75, L + 4), (w1 * 0.45, L - 6), 8)   # back up to a notch
    mouth += _bezier((w1 * 0.45, L - 6), (w1 * 0.3, L + 18), (0, L + 28), 8)        # the front lobe's point
    mouth += [(-x, y) for x, y in reversed(mouth)]
    left = [(-x, y) for x, y in reversed(right)]
    outline = [put(x, y) for x, y in right + mouth + left]
    d.polygon(outline, fill=(204, 202, 238, 255))
    # the inside of the mouth, seen a little from below and lit: a pale teal crescent under the rim
    inner = [put(w1 * 0.92 * math.cos(math.radians(k * 6)), L - 4 + 14 * math.sin(math.radians(k * 6)))
             for k in range(0, 31)]
    inner += [put(w1 * 0.92 * math.cos(math.radians(k * 6)), L - 12 + 6 * math.sin(math.radians(k * 6)))
              for k in range(30, -1, -1)]
    lit = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    ImageDraw.Draw(lit).polygon(inner, fill=(172, 234, 222, 255))
    inside = Image.new("L", (s, s), 0)
    ImageDraw.Draw(inside).polygon(outline, fill=255)                 # kept inside the bell, never between lobes
    lit.putalpha(ImageChops.multiply(lit.getchannel("A"), inside))
    im.alpha_composite(lit)
    d.line(outline + [outline[0]], fill=line_c, width=5, joint="curve")
    # veins: faint lines down the bell to each lobe's point
    for f in (-0.62, 0.0, 0.62):
        vein = [put(f * half(i / 14), L * i / 14 + (8 if f == 0 else 0) * (i / 14)) for i in range(3, 14)]
        d.line(vein, fill=(172, 166, 218, 255), width=3, joint="curve")
    # the calyx: three slim sepals at the bell's shoulder, pointing back up the stem
    for f in (-1, 0, 1):
        base = put(f * 22, 16)
        d.polygon([put(f * 12, 8), put(f * 30, 22), put(f * 46 + (6 if f else 0), -10 if f else -16)], fill=stem_c)
        d.ellipse((base[0] - 3, base[1] - 3, base[0] + 3, base[1] + 3), fill=stem_c)
    # the style and its three-lobed stigma, hanging just out of the mouth
    s0, s1 = put(0, L - 30), put(0, L + 40)
    d.line((s0, s1), fill=(232, 240, 222, 255), width=5)
    for a in (-45, 0, 45):
        r = math.radians(a + 90 + math.degrees(nod))
        d.line((s1, (s1[0] + 13 * math.cos(r), s1[1] + 13 * math.sin(r))), fill=(232, 240, 222, 255), width=4)
    save(im, "bellflower", 128)
    # the glow: brightest just inside the mouth, a soft fall-off round the lower bell
    gl = Image.new("L", (s, s), 0)
    g = ImageDraw.Draw(gl)
    cx, cy = put(0, L + 4)
    g.ellipse((cx - 130, cy - 90, cx + 130, cy + 90), fill=110)
    g.ellipse((cx - 90, cy - 60, cx + 90, cy + 60), fill=200)
    g.ellipse((cx - 50, cy - 30, cx + 50, cy + 30), fill=255)
    gl = gl.filter(ImageFilter.GaussianBlur(40))
    white = Image.new("L", (s, s), 255)
    glow = Image.merge("RGBA", (white, white, white, gl))
    save(glow, "bell_glow", 128)
    if preview:
        _bell_preview(im, gl, Path(preview))


def _bell_preview(bell, glow_a, path):
    """Writes a preview: the bell under a piece of branch on a dark ground, small and large, glow at mid pulse."""
    out = Image.new("RGB", (720, 400), (18, 20, 30))
    teal = (0.45, 0.95, 0.85)                              # the addon's vertex colour for the glow
    for size, x0 in ((56, 60), (320, 330)):
        # a piece of the branch: the same grey-violet strands, arching over the bell's top
        d = ImageDraw.Draw(out)
        cy = 40 if size > 100 else 140
        bx = x0 + size // 2
        arc = [(bx - size + i * size * 2 / 40, cy + 0.02 * size + 0.12 * size * (1 - math.sin(math.pi * i / 40)))
               for i in range(41)]
        d.line(arc, fill=(150, 140, 150), width=max(2, size // 18))
        b = bell.resize((size, size), Image.LANCZOS)
        ga = glow_a.resize((size, size), Image.LANCZOS)
        mid = 0.55                                         # the pulse's middle
        add = Image.merge("RGB", [ga.point(lambda v, k=k: int(v * k * mid)) for k in teal])
        region = (x0, cy, x0 + size, cy + size)
        base = out.crop(region)
        base = ImageChops.add(base, add)
        rgba = base.convert("RGBA")
        bell_faded = b.copy()
        bell_faded.putalpha(b.getchannel("A").point(lambda v: int(v * 0.6)))     # the resting opacity, 60%
        rgba.alpha_composite(bell_faded)
        out.paste(rgba.convert("RGB"), region)
    out.save(path)
    print("preview:", path)


COPY = ["leaf_open", "leaf_curl", "leaf_gold", "bud_scar", "flower_clearcasting", "flower_natures_grace",
        "flower_innervate", "thorn_curse", "thorn_poison", "moon"]
# map, quests, bags, character, spellbook, game_menu and the moon's face (menu) come from utility_icons.py (29 Nov)


def grey_leaves():
    """Grey copies of the open and curled leaf, so the addon can tint them from bright green to dark brown."""
    for name in ("leaf_open", "leaf_curl"):
        im = Image.open(MOCK / f"{name}.png").convert("RGBA")
        lum = im.convert("L")
        lo, hi = lum.getextrema()
        lum = lum.point(lambda v: int(110 + 145 * (v - lo) / max(1, hi - lo)))
        out = Image.merge("RGBA", (lum, lum, lum, im.getchannel("A")))
        save(out, name + "_w", 128)


def main():
    ART.mkdir(parents=True, exist_ok=True)
    bellflower(sys.argv[1] if len(sys.argv) > 1 else None)
    branch()
    bloom()
    small()
    extra_thorns()
    grey_leaves()
    professions()
    keyring()
    for name in COPY:
        save(Image.open(MOCK / f"{name}.png").convert("RGBA"), name, 128)
    save(leaf_img(), "leaf", 64)
    import utility_icons
    utility_icons.main()
    print("art:", sorted(p.name for p in ART.glob("*.tga")))


if __name__ == "__main__":
    main()
