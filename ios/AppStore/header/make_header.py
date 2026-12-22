#!/usr/bin/env python3
"""Bannières App Store (en-tête de page produit, visuel des résultats de recherche) : icône, nom et
sous-titre sur un fond moitié soleil, moitié ombre, comme l'icône.

Usage : python3 ios/AppStore/header/make_header.py
Nécessite Pillow ; écrit les PNG dans un dossier par langue, à côté du script. Les sous-titres sont
ceux de la fiche (`../metadata/<langue>/subtitle.txt`).
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = Path(__file__).resolve().parent
ICON = HERE.parents[1] / "Ausoleil/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
META = HERE.parent / "metadata"
FONTS = "/System/Library/Fonts/"
# Police du sous-titre par langue : San Francisco n'a ni kana ni sinogrammes.
SUBTITLE_FONT = {"fr-FR": None, "en-US": None, "ja": FONTS + "ヒラギノ角ゴシック W5.ttc", "zh-Hans": FONTS + "STHeiti Medium.ttc"}
TITLE = "Au soleil"

# Couleurs de l'icône (scripts/gen_ios_icon.py) et du thème soleil (shared/tokens.json).
SUN, SUN_DEEP = (240, 177, 59), (180, 83, 9)
SHADE, SHADE_DEEP = (194, 194, 194), (120, 126, 138)
WHITE, CREAM, DISC = (255, 255, 255), (255, 244, 200), (255, 244, 179)
# En-tête de page produit (deux formats), puis visuel des résultats de recherche (deux définitions).
SIZES = [(5244, 2950), (3840, 1646), (3840, 2560), (1920, 1280)]


def sf(size: int, weight: str) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(FONTS + "SFNS.ttf", size)
    f.set_variation_by_name(weight)
    return f


def gradient(width: int, height: int, top: tuple, bottom: tuple) -> Image.Image:
    column = Image.new("RGB", (1, 256))
    column.putdata([tuple(round(a + (b - a) * i / 255) for a, b in zip(top, bottom)) for i in range(256)])
    return column.resize((width, height), Image.BICUBIC)


def background(width: int, height: int) -> Image.Image:
    """Côté soleil à gauche, ombre portée en biais à droite, un soleil en filigrane."""
    img = gradient(width, height, SUN, SUN_DEEP)
    shade = gradient(width, height, SHADE, SHADE_DEEP)
    mask = Image.new("L", (width, height), 0)
    lean = height * 0.45  # l'ombre tombe en biais, comme sur l'icône
    ImageDraw.Draw(mask).polygon(
        [(width * 0.80 + lean / 2, 0), (width, 0), (width, height), (width * 0.80 - lean / 2, height)], fill=255)
    img.paste(shade, (0, 0), mask)

    glow = Image.new("L", (width, height), 0)
    d = ImageDraw.Draw(glow)
    cx, cy, r = height * 0.22, height * 0.17, height * 0.075  # en haut à gauche, au-dessus de l'icône
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=150)
    for i in range(8):
        a = i * math.pi / 4
        p = lambda k: (cx + k * r * math.cos(a), cy + k * r * math.sin(a))
        d.line([p(1.5), p(2.0)], fill=150, width=max(4, round(r * 0.26)))
        for x, y in (p(1.5), p(2.0)):
            w = max(2, round(r * 0.13))
            d.ellipse((x - w, y - w, x + w, y + w), fill=150)
    img.paste(Image.new("RGB", (width, height), DISC), (0, 0), glow.filter(ImageFilter.GaussianBlur(max(1, height // 600))))
    return img


def rounded_icon(size: int) -> Image.Image:
    icon = Image.open(ICON).convert("RGB").resize((size, size), Image.LANCZOS)
    k = 4
    mask = Image.new("L", (size * k, size * k), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, size * k - 1, size * k - 1), round(size * k * 0.2237), fill=255)
    icon.putalpha(mask.resize((size, size), Image.LANCZOS))
    return icon


def render(width: int, height: int, locale: str) -> Image.Image:
    subtitle = (META / locale / "subtitle.txt").read_text().strip()
    img = background(width, height)
    d = ImageDraw.Draw(img)
    title_size = round(height * 0.13)
    while True:
        ft = sf(title_size, "Black")
        sub_size = round(title_size * 0.40)
        fs = ImageFont.truetype(SUBTITLE_FONT[locale], sub_size) if SUBTITLE_FONT[locale] else sf(sub_size, "Semibold")
        logo, gap = round(title_size * 2.5), round(title_size * 0.75)
        text_w = max(d.textlength(TITLE, font=ft), d.textlength(subtitle, font=fs))
        if logo + gap + text_w <= width * 0.62:
            break
        title_size -= 4
    x = round(width * 0.42 - (logo + gap + text_w) / 2)
    cy = height / 2
    icon = rounded_icon(logo)
    shadow = Image.new("L", (width, height), 0)
    off = round(logo * 0.04)
    ImageDraw.Draw(shadow).rounded_rectangle((x + off, cy - logo / 2 + off * 2, x + logo + off, cy + logo / 2 + off * 2), round(logo * 0.2237), fill=90)
    img.paste(Image.new("RGB", (width, height), (90, 40, 0)), (0, 0), shadow.filter(ImageFilter.GaussianBlur(round(logo * 0.05))))
    img.paste(icon, (x, round(cy - logo / 2)), icon)
    tx = x + logo + gap
    line_gap = round(title_size * 0.34)
    ty = cy - (title_size + line_gap + sub_size) / 2
    d.text((tx, ty), TITLE, font=ft, fill=WHITE, anchor="lt")
    d.text((tx, ty + title_size + line_gap), subtitle, font=fs, fill=CREAM, anchor="lt")
    return img


if __name__ == "__main__":
    for locale in SUBTITLE_FONT:
        out = HERE / locale
        out.mkdir(exist_ok=True)
        for w, h in SIZES:
            path = out / f"header-{w}x{h}.png"
            render(w, h, locale).save(path, optimize=True)
            print(f"{locale}/{path.name}")
