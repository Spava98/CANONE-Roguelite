# /// script
# dependencies = ["pillow"]
# ///
"""Icona del gioco: la Corifea sotto l'arco, con la sua Voce che la segue. `uv run art/icon.py`
Esce in godot/assets/icon.png (256) e icon.ico; le misure piccole mostrano solo il viso."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent / "godot" / "assets"
hero = Image.open(ROOT / "anim" / "hero_corifea.png").convert("RGBA").crop((0, 0, 22, 30))


def arch(n):
    """Fondo: arco a tutto sesto col bordo d'oro."""
    im = Image.new("RGBA", (n, n))
    c, r = (n - 1) / 2, n / 2
    for y in range(n):
        for x in range(n):
            d = max(abs(x - c), 0) if y >= c else ((x - c) ** 2 + (y - c) ** 2) ** .5
            edge = min(r - d, n - y)
            if d < r:
                k = y / n
                im.putpixel((x, y), (255, 209, 102, 255) if edge <= 1.1 else (16, 20, 42, 255) if edge <= 2.1
                            else (int(20 + 22 * k), int(30 + 48 * k), int(66 + 62 * k), 255))
    return im


def tint(im, alpha):
    out = Image.new("RGBA", im.size)
    for y in range(im.height):
        for x in range(im.width):
            r, g, b, a = im.getpixel((x, y))
            l = (r * 3 + g * 6 + b) / 2550
            out.putpixel((x, y), (int(60 + 95 * l), int(150 + 95 * l), int(190 + 65 * l), int(a * alpha)))
    return out


def compose(n, body, at, echo):
    bg = arch(n)
    fg = Image.new("RGBA", (n, n))
    fg.alpha_composite(tint(body, .75), echo)
    fg.alpha_composite(body, at)
    # Niente fuori dall'arco e sopra il bordo.
    for y in range(n):
        for x in range(n):
            p = bg.getpixel((x, y))
            if p[3] == 0 or p[:3] == (255, 209, 102):
                fg.putpixel((x, y), (0, 0, 0, 0))
    bg.alpha_composite(fg)
    return bg


big = compose(32, hero, (3, 2), (9, 1))
small = compose(16, hero.crop((3, 1, 17, 14)), (1, 3), (3, 1))
big.resize((256, 256), Image.NEAREST).save(ROOT / "icon.png")
# 48 non è multiplo di 32: il viso ingrandito tre volte.
mid = Image.new("RGBA", (48, 48))
mid.alpha_composite(small.resize((48, 48), Image.NEAREST))
sizes = [small, big, mid] + [big.resize((n, n), Image.NEAREST) for n in (64, 128, 256)]
sizes[-1].save(ROOT / "icon.ico", sizes=[i.size for i in sizes], append_images=sizes[:-1])
