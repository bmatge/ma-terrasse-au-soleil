#!/usr/bin/env python3
"""Dessine l'icône iOS (1024 px, plein cadre, sans transparence) d'après le logo du site.

Outil ponctuel, hors CI : demande Pillow (`pip install pillow`).
    python3 scripts/gen_ios_icon.py
"""
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "ios/Ausoleil/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
SIZE, K = 1024, 4  # dessin à 4096 px puis réduction : bords nets
SUN, SUN_DARK = (240, 177, 59), (219, 158, 46)
SHADE, SHADE_DARK = (194, 194, 194), (166, 166, 166)
POLE_INSET = 64  # la barre blanche s'arrête avant le bord : aucun blanc ne touche le masque d'iOS
WHITE, SUN_DISC = (250, 250, 248), (255, 244, 179)
MIRROR = lambda p: (SIZE - p[0], p[1])

# Mobilier : segments (début, fin, épaisseur), en coordonnées 1024.
CHAIR = [((262, 520), (298, 662), 20), ((298, 662), (420, 662), 20),
         ((300, 668), (408, 792), 20), ((388, 668), (290, 792), 20)]
TABLE = [((386, 606), (638, 606), 24), ((466, 790), (558, 790), 20)]
SEGMENTS = CHAIR + [(MIRROR(a), MIRROR(b), w) for a, b, w in CHAIR] + TABLE
POLE = (497, 527)  # pied de table : la barre blanche qui sépare soleil et ombre


def s(v):
    return tuple(round(x * K) for x in v)


def stroke(draw, a, b, width, fill):
    draw.line([s(a), s(b)], fill=fill, width=width * K)
    r = width * K / 2
    for x, y in (s(a), s(b)):
        draw.ellipse([x - r, y - r, x + r, y + r], fill=fill)


def edge_shading(full):
    """Assombrit les teintes vers le bord, en suivant l'arrondi d'iOS, et un peu vers le bas.

    Le reflet de verre qu'iOS pose sur le pourtour ressort moins sur un bord soutenu que sur un aplat clair.
    Dégradé large et sans contour : il ne dépend pas de la forme exacte du masque.
    """
    n, half, radius, soft, depth = 256, 512.0, 229.0, 190.0, 0.26
    pixels = []
    for j in range(n):
        y = (j + 0.5) / n * SIZE
        for i in range(n):
            x = (i + 0.5) / n * SIZE
            qx, qy = abs(x - half) - (half - radius), abs(y - half) - (half - radius)
            inside = radius - math.hypot(max(qx, 0), max(qy, 0)) - min(max(qx, qy), 0)  # distance au bord
            t = min(max(inside / soft, 0), 1)
            t = t * t * (3 - 2 * t)
            factor = (1 - depth * (1 - t)) * (1.0 - 0.07 * y / SIZE)
            pixels.append(round(255 * factor))
    shade = Image.new("L", (n, n))
    shade.putdata(pixels)
    shade = shade.resize((full, full), Image.BICUBIC)
    return Image.merge("RGB", (shade, shade, shade))


def main():
    full = SIZE * K
    img = Image.new("RGB", (full, full), SUN)
    draw = ImageDraw.Draw(img)
    draw.rectangle([full // 2, 0, full, full], fill=SHADE)

    # Ombres portées à 45°, plus sombres que le fond de chaque moitié.
    mask = Image.new("L", (full, full), 0)
    mdraw = ImageDraw.Draw(mask)
    d = 1100
    for a, b, w in SEGMENTS:
        # Balayage des quatre côtés du trait épais : l'ombre couvre toute son épaisseur.
        length = math.dist(a, b)
        nx, ny = -(b[1] - a[1]) / length * w / 2, (b[0] - a[0]) / length * w / 2
        corners = [(a[0] + nx, a[1] + ny), (b[0] + nx, b[1] + ny), (b[0] - nx, b[1] - ny), (a[0] - nx, a[1] - ny)]
        for p, q in zip(corners, corners[1:] + corners[:1]):
            mdraw.polygon([s(p), s(q), s((q[0] + d, q[1] + d)), s((p[0] + d, p[1] + d))], fill=255)
    dark = Image.new("RGB", (full, full), SUN_DARK)
    ImageDraw.Draw(dark).rectangle([full // 2, 0, full, full], fill=SHADE_DARK)
    img.paste(dark, (0, 0), mask)
    img = ImageChops.multiply(img, edge_shading(full))
    draw = ImageDraw.Draw(img)

    stroke(draw, (SIZE / 2, POLE_INSET), (SIZE / 2, SIZE - POLE_INSET), POLE[1] - POLE[0], WHITE)
    for a, b, w in SEGMENTS:
        stroke(draw, a, b, w, WHITE)

    cx, cy = 290, 300
    draw.ellipse([s((cx - 46, cy - 46)), s((cx + 46, cy + 46))], fill=SUN_DISC)
    for i in range(8):
        angle = i * math.pi / 4
        ray = lambda r: (cx + r * math.cos(angle), cy + r * math.sin(angle))
        stroke(draw, ray(70), ray(92), 14, SUN_DISC)

    img.resize((SIZE, SIZE), Image.LANCZOS).save(OUT, optimize=True)
    print(f"écrit : {OUT}")


if __name__ == "__main__":
    main()
