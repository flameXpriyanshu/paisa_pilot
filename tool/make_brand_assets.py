"""Draws PaisaPilot's app icon and splash images from plain shapes.

Original artwork: no fonts, clip art or third-party logos are used, so the
images carry no outside copyright. The mark is a geometric rupee sign (₹)
with a small "AI" sparkle, on the app's teal brand gradient.

Run from the project root:  python tool/make_brand_assets.py
Then:  dart run flutter_launcher_icons  and  dart run flutter_native_splash:create
"""
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parent.parent / "assets" / "branding"
SS = 4  # draw 4x bigger, then shrink: smooth edges without antialiasing support

WHITE = (255, 255, 255, 255)
AMBER = (251, 191, 36, 255)  # sparkle
GRADIENT = [(11, 95, 88), (15, 118, 110), (20, 184, 166)]  # AppColors.brandGradient


def gradient(size: int) -> Image.Image:
    """Diagonal teal gradient, top-left dark to bottom-right light."""
    img = Image.new("RGBA", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            if t < 0.5:
                a, b, u = GRADIENT[0], GRADIENT[1], t * 2
            else:
                a, b, u = GRADIENT[1], GRADIENT[2], (t - 0.5) * 2
            px[x, y] = tuple(round(a[i] + (b[i] - a[i]) * u) for i in range(3)) + (255,)
    return img


def draw_mark(d: ImageDraw.ImageDraw, cx: float, cy: float, h: float,
              color=WHITE, sparkle=AMBER) -> None:
    """Rupee sign of height h centred on (cx, cy), plus a sparkle.

    Unit coordinates: the glyph is 0.74 wide and 1.0 tall.
    """
    w = 0.135  # stroke thickness
    gw = 0.74
    ox, oy = cx - gw * h / 2 - 0.06 * h, cy - h / 2  # nudge left for the sparkle

    def P(x, y):
        return (ox + x * h, oy + y * h)

    def rect(x0, y0, x1, y1):
        d.rectangle([P(x0, y0), P(x1, y1)], fill=color)

    # Bowl: right half of a ring whose top sits on the top bar and whose
    # widest point is crossed by the middle bar. Drawn first so the bars
    # drawn next cover the ring's cut-out.
    r_out, ccx, ccy = 0.31, 0.30, 0.31
    box = [P(ccx - r_out, ccy - r_out), P(ccx + r_out, ccy + r_out)]
    d.pieslice(box, -90, 90, fill=color)
    r_in = r_out - w
    inner = [P(ccx - r_in, ccy - r_in), P(ccx + r_in, ccy + r_in)]
    d.pieslice(inner, -90, 90, fill=(0, 0, 0, 0))
    rect(0.0, 0.0, gw, w)              # top bar
    rect(0.0, 0.25, gw, 0.25 + w)      # middle bar, through the bowl
    rect(0.0, ccy + r_out - w, ccx, ccy + r_out)  # bowl's bottom, back to the left
    # Diagonal leg from the bowl's bottom-left down to the right.
    top_y = ccy + r_out - w
    d.polygon([P(0.02, top_y), P(0.02 + 0.2, top_y), P(0.70, 1.0), P(0.70 - 0.2, 1.0)],
              fill=color)

    # Four-point sparkle, top right.
    if sparkle:
        sx, sy, R = 0.98, 0.02, 0.2
        r = R * 0.3
        pts = [(sx, sy - R), (sx + r, sy - r), (sx + R, sy), (sx + r, sy + r),
               (sx, sy + R), (sx - r, sy + r), (sx - R, sy), (sx - r, sy - r)]
        d.polygon([P(x, y) for x, y in pts], fill=sparkle)


def layer(size: int, mark_h: float, bg: Image.Image | None = None,
          color=WHITE, sparkle=AMBER) -> Image.Image:
    big = size * SS
    img = bg.resize((big, big)) if bg else Image.new("RGBA", (big, big), (0, 0, 0, 0))
    mark = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    draw_mark(ImageDraw.Draw(mark), big / 2, big / 2, mark_h * big, color, sparkle)
    img.alpha_composite(mark)
    return img.resize((size, size), Image.LANCZOS)


def rounded(img: Image.Image, radius_frac: float) -> Image.Image:
    big = img.size[0] * SS
    mask = Image.new("L", (big, big), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius_frac * big, fill=255)
    out = img.copy()
    out.putalpha(mask.resize(img.size, Image.LANCZOS))
    return out


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    bg = gradient(256)

    # Full square icon (iOS, legacy Android, web): the OS rounds the corners.
    layer(1024, 0.50, bg).convert("RGB").save(OUT / "app_icon.png")
    # Android adaptive icon: the launcher shows only the centre ~61%,
    # so the mark is smaller and the background is a separate layer.
    layer(1024, 0.36).save(OUT / "icon_foreground.png")
    bg.resize((1024, 1024), Image.LANCZOS).convert("RGB").save(OUT / "icon_background.png")
    # Android 13+ themed icon: one colour, the system tints it.
    layer(1024, 0.36, sparkle=WHITE).save(OUT / "icon_monochrome.png")
    # Splash, Android 11 and older: white mark on the teal background colour.
    layer(512, 0.62).save(OUT / "splash_logo.png")
    # Splash, Android 12+: the system crops the image to a circle of 2/3 width.
    layer(1152, 0.36).save(OUT / "splash_android12.png")
    # In-app logo (sign-in screen): rounded tile.
    rounded(layer(512, 0.50, bg), 0.24).save(OUT / "logo_tile.png")
    print("Wrote", sorted(p.name for p in OUT.glob("*.png")))


if __name__ == "__main__":
    main()
