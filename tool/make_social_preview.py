"""Writes the GitHub social preview (1280x640) from the app icon and the screen catalog.

The icon and the screens are scaled only, never redrawn: the left side has the
Mochi icon, the name and a tagline, the right side three phones (Home, Paint,
Sort) from docs/screens/, the light large renders the catalog test writes.

GitHub has no API for the social preview, so upload the result by hand:
repo Settings > General > Social preview.

Run from the repo root: python3 tool/make_social_preview.py docs/social-preview.png
Needs Pillow. The output is byte-identical for the same inputs and Pillow version.
"""
import argparse
import os

from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ICON = os.path.join(ROOT, 'assets/art/app_icon/app_icon.png')
FONT = os.path.join(ROOT, 'assets/fonts/Quicksand.ttf')
SCREENS = [os.path.join(ROOT, 'docs/screens', f'{name}-light-large.png') for name in ('home', 'paint', 'sort')]

WIDTH, HEIGHT = 1280, 640
# Light theme colors from lib/ui/theme/tokens.dart (bg, accent, muted, outline).
BG = (0xFB, 0xF5, 0xEE)
ACCENT = (0xB8, 0x49, 0x6E)
MUTED = (0x7A, 0x62, 0x58)
OUTLINE = (0xE7, 0xD7, 0xC7)

PHONE_HEIGHT = 500
PHONE_RADIUS = 24
PHONE_BORDER = 5
ICON_SIZE = 180
ICON_RADIUS = 40
TAGLINE = ['A cozy jewel painting game', 'for iPhone and Android']


def _font(size, weight):
    font = ImageFont.truetype(FONT, size)
    font.set_variation_by_name(weight)
    return font


def _phone(path):
    """One screen, scaled to the phone height, with rounded corners and a light border."""
    shot = Image.open(path).convert('RGB')
    width = round(shot.width * PHONE_HEIGHT / shot.height)
    shot = shot.resize((width, PHONE_HEIGHT), Image.LANCZOS)
    outer = (width + 2 * PHONE_BORDER, PHONE_HEIGHT + 2 * PHONE_BORDER)
    phone = Image.new('RGBA', outer, (0, 0, 0, 0))
    ImageDraw.Draw(phone).rounded_rectangle((0, 0, outer[0] - 1, outer[1] - 1), PHONE_RADIUS + PHONE_BORDER,
                                            fill=OUTLINE)
    mask = Image.new('L', shot.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, width - 1, PHONE_HEIGHT - 1), PHONE_RADIUS, fill=255)
    phone.paste(shot, (PHONE_BORDER, PHONE_BORDER), mask)
    return phone


def build():
    canvas = Image.new('RGB', (WIDTH, HEIGHT), BG)
    draw = ImageDraw.Draw(canvas)

    icon = Image.open(ICON).convert('RGB').resize((ICON_SIZE, ICON_SIZE), Image.LANCZOS)
    mask = Image.new('L', icon.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, ICON_SIZE - 1, ICON_SIZE - 1), ICON_RADIUS, fill=255)
    canvas.paste(icon, (64, 120), mask)
    draw.text((62, 318), 'PawlyPaint', font=_font(68, 'Bold'), fill=ACCENT)
    tagline = _font(28, 'Medium')
    for i, line in enumerate(TAGLINE):
        draw.text((66, 412 + i * 40), line, font=tagline, fill=MUTED)

    phones = [_phone(p) for p in SCREENS]
    gap = 14
    x = WIDTH - 40 - sum(p.width for p in phones) - gap * (len(phones) - 1)
    y = (HEIGHT - phones[0].height) // 2
    for phone in phones:
        canvas.paste(phone, (x, y), phone)
        x += phone.width + gap
    return canvas


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument('out', help='PNG to write, usually docs/social-preview.png')
    args = parser.parse_args()
    build().save(args.out, optimize=True)


if __name__ == '__main__':
    main()
