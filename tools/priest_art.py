r"""Draws Wildring's three priest skins into art/priest_<spec>/, and the priest's short-buff flowers into art/.

Raw material: MOSS-Image renders (Apache-2.0) from moss_raw.py in <WILDRING_MOCKUPS>\priest_ring, one
set per spec: a horizontal trim strip, a rose, a leaf, the top token. Each is keyed off its flat background (white
behind dark lace and silhouettes, black behind white satin and light), then:

- branch.tga (1024): the strip, mirrored into a seamless period and wrapped round the ring at the branch's radius.
  Shadow's ring wanders a little and trails loose threads over a violet twilight glow; Discipline's is thin and exact,
  with a faint shield line inside it; Holy's is ordered, with straight rays of light outward.
- moonflower.tga, sprig_leaf.tga (64): the rose and the leaf, the sprigs set round the ring at rest.
- leaf_open_w.tga, leaf_curl_w.tga (128): a long buff's rose, open and closing, pale so the addon can tint it.
- bud_scar.tga (128): a missing buff, a ring of running stitches where its rose would be.
- game_menu.tga (128): the token at the cog's place: an eclipse, a halo, a sunburst.
- art/flower_inner_focus, flower_spirit_tap, flower_power_infusion (128): drawn here, a shape each (an eye, a
  drop, a star) so they never differ by colour alone.

  uv run --no-project --with pillow --with numpy python tools/priest_art.py [preview.png]
"""
import json
import math
import random
import sys
import os
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
MOCKUPS = Path(os.environ.get("WILDRING_MOCKUPS", "mockups"))  # the art mockups and raw renders; set WILDRING_MOCKUPS to their folder

ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "art"
RAW = MOCKUPS / "priest_ring" / "raw"
N = 1024
RING = 470           # the branch's radius in branch.tga, as wildring_art.py
SS = 2               # the ring is drawn at twice the size, then shrunk

# spec: its raws' name prefix, the background they sit on, ring band half-width (px at 1024), glow colour
SPECS = {
    "shadow": {"raw": "shadow", "bg": "white", "half": 30, "glow": (120, 60, 200),
               "ring": 430,      # its wobble and violet glow ran to the texture's edge at 470 (SKINS.shadow.ring)
               "strip": "shadow_strip_bold", "rows": (100, 266), "tile": True,
               # 2 Dec, Luke: black lace lost on dark ground ("inverted shadows"). A pale lining under the lace (lining.tga)
               # took over from a blurred rim, which read as "crayon waterbrush" at this size.
               "lining": (242, 232, 234)},
    "discipline": {"raw": "disc", "bg": "white", "solid": True, "half": 20, "glow": (225, 228, 240),
                   "strip": "disc_strip_bold", "rows": (90, 274), "stretch": 1.2, "tile": True, "pencil": True},
    "holy": {"raw": "holy", "bg": "black", "solid": True, "half": 26, "glow": (255, 244, 214),
             # 1 Dec, Luke's screenshot: the rays ran off the texture (cut square in game) and the roses, about 10 px on
             # screen, were lost white on white. A smaller ring leaves the rays room; "rows" (the raw's rose row, in its
             # pixels: the cloth above and below cut away) makes the roses fill the band; a grey stretch gives their
             # folds shadow. Wildring.lua's SKINS.holy.ring must match "ring".
             "ring": 400, "strip": "holy_strip_silver", "rows": (84, 272), "stretch": 1.6, "tile": True},
    # a test look (2 Dec, `/wildring look corset`): class_rings' "laced black lace" (MOSS seed 3101), Luke's maybe:
    # "SEXUALLY FABULOUS" zoomed in, lost in game. Drawn as Shadow (its roses, threads, sounds) with the blacks lifted.
    "corset": {"like": "shadow", "raw": "shadow", "bg": "white", "solid": True, "half": 30, "glow": (120, 60, 200),
               "ring": 430, "tile": True, "lining": (242, 232, 234), "lift": (0.75, 1.8),
               "strip_path": str(MOCKUPS / "class_rings" / "raw" / "priest_shadow_corset.png")},
}
# Blind in-game tests of the shrink (2 Dec, Luke: "base judging on the ingame ver"): two loved class_rings designs,
# each drawn twice, identical but for the shrink. Which of a/b is the perceptual one is in BLIND (not shown in game).
BLIND = MOCKUPS / "class_rings" / "ingame_blind.json"
_CR = str(MOCKUPS / "class_rings" / "raw")
for _ab in "ab":
    SPECS["laced" + _ab] = {"like": "discipline", "raw": "disc", "bg": "white", "solid": True, "half": 26,
                            "glow": (225, 228, 240), "tile": True, "stretch": 0,
                            "strip_path": _CR + r"\priest_disc_laced.png", "blind": "laced" + _ab}
    SPECS["pearl" + _ab] = {"like": "holy", "raw": "holy", "bg": "black", "solid": True, "half": 26,
                            "glow": (255, 244, 214), "ring": 400, "tile": True, "stretch": 0,
                            "strip_path": _CR + r"\priest_holy_pearl.png", "blind": "pearl" + _ab}
if BLIND.exists():
    for _name, _how in json.loads(BLIND.read_text(encoding="utf-8")).items():
        if _how == "perceptual":
            SPECS[_name]["shrink"] = "perceptual"
# "strip": round two's trim (2 Dec, moss_round2.py, in RAW2): five large motifs filling the ribbon, chosen over round
# one's twenty small ones on Luke's screenshot at true size ("still hard to see somewhat at this magnification")
RAW2 = MOCKUPS / "priest_ring" / "raw2"
ENDS = 14            # degrees over which the band fades out at each half's ends (top and bottom)
EDGE = 508           # nothing may be inked beyond this radius: the game cuts a texture's edge square


def key(path, bg, solid=False):
    """A raw render as RGBA with its flat background keyed out.

    Args:
        path: the PNG.
        bg: "white" (dark motif: alpha from darkness) or "black" (light motif: alpha from brightness).
        solid: an opaque material (cotton): a crisp mask and its own colours, not ink at partial alpha, which
            made grey roses on grey ribbon the same ink.
    Returns:
        float array H x W x 4 in 0..1, colour unpremultiplied.
    """
    a = np.asarray(Image.open(path).convert("RGB"), dtype=np.float32) / 255
    edge = np.concatenate([a[:8].reshape(-1, 3), a[-8:].reshape(-1, 3), a[:, :8].reshape(-1, 3),
                           a[:, -8:].reshape(-1, 3)])
    ground = np.median(edge, axis=0)
    dist = np.sqrt(((a - ground) ** 2).sum(axis=2)) / math.sqrt(3)
    if solid:
        # only the ground joined to the picture's edge goes (2 Dec: keying by colour alone made Discipline's white
        # roses on white ground into holes); fromarray shares a read-only buffer, so the mask is copied before filling
        m = Image.fromarray(((dist < 0.13) * 255).astype(np.uint8), "L").copy()
        h, w = dist.shape
        for x, y in [(x, 0) for x in range(0, w, 4)] + [(x, h - 1) for x in range(0, w, 4)] +                     [(0, y) for y in range(0, h, 4)] + [(w - 1, y) for y in range(0, h, 4)]:
            if m.getpixel((x, y)) == 255:
                ImageDraw.floodfill(m, (x, y), 128)
        alpha = Image.fromarray(((np.asarray(m) != 128) * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8))
        return np.dstack([a, np.asarray(alpha, dtype=np.float32) / 255])
    alpha = np.clip((dist - 0.06) / 0.5, 0, 1) ** 0.8
    col = (a - (1 - alpha[..., None]) * ground) / np.maximum(alpha[..., None], 1e-3)
    return np.dstack([np.clip(col, 0, 1), alpha])


def to_img(x):
    """Float RGBA (0..1) to a PIL image."""
    return Image.fromarray((np.clip(x, 0, 1) * 255).astype(np.uint8), "RGBA")


def crop_square(im, pad=0.08):
    """Crops an RGBA image to its visible part, centred in a square with a margin."""
    box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox() or (0, 0, *im.size)
    w, h = box[2] - box[0], box[3] - box[1]
    s = int(max(w, h) * (1 + 2 * pad))
    out = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    out.paste(im.crop(box), ((s - w) // 2, (s - h) // 2))
    return out


def pale(im, keep=0.35):
    """The motif as pale grey keeping its shading, so a vertex colour can tint it (dark lace turns to light)."""
    x = np.asarray(im, dtype=np.float32) / 255
    lum = x[..., :3].mean(axis=2)
    if lum[x[..., 3] > 0.5].mean() < 0.5:
        lum = 1 - lum                                     # a dark motif: its threads become the light parts
    g = 1 - keep + keep * lum
    return to_img(np.dstack([g, g, g, x[..., 3]]))


def grey(im):
    """The image in greys only, alpha kept."""
    x = np.asarray(im, dtype=np.float32) / 255
    g = x[..., :3] @ np.array([0.299, 0.587, 0.114], dtype=np.float32)
    return to_img(np.dstack([g, g, g, x[..., 3]]))


def glow_under(im, rgb, radius, strength=1.0):
    """Puts a soft coloured glow under an RGBA image, from its own alpha."""
    a = im.getchannel("A").filter(ImageFilter.GaussianBlur(radius))
    a = a.point(lambda v: min(255, int(v * strength)))
    g = Image.new("RGBA", im.size, (*rgb, 0))
    g.putalpha(a)
    return Image.alpha_composite(g, im)


def tile(strip, fade=40):
    """One seamless period cut from gap to gap between motifs, its end crossfaded into what comes before its start.

    Mirroring the strip (round one and two) put a motif at each join face to face with its own reflection: Holy's
    "double headed rose" (Luke, 2 Dec). Gaps are found as the quietest columns in the motifs' middle rows.
    """
    h, w = strip.shape[:2]
    mid = strip[h // 5: h - h // 5]
    lum = mid[..., :3].mean(axis=2)
    busy = np.abs(lum - np.median(lum)) * mid[..., 3]            # motifs differ from the cloth around them
    prof = np.convolve(busy.mean(axis=0), np.ones(31) / 31, mode="same")
    x0 = int(np.argmin(prof[int(w * 0.08): int(w * 0.42)])) + int(w * 0.08)
    x1 = int(np.argmin(prof[int(w * 0.58): int(w * 0.92)])) + int(w * 0.58)
    fade = min(fade, x0)
    period = strip[:, x0:x1].copy()
    wgt = np.linspace(0, 1, fade)[None, :, None]
    period[:, -fade:] = period[:, -fade:] * (1 - wgt) + strip[:, x0 - fade: x0] * wgt
    return period


def lift(strip, gamma, lines):
    """Lifts jet black so detail inside it survives at the band's size, and sharpens the lines within it.

    Luke on the corset, 2 Dec: "the texture is jet black ... zooming in the colour blend is magnificent but I think
    we lose detail". Its roses' spirals sit 5-10% apart in brightness and merge at 30 px. A gamma below 1 raises the
    darks most and leaves whites put; an unsharp mask on brightness (radius 3 raw px) gives the petal lines their own
    contrast. gamma 0.6 with lines 2.5 was "maybe too far in the other direction" (corset_lift.png, panel C).
    """
    rgb = strip[..., :3] ** gamma
    lum = rgb.mean(axis=2)
    blur = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(3)),
                      dtype=np.float32) / 255
    rgb = np.clip(rgb + lines * (lum - blur)[..., None], 0, 1)
    return np.concatenate([rgb, strip[..., 3:]], axis=2)


def pencil(strip):
    """Fine black pencil lines round and inside light motifs, heavier on the shadow side (lower right), with a white
    rim of light on the lit side (upper left). Luke on Discipline, 2 Dec: "more fine black pencil lines with minor
    mixed weights and rim-lighting like effects to carry it". Line widths are in the raw's pixels: the band shows the
    raw at about a sixth of its size, so a 7 px line arrives as about 1 px.
    """
    rgb, a = strip[..., :3], strip[..., 3:]
    lum = rgb.mean(axis=2)
    cloth = float(np.median(lum[a[..., 0] > 0.5]))
    motif = Image.fromarray(((lum > cloth + 0.12) * (a[..., 0] > 0.5) * 255).astype(np.uint8))
    motif = motif.filter(ImageFilter.MedianFilter(5))

    def shifted(im, dx, dy):
        return np.asarray(im.transform(im.size, Image.AFFINE, (1, 0, -dx, 0, 1, -dy)), dtype=np.float32) / 255

    m = np.asarray(motif, dtype=np.float32) / 255
    thin = np.asarray(motif.filter(ImageFilter.MaxFilter(5)), dtype=np.float32) / 255 - m
    heavy = np.clip(shifted(motif.filter(ImageFilter.MaxFilter(5)), 2, 2) - m, 0, 1)
    rim = np.clip(m - shifted(motif, 4, 4), 0, 1)                   # inside the motif, where up-left is outside
    blur = np.asarray(Image.fromarray((lum * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5)),
                      dtype=np.float32) / 255
    gy, gx = np.gradient(blur)
    inner = np.clip(np.hypot(gx, gy) * 10 - 0.2, 0, 0.5) * m      # petal lines: strong edges inside, weighted
    ink = np.clip(np.maximum(np.maximum(thin, heavy), inner), 0, 0.7)[..., None]
    out = rgb * (1 - ink) + 0.06 * ink
    out = out * (1 - rim[..., None] * 0.45) + rim[..., None] * 0.45
    return np.concatenate([out, np.maximum(a, np.maximum(thin, heavy)[..., None])], axis=2).clip(0, 1)


def perceptual_shrink(a, oh, ow):
    """Shrinks a straight RGBA float image to (oh, ow) by Oztireli & Gross (2015), "Perceptually based downscaling of
    images", ACM TOG 34(4), https://doi.org/10.1145/2766891 , equation 8 with np = 4 and uniform weights, per channel,
    on premultiplied colour. Each 2x2 output patch keeps its input's local mean and standard deviation:
    d = mu_h + sigma_h / sigma_l * (l - mu_h), averaged over the patches covering a pixel; sigma_l < 1e-6 -> mu_h.
    A non-integer factor is made integer by bicubic upscaling first, as the paper does.
    """
    pm = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]).astype(np.float32)
    f = math.ceil(max(pm.shape[0] / oh, pm.shape[1] / ow))
    if pm.shape[:2] != (oh * f, ow * f):
        pm = np.dstack([np.asarray(Image.fromarray(pm[..., c], "F").resize((ow * f, oh * f), Image.BICUBIC))
                        for c in range(4)])
    blocks = pm.reshape(oh, f, ow, f, 4)
    lo, lo2 = blocks.mean((1, 3)), (blocks ** 2).mean((1, 3))
    win = [(0, 0), (0, 1), (1, 0), (1, 1)]
    cut = lambda x, dy, dx: x[dy:oh - 1 + dy, dx:ow - 1 + dx]   # noqa: E731
    mu = sum(cut(lo, *w) for w in win) / 4
    sh = np.sqrt(np.maximum(sum(cut(lo2, *w) for w in win) / 4 - mu ** 2, 0))
    sl = np.sqrt(np.maximum(sum(cut(lo, *w) ** 2 for w in win) / 4 - mu ** 2, 0))
    gain = np.where(sl < 1e-6, 0, sh / np.maximum(sl, 1e-6))
    acc, cnt = np.zeros_like(lo), np.zeros((oh, ow, 1), np.float32)
    for dy, dx in win:
        acc[dy:oh - 1 + dy, dx:ow - 1 + dx] += mu + gain * (cut(lo, dy, dx) - mu)
        cnt[dy:oh - 1 + dy, dx:ow - 1 + dx] += 1
    out = np.clip(acc / cnt, 0, 1)
    al = out[..., 3:]
    return np.dstack([np.where(al > 1e-4, out[..., :3] / np.maximum(al, 1e-4), 0), al]).clip(0, 1)


def bilinear_periodic(small, v, u):
    """Samples small (h, w, 4) at v, u in [0, 1): bilinear on premultiplied colour, wrapping round along u."""
    h, w = small.shape[:2]
    pm = np.dstack([small[..., :3] * small[..., 3:], small[..., 3:]])
    y = np.clip(v * h - 0.5, 0, h - 1)
    x = u * w - 0.5
    y0 = np.floor(y).astype(int)
    x0 = np.floor(x).astype(int)
    fy, fx = (y - y0)[..., None], (x - x0)[..., None]
    y1, x1 = np.minimum(y0 + 1, h - 1), (x0 + 1) % w
    x0 %= w
    p = (pm[y0, x0] * (1 - fx) + pm[y0, x1] * fx) * (1 - fy) + (pm[y1, x0] * (1 - fx) + pm[y1, x1] * fx) * fy
    al = p[..., 3:]
    return np.dstack([np.where(al > 1e-4, p[..., :3] / np.maximum(al, 1e-4), 0), al])


def ring(strip, spec, name):
    """Wraps a keyed strip round the ring: its top outward, mirrored into a seamless period."""
    s = SPECS[name]
    kind = s.get("like", name)                       # a test look (corset) draws as the look it stands in for
    if s.get("rows"):                                # the trim's rose row only (the raw's own rows): roses as tall as the band
        strip = strip[s["rows"][0]: s["rows"][1]]
    rows = np.nonzero(strip[..., 3].max(axis=1) > 0.1)[0]          # the trim fills only a band of the render
    strip = strip[max(0, rows[0] - 2): rows[-1] + 3] if len(rows) else strip
    if s.get("rows") and not s.get("tile"):
        # cut the strip's length so a whole number of mirrored periods goes round with the roses unsquashed
        ring_px = 2 * math.pi * s.get("ring", globals()["RING"])
        rose_w = strip.shape[1] * 2 * s["half"] / strip.shape[0]      # one strip's length on the ring, unsquashed
        n_periods = max(2, math.ceil(ring_px / (2 * rose_w)))
        strip = strip[:, : round(ring_px / (2 * n_periods) * strip.shape[0] / (2 * s["half"]))]
    stretch = s.get("stretch", 1.6 if kind == "discipline" else 0)
    if stretch:                                      # pale roses on pale cloth: stretch the greys so they show
        lum = strip[..., :3].mean(axis=2, keepdims=True)
        mid = float(np.median(lum[strip[..., 3] > 0.5]))
        g = np.clip((lum - mid) * stretch + mid, 0, 1)  # neutral: stretching each channel tinted it brown
        strip = np.concatenate([g, g, g * 1.04, strip[..., 3:]], axis=2).clip(0, 1)
    if s.get("pencil"):
        strip = pencil(strip)
    if s.get("lift"):
        strip = lift(strip, *s["lift"])
    RING = s.get("ring", globals()["RING"])          # noqa: N806 (a spec may draw its ring smaller, for room outside)
    if s.get("tile"):
        period = tile(strip)
    else:
        period = np.concatenate([strip, strip[:, ::-1]], axis=1)   # strip + mirror: both joins match
    ph, pw = period.shape[:2]
    half = s["half"]
    # as many periods round the ring as keep the trim's own proportions (no squashed roses)
    periods = max(2, round(2 * math.pi * RING / (pw * 2 * half / ph)))
    shrunk = s.get("shrink") == "perceptual"
    n = N if shrunk else N * SS
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32) + (0.5 if shrunk else 0)
    dx, dy = xx - n / 2, n / 2 - yy
    r = np.sqrt(dx * dx + dy * dy) / (1 if shrunk else SS)
    th = (np.arctan2(dy, dx) % (2 * math.pi)) / (2 * math.pi)
    wobble = 0
    if kind == "shadow":                                             # the edge of madness: the ring wanders
        wobble = 6 * np.sin(th * 2 * math.pi * 3 + 0.7) + 3 * np.sin(th * 2 * math.pi * 11 + 2.1)
    v = (RING + half + wobble - r) / (2 * half)                     # 0 at the outer edge, 1 at the inner
    u = (th * periods) % 1
    inside = (v >= 0) & (v < 1)
    if shrunk:
        # 2 Dec, class_rings/study.py: shrink the period to its exact size in the texture first, with an SSIM-optimal
        # nonlinear filter, then wrap it at 1:1, so no linear resize follows. Best of four methods on every measure.
        small = perceptual_shrink(period, 2 * half, round(2 * math.pi * RING / periods))
        out = bilinear_periodic(small, v, u) * inside[..., None]
        im = to_img(out)
    else:
        vi = np.clip((v * (ph - 1)).astype(int), 0, ph - 1)
        ui = np.clip((u * (pw - 1)).astype(int), 0, pw - 1)
        out = period[vi, ui] * inside[..., None]
        im = to_img(out).resize((N, N), Image.LANCZOS)
    d = ImageDraw.Draw(im)
    c = N / 2
    if kind == "shadow":                                             # loose threads, and a violet twilight under it
        rnd = random.Random(7)
        for _ in range(26):
            a0 = rnd.uniform(0, 2 * math.pi)
            pts, rr, aa = [], RING + rnd.uniform(-half, half), a0
            for _k in range(rnd.randint(12, 30)):
                pts.append((c + rr * math.cos(aa), c - rr * math.sin(aa)))
                aa += rnd.uniform(0.004, 0.012)
                rr += rnd.uniform(-2.5, 2.5) + (1.2 if rnd.random() < 0.5 else -1.2)
            d.line(pts, fill=(14, 8, 22, 230), width=1, joint="curve")
        im = glow_under(im, s["glow"], 6, 0.45)   # 2 Dec, Luke: the 14 px violet glow was "a purple smear ... crude"
        if s.get("rim"):                                             # the lace lifts off dark ground
            im = glow_under(im, s["rim"], s.get("rim_px", 1), s.get("rim_k", 1.5))
    elif kind == "discipline":                                       # a shield's line inside, exact and faint
        for rr, a in ((RING - half - 14, 90), (RING - half - 17, 40)):
            d.ellipse((c - rr, c - rr, c + rr, c + rr), outline=(235, 238, 248, a), width=2)
        im = glow_under(im, s["glow"], 5, 0.45)
    else:                                                            # ordered rays of white light, outward
        rays = Image.new("RGBA", (N, N), (0, 0, 0, 0))
        rd = ImageDraw.Draw(rays)
        for k in range(48):
            a = 2 * math.pi * k / 48
            long_ = 46 if k % 2 == 0 else 26
            p0 = (c + (RING + half) * math.cos(a), c - (RING + half) * math.sin(a))
            p1 = (c + (RING + half + long_) * math.cos(a), c - (RING + half + long_) * math.sin(a))
            rd.line([p0, p1], fill=(255, 250, 232, 235 if k % 2 == 0 else 150), width=3)   # searing, not shy
        rays = rays.filter(ImageFilter.GaussianBlur(1.2))
        im = Image.alpha_composite(rays, im)
        im = glow_under(im, s["glow"], 10, 1.3)
    if s.get("rim_line"):
        # 2 Dec, Luke: a blurred rim at this size reads as "crayon waterbrush". A crisp edge instead: one hard pixel
        # of colour just outside the cloth, like an inked outline (experiment).
        a = im.getchannel("A")
        line = np.clip(np.asarray(a.filter(ImageFilter.MaxFilter(3)), dtype=np.float32)
                       - np.asarray(a, dtype=np.float32), 0, 255)
        line = np.where(line > 60, 255 * s.get("rim_line_k", 0.9), 0).astype(np.uint8)
        edge = Image.new("RGBA", im.size, (*s["rim_line"], 0))
        edge.putalpha(Image.fromarray(line, "L"))
        im = Image.alpha_composite(edge, im)
    # the game splits the ring into two halves at the top and bottom; cloth this wide showed a straight cut there
    # (1 Dec, Luke's screenshot), so the band thins away over the last ENDS degrees of each half
    yy, xx = np.mgrid[0:N, 0:N]
    deg = np.degrees(np.arctan2(N / 2 - yy, xx - N / 2)) % 180            # 90 at the top and bottom
    t = np.clip(np.abs(deg - 90) / ENDS, 0, 1)
    fade = t * t * (3 - 2 * t)
    px = np.array(im)
    px[..., 3] = (px[..., 3] * fade).astype(np.uint8)
    im = Image.fromarray(px)
    a = px[..., 3]
    beyond = a[np.hypot(xx - N / 2, yy - N / 2) > EDGE].max()
    assert beyond < 8, f"{name}: ink reaches the texture's edge (alpha {beyond}); the game would cut it square"
    return im


def lining_tex(name):
    """The lining under a lace look's cloth: a plain band in s["lining"], the cloth's own shape, inset a little.

    2 Dec, Luke: the strips look pure because the lace sits on clean ground; in game its holes show grass. Lingerie
    lace sits over a lining. Its own texture (lining.tga) so Wildring can show it full, blended, fading in a fight,
    or not at all. Fully opaque here: the addon sets its opacity.
    """
    s = SPECS[name]
    kind = s.get("like", name)
    ring_r, half = s.get("ring", RING), s["half"] * s.get("lining_inset", 0.8)
    n = N * SS
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    dx, dy = xx - n / 2, n / 2 - yy
    r = np.sqrt(dx * dx + dy * dy) / SS
    th = (np.arctan2(dy, dx) % (2 * math.pi)) / (2 * math.pi)
    wobble = 0
    if kind == "shadow":                                             # follows the lace's wander
        wobble = 6 * np.sin(th * 2 * math.pi * 3 + 0.7) + 3 * np.sin(th * 2 * math.pi * 11 + 2.1)
    band = (np.abs(r - (ring_r + wobble)) < half).astype(np.float32)
    a = Image.fromarray((band * 255).astype(np.uint8), "L").resize((N, N), Image.LANCZOS)
    a = a.filter(ImageFilter.GaussianBlur(1.5))                      # a soft edge: the lace's scallops overhang it
    yy, xx = np.mgrid[0:N, 0:N]
    deg = np.degrees(np.arctan2(N / 2 - yy, xx - N / 2)) % 180
    t = np.clip(np.abs(deg - 90) / ENDS, 0, 1)
    alpha = (np.asarray(a, dtype=np.float32) * t * t * (3 - 2 * t)).astype(np.uint8)
    im = Image.new("RGBA", (N, N), (*s["lining"], 0))
    im.putalpha(Image.fromarray(alpha, "L"))
    return im


def stitch_scar(rgb=(230, 230, 236)):
    """A missing buff: a ring of running stitches, with a needle's hole at the centre."""
    s = 512
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c, r = s / 2, s * 0.34
    for k in range(18):
        a0, a1 = 2 * math.pi * k / 18, 2 * math.pi * (k + 0.55) / 18
        pts = [(c + r * math.cos(a0 + (a1 - a0) * i / 8), c - r * math.sin(a0 + (a1 - a0) * i / 8)) for i in range(9)]
        d.line(pts, fill=(*rgb, 235), width=14, joint="curve")
    d.ellipse((c - 10, c - 10, c + 10, c + 10), outline=(*rgb, 200), width=5)
    return im.resize((128, 128), Image.LANCZOS)


def flower(kind):
    """A short buff's flower, a shape of its own: eye (Inner Focus), drop (Spirit Tap), star (Power Infusion)."""
    s = 512
    im = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = s / 2
    if kind == "inner_focus":
        col = (226, 214, 255)
        top = [(c + 200 * math.cos(math.pi * i / 40), c - 120 * math.sin(math.pi * i / 40)) for i in range(41)]
        bot = [(c + 200 * math.cos(math.pi * i / 40), c + 120 * math.sin(math.pi * i / 40)) for i in range(40, -1, -1)]
        d.polygon(top + bot, fill=(*col, 70), outline=(*col, 255), width=14)
        d.ellipse((c - 70, c - 70, c + 70, c + 70), fill=(*col, 255))
        d.ellipse((c - 28, c - 28, c + 28, c + 28), fill=(40, 20, 70, 255))
    elif kind == "spirit_tap":
        col = (180, 220, 255)
        pts = []
        for i in range(81):
            t = 2 * math.pi * i / 80
            pts.append((c + 150 * math.sin(t) * math.sin(t / 2) ** 1.3, c - 200 * math.cos(t)))   # a teardrop
        d.polygon(pts, fill=(*col, 200), outline=(235, 245, 255, 255), width=10)
    else:
        col = (255, 236, 170)
        pts = []
        for i in range(16):
            rr = 220 if i % 2 == 0 else 70
            a = math.pi / 2 + 2 * math.pi * i / 16
            pts.append((c + rr * math.cos(a), c - rr * math.sin(a)))
        d.polygon(pts, fill=(*col, 255))
        d.ellipse((c - 50, c - 50, c + 50, c + 50), fill=(255, 255, 245, 255))
    im = glow_under(im, col, 22, 1.2)
    return im.resize((128, 128), Image.LANCZOS)


def save(im, folder, name, size=None):
    """Writes an RGBA image as a TGA under art/ (folder "" for art itself)."""
    if size:
        im = im.resize((size, size), Image.LANCZOS)
    out = ART / folder
    out.mkdir(parents=True, exist_ok=True)
    im.save(out / f"{name}.tga")


def spec_set(name):
    """Every file of one spec's skin; returns them by name for the preview."""
    s, files = SPECS[name], {}
    kind = s.get("like", name)
    strip_path = (Path(s["strip_path"]) if s.get("strip_path") else
                  RAW2 / f"{s['strip']}.png" if s.get("strip") else RAW / f"{s['raw']}_strip.png")
    strip = key(strip_path, s["bg"], s.get("solid", False))
    files["branch"] = ring(strip, s, name)
    if s.get("lining"):
        files["lining"] = lining_tex(name)
    rose = crop_square(to_img(key(RAW / f"{s['raw']}_rose.png", s["bg"], s.get("solid", False))))
    leaf = crop_square(to_img(key(RAW / f"{s['raw']}_leaf.png", s["bg"], s.get("solid", False))))
    rose, leaf = grey(rose), grey(leaf)                  # Luke's palette is black, grey and white (Holy's had green)
    if kind == "shadow":                                 # black lace on a dark world: a violet edge to find it by
        rose_s, leaf_s = glow_under(rose, s["glow"], 18, 2.0), glow_under(leaf, s["glow"], 18, 2.0)
    else:
        rose_s, leaf_s = glow_under(rose, s["glow"], 12, 0.8), glow_under(leaf, s["glow"], 12, 0.8)
    files["moonflower"], files["sprig_leaf"] = rose_s.resize((64, 64), Image.LANCZOS), leaf_s.resize((64, 64), Image.LANCZOS)
    open_ = pale(rose)
    files["leaf_open_w"] = open_.resize((128, 128), Image.LANCZOS)
    w = open_.size[0]
    curl = open_.resize((int(w * 0.55), int(w * 0.8)), Image.LANCZOS)   # closing: narrower (lace too thin to erode)
    canvas = Image.new("RGBA", open_.size, (0, 0, 0, 0))
    canvas.paste(curl, ((w - curl.size[0]) // 2, (w - curl.size[1]) // 2))
    files["leaf_curl_w"] = canvas.rotate(-14, resample=Image.BICUBIC).resize((128, 128), Image.LANCZOS)
    files["bud_scar"] = stitch_scar()
    token = crop_square(to_img(key(RAW / f"{s['raw']}_token.png", "black")), pad=0.04)
    if kind == "shadow":                                 # keying took the eclipse's own black: give the disc back
        disc = Image.new("RGBA", token.size, (0, 0, 0, 0))
        w = token.size[0]
        ImageDraw.Draw(disc).ellipse((w * 0.2, w * 0.2, w * 0.8, w * 0.8), fill=(6, 3, 12, 245))
        token = Image.alpha_composite(disc, token)
    files["game_menu"] = token.resize((128, 128), Image.LANCZOS)
    for f, im in files.items():
        save(im, f"priest_{name}", f)
    return files


def preview(sets, flowers, path):
    """One picture of the three skins as the game shows them, each on a dusk ground, with its parts beside it."""
    w, h = 10 + 495 * len(sets), 560
    out = Image.new("RGBA", (w, h), (0, 0, 0, 255))
    px = out.load()
    for y in range(h):                                   # a dusk ground: night above, a little light below
        k = y / h
        for x in range(w):
            px[x, y] = (int(18 + 30 * k), int(20 + 26 * k), int(34 + 20 * k), 255)
    for i, (name, files) in enumerate(sets.items()):
        x0 = 20 + i * 495
        r = files["branch"].resize((440, 440), Image.LANCZOS)
        r.putalpha(r.getchannel("A").point(lambda v: min(255, int(v * 0.9))))
        out.alpha_composite(r, (x0, 10))
        for j, part in enumerate(["moonflower", "sprig_leaf", "leaf_open_w", "leaf_curl_w", "bud_scar", "game_menu"]):
            im = files[part].resize((64, 64), Image.LANCZOS)
            out.alpha_composite(im, (x0 + 10 + j * 72, 470))
    for j, (name, im) in enumerate(flowers.items()):
        out.alpha_composite(im.resize((72, 72), Image.LANCZOS), (w // 2 - 120 + j * 90, 180))
    out.convert("RGB").save(path)


def main():
    sets = {name: spec_set(name) for name in SPECS}
    flowers = {k: flower(k) for k in ("inner_focus", "spirit_tap", "power_infusion")}
    for k, im in flowers.items():
        save(im, "", f"flower_{k}")
    if len(sys.argv) > 1:
        preview(sets, flowers, sys.argv[1])


if __name__ == "__main__":
    main()
