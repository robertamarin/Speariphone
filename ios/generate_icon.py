"""
Generate the Speariphone app icon.

A cinematic deep-ocean backdrop, a single luminous wave crest silhouette,
and a soft brand-teal halo. One shape, readable at 60px.
"""
import math
from PIL import Image, ImageDraw, ImageFilter

SIZE = 1024


def hex_to_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


ABYSS = hex_to_rgb("#02060E")
DEEP = hex_to_rgb("#040B18")
MID = hex_to_rgb("#0A1628")
NAVY = hex_to_rgb("#0F2137")
TEAL = hex_to_rgb("#22D3EE")
AQUA = hex_to_rgb("#06B6D4")
GLOW = hex_to_rgb("#7DD3FC")


def blend(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


def radial_gradient(size, center, inner, outer, inner_color, outer_color):
    """Diagonal radial gradient from center point."""
    img = Image.new("RGB", (size, size), outer_color)
    px = img.load()
    cx, cy = center
    for y in range(size):
        for x in range(size):
            dx = x - cx
            dy = y - cy
            d = math.sqrt(dx * dx + dy * dy)
            t = min(1.0, max(0.0, (d - inner) / max(1, outer - inner)))
            px[x, y] = blend(inner_color, outer_color, t)
    return img


def linear_gradient_v(size, top, bottom):
    img = Image.new("RGB", (size, size))
    px = img.load()
    for y in range(size):
        t = y / (size - 1)
        color = blend(top, bottom, t)
        for x in range(size):
            px[x, y] = color
    return img


def build_background():
    # Vertical base
    base = linear_gradient_v(SIZE, ABYSS, MID)
    # Diagonal radial highlight from top-left
    radial = radial_gradient(
        SIZE, center=(int(SIZE * 0.32), int(SIZE * 0.25)),
        inner=40, outer=int(SIZE * 0.75),
        inner_color=blend(TEAL, DEEP, 0.55),
        outer_color=DEEP,
    )
    # Blend the two
    base = Image.blend(base, radial, 0.6)
    # Soft bottom vignette
    vignette = Image.new("L", (SIZE, SIZE), 0)
    vd = ImageDraw.Draw(vignette)
    for i in range(0, 60):
        alpha = int(120 * (i / 60))
        vd.ellipse(
            [int(SIZE * 0.05) - i, int(SIZE * 0.05) - i,
             int(SIZE * 0.95) + i, int(SIZE * 0.95) + i],
            outline=alpha, width=2)
    return base


def wave_path(phase=0.0, amplitude=120, wavelength=680, y_center=640):
    pts = []
    for x in range(-20, SIZE + 20, 6):
        rel = (x + phase) / wavelength
        y = (y_center
             + math.sin(rel * math.pi * 2) * amplitude
             + math.sin(rel * math.pi * 4.3 + 0.7) * (amplitude * 0.25))
        pts.append((x, y))
    return pts


def draw_wave_fill(img, pts, color, alpha=255):
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    poly = pts + [(SIZE + 20, SIZE + 20), (-20, SIZE + 20)]
    d.polygon(poly, fill=color + (alpha,))
    img.alpha_composite(layer)


def draw_wave_stroke(img, pts, color, width=6, alpha=255, blur=0):
    layer = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.line(pts, fill=color + (alpha,), width=width, joint="curve")
    if blur > 0:
        layer = layer.filter(ImageFilter.GaussianBlur(blur))
    img.alpha_composite(layer)


def draw_halo(img):
    """Soft teal halo behind the wave crest."""
    halo = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(halo)
    cx, cy = SIZE // 2, int(SIZE * 0.62)
    r = int(SIZE * 0.36)
    for i in range(24):
        a = int(18 * (1 - i / 24))
        d.ellipse([cx - r - i * 3, cy - r - i * 3,
                   cx + r + i * 3, cy + r + i * 3],
                  outline=TEAL + (a,), width=2)
    halo = halo.filter(ImageFilter.GaussianBlur(28))
    img.alpha_composite(halo)


def draw_sun_glow(img):
    """Subtle golden-teal highlight top-left."""
    glow = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    d = ImageDraw.Draw(glow)
    d.ellipse([-140, -180, 520, 420], fill=TEAL + (50,))
    glow = glow.filter(ImageFilter.GaussianBlur(80))
    img.alpha_composite(glow)


def main():
    # Background
    bg = build_background().convert("RGBA")

    # Radial brand halo
    draw_halo(bg)
    draw_sun_glow(bg)

    # Three layered waves tinted teal for depth
    waves = [
        dict(phase=0, amp=110, wl=720, y=int(SIZE * 0.68),
             color=blend(TEAL, DEEP, 0.55), alpha=210),
        dict(phase=180, amp=95, wl=640, y=int(SIZE * 0.74),
             color=blend(TEAL, DEEP, 0.35), alpha=200),
        dict(phase=360, amp=80, wl=560, y=int(SIZE * 0.80),
             color=blend(TEAL, DEEP, 0.15), alpha=200),
    ]
    for w in waves:
        pts = wave_path(phase=w["phase"], amplitude=w["amp"],
                        wavelength=w["wl"], y_center=w["y"])
        draw_wave_fill(bg, pts, w["color"], alpha=w["alpha"])

    # The hero crest: bright teal stroke that pops.
    hero_pts = wave_path(phase=0, amplitude=118, wavelength=720,
                         y_center=int(SIZE * 0.62))
    # Soft glow behind the hero line
    draw_wave_stroke(bg, hero_pts, GLOW, width=18, alpha=220, blur=14)
    # Bright crest
    draw_wave_stroke(bg, hero_pts, (255, 255, 255), width=8, alpha=255)
    # Inner teal stroke for color
    draw_wave_stroke(bg, hero_pts, TEAL, width=3, alpha=255)

    # A single diving spear: thin diagonal line piercing the crest
    spear = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    sd = ImageDraw.Draw(spear)
    x1, y1 = int(SIZE * 0.24), int(SIZE * 0.22)
    x2, y2 = int(SIZE * 0.78), int(SIZE * 0.78)
    # Shaft shadow
    sd.line([(x1 + 4, y1 + 4), (x2 + 4, y2 + 4)],
            fill=(0, 0, 0, 140), width=10)
    # Main shaft
    sd.line([(x1, y1), (x2, y2)], fill=(255, 255, 255, 240), width=8)
    # Brand accent stripe down shaft
    sd.line([(x1, y1), (x2, y2)], fill=TEAL + (220,), width=2)
    # Tip triangle
    tip = [
        (x2 - 42, y2 + 6),
        (x2 + 34, y2 - 34),
        (x2 + 2, y2 + 20),
    ]
    sd.polygon(tip, fill=(255, 255, 255, 255))
    # Fletching at the tail
    tail_cx, tail_cy = x1, y1
    sd.polygon([
        (tail_cx - 40, tail_cy - 12),
        (tail_cx - 12, tail_cy - 40),
        (tail_cx + 4, tail_cy + 4),
        (tail_cx - 24, tail_cy + 4),
    ], fill=TEAL + (240,))
    bg.alpha_composite(spear)

    # Final subtle vignette
    vign = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    vd = ImageDraw.Draw(vign)
    for i in range(0, 42):
        a = int(2 + i * 1.8)
        vd.rectangle([i, i, SIZE - i, SIZE - i],
                     outline=(0, 0, 0, a), width=2)
    vign = vign.filter(ImageFilter.GaussianBlur(16))
    bg.alpha_composite(vign)

    out_path = "Speariphone/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png"
    bg.convert("RGB").save(out_path, "PNG", optimize=True)
    print(f"Wrote {out_path} ({SIZE}x{SIZE})")


if __name__ == "__main__":
    main()
