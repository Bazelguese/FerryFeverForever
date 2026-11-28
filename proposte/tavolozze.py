"""Tavole di confronto delle tavolozze: una schermata del gioco ridotta a
una gamma fissa di colori, con retinatura. Non fa parte del gioco.

    python3 proposte/tavolozze.py
"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont

SRC = ["anteprima/junking-in-corsa.png", "anteprima/junking-a-piedi.png"]
OUT = "anteprima/proposte-stile/"
# Colori pieni dell'interfaccia attuale (scripts/ui.gd) e ruolo che hanno.
UI = {"0b0e2a": "dark", "161c4a": "panel", "f4e6c2": "light", "c98a12": "accent_dark", "f6b815": "accent",
      "ea5139": "danger", "8f1d1d": "danger_dark", "7c95d8": "info", "36406e": "info_dark"}

PALETTES = {
    "1-sodio-e-ruggine": {
        "title": "1 - SODIO E RUGGINE",
        "roles": {"dark": "1a1210", "panel": "33241f", "light": "f2e2c0", "accent": "4f9a86", "accent_dark": "2f5f58",
                  "danger": "ea5139", "danger_dark": "7a1f1f", "info": "a9abb8", "info_dark": "4a4a52"},
        "colors": "1a1210 2b1d1a 43302a 5e4638 7a3b1e a8521f d4742a f09a3e c98a12 f6b815 ffe07a f2e2c0 cdb894 "
                  "1f3a3a 2f5f58 4f9a86 8fd4b0 4a4a52 77788a a9abb8 dfe0e6 7a1f1f c23a2a ea5139 2a1f33 4a3355 "
                  "2d4a6e 5b86b8 33241f",
    },
    "2-smalto-e-segnaletica": {
        "title": "2 - SMALTO E SEGNALETICA",
        "roles": {"dark": "14102a", "panel": "241a44", "light": "fff3d6", "accent": "ff5fa2", "accent_dark": "b01b6a",
                  "danger": "e02d3c", "danger_dark": "8a1030", "info": "4aa3ff", "info_dark": "3b2a66"},
        "colors": "14102a 241a44 3b2a66 5a4390 8a1030 e02d3c ff7a1a ffc81f fff0a0 1e5fd0 4aa3ff a6dcff 17b890 "
                  "6ff0c0 ff5fa2 b01b6a fff3d6 d9c7a0 4b4a66 8683a8 c9c7e0 6a3a2a a05a30 2c7a3a 0d5a50",
    },
    "3-olio-e-ottone": {
        "title": "3 - OLIO E OTTONE",
        "roles": {"dark": "0f1614", "panel": "1b2a25", "light": "e8e0c8", "accent": "a880d8", "accent_dark": "6d4a9a",
                  "danger": "e8743a", "danger_dark": "7a1c28", "info": "5fc2a0", "info_dark": "2c4238"},
        "colors": "0f1614 1b2a25 2c4238 47604e 6b5320 a8842c d9b446 f5df8a 2e7d6b 5fc2a0 b5482a e8743a 3a2a55 "
                  "6d4a9a a880d8 e8e0c8 b9ae90 3d474d 6f7d84 aab8bc c8323c 7a1c28 f6b815 2a4c7a 5b8fd0",
    },
}
BAYER = np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) / 16.0 - 0.5


def rgb(h):
    return tuple(bytes.fromhex(h))


def oklab(c):
    c = c / 255.0
    c = np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
    l = 0.4122214708 * c[..., 0] + 0.5363325363 * c[..., 1] + 0.0514459929 * c[..., 2]
    m = 0.2119034982 * c[..., 0] + 0.6806995451 * c[..., 1] + 0.1073969566 * c[..., 2]
    s = 0.0883024619 * c[..., 0] + 0.2817188376 * c[..., 1] + 0.6299787005 * c[..., 2]
    l, m, s = np.cbrt(l), np.cbrt(m), np.cbrt(s)
    return np.stack([0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
                     1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
                     0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s], -1)


def board(small, pal):
    h, w, _ = small.shape
    colors = np.array([rgb(c) for c in pal["colors"].split()], dtype=np.float64)
    lab = oklab(small.astype(np.float64))
    lab[..., 0] += np.tile(BAYER, (h // 4 + 1, w // 4 + 1))[:h, :w] * 0.07
    d = ((lab[:, :, None, :] - oklab(colors)[None, None]) ** 2 * np.array([1.0, 2.0, 2.0])).sum(-1)
    out = colors[d.argmin(-1)].astype(np.uint8)
    for h_, role in UI.items():
        out[(small == np.array(rgb(h_))).all(-1)] = rgb(pal["roles"][role])
    return out


def strip(pal, width):
    im = Image.new("RGB", (width, 26), rgb(pal["roles"]["dark"]))
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    f = ImageFont.truetype("fonts/Micro5.ttf", 11)
    d.text((6, 1), pal["title"], font=f, fill=rgb(pal["roles"]["light"]))
    d.text((6, 13), "INTERFACCIA", font=f, fill=rgb(pal["roles"]["light"]))
    x = 56
    for role in ["dark", "panel", "light", "accent", "accent_dark", "danger", "info"]:
        d.rectangle([x, 13, x + 9, 22], fill=rgb(pal["roles"][role]), outline=rgb(pal["roles"]["light"]))
        x += 12
    x = 160
    for c in pal["colors"].split():
        d.rectangle([x, 4, x + 9, 21], fill=rgb(c))
        x += 10
    return np.array(im)


for src in SRC:
    full = np.array(Image.open(src).convert("RGB"))
    small = full[2::4, 2::4]
    tag = "corsa" if "corsa" in src else "piedi"
    Image.fromarray(small).resize((1920, 1080), Image.NEAREST).save(OUT + "0-attuale-%s.png" % tag)
    for name, pal in PALETTES.items():
        img = np.vstack([board(small, pal), strip(pal, small.shape[1])])
        Image.fromarray(img).resize((img.shape[1] * 4, img.shape[0] * 4), Image.NEAREST).save(OUT + "%s-%s.png" % (name, tag))
