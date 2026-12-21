#!/usr/bin/env python3
"""Dessine l'icône iOS (1024 px, plein cadre, sans transparence) d'après le logo du site.

Outil ponctuel, hors CI : demande Pillow (`pip install pillow`).
    python3 scripts/gen_ios_icon.py
"""
import math
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "ios/Ausoleil/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
SIZE, K = 1024, 4  # dessin à 4096 px puis réduction : bords nets
SUN, SUN_DARK = (240, 177, 59), (219, 158, 46)
SHADE, SHADE_DARK = (194, 194, 194), (166, 166, 166)
SUN_EDGE, SHADE_EDGE = (196, 136, 32), (140, 140, 140)
BORDER, RADIUS = 30, 200  # cadre foncé qui suit l'arrondi appliqué par iOS (rayon ~229 px au bord)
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
    draw = ImageDraw.Draw(img)

    draw.rectangle([POLE[0] * K, 0, POLE[1] * K, full], fill=WHITE)
    for a, b, w in SEGMENTS:
        stroke(draw, a, b, w, WHITE)

    cx, cy = 290, 300
    draw.ellipse([s((cx - 46, cy - 46)), s((cx + 46, cy + 46))], fill=SUN_DISC)
    for i in range(8):
        angle = i * math.pi / 4
        ray = lambda r: (cx + r * math.cos(angle), cy + r * math.sin(angle))
        stroke(draw, ray(70), ray(92), 14, SUN_DISC)

    # Cadre : le dessin n'occupe que l'intérieur, le bord de l'icône est foncé partout.
    framed = Image.new("RGB", (full, full), SUN_EDGE)
    ImageDraw.Draw(framed).rectangle([full // 2, 0, full, full], fill=SHADE_EDGE)
    inner = Image.new("L", (full, full), 0)
    ImageDraw.Draw(inner).rounded_rectangle(
        [BORDER * K, BORDER * K, full - BORDER * K, full - BORDER * K], radius=RADIUS * K, fill=255)
    framed.paste(img, (0, 0), inner)
    img = framed

    img.resize((SIZE, SIZE), Image.LANCZOS).save(OUT, optimize=True)
    print(f"écrit : {OUT}")


if __name__ == "__main__":
    main()
