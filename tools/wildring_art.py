r"""Draws Wildring's textures as TGA files in art/.

- branch.tga (1024): the braided branch as a full circle (two twisting strands, oak leaves on the golden angle).
  The addon shows it whole in combat and as its two halves (texture coordinates) at rest.
- bloom.tga (1024): the moonflowers that open on the branch out of combat, on the same circle.
- rim.tga, glow.tga, dot.tga: a token's silver rim, a proc's soft glow, one bead of the health and power arcs.
- The branch's living parts and the summoning tokens are copied from the mockup's drawings
  (<WILDRING_MOCKUPS>\druid_ring\icons, drawn by icons.py and buffart.py there): buff leaves, buff
  flowers, debuff thorns, the bud scar, the moon, and map, quests, bags, character, spellbook, game menu.

  uv run --no-project --with pillow python tools/wildring_art.py
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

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


COPY = ["leaf_open", "leaf_curl", "leaf_gold", "bud_scar", "flower_clearcasting", "flower_natures_grace",
        "flower_innervate", "thorn_curse", "thorn_poison", "moon", "map", "quests", "bags", "character",
        "spellbook", "game_menu"]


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
    branch()
    bloom()
    small()
    extra_thorns()
    grey_leaves()
    professions()
    menu()
    keyring()
    for name in COPY:
        save(Image.open(MOCK / f"{name}.png").convert("RGBA"), name, 128)
    save(leaf_img(), "leaf", 64)
    print("art:", sorted(p.name for p in ART.glob("*.tga")))


if __name__ == "__main__":
    main()
