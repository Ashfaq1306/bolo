"""Makes Bolo's icon files from the founder's artwork (v1.9.2).

    python3 scripts/make_icons.py          (needs Pillow)

Source: asset/Bolo_app_icon.png. The picture has a rounded frame and a neon
rim painted in. Android cuts icons into its own shapes, so the robot and its
speech ribbon are lifted out (with a soft edge) and put on a plain ground of
the same colour; a round mask then never cuts the robot or a painted rim.

The one-colour icons (res/drawable/ic_launcher_mono.xml, ic_stat_bolo.xml) are
drawn by hand. app/test/brand_icon_test.dart checks the results.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "asset" / "Bolo_app_icon.png"
RES = ROOT / "app/android/app/src/main/res"
STORE = ROOT / "app/assets/icon/bolo_icon_512.png"

# Round the robot, leaf and ribbon, in a 700 x 700 drawing of the source.
OUTLINE = [
    (436, 96), (520, 94), (571, 101), (560, 148), (532, 190), (590, 232), (618, 290), (618, 360), (580, 430),
    (500, 492), (390, 540), (335, 584), (256, 608), (290, 535), (180, 518), (112, 468), (86, 410), (94, 355),
    (146, 305), (142, 240), (182, 200), (230, 152), (330, 126), (430, 138),
]
# The middle of the smallest circle that holds them, and its radius.
CENTRE, RADIUS = (366, 337), 296
GROUND_IN, GROUND_OUT = (24, 6, 78), (5, 0, 26)


def figure() -> Image.Image:
    art = Image.open(SOURCE).convert("RGB")
    k = art.width / 700
    mask = Image.new("L", art.size, 0)
    ImageDraw.Draw(mask).polygon([(x * k, y * k) for x, y in OUTLINE], fill=255)
    # Soft towards the inside only: nothing of the painted frame comes along.
    soft = mask.filter(ImageFilter.MinFilter(9)).filter(ImageFilter.GaussianBlur(7 * k / 1.8))
    art.putalpha(soft)
    cx, cy, r = CENTRE[0] * k, CENTRE[1] * k, RADIUS * k
    box = [round(v) for v in (cx - r, cy - r, cx + r, cy + r)]
    out = Image.new("RGBA", (box[2] - box[0],) * 2, (0, 0, 0, 0))
    out.paste(art, (-box[0], -box[1]))
    return out


def ground(px: int) -> Image.Image:
    small = Image.new("RGB", (128, 128))
    for y in range(128):
        for x in range(128):
            d = min(1.0, (((x - 63.5) ** 2 + (y - 58) ** 2) ** 0.5) / 80)
            small.putpixel((x, y), tuple(round(a + (b - a) * d) for a, b in zip(GROUND_IN, GROUND_OUT)))
    return small.resize((px, px), Image.LANCZOS).convert("RGBA")


def placed(px: int, part: float, fig: Image.Image) -> Image.Image:
    """The figure's circle filling [part] of a transparent square."""
    size = round(px * part)
    out = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    at = (px - size) // 2
    out.alpha_composite(fig.resize((size, size), Image.LANCZOS), (at, at))
    return out


def main() -> None:
    fig = figure()
    for name, k in (("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2), ("xxhdpi", 3), ("xxxhdpi", 4)):
        folder = RES / f"mipmap-{name}"
        layer, legacy = round(108 * k), round(48 * k)
        # A circle of 66 of the 108 dp is always visible.
        placed(layer, 66 / 108, fig).save(folder / "ic_launcher_foreground.png", optimize=True)
        ground(layer).save(folder / "ic_launcher_ground.png", optimize=True)
        big = legacy * 8
        icon = ground(big)
        icon.alpha_composite(placed(big, 0.92, fig))
        shape = Image.new("L", (big, big), 0)
        ImageDraw.Draw(shape).rounded_rectangle((big * 0.03, big * 0.03, big * 0.97, big * 0.97), big * 0.23, fill=255)
        icon.putalpha(shape)
        icon.resize((legacy, legacy), Image.LANCZOS).save(folder / "ic_launcher.png", optimize=True)
    store = ground(512)
    store.alpha_composite(placed(512, 0.88, fig))
    store.convert("RGB").save(STORE, optimize=True)


if __name__ == "__main__":
    main()
