from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SCALE = 16

OUTER = (78, 155, 255, 255)
RING = (45, 107, 200, 255)
DISC = (22, 56, 118, 255)
PHONE = (244, 246, 248, 255)

CORNER = 0.235
CENTER = (0.35, 0.63)
DISC_RADIUS = 0.42
RING_RADIUS = 0.585
PHONE_SIZE = (0.27, 0.49)
PHONE_CORNER = 0.07

# на мелких размерах мылит пиздец, поэтому руками по пикселям
SMALL_PHONES = {
    16: (4, 6, 8, 14, 1),
    20: (5, 7, 10, 17, 1.5),
    24: (6, 9, 12, 21, 2),
}
ICO_SIZES = (16, 20, 24, 32, 40, 48, 64, 128, 256)


def phone_box(size):
    if size in SMALL_PHONES:
        return SMALL_PHONES[size]
    width, height = (round(side * size) for side in PHONE_SIZE)
    left = round(CENTER[0] * size - width / 2)
    top = round(CENTER[1] * size - height / 2)
    return left, top, left + width, top + height, PHONE_CORNER * size


def draw_logo(size):
    side = size * SCALE
    image = Image.new("RGBA", (side, side), OUTER)
    draw = ImageDraw.Draw(image)
    left, top, right, bottom, corner = phone_box(size)
    x = (left + right) / 2 * SCALE
    y = (top + bottom) / 2 * SCALE
    for radius, color in ((RING_RADIUS, RING), (DISC_RADIUS, DISC)):
        reach = radius * side
        draw.ellipse((x - reach, y - reach, x + reach, y + reach), fill=color)
    draw.rounded_rectangle(
        (left * SCALE, top * SCALE, right * SCALE - 1, bottom * SCALE - 1),
        corner * SCALE,
        fill=PHONE,
    )
    mask = Image.new("L", (side, side), 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, side - 1, side - 1), side * CORNER, fill=255
    )
    image = image.resize((size, size), Image.LANCZOS)
    image.putalpha(mask.resize((size, size), Image.LANCZOS))
    return image


def save_ico(path):
    images = [draw_logo(size) for size in ICO_SIZES]
    images[-1].save(
        path,
        sizes=[(size, size) for size in ICO_SIZES],
        append_images=images[:-1],
    )


def main():
    save_ico(ROOT / "launcher/windows/runner/resources/app_icon.ico")
    save_ico(ROOT / "project/app/data/icon.ico")
    draw_logo(256).save(ROOT / "project/app/data/scrcpy.png")
    draw_logo(128).save(ROOT / "launcher/assets/logo.png")


if __name__ == "__main__":
    main()
