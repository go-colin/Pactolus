"""Renders the Pactolus icon (a metallic gold coin and a river carrying gold dust) at every size we need.

python3 make_icon.py <output dir> <addon Media dir>
Needs: cairocffi, Pillow.

Lore: the river Pactolus carried gold dust (electrum) out of the hills of Lydia, the first coins were struck from it,
and King Midas washed the golden touch away in it. So: a coin with a reeded edge and a ring of wave scallops, a river
that thins to a trickle at its source and carries drifting gold flecks, and glints of light on both.

Each size is drawn natively with less detail as it shrinks:
  4 (512+)  everything: halo, reeded edge, wave ring, flecks, sparkles      -> CurseForge logo, master
  3 (256)   no reeded edge or wave ring
  2 (128)   metallic bevel, streaks, one sparkle                            -> in-game addon list icon (TGA)
  1 (64)    bevel and edge only
  0 (32-)   flat and bold
"""
import math
import os
import sys

import cairocffi as cairo
from PIL import Image

NAVY_TOP, NAVY_BOTTOM = (0x1E, 0x36, 0x58), (0x0E, 0x16, 0x27)
GOLD, GOLD_DARK, GOLD_DEEP = (0xE8, 0xB4, 0x4A), (0xB9, 0x8A, 0x2B), (0x8A, 0x5E, 0x14)
GOLD_BRIGHT, GOLD_PALE = (0xFF, 0xE9, 0xA6), (0xFF, 0xF6, 0xD8)
TEAL, TEAL_LIGHT, TEAL_DARK, TEAL_DEEP = (0x2F, 0xA7, 0xB8), (0x8B, 0xE0, 0xEA), (0x1A, 0x6E, 0x7D), (0x15, 0x58, 0x66)


def rgb(c, a=1.0):
    return c[0] / 255, c[1] / 255, c[2] / 255, a


def detail_for(size):
    if size >= 512:
        return 4
    if size >= 256:
        return 3
    if size >= 128:
        return 2
    if size >= 64:
        return 1
    return 0


def linear(x0, y0, x1, y1, stops):
    g = cairo.LinearGradient(x0, y0, x1, y1)
    for offset, color in stops:
        g.add_color_stop_rgba(offset, *color)
    return g


def radial(cx, cy, r0, r1, stops):
    g = cairo.RadialGradient(cx, cy, r0, cx, cy, r1)
    for offset, color in stops:
        g.add_color_stop_rgba(offset, *color)
    return g


def rounded_square(ctx, s, radius):
    r = radius * s
    ctx.new_sub_path()
    ctx.arc(s - r, r, r, -math.pi / 2, 0)
    ctx.arc(s - r, s - r, r, 0, math.pi / 2)
    ctx.arc(r, s - r, r, math.pi / 2, math.pi)
    ctx.arc(r, r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def sparkle(ctx, x, y, size, glow=True):
    """A four-point glint with a soft glow."""
    if glow:
        ctx.arc(x, y, size * 1.7, 0, 2 * math.pi)
        ctx.set_source(radial(x, y, 0, size * 1.7, [(0, rgb(GOLD_PALE, 0.55)), (1, rgb(GOLD_PALE, 0.0))]))
        ctx.fill()
    k = size * 0.16
    ctx.move_to(x, y - size)
    ctx.curve_to(x + k, y - k, x + k, y - k, x + size, y)
    ctx.curve_to(x + k, y + k, x + k, y + k, x, y + size)
    ctx.curve_to(x - k, y + k, x - k, y + k, x - size, y)
    ctx.curve_to(x - k, y - k, x - k, y - k, x, y - size)
    ctx.close_path()
    ctx.set_source_rgba(1, 1, 1, 0.96)
    ctx.fill()


# the river's centre line: one S-shaped cubic Bezier, control points in 0..1 units
RIVER = ((0.15, 0.27), (0.60, 0.04), (0.40, 0.96), (0.85, 0.73))


def bezier(t):
    (x0, y0), (x1, y1), (x2, y2), (x3, y3) = RIVER
    u = 1 - t
    x = u**3 * x0 + 3 * u * u * t * x1 + 3 * u * t * t * x2 + t**3 * x3
    y = u**3 * y0 + 3 * u * u * t * y1 + 3 * u * t * t * y2 + t**3 * y3
    dx = 3 * u * u * (x1 - x0) + 6 * u * t * (x2 - x1) + 3 * t * t * (x3 - x2)
    dy = 3 * u * u * (y1 - y0) + 6 * u * t * (y2 - y1) + 3 * t * t * (y3 - y2)
    return x, y, dx, dy


def river_point(t, lateral=0.0, w0=0.05, w1=0.19):
    """Point on the river at t, `lateral` = -1..1 across its width."""
    x, y, tx, ty = bezier(t)
    length = math.hypot(tx, ty) or 1.0
    nx, ny = -ty / length, tx / length
    e = t * t * (3 - 2 * t)
    half = (w0 + (w1 - w0) * e) / 2
    return x + nx * half * lateral, y + ny * half * lateral


def ribbon(ctx, s, w0, w1, dx=0.0, dy=0.0, grow=0.0):
    """A closed shape along the river that widens from w0 (source) to w1 (mouth)."""
    n = 90
    left, right = [], []
    for k in range(n + 1):
        t = k / n
        x, y, tx, ty = bezier(t)
        length = math.hypot(tx, ty) or 1.0
        nx, ny = -ty / length, tx / length
        e = t * t * (3 - 2 * t)
        half = (w0 + (w1 - w0) * e + grow) / 2
        left.append(((x + nx * half + dx) * s, (y + ny * half + dy) * s))
        right.append(((x - nx * half + dx) * s, (y - ny * half + dy) * s))
    ctx.move_to(*left[0])
    for pt in left[1:]:
        ctx.line_to(*pt)
    for pt in reversed(right):
        ctx.line_to(*pt)
    ctx.close_path()


def paint_river(ctx, s, source, w0, w1, dx=0.0, dy=0.0, grow=0.0):
    """The river shape with round ends. `source` is an rgba tuple or a cairo pattern."""
    def fill_it():
        if isinstance(source, tuple):
            ctx.set_source_rgba(*source)
        else:
            ctx.set_source(source)
        ctx.fill()
    ribbon(ctx, s, w0, w1, dx, dy, grow)
    fill_it()
    for t, w in ((0.0, w0), (1.0, w1)):
        x, y, _, _ = bezier(t)
        ctx.arc((x + dx) * s, (y + dy) * s, (w + grow) / 2 * s, 0, 2 * math.pi)
        fill_it()


# gold dust in the water: (position along the river, across it -1..1, size)
FLECKS = ((0.16, 0.10, 0.007), (0.27, -0.35, 0.009), (0.38, 0.30, 0.008), (0.50, -0.20, 0.011),
          (0.60, 0.40, 0.009), (0.70, -0.30, 0.012), (0.80, 0.15, 0.010), (0.90, -0.10, 0.013))
# flecks drifting past the mouth (x, y, size)
DRIFT = ((0.905, 0.845, 0.010), (0.935, 0.80, 0.007), (0.88, 0.885, 0.006))


def fleck(ctx, x, y, r):
    ctx.arc(x, y, r * 2.0, 0, 2 * math.pi)
    ctx.set_source(radial(x, y, 0, r * 2.0, [(0, rgb(GOLD_BRIGHT, 0.5)), (1, rgb(GOLD_BRIGHT, 0.0))]))
    ctx.fill()
    ctx.arc(x, y, r, 0, 2 * math.pi)
    ctx.set_source(radial(x - r * 0.3, y - r * 0.3, 0, r, [(0, rgb(GOLD_PALE)), (1, rgb(GOLD))]))
    ctx.fill()


def draw_coin(ctx, s, detail, cx, cy, r):
    if detail >= 2:   # shadow under the coin
        ctx.arc(cx, cy + 0.045 * s, r, 0, 2 * math.pi)
        ctx.set_source_rgba(0, 0, 0, 0.38)
        ctx.fill()
    if detail >= 1:   # coin thickness
        ctx.arc(cx, cy + 0.026 * s, r, 0, 2 * math.pi)
        ctx.set_source_rgba(*rgb(GOLD_DEEP if detail >= 2 else GOLD_DARK))
        ctx.fill()

    if detail <= 1:   # simple coin
        ctx.arc(cx, cy, r, 0, 2 * math.pi)
        if detail == 1:
            ctx.set_source(linear(cx - r, cy - r, cx + r, cy + r, [(0, rgb(GOLD_BRIGHT)), (0.5, rgb(GOLD)), (1, rgb(GOLD_DARK))]))
        else:
            ctx.set_source_rgba(*rgb(GOLD))
        ctx.fill()
        return

    # outer bevel: light from the upper left
    ctx.arc(cx, cy, r, 0, 2 * math.pi)
    ctx.set_source(linear(cx - r, cy - r, cx + r, cy + r, [
        (0.00, rgb(GOLD_PALE)), (0.22, rgb(GOLD_BRIGHT)), (0.50, rgb(GOLD)), (0.78, rgb(GOLD_DARK)), (1.00, rgb(GOLD_DEEP))]))
    ctx.fill()

    if detail >= 4:   # reeded edge: fine radial ticks on the bevel
        ctx.set_line_width(0.0035 * s)
        for k in range(96):
            a = k * 2 * math.pi / 96
            ctx.move_to(cx + math.cos(a) * r * 0.925, cy + math.sin(a) * r * 0.925)
            ctx.line_to(cx + math.cos(a) * r * 0.985, cy + math.sin(a) * r * 0.985)
            ctx.set_source_rgba(*rgb(GOLD_DEEP, 0.55))
            ctx.stroke()

    # recessed face: the light now catches the lower-right inner edge
    face = r * 0.855
    ctx.arc(cx, cy, face, 0, 2 * math.pi)
    ctx.set_source(linear(cx - face, cy - face, cx + face, cy + face, [
        (0.00, rgb(GOLD_DARK)), (0.35, rgb(GOLD)), (0.70, rgb(GOLD_BRIGHT)), (1.00, rgb(GOLD_PALE))]))
    ctx.fill()
    ctx.arc(cx, cy, face, 0, 2 * math.pi)
    ctx.set_line_width(0.008 * s)
    ctx.set_source_rgba(*rgb(GOLD_DEEP, 0.7))
    ctx.stroke()

    # polished-metal reflections: two soft diagonal streaks across the face
    ctx.save()
    ctx.arc(cx, cy, face, 0, 2 * math.pi)
    ctx.clip()
    ctx.set_source(linear(cx - face, cy + face * 0.3, cx + face * 0.6, cy - face, [
        (0.00, (1, 1, 1, 0.0)), (0.30, (1, 1, 1, 0.0)), (0.38, (1, 1, 1, 0.42)), (0.46, (1, 1, 1, 0.0)),
        (0.62, (1, 1, 1, 0.0)), (0.68, (1, 1, 1, 0.20)), (0.74, (1, 1, 1, 0.0)), (1.00, (1, 1, 1, 0.0))]))
    ctx.paint()
    ctx.restore()

    if detail >= 4:   # a ring of tiny waves engraved round the face: the river on the coin
        ring = face * 0.80
        n = 28
        ctx.set_line_width(0.006 * s)
        ctx.set_source_rgba(*rgb(GOLD_DEEP, 0.55))
        for k in range(n):
            a0 = k * 2 * math.pi / n
            a1 = (k + 1) * 2 * math.pi / n
            am = (a0 + a1) / 2
            x0, y0 = cx + math.cos(a0) * ring, cy + math.sin(a0) * ring
            x1, y1 = cx + math.cos(a1) * ring, cy + math.sin(a1) * ring
            bulge = (1.0 if k % 2 == 0 else -1.0) * 0.016 * s
            ctx.move_to(x0, y0)
            ctx.curve_to(x0 + math.cos(am) * bulge * 2, y0 + math.sin(am) * bulge * 2,
                         x1 + math.cos(am) * bulge * 2, y1 + math.sin(am) * bulge * 2, x1, y1)
            ctx.stroke()

    # rim light on the upper-left edge
    ctx.arc(cx, cy, r * 0.93, math.radians(195), math.radians(262))
    ctx.set_source_rgba(1, 1, 1, 0.75)
    ctx.set_line_width(0.014 * s)
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    ctx.stroke()


def draw(ctx, s, detail):
    # background badge
    rounded_square(ctx, s, 0.20)
    if detail >= 2:
        ctx.set_source(linear(0, 0, 0, s, [(0, rgb(NAVY_TOP)), (1, rgb(NAVY_BOTTOM))]))
    else:
        ctx.set_source_rgba(*rgb(NAVY_BOTTOM if detail == 1 else NAVY_TOP))
    ctx.fill()

    cx, cy = 0.5 * s, 0.5 * s
    r = (0.34 if detail >= 1 else 0.37) * s

    if detail >= 3:   # warm glow: the river's gold lighting the dark water around it
        ctx.save()
        rounded_square(ctx, s, 0.20)
        ctx.clip()
        ctx.arc(cx, cy, r * 1.75, 0, 2 * math.pi)
        ctx.set_source(radial(cx, cy, r * 0.6, r * 1.75, [(0, rgb(GOLD, 0.30)), (1, rgb(GOLD, 0.0))]))
        ctx.fill()
        ctx.restore()

    draw_coin(ctx, s, detail, cx, cy, r)

    # the river: dark edge, body, highlight. It starts as a trickle and widens toward the mouth.
    w0, w1 = {4: (0.05, 0.19), 3: (0.05, 0.19), 2: (0.055, 0.19), 1: (0.07, 0.20), 0: (0.10, 0.23)}[detail]
    if detail >= 1:
        paint_river(ctx, s, rgb(TEAL_DARK), w0, w1, 0, 0.008, grow=0.03)
    if detail >= 2:
        (ax, ay), (bx, by) = RIVER[0], RIVER[3]
        body = linear(ax * s, ay * s, bx * s, by * s, [(0, rgb(TEAL_LIGHT)), (0.35, rgb(TEAL)), (1, rgb((0x1F, 0x8F, 0xA3)))])
        paint_river(ctx, s, body, w0, w1)
        paint_river(ctx, s, rgb(TEAL_LIGHT, 0.9), w0 * 0.3, w1 * 0.27, -0.008, -0.016)
    else:
        paint_river(ctx, s, rgb(TEAL), w0, w1)

    if detail >= 2:   # gold dust carried by the current, and a few flecks drifting past the mouth
        flecks = FLECKS if detail >= 3 else FLECKS[1::2]
        for t, lateral, size in flecks:
            x, y = river_point(t, lateral, w0, w1)
            fleck(ctx, x * s, y * s, size * s)
        if detail >= 3:
            for x, y, size in DRIFT:
                fleck(ctx, x * s, y * s, size * s)
        sparkle(ctx, (cx - 0.185 * s), (cy - 0.20 * s), 0.05 * s)
    if detail >= 3:
        sparkle(ctx, 0.80 * s, 0.665 * s, 0.032 * s)
        sparkle(ctx, 0.27 * s, 0.215 * s, 0.022 * s, glow=False)


def render_png(path, size):
    surface = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(surface)
    draw(ctx, size, detail_for(size))
    surface.write_to_png(path)


def main(out_dir, media_dir):
    os.makedirs(out_dir, exist_ok=True)
    os.makedirs(media_dir, exist_ok=True)
    # editable vector master
    svg = cairo.SVGSurface(os.path.join(out_dir, "pactolus-icon.svg"), 1024, 1024)
    draw(cairo.Context(svg), 1024, 4)
    svg.finish()
    for size in (1024, 512, 256, 128, 64, 32, 16):
        render_png(os.path.join(out_dir, "pactolus-icon-%d.png" % size), size)
    # in-game addon list icon: 128x128 32-bit TGA with alpha, as Auctionator and Syndicator ship theirs
    img = Image.open(os.path.join(out_dir, "pactolus-icon-128.png")).convert("RGBA")
    img.save(os.path.join(media_dir, "Icon.tga"))
    # review sheet: every size on dark and light, small ones enlarged (nearest) beside the true-size copy
    sheet = Image.new("RGBA", (980, 640), (36, 40, 48, 255))
    sheet.paste(Image.new("RGBA", (980, 320), (236, 238, 242, 255)), (0, 320))
    x = 16
    for size in (256, 128, 64, 32, 16):
        im = Image.open(os.path.join(out_dir, "pactolus-icon-%d.png" % size)).convert("RGBA")
        for top in (16, 336):
            sheet.alpha_composite(im, (x, top))
            if size < 128:
                big = im.resize((128, 128), Image.NEAREST)
                sheet.alpha_composite(big, (x, top + 170))
        x += max(size, 128) + 24
    sheet.convert("RGB").save(os.path.join(out_dir, "review-sheet.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
