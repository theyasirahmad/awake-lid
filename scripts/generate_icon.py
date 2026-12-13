#!/usr/bin/env python3
"""Generate the AwakeLid app icon from code (no design tools needed).

Outputs:
  Resources/AppIcon.iconset/*.png   (all sizes macOS expects)
  Resources/AppIcon.icns            (prebuilt, used by scripts/build-app.sh)
  assets/icon-1024.png              (for the README / store pages)

Requires: pip install cairocffi pillow
On macOS you can also rebuild the .icns with:
  iconutil -c icns Resources/AppIcon.iconset -o Resources/AppIcon.icns
"""
import math
import os
import sys

import cairocffi as cairo
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICONSET = os.path.join(ROOT, "Resources", "AppIcon.iconset")
ICNS = os.path.join(ROOT, "Resources", "AppIcon.icns")
PREVIEW = os.path.join(ROOT, "assets", "icon-1024.png")


def hexrgb(h, a=1.0):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)) + (a,)


def rounded_rect(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def draw(ctx, size):
    """Draw on a 1024-unit canvas scaled to `size`."""
    ctx.scale(size / 1024, size / 1024)
    bx, by, bw, br = 100, 100, 824, 185  # Apple's macOS icon grid body

    # Soft shadow under the tile
    for i, a in enumerate((0.10, 0.07, 0.04)):
        rounded_rect(ctx, bx - i * 4, by + 12 + i * 6, bw + i * 8, bw + i * 4, br + i * 4)
        ctx.set_source_rgba(0, 0, 0, a)
        ctx.fill()

    # Night-sky tile
    rounded_rect(ctx, bx, by, bw, bw, br)
    g = cairo.LinearGradient(0, by, 0, by + bw)
    g.add_color_stop_rgba(0, *hexrgb("#2B3373"))
    g.add_color_stop_rgba(1, *hexrgb("#0C1030"))
    ctx.set_source(g)
    ctx.fill_preserve()
    ctx.save()
    ctx.clip()

    # Stars
    for (sx, sy, r, a) in [(230, 230, 7, .9), (780, 210, 5, .7), (700, 300, 4, .5),
                           (300, 330, 4, .5), (840, 420, 6, .6), (190, 470, 5, .5),
                           (620, 190, 3, .6), (400, 200, 3, .5)]:
        ctx.arc(sx, sy, r, 0, 2 * math.pi)
        ctx.set_source_rgba(1, 1, 1, a)
        ctx.fill()

    ctx.translate(0, 32)  # optical centering of the orb + laptop group
    cx, cy = 512, 440

    # Green glow
    glow = cairo.RadialGradient(cx, cy, 60, cx, cy, 300)
    glow.add_color_stop_rgba(0, *hexrgb("#34D399", 0.55))
    glow.add_color_stop_rgba(1, *hexrgb("#34D399", 0.0))
    ctx.arc(cx, cy, 300, 0, 2 * math.pi)
    ctx.set_source(glow)
    ctx.fill()

    # Signal arcs ("still reachable")
    ctx.set_line_cap(cairo.LINE_CAP_ROUND)
    for rad, a in ((182, .55), (232, .30)):
        ctx.set_line_width(16)
        ctx.set_source_rgba(1, 1, 1, a)
        for start in (math.radians(145), math.radians(-35)):
            ctx.new_sub_path()
            ctx.arc(cx, cy, rad, start, start + math.radians(70))
            ctx.stroke()

    # Orb
    orb = cairo.LinearGradient(0, cy - 125, 0, cy + 125)
    orb.add_color_stop_rgba(0, *hexrgb("#6EE7B7"))
    orb.add_color_stop_rgba(1, *hexrgb("#059669"))
    ctx.arc(cx, cy, 125, 0, 2 * math.pi)
    ctx.set_source(orb)
    ctx.fill()

    # Lightning bolt
    pts = [(532, 345), (455, 455), (505, 455), (488, 540), (572, 420), (520, 420), (548, 345)]
    ctx.move_to(*pts[0])
    for p in pts[1:]:
        ctx.line_to(*p)
    ctx.close_path()
    ctx.set_source_rgba(1, 1, 1, 1)
    ctx.set_line_join(cairo.LINE_JOIN_ROUND)
    ctx.set_line_width(10)
    ctx.fill_preserve()
    ctx.stroke()

    # Closed laptop (front view)
    lid = cairo.LinearGradient(0, 668, 0, 724)
    lid.add_color_stop_rgba(0, *hexrgb("#F3F4F6"))
    lid.add_color_stop_rgba(1, *hexrgb("#A1A7B3"))
    rounded_rect(ctx, 262, 668, 500, 56, 22)
    ctx.set_source(lid)
    ctx.fill()
    rounded_rect(ctx, 226, 718, 572, 26, 11)
    base = cairo.LinearGradient(0, 718, 0, 744)
    base.add_color_stop_rgba(0, *hexrgb("#8B93A1"))
    base.add_color_stop_rgba(1, *hexrgb("#4B5260"))
    ctx.set_source(base)
    ctx.fill()
    rounded_rect(ctx, 462, 718, 100, 10, 5)
    ctx.set_source_rgba(*hexrgb("#3A404C"))
    ctx.fill()
    # Green rim light on the lid
    ctx.set_line_width(5)
    ctx.set_source_rgba(*hexrgb("#6EE7B7", 0.8))
    ctx.move_to(290, 671)
    ctx.line_to(734, 671)
    ctx.stroke()

    ctx.restore()
    # Fine edge highlight
    rounded_rect(ctx, bx + 1.5, by + 1.5, bw - 3, bw - 3, br - 1.5)
    ctx.set_line_width(3)
    ctx.set_source_rgba(1, 1, 1, 0.10)
    ctx.stroke()


def render(size, path):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(surf)
    ctx.set_antialias(cairo.ANTIALIAS_BEST)
    draw(ctx, size)
    surf.write_to_png(path)


def main():
    os.makedirs(ICONSET, exist_ok=True)
    os.makedirs(os.path.dirname(PREVIEW), exist_ok=True)
    for base in (16, 32, 128, 256, 512):
        render(base, os.path.join(ICONSET, f"icon_{base}x{base}.png"))
        render(base * 2, os.path.join(ICONSET, f"icon_{base}x{base}@2x.png"))
    render(1024, PREVIEW)
    big = Image.open(PREVIEW).convert("RGBA")
    big.save(ICNS, format="ICNS")
    print("Wrote", ICONSET, ICNS, PREVIEW)


if __name__ == "__main__":
    sys.exit(main())
