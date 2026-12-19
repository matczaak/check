#!/usr/bin/env python3
"""
Generates Walnut Parlor UI material textures, procedural tournament boards,
custom Walnut & Brass Knight app icons, iOS 6 launch images, crisp UI icons,
and Classic Wood synthesized sound effects.
"""

import math
import os
import random
import struct
import subprocess
import sys
import wave

import cairo
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
RES = os.path.join(ROOT, "Resources")


def ensure_dir(path):
    os.makedirs(path, exist_ok=True)


def gen_textures():
    chrome_dir = os.path.join(RES, "Chrome")
    ensure_dir(chrome_dir)
    rng = random.Random(2012)

    # 1. Crisp high-frequency dark walnut woodgrain (512x512 seamless @2x, 256x256 @1x)
    w, h = 512, 512
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        ny = (y / h) * 2.0 * math.pi
        row_var = math.sin(ny * 22.0) * 0.14 + math.sin(ny * 53.0) * 0.08 + math.cos(ny * 97.0) * 0.05
        for x in range(w):
            nx = (x / w) * 2.0 * math.pi
            # Tight crisp wood fibers + fine dark pores + 2.5% micro-noise (no blurry waves)
            fiber = math.sin(ny * 18.0 + 0.28 * math.sin(nx * 2.0) + 0.12 * math.cos(nx * 4.0)) * 0.35 + 0.5
            micro_fiber = math.sin(ny * 64.0 + nx * 1.0) * 0.10
            pore = -0.14 if (math.sin(nx * 31.0 + ny * 7.0) > 0.88 and rng.random() > 0.45) else 0.0
            noise = (rng.random() - 0.5) * 0.055
            t = max(0.0, min(1.0, fiber * 0.62 + row_var + micro_fiber + pore + noise))
            r = int(0x13 + t * (0x29 - 0x13))
            g = int(0x0B + t * (0x1A - 0x0B))
            b = int(0x07 + t * (0x11 - 0x07))
            px[x, y] = (r, g, b)
    img.save(os.path.join(chrome_dir, "walnut_grain@2x.png"), optimize=True)
    img.resize((256, 256), Image.LANCZOS).save(
        os.path.join(chrome_dir, "walnut_grain.png"), optimize=True
    )

    # 2. Espresso leather (512x512 seamless @2x, 256x256 @1x)
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        ny = (y / h) * 2.0 * math.pi
        for x in range(w):
            nx = (x / w) * 2.0 * math.pi
            pebble = math.sin(nx * 24.0 + 0.4 * math.sin(ny * 12.0)) * math.sin(ny * 24.0 + 0.4 * math.cos(nx * 12.0)) * 0.14
            noise = (rng.random() - 0.5) * 0.08
            t = max(0.0, min(1.0, 0.5 + pebble + noise))
            r = int(0x27 + t * (0x37 - 0x27))
            g = int(0x1A + t * (0x26 - 0x1A))
            b = int(0x12 + t * (0x1D - 0x12))
            px[x, y] = (r, g, b)
    img.save(os.path.join(chrome_dir, "leather_grain@2x.png"), optimize=True)
    img.resize((256, 256), Image.LANCZOS).save(
        os.path.join(chrome_dir, "leather_grain.png"), optimize=True
    )

    # 3. Warm cream linen paper (512x512 seamless @2x, 256x256 @1x)
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        for x in range(w):
            weave = (-5 if (x % 4 == 0) else 0) + (-4 if (y % 4 == 0) else 0)
            noise = int((rng.random() - 0.5) * 5)
            r = max(0, min(255, 0xF5 + weave + noise))
            g = max(0, min(255, 0xED + weave + noise))
            b = max(0, min(255, 0xE1 + weave + noise))
            px[x, y] = (r, g, b)
    img.save(os.path.join(chrome_dir, "linen_paper@2x.png"), optimize=True)
    img.resize((256, 256), Image.LANCZOS).save(
        os.path.join(chrome_dir, "linen_paper.png"), optimize=True
    )

    # 4. Brushed metal (512x512 seamless @2x, 256x256 @1x)
    img = Image.new("RGB", (w, h))
    px = img.load()
    for y in range(h):
        row_shift = (rng.random() - 0.5) * 9
        for x in range(w):
            streak = math.sin((x / w) * 2.0 * math.pi * 4.0 + y * 0.25) * 2.5
            v = max(0, min(255, int(0x21 + row_shift + streak)))
            px[x, y] = (v, v + 2, v + 5)
    img.save(os.path.join(chrome_dir, "brushed_metal@2x.png"), optimize=True)
    img.resize((256, 256), Image.LANCZOS).save(
        os.path.join(chrome_dir, "brushed_metal.png"), optimize=True
    )

    # 5. Authentic iOS 6 glossy/beveled UINavigationBar & UITabBar backgrounds
    bar_skins = [
        ("walnut", (0x3D, 0x29, 0x1D), (0x29, 0x1B, 0x12), (0x20, 0x14, 0x0D), (0x14, 0x0C, 0x07)),
        ("obsidian", (0x32, 0x37, 0x3F), (0x22, 0x26, 0x2C), (0x1B, 0x1E, 0x23), (0x11, 0x13, 0x17)),
        ("ivory", (0xEC, 0xE3, 0xD2), (0xDF, 0xD3, 0xBC), (0xD5, 0xC7, 0xAE), (0xB9, 0xA8, 0x8D)),
        ("matte", (0x2C, 0x2A, 0x26), (0x22, 0x20, 0x1D), (0x1D, 0x1B, 0x18), (0x13, 0x12, 0x10)),
        ("lichess_light", (0xF7, 0xF6, 0xF5), (0xED, 0xEB, 0xE9), (0xE3, 0xE0, 0xDC), (0xC9, 0xC4, 0xBE)),
        ("lichess_midnight", (0x26, 0x2E, 0x3A), (0x1B, 0x22, 0x2C), (0x16, 0x1C, 0x24), (0x0E, 0x13, 0x19)),
    ]
    for sname, c_top, c_mid1, c_mid2, c_bot in bar_skins:
        # NavBar: 64x88 @2x (44pt high), 32x44 @1x
        nw, nh = 64, 88
        nav = Image.new("RGB", (nw, nh))
        npx = nav.load()
        for y in range(nh):
            t = y / float(nh - 1)
            if y < 2:
                # 1pt top specular highlight
                col = (min(255, c_top[0] + 24), min(255, c_top[1] + 20), min(255, c_top[2] + 16))
            elif y >= nh - 2:
                # 1pt bottom dark bevel
                col = (max(0, c_bot[0] - 10), max(0, c_bot[1] - 10), max(0, c_bot[2] - 10))
            elif t < 0.5:
                u = t / 0.5
                col = tuple(int(c_top[i] + u * (c_mid1[i] - c_top[i])) for i in range(3))
            else:
                u = (t - 0.5) / 0.5
                col = tuple(int(c_mid2[i] + u * (c_bot[i] - c_mid2[i])) for i in range(3))
            for x in range(nw):
                npx[x, y] = col
        nav.save(os.path.join(chrome_dir, f"navbar_{sname}@2x.png"), optimize=True)
        nav.resize((32, 44), Image.LANCZOS).save(os.path.join(chrome_dir, f"navbar_{sname}.png"), optimize=True)

        # TabBar: 64x98 @2x (49pt high), 32x49 @1x
        tw, th = 64, 98
        tab = Image.new("RGB", (tw, th))
        tpx = tab.load()
        for y in range(th):
            t = y / float(th - 1)
            if y < 2:
                col = (max(0, c_bot[0] - 12), max(0, c_bot[1] - 12), max(0, c_bot[2] - 12))
            elif y < 4:
                col = (min(255, c_top[0] + 18), min(255, c_top[1] + 14), min(255, c_top[2] + 10))
            else:
                col = tuple(int(c_mid1[i] + t * (c_bot[i] - c_mid1[i])) for i in range(3))
            for x in range(tw):
                tpx[x, y] = col
        tab.save(os.path.join(chrome_dir, f"tabbar_{sname}@2x.png"), optimize=True)
        tab.resize((32, 49), Image.LANCZOS).save(os.path.join(chrome_dir, f"tabbar_{sname}.png"), optimize=True)


def gen_procedural_boards():
    boards_dir = os.path.join(RES, "Boards")
    ensure_dir(boards_dir)

    specs = [
        ("green", (0xEE, 0xEE, 0xD2), (0x76, 0x96, 0x56), False),
        ("blue", (0xDE, 0xE3, 0xE6), (0x8C, 0xA2, 0xAD), False),
        ("newspaper", (0xFF, 0xFF, 0xFF), (0xD2, 0xD2, 0xD2), True),
    ]
    size = 1024
    sq = size // 8
    for name, light, dark, hatched in specs:
        img = Image.new("RGB", (size, size), light)
        draw = ImageDraw.Draw(img)
        for rank in range(8):
            for file_idx in range(8):
                if (rank + file_idx) % 2 == 1:
                    x0, y0 = file_idx * sq, rank * sq
                    draw.rectangle([x0, y0, x0 + sq - 1, y0 + sq - 1], fill=dark)
                    if hatched:
                        for d in range(-sq, sq * 2, 10):
                            draw.line(
                                [(x0 + max(0, d), y0 + max(0, -d)),
                                 (x0 + min(sq - 1, d + sq), y0 + min(sq - 1, sq - d))],
                                fill=(0x88, 0x88, 0x88),
                                width=2,
                            )
        img.save(os.path.join(boards_dir, f"{name}@2x.jpg"), quality=92)
        img.resize((512, 512), Image.LANCZOS).save(
            os.path.join(boards_dir, f"{name}.jpg"), quality=90
        )


def draw_knight_path(ctx, cx, cy, scale):
    ctx.save()
    ctx.translate(cx, cy)
    ctx.scale(scale, scale)
    # Classic Staunton Knight silhouette centered around (0,0) in [-1, 1] box
    ctx.move_to(-0.46, 0.62)
    ctx.line_to(0.46, 0.62)
    ctx.line_to(0.42, 0.44)
    ctx.curve_to(0.36, 0.10, 0.40, -0.35, 0.16, -0.60)
    ctx.line_to(0.08, -0.74)
    ctx.line_to(-0.02, -0.58)
    ctx.line_to(-0.14, -0.70)
    ctx.line_to(-0.16, -0.52)
    ctx.curve_to(-0.34, -0.44, -0.50, -0.22, -0.52, -0.06)
    ctx.curve_to(-0.46, 0.04, -0.32, 0.04, -0.18, -0.04)
    ctx.curve_to(-0.06, -0.08, 0.02, -0.02, -0.04, 0.08)
    ctx.curve_to(-0.16, 0.22, -0.36, 0.30, -0.42, 0.44)
    ctx.close_path()
    ctx.restore()


def rounded_rect_path(ctx, x, y, w, h, r):
    ctx.new_sub_path()
    ctx.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    ctx.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    ctx.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    ctx.arc(x + r, y + r, r, math.pi, 3 * math.pi / 2)
    ctx.close_path()


def render_app_icon(size, out_path):
    surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, size, size)
    ctx = cairo.Context(surf)

    # Pre-cut iOS 6 rounded corners (10/57 ratio) for .deb / UIPrerenderedIcon
    r = size * (10.0 / 57.0)
    rounded_rect_path(ctx, 0, 0, size, size, r)
    ctx.clip()

    # Walnut gradient background
    pat = cairo.LinearGradient(0, 0, 0, size)
    pat.add_color_stop_rgb(0.0, 0x3A / 255.0, 0x24 / 255.0, 0x16 / 255.0)
    pat.add_color_stop_rgb(0.5, 0x23 / 255.0, 0x17 / 255.0, 0x10 / 255.0)
    pat.add_color_stop_rgb(1.0, 0x14 / 255.0, 0x0C / 255.0, 0x07 / 255.0)
    ctx.set_source(pat)
    ctx.rectangle(0, 0, size, size)
    ctx.fill()

    # Subtle woodgrain lines
    ctx.set_source_rgba(0.0, 0.0, 0.0, 0.18)
    ctx.set_line_width(max(1.0, size / 64.0))
    for i in range(1, 14):
        y = (i / 14.0) * size
        ctx.move_to(0, y)
        ctx.curve_to(size * 0.3, y - size * 0.02, size * 0.7, y + size * 0.02, size, y)
        ctx.stroke()

    # Subtle 2x2 board inlay in cente
    pad = size * 0.14
    board_sz = size - 2 * pad
    sq = board_sz / 2.0
    ctx.set_source_rgba(0xC8 / 255.0, 0x9B / 255.0, 0x54 / 255.0, 0.08)
    ctx.rectangle(pad, pad, sq, sq)
    ctx.rectangle(pad + sq, pad + sq, sq, sq)
    ctx.fill()

    # Brass outer ring
    cx, cy = size / 2.0, size / 2.0
    ring_r = size * 0.38
    ring_grad = cairo.LinearGradient(0, cy - ring_r, 0, cy + ring_r)
    ring_grad.add_color_stop_rgb(0.0, 0xE6 / 255.0, 0xBE / 255.0, 0x7A / 255.0)
    ring_grad.add_color_stop_rgb(1.0, 0x8A / 255.0, 0x62 / 255.0, 0x26 / 255.0)
    ctx.set_source(ring_grad)
    ctx.set_line_width(max(2.0, size * 0.035))
    ctx.arc(cx, cy, ring_r, 0, 2 * math.pi)
    ctx.stroke()

    # Knight shadow
    ctx.save()
    draw_knight_path(ctx, cx, cy + size * 0.03, size * 0.30)
    ctx.set_source_rgba(0, 0, 0, 0.55)
    ctx.fill()
    ctx.restore()

    # Knight brass fill
    draw_knight_path(ctx, cx, cy, size * 0.30)
    k_grad = cairo.LinearGradient(0, cy - size * 0.25, 0, cy + size * 0.25)
    k_grad.add_color_stop_rgb(0.0, 0xF5 / 255.0, 0xD8 / 255.0, 0x9E / 255.0)
    k_grad.add_color_stop_rgb(0.55, 0xC8 / 255.0, 0x9B / 255.0, 0x54 / 255.0)
    k_grad.add_color_stop_rgb(1.0, 0x8E / 255.0, 0x65 / 255.0, 0x28 / 255.0)
    ctx.set_source(k_grad)
    ctx.fill_preserve()
    ctx.set_source_rgba(1.0, 0.96, 0.86, 0.35)
    ctx.set_line_width(max(1.0, size * 0.012))
    ctx.stroke()

    # Top bevel specular line
    ctx.set_source_rgba(1.0, 0.95, 0.85, 0.16)
    ctx.set_line_width(max(1.0, size * 0.015))
    ctx.move_to(0, size * 0.01)
    ctx.line_to(size, size * 0.01)
    ctx.stroke()

    surf.write_to_png(out_path)


def gen_icons():
    icon_sizes = [
        ("Icon.png", 57),
        ("Icon@2x.png", 114),
        ("Icon-72.png", 72),
        ("Icon-72@2x.png", 144),
        ("Icon-60@2x.png", 120),
        ("Icon-76.png", 76),
        ("Icon-76@2x.png", 152),
    ]
    for fname, sz in icon_sizes:
        render_app_icon(sz, os.path.join(RES, fname))


def gen_launch_images():
    launch_specs = [
        ("Default.png", 320, 480),
        ("Default@2x.png", 640, 960),
        ("Default-568h@2x.png", 640, 1136),
        ("Default-Portrait~ipad.png", 768, 1024),
        ("Default-Portrait@2x~ipad.png", 1536, 2048),
        ("Default-Landscape~ipad.png", 1024, 768),
        ("Default-Landscape@2x~ipad.png", 2048, 1536),
    ]
    for fname, w, h in launch_specs:
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, w, h)
        ctx = cairo.Context(surf)
        pat = cairo.RadialGradient(w / 2.0, h * 0.45, min(w, h) * 0.05, w / 2.0, h * 0.45, max(w, h) * 0.75)
        pat.add_color_stop_rgb(0.0, 0x2E / 255.0, 0x1E / 255.0, 0x15 / 255.0)
        pat.add_color_stop_rgb(1.0, 0x14 / 255.0, 0x0C / 255.0, 0x07 / 255.0)
        ctx.set_source(pat)
        ctx.rectangle(0, 0, w, h)
        ctx.fill()

        scale = min(w, h) * 0.14
        cx, cy = w / 2.0, h * 0.44
        # Brass ring
        ctx.set_source_rgba(0xC8 / 255.0, 0x9B / 255.0, 0x54 / 255.0, 0.55)
        ctx.set_line_width(max(2.0, min(w, h) * 0.006))
        ctx.arc(cx, cy, scale * 1.15, 0, 2 * math.pi)
        ctx.stroke()

        # Knight crest
        draw_knight_path(ctx, cx, cy, scale * 0.85)
        ctx.set_source_rgb(0xC8 / 255.0, 0x9B / 255.0, 0x54 / 255.0)
        ctx.fill()

        # Wordmark "Check"
        ctx.select_font_face("serif", cairo.FONT_SLANT_NORMAL, cairo.FONT_WEIGHT_BOLD)
        font_sz = max(22.0, min(w, h) * 0.065)
        ctx.set_font_size(font_sz)
        ext = ctx.text_extents("Check")
        tx = cx - (ext.width / 2.0 + ext.x_bearing)
        ty = cy + scale * 1.75
        ctx.set_source_rgba(0, 0, 0, 0.65)
        ctx.move_to(tx, ty + 2)
        ctx.show_text("Check")
        ctx.set_source_rgb(0xF4 / 255.0, 0xEC / 255.0, 0xE0 / 255.0)
        ctx.move_to(tx, ty)
        ctx.show_text("Check")

        surf.write_to_png(os.path.join(RES, fname))


def gen_ui_icons():
    icons_dir = os.path.join(RES, "Icons")
    ensure_dir(icons_dir)

    tab_names = {"play", "puzzles", "watch", "analyze", "club"}
    names = [
        "play", "puzzles", "watch", "analyze", "club",
        "atelier", "flip", "zen", "chat", "draw",
        "resign", "takeback", "arrows",
    ]

    for name in names:
        is_tab = name in tab_names
        sz = 60 if is_tab else 48
        s = sz / 48.0
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, sz, sz)
        ctx = cairo.Context(surf)
        ctx.scale(s, s)

        # Classic iOS 6 etched/shaded vertical gradient (white top -> light silver bottom)
        # UITabBar uses alpha mask; custom buttons see crisp shaded ivory-white relief!
        grad = cairo.LinearGradient(0, 6, 0, 42)
        grad.add_color_stop_rgba(0.0, 1.0, 1.0, 1.0, 1.0)
        grad.add_color_stop_rgba(1.0, 0.84, 0.82, 0.78, 1.0)
        ctx.set_source(grad)
        ctx.set_line_width(3.4)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)

        if name == "play":
            # Solid classic Staunton Knight silhouette (iOS 6 tab template)
            draw_knight_path(ctx, 24, 24, 20)
            ctx.fill()
        elif name == "puzzles":
            # Solid 2x2 chess-tactic blocks with rounded corners + tactical star/dot
            for rx, ry in [(9, 9), (26, 9), (9, 26)]:
                ctx.rectangle(rx, ry, 13, 13)
                ctx.fill()
            ctx.arc(32.5, 32.5, 6.5, 0, 2 * math.pi)
            ctx.fill()
        elif name == "watch":
            # Chunky solid iOS 6 TV/Monitor silhouette with knocked-out play triangle
            ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
            rounded_rect_path(ctx, 6, 10, 36, 25, 4)
            ctx.move_to(20, 16.5)
            ctx.line_to(30.5, 22.5)
            ctx.line_to(20, 28.5)
            ctx.close_path()
            ctx.fill()
            rounded_rect_path(ctx, 15, 37, 18, 4, 2)
            ctx.fill()
        elif name == "analyze":
            # Chunky solid bar chart silhouette
            rounded_rect_path(ctx, 7, 24, 7.5, 16, 1.5)
            rounded_rect_path(ctx, 16.5, 16, 7.5, 24, 1.5)
            rounded_rect_path(ctx, 26, 20, 7.5, 20, 1.5)
            rounded_rect_path(ctx, 35.5, 8, 7.5, 32, 1.5)
            ctx.fill()
        elif name == "club":
            # Classic iOS 6 Contacts/Club silhouette (head + shoulders)
            ctx.arc(24, 15, 7.5, 0, 2 * math.pi)
            ctx.fill()
            ctx.move_to(9, 40)
            ctx.curve_to(9, 27, 39, 27, 39, 40)
            ctx.close_path()
            ctx.fill()
        elif name == "atelier":
            # Crisp iOS 6 toothed gear with hollow center (EVEN_ODD)
            ctx.set_fill_rule(cairo.FILL_RULE_EVEN_ODD)
            cx, cy = 24.0, 24.0
            teeth = 8
            r_outer = 18.0
            r_root = 13.2
            r_inner = 6.2
            for i in range(teeth):
                a0 = (i * 2.0 * math.pi / teeth) - 0.16
                a1 = a0 + 0.10
                a2 = a0 + 0.30
                a3 = a0 + 0.40
                a_next = ((i + 1) * 2.0 * math.pi / teeth) - 0.16
                if i == 0:
                    ctx.move_to(cx + r_root * math.cos(a0), cy + r_root * math.sin(a0))
                else:
                    ctx.line_to(cx + r_root * math.cos(a0), cy + r_root * math.sin(a0))
                ctx.line_to(cx + r_outer * math.cos(a1), cy + r_outer * math.sin(a1))
                ctx.line_to(cx + r_outer * math.cos(a2), cy + r_outer * math.sin(a2))
                ctx.line_to(cx + r_root * math.cos(a3), cy + r_root * math.sin(a3))
                ctx.arc(cx, cy, r_root, a3, a_next)
            ctx.close_path()
            ctx.new_sub_path()
            ctx.arc(cx, cy, r_inner, 0, 2 * math.pi)
            ctx.close_path()
            ctx.fill()
        elif name == "flip":
            ctx.move_to(14, 11)
            ctx.line_to(14, 35)
            ctx.move_to(8.5, 17)
            ctx.line_to(14, 11)
            ctx.line_to(19.5, 17)
            ctx.move_to(34, 37)
            ctx.line_to(34, 13)
            ctx.move_to(28.5, 31)
            ctx.line_to(34, 37)
            ctx.line_to(39.5, 31)
            ctx.stroke()
        elif name == "zen":
            ctx.arc(24, 24, 14.5, 0, 2 * math.pi)
            ctx.stroke()
            ctx.arc(24, 24, 5.0, 0, 2 * math.pi)
            ctx.fill()
        elif name == "chat":
            ctx.move_to(9, 11)
            ctx.line_to(39, 11)
            ctx.line_to(39, 31)
            ctx.line_to(23, 31)
            ctx.line_to(13, 39)
            ctx.line_to(15, 31)
            ctx.line_to(9, 31)
            ctx.close_path()
            ctx.fill()
        elif name == "draw":
            ctx.set_line_width(4.2)
            ctx.move_to(11, 19)
            ctx.line_to(37, 19)
            ctx.move_to(11, 29)
            ctx.line_to(37, 29)
            ctx.stroke()
        elif name == "resign":
            ctx.move_to(13, 39)
            ctx.line_to(13, 9)
            ctx.stroke()
            ctx.move_to(14, 10)
            ctx.line_to(37, 15.5)
            ctx.line_to(14, 24)
            ctx.close_path()
            ctx.fill()
        elif name == "takeback":
            ctx.arc(25, 25, 11.5, -math.pi * 0.72, math.pi * 0.65)
            ctx.stroke()
            ctx.move_to(15, 14)
            ctx.line_to(10, 23)
            ctx.line_to(20, 24)
            ctx.close_path()
            ctx.fill()
        elif name == "arrows":
            ctx.move_to(11, 37)
            ctx.line_to(35, 13)
            ctx.stroke()
            ctx.move_to(24, 11)
            ctx.line_to(37, 11)
            ctx.line_to(37, 24)
            ctx.close_path()
            ctx.fill()

        out2x = os.path.join(icons_dir, f"{name}@2x.png")
        out1x = os.path.join(icons_dir, f"{name}.png")
        surf.write_to_png(out2x)
        half = sz // 2
        Image.open(out2x).resize((half, half), Image.LANCZOS).save(out1x, optimize=True)

    # Mini King silhouettes for Color Selector Segments (36x36 @2x, 18x18 @1x)
    for kname in ["king_random", "king_white", "king_black"]:
        sz = 36
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, sz, sz)
        ctx = cairo.Context(surf)
        # Crown + cross + base silhouette
        def king_path(c):
            c.move_to(18, 4)
            c.line_to(18, 10)
            c.move_to(14.5, 7)
            c.line_to(21.5, 7)
            c.move_to(10, 29)
            c.line_to(26, 29)
            c.line_to(28, 16)
            c.curve_to(24, 13, 21, 14, 18, 16)
            c.curve_to(15, 14, 12, 13, 8, 16)
            c.close_path()
            c.rectangle(9, 30, 18, 3)

        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        if kname == "king_white":
            ctx.set_source_rgb(0.96, 0.93, 0.88)
            king_path(ctx)
            ctx.fill()
            ctx.set_line_width(2.2)
            ctx.move_to(18, 4); ctx.line_to(18, 11)
            ctx.move_to(14.5, 7.5); ctx.line_to(21.5, 7.5)
            ctx.stroke()
        elif kname == "king_black":
            ctx.set_source_rgb(0.10, 0.08, 0.06)
            king_path(ctx)
            ctx.fill_preserve()
            ctx.set_source_rgb(0.85, 0.72, 0.45)
            ctx.set_line_width(1.2)
            ctx.stroke()
            ctx.set_source_rgb(0.10, 0.08, 0.06)
            ctx.set_line_width(2.4)
            ctx.move_to(18, 4); ctx.line_to(18, 11)
            ctx.move_to(14.5, 7.5); ctx.line_to(21.5, 7.5)
            ctx.stroke()
        else:
            # Half ivory / half ebony
            ctx.save()
            ctx.rectangle(0, 0, 18, 36)
            ctx.clip()
            ctx.set_source_rgb(0.96, 0.93, 0.88)
            king_path(ctx)
            ctx.fill()
            ctx.restore()
            ctx.save()
            ctx.rectangle(18, 0, 18, 36)
            ctx.clip()
            ctx.set_source_rgb(0.12, 0.09, 0.07)
            king_path(ctx)
            ctx.fill()
            ctx.restore()
            ctx.set_source_rgb(0.90, 0.82, 0.65)
            ctx.set_line_width(2.0)
            ctx.move_to(18, 4); ctx.line_to(18, 11)
            ctx.move_to(14.5, 7.5); ctx.line_to(21.5, 7.5)
            ctx.stroke()
        out2x = os.path.join(icons_dir, f"{kname}@2x.png")
        out1x = os.path.join(icons_dir, f"{kname}.png")
        surf.write_to_png(out2x)
        Image.open(out2x).resize((18, 18), Image.LANCZOS).save(out1x, optimize=True)

    # Mini Time Control Icons (28x28 @2x, 14x14 @1x)
    for tc in ["tc_rapid", "tc_classical", "tc_corr"]:
        sz = 28
        surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, sz, sz)
        ctx = cairo.Context(surf)
        ctx.set_source_rgba(0.95, 0.91, 0.84, 0.72)
        ctx.set_line_width(2.2)
        ctx.set_line_cap(cairo.LINE_CAP_ROUND)
        ctx.set_line_join(cairo.LINE_JOIN_ROUND)
        if tc == "tc_rapid":
            # Stopwatch
            ctx.arc(14, 15.5, 8.5, 0, 2 * math.pi)
            ctx.stroke()
            ctx.move_to(14, 15.5); ctx.line_to(14, 10.5)
            ctx.move_to(14, 15.5); ctx.line_to(18, 15.5)
            ctx.move_to(11.5, 4.5); ctx.line_to(16.5, 4.5)
            ctx.stroke()
        elif tc == "tc_classical":
            # Classic hourglass / clock
            ctx.move_to(7, 5); ctx.line_to(21, 5)
            ctx.line_to(14, 14); ctx.line_to(21, 23)
            ctx.line_to(7, 23); ctx.line_to(14, 14)
            ctx.close_path()
            ctx.stroke()
        else:
            # Envelope (correspondence)
            ctx.rectangle(4, 7, 20, 14)
            ctx.stroke()
            ctx.move_to(4, 7); ctx.line_to(14, 15.5); ctx.line_to(24, 7)
            ctx.stroke()
        out2x = os.path.join(icons_dir, f"{tc}@2x.png")
        out1x = os.path.join(icons_dir, f"{tc}.png")
        surf.write_to_png(out2x)
        Image.open(out2x).resize((14, 14), Image.LANCZOS).save(out1x, optimize=True)


def write_wav(path, samples, sr=44100):
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        frames = bytearray()
        for s in samples:
            val = max(-32767, min(32767, int(s * 32767.0)))
            frames += struct.pack("<h", val)
        wf.writeframes(bytes(frames))


def synth_classic_wood():
    sounds_dir = os.path.join(RES, "Sounds", "classic_wood")
    ensure_dir(sounds_dir)
    sr = 44100
    rng = random.Random(42)

    def wood_tap(dur=0.08, f0=320.0, f1=160.0, amp=0.75):
        n = int(sr * dur)
        out = []
        for i in range(n):
            t = i / sr
            env = math.exp(-t * 58.0)
            click = math.exp(-t * 280.0) * (rng.random() * 2 - 1) * 0.45
            tone = (
                math.sin(2 * math.pi * f0 * t) * 0.6
                + math.sin(2 * math.pi * f1 * t) * 0.4
            )
            out.append((tone * env + click) * amp)
        return out

    specs = {
        "move": wood_tap(0.08, 340.0, 175.0, 0.72),
        "capture": wood_tap(0.11, 240.0, 110.0, 0.90),
        "castle": wood_tap(0.07, 340.0, 175.0, 0.65) + [0.0] * int(sr * 0.05) + wood_tap(0.08, 310.0, 155.0, 0.72),
        "check": [
            (math.sin(2 * math.pi * 880 * (i / sr)) * 0.5 + math.sin(2 * math.pi * 1320 * (i / sr)) * 0.3)
            * math.exp(-(i / sr) * 16.0)
            for i in range(int(sr * 0.22))
        ],
        "lowtime": wood_tap(0.05, 680.0, 440.0, 0.55),
        "gameover": [
            (math.sin(2 * math.pi * 440 * (i / sr)) + math.sin(2 * math.pi * 554.37 * (i / sr)) + math.sin(2 * math.pi * 659.25 * (i / sr)))
            * 0.25
            * math.exp(-(i / sr) * 5.5)
            for i in range(int(sr * 0.55))
        ],
    }

    for name, samples in specs.items():
        wav_path = os.path.join(sounds_dir, f"{name}.wav")
        caf_path = os.path.join(sounds_dir, f"{name}.caf")
        write_wav(wav_path, samples, sr)
        subprocess.run(
            ["ffmpeg.exe", "-y", "-v", "error", "-i", wav_path, "-c:a", "pcm_s16be", caf_path],
            check=True,
        )
        os.remove(wav_path)


if __name__ == "__main__":
    print("Generating Walnut Parlor chrome textures...")
    gen_textures()
    print("Generating procedural tournament boards...")
    gen_procedural_boards()
    print("Generating Walnut & Brass Knight app icons...")
    gen_icons()
    print("Generating iOS 6 launch images...")
    gen_launch_images()
    print("Generating UI icons...")
    gen_ui_icons()
    print("Synthesizing Classic Wood CAF sound effects...")
    synth_classic_wood()
    print("Done generating chrome assets.")
