r"""Draws Wildring's utility tokens (29 Nov 2026 redesign) as 128 px TGAs in art/.

The rule, after two rounds with Luke: the silhouette is the symbol players already know; the druid world is only in
the material and the details. "These are better but it's not obvious what they are" ended round one (a leaf for
the map, a fern for quests, an acorn for bags); round two kept the known shapes. The game menu is a moonstone cog
("I dig the moonstone cog"); a cog with a leaf, a doorway and three moons were turned down.

- map.tga: a folded three-panel map, a vine for the road, a standing leaf for the pin.
- quests.tga: the gold "!", a fern curl at the top of its bar, its dot a sprouting seed.
- bags.tga: a backpack with flap and handle, woven, an acorn for its clasp.
- character.tga: kaldorei head and shoulders, long ears swept back, glowing eyes.
- spellbook.tga: a closed book with its spine, a leaf on the cover, a gold ribbon.
- talents.tga: the talent tree's own shape, three nodes on branching lines, grown as a sapling: a trunk forking
  to two glowing seed nodes, a third at its root.
- finder.tga: the group finder's green eye. guild.tga: a banner with a crescent. friends.tga: two heads.
- legacy.tga: a star over two laurel leaves. collections.tga: a horseshoe. journal.tga: a dungeon's gate.
- housing.tga: a house, a leaf for its door. shop.tga: a stack of coins.
- game_menu.tga: a moonstone cog, a sheen from the top left, a crescent cut as its hole.
- menu.tga: the moon token: map, quests, bags and character as bare symbols in a 2x2 on one disc (no rings
  within the ring).

Every token: the ring's indigo disc and silver rim, flat colour, one light from the top left.
Mockups and the rounds: <WILDRING_MOCKUPS>\utility_redesign_2026-11-29.

  uv run --no-project --with pillow python tools/utility_icons.py
"""
import math
import os
from pathlib import Path

from PIL import Image, ImageDraw
MOCKUPS = Path(os.environ.get("WILDRING_MOCKUPS", "mockups"))  # the art mockups and raw renders; set WILDRING_MOCKUPS to their folder

ART = Path(__file__).resolve().parents[1] / "art"
SS = 4                       # supersampling: drawn at 1024, saved at 128
S = 256 * SS
DISC = (24, 22, 52, 255)
RIM = (214, 222, 240, 255)
GREEN, GREEN_D = (120, 200, 110, 255), (60, 130, 70, 255)
GOLD, GOLD_D = (240, 200, 90, 255), (190, 140, 40, 255)
TAN, TAN_D, CAP = (210, 160, 100, 255), (150, 100, 55, 255), (120, 85, 50, 255)
SILVER, LAV, LAV_D = (220, 226, 245, 255), (190, 165, 250, 255), (120, 95, 200, 255)
PARCH = (235, 220, 180, 255)


def P(x, y):
    """Design units (0..256) to canvas pixels."""
    return x * SS, y * SS


def canvas(with_disc=True):
    """A canvas, with the token's disc and rim unless the symbol goes on another token's disc."""
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if with_disc:
        d.ellipse((8 * SS, 8 * SS, S - 8 * SS, S - 8 * SS), fill=DISC, outline=RIM, width=7 * SS)
    return im, d


def leaf(cx, cy, length, width, ang, n=60):
    """A leaf outline from its base, pointing along ang."""
    half = [(i / n * length, math.sin(math.pi * i / n) ** 0.8 * width / 2) for i in range(n + 1)]
    pts = half + [(t, -r) for t, r in reversed(half)]
    ca, sa = math.cos(ang), math.sin(ang)
    return [P(cx + x * ca - y * sa, cy + x * sa + y * ca) for x, y in pts]


def g_map(with_disc=True):
    im, d = canvas(with_disc)
    xs, top = [58, 104, 152, 198], [78, 66, 78, 66]
    for i in range(3):
        d.polygon([P(xs[i], top[i]), P(xs[i + 1], top[i + 1]), P(xs[i + 1], top[i + 1] + 118),
                   P(xs[i], top[i] + 118)], fill=PARCH if i != 1 else (215, 198, 156, 255))
    road = [(64, 170), (92, 150), (118, 160), (140, 128), (168, 118), (192, 96)]
    for a, b in zip(road, road[1:]):
        d.line((*P(*a), *P(*b)), fill=GREEN_D, width=7 * SS)
    d.polygon(leaf(168, 120, 34, 22, -math.pi / 2), fill=GREEN)
    return im


def g_quests(with_disc=True):
    im, d = canvas(with_disc)
    d.polygon([P(110, 60), P(146, 60), P(136, 160), P(120, 160)], fill=GOLD)
    b = math.log(1.618) / (math.pi / 2)                                  # a golden spiral for the curl
    pts = [(128 + 4 * math.exp(b * t) * math.cos(t + 2.6), 56 + 4 * math.exp(b * t) * math.sin(t + 2.6))
           for t in (i / 60 * 1.6 * math.pi for i in range(61))]
    for a, c in zip(pts, pts[1:]):
        d.line((*P(*a), *P(*c)), fill=GOLD_D, width=7 * SS)
    d.ellipse((*P(112, 172), *P(144, 204)), fill=GOLD)
    d.line((*P(128, 168), *P(136, 160)), fill=GREEN, width=5 * SS)
    return im


def g_bags(with_disc=True):
    im, d = canvas(with_disc)
    d.arc((*P(96, 40), *P(160, 100)), 180, 360, fill=TAN_D, width=10 * SS)
    d.rounded_rectangle((*P(66, 70), *P(190, 214)), radius=28 * SS, fill=TAN)
    d.rounded_rectangle((*P(66, 70), *P(190, 132)), radius=28 * SS, fill=TAN_D)
    for y in range(146, 206, 14):
        d.line((*P(80, y), *P(176, y)), fill=(185, 135, 80, 255), width=3 * SS)
    d.ellipse((*P(114, 120), *P(142, 150)), fill=(170, 110, 60, 255))
    d.chord((*P(112, 112), *P(144, 136)), 180, 360, fill=CAP)
    return im


def g_character(with_disc=True):
    im, d = canvas(with_disc)
    d.ellipse((*P(96, 58), *P(160, 130)), fill=SILVER)
    for s in (-1, 1):
        cx = 128 + s * 30
        d.polygon([P(cx, 86), P(cx + s * 52, 58), P(cx, 104)], fill=SILVER)
    d.pieslice((*P(62, 138), *P(194, 262)), 180, 360, fill=SILVER)
    for x in (108, 136):
        d.ellipse((*P(x, 84), *P(x + 12, 92)), fill=(170, 230, 255, 255))
    return im


def g_spellbook(with_disc=True):
    im, d = canvas(with_disc)
    d.rounded_rectangle((*P(74, 50), *P(184, 206)), radius=8 * SS, fill=LAV)
    d.rectangle((*P(74, 50), *P(92, 206)), fill=LAV_D)
    d.rectangle((*P(178, 58), *P(186, 198)), fill=(240, 236, 250, 255))
    d.polygon(leaf(108, 168, 74, 46, -math.pi / 2 + 0.5), fill=SILVER)
    d.polygon([P(156, 206), P(168, 206), P(168, 232), P(162, 224), P(156, 232)], fill=GOLD)
    return im


def g_talents(with_disc=True):
    im, d = canvas(with_disc)
    w = 12 * SS
    d.line((*P(128, 196), *P(128, 132)), fill=TAN_D, width=w)                     # the trunk
    d.line((*P(128, 140), *P(84, 86)), fill=TAN_D, width=w, joint="curve")        # and its fork
    d.line((*P(128, 140), *P(172, 86)), fill=TAN_D, width=w, joint="curve")
    d.polygon(leaf(128, 150, 30, 18, -math.pi / 2 - 0.9), fill=GREEN_D)
    for x, y, r, lit in ((84, 80, 26, True), (172, 80, 26, True), (128, 196, 24, False)):
        d.ellipse((*P(x - r, y - r), *P(x + r, y + r)), fill=GREEN if lit else GOLD, outline=SILVER, width=5 * SS)
        d.ellipse((*P(x - r * 0.45 - 4, y - r * 0.45 - 4), *P(x - r * 0.45 + 6, y - r * 0.45 + 6)), fill=SILVER)
    return im


def g_game_menu(with_disc=True):
    im, d = canvas(with_disc)
    c, body = 128, (205, 214, 240, 255)
    for k in range(8):
        a = k * math.pi / 4
        d.polygon([P(c + r * math.cos(a + da), c + r * math.sin(a + da))
                   for r, da in ((40, -0.30), (74, -0.20), (74, 0.20), (40, 0.30))], fill=body)
    d.ellipse((*P(c - 56, c - 56), *P(c + 56, c + 56)), fill=body)
    d.ellipse((*P(c - 46, c - 46), *P(c + 46, c + 46)), fill=(225, 232, 250, 255))
    d.chord((*P(c - 46, c - 46), *P(c + 46, c + 46)), 200, 290, fill=(245, 248, 255, 255))   # sheen, top left
    d.ellipse((*P(c - 22, c - 22), *P(c + 22, c + 22)), fill=DISC)
    d.ellipse((*P(c - 10, c - 26), *P(c + 30, c + 14)), fill=(225, 232, 250, 255))           # the crescent
    return im


def g_moon():
    """The moon token: the first four as bare symbols, 2x2, on one disc."""
    im, _ = canvas()
    for i, fn in enumerate((g_map, g_quests, g_bags, g_character)):
        g = fn(with_disc=False).resize((84 * SS, 84 * SS), Image.LANCZOS)
        im.alpha_composite(g, ((40 + 92 * (i % 2)) * SS, (40 + 92 * (i // 2)) * SS))
    return im


def g_finder(with_disc=True):
    im, d = canvas(with_disc)
    top = [(48 + 160 * i / 40, 128 - 62 * math.sin(math.pi * i / 40)) for i in range(41)]
    low = [(208 - 160 * i / 40, 128 + 62 * math.sin(math.pi * i / 40)) for i in range(41)]
    d.polygon([P(*q) for q in top + low], fill=(225, 240, 215, 255))
    d.ellipse((*P(84, 84), *P(172, 172)), fill=GREEN_D)
    d.ellipse((*P(96, 96), *P(160, 160)), fill=GREEN)
    d.ellipse((*P(112, 100), *P(144, 156)), fill=DISC)
    d.ellipse((*P(104, 104), *P(120, 120)), fill=(245, 250, 240, 255))
    return im


def g_guild(with_disc=True):
    im, d = canvas(with_disc)
    d.rounded_rectangle((*P(62, 50), *P(194, 64)), radius=7 * SS, fill=TAN)
    d.polygon([P(76, 64), P(180, 64), P(180, 204), P(128, 172), P(76, 204)], fill=LAV_D)
    d.ellipse((*P(100, 84), *P(156, 140)), fill=SILVER)
    d.ellipse((*P(116, 78), *P(164, 126)), fill=LAV_D)
    return im


def g_friends(with_disc=True):
    im, d = canvas(with_disc)
    for x, y, c in ((162, -8, LAV), (98, 8, SILVER)):
        d.ellipse((*P(x - 34, 70 + y), *P(x + 34, 138 + y)), fill=c, outline=DISC, width=6 * SS)
        d.pieslice((*P(x - 54, 136 + y), *P(x + 54, 244 + y)), 180, 360, fill=c, outline=DISC, width=6 * SS)
    return im


def g_legacy(with_disc=True):
    im, d = canvas(with_disc)
    for s in (-1, 1):
        for k in range(4):
            a = math.pi / 2 - s * (0.35 + 0.42 * k)
            d.polygon(leaf(128 + 80 * math.cos(a), 124 + 80 * math.sin(a), 40, 20, a - s * 1.1), fill=GREEN)
    star = [(128 + r * math.sin(k * math.pi / 5), 116 - r * math.cos(k * math.pi / 5))
            for k, r in ((k, 56 if k % 2 == 0 else 24) for k in range(10))]
    d.polygon([P(*q) for q in star], fill=GOLD)
    return im


def g_collections(with_disc=True):
    im, d = canvas(with_disc)
    d.arc((*P(64, 48), *P(192, 176)), 150, 390, fill=SILVER, width=34 * SS)
    for s in (-1, 1):
        d.polygon([P(128 + s * 56, 138), P(128 + s * 28, 130), P(128 + s * 26, 192), P(128 + s * 62, 192)], fill=SILVER)
    for a in (180, 225, 270, 315, 360):
        x, y = 128 + 47 * math.cos(math.radians(a)), 112 + 47 * math.sin(math.radians(a))
        d.ellipse((*P(x - 6, y - 6), *P(x + 6, y + 6)), fill=DISC)
    return im


def g_journal(with_disc=True):
    im, d = canvas(with_disc)
    stone = (175, 180, 205, 255)
    d.pieslice((*P(60, 48), *P(196, 184)), 180, 360, fill=stone)
    d.rectangle((*P(60, 114), *P(196, 204)), fill=stone)
    d.pieslice((*P(84, 74), *P(172, 162)), 180, 360, fill=DISC)
    d.rectangle((*P(84, 116), *P(172, 204)), fill=DISC)
    for x in (100, 121, 142):
        d.rectangle((*P(x, 82 if x == 121 else 92), *P(x + 12, 190)), fill=GOLD_D)
        d.polygon([P(x, 190), P(x + 12, 190), P(x + 6, 202)], fill=GOLD)
    d.rectangle((*P(84, 136), *P(172, 146)), fill=GOLD_D)
    return im


def g_housing(with_disc=True):
    im, d = canvas(with_disc)
    d.rectangle((*P(154, 62), *P(176, 110)), fill=TAN_D)
    d.rectangle((*P(78, 116), *P(178, 200)), fill=PARCH)
    d.polygon([P(128, 46), P(208, 126), P(48, 126)], fill=LAV_D)
    d.polygon(leaf(128, 202, 70, 46, -math.pi / 2), fill=GREEN_D)
    return im


def g_shop(with_disc=True):
    im, d = canvas(with_disc)
    for k in range(4):
        y = 170 - 26 * k
        d.ellipse((*P(66, y), *P(190, y + 44)), fill=GOLD_D)
        d.ellipse((*P(66, y - 12), *P(190, y + 32)), fill=GOLD, outline=GOLD_D, width=4 * SS)
    d.polygon(leaf(104, 102, 48, 22, 0), fill=GOLD_D)
    return im


def g_actionbar(with_disc=True):
    """Blizzard's first action bar: a row of four buttons, the second lit."""
    im, d = canvas(with_disc)
    for k in range(4):
        x = 46 + 42 * k
        d.rounded_rectangle((*P(x, 106), *P(x + 36, 142)), radius=6 * SS, fill=GOLD if k == 1 else SILVER,
                            outline=GOLD_D if k == 1 else LAV_D, width=4 * SS)
    d.line((*P(46, 160), *P(208, 160)), fill=GOLD_D, width=5 * SS)
    return im


ICONS = {"finder": g_finder, "guild": g_guild, "friends": g_friends, "legacy": g_legacy,
         "collections": g_collections, "journal": g_journal, "housing": g_housing, "shop": g_shop, "map": g_map, "quests": g_quests, "bags": g_bags, "character": g_character, "spellbook": g_spellbook,
         "talents": g_talents, "game_menu": g_game_menu, "menu": g_moon, "actionbar": g_actionbar}


def main():
    """Writes every utility token to art/<name>.tga at 128 px."""
    ART.mkdir(parents=True, exist_ok=True)
    for name, fn in ICONS.items():
        fn().resize((128, 128), Image.LANCZOS).save(ART / f"{name}.tga")
    print("utility tokens:", ", ".join(ICONS))


if __name__ == "__main__":
    main()
