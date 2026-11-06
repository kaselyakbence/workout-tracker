"""Builds the Play store listing graphics from capture_test.dart screenshots.

Usage: python docs/store/store_assets.py <capture_dir> <out_dir>

<capture_dir> holds one folder per palette, captured with CAPTURE_UNITS=metric:
cobalt/ (the screens below), blush/ and forest/ (only Home). /release runs
.claude/skills/release/scripts/store_shots.sh, which does all of it.
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FONTS = os.path.join(REPO, 'assets', 'fonts') + '/'
ICON = os.path.join(REPO, 'docs', 'store', 'icon-cobalt-light-512.png')
CAP = sys.argv[1].rstrip('/\\') + '/'
OUT = sys.argv[2]
os.makedirs(OUT, exist_ok=True)

# Cobalt dark (docs/sprint6/palettes.json).
BG = '#0F1319'
TEXT = '#E8EDF5'
MUTED = '#8F9BB0'
PRIMARY = '#6C8CFF'
BORDER2 = '#36435A'


def font(weight, size):
    return ImageFont.truetype(f'{FONTS}Manrope-{weight}.ttf', size)


def rounded(im, radius):
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle(
        (0, 0, im.size[0] - 1, im.size[1] - 1), radius, fill=255)
    out = im.convert('RGBA')
    out.putalpha(mask)
    return out


def phone(path, width):
    """A capture scaled to [width] with rounded corners and an outline."""
    shot = Image.open(CAP + path + '.png').convert('RGB')
    h = round(shot.height * width / shot.width)
    shot = shot.resize((width, h), Image.LANCZOS)
    radius = round(width * 0.075)
    pad = 6
    frame = Image.new('RGBA', (width + 2 * pad, h + 2 * pad), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle(
        (0, 0, frame.width - 1, frame.height - 1), radius + pad, fill=BORDER2)
    frame.alpha_composite(rounded(shot, radius), (pad, pad))
    return frame


def centred_text(draw, y, text, f, fill, width):
    for line in text.split('\n'):
        w = draw.textlength(line, font=f)
        draw.text(((width - w) / 2, y), line, font=f, fill=fill)
        y += round(f.size * 1.2)
    return y


def screenshot(name, caption, shots):
    W, H = 1080, 1920
    im = Image.new('RGBA', (W, H), BG)
    d = ImageDraw.Draw(im)
    centred_text(d, 120, caption, font('Bold', 74), TEXT, W)
    if len(shots) == 1:
        p = phone(shots[0], 720)
        im.alpha_composite(p, ((W - p.width) // 2, 400))  # bleeds off the bottom
    else:
        # Side phones behind, the middle one larger and in front.
        left, mid, right = (phone(s, w) for s, w in zip(shots, (400, 500, 400)))
        im.alpha_composite(left, (36, 520))
        im.alpha_composite(right, (W - 36 - right.width, 520))
        im.alpha_composite(mid, ((W - mid.width) // 2, 420))
        centred_text(d, 1640, 'Cobalt · Blush · Forest', font('SemiBold', 48), MUTED, W)
    im.convert('RGB').save(f'{OUT}/{name}.png')


SHOTS = [
    ('01-log', 'Log sets\nin seconds', ['cobalt/07-log-dark']),
    ('02-home', 'Your last workout\nat a glance', ['cobalt/01-home-dark']),
    ('03-graph', 'See your progress\nfor every exercise', ['cobalt/09-graph-dark']),
    ('04-routine', 'Follow your\nroutines', ['cobalt/34-run-dark']),
    ('05-calendar', 'Every workout\non the calendar', ['cobalt/10-calendar-dark']),
    ('06-statistics', 'Statistics\nand streaks', ['cobalt/39-statistics-3m-dark']),
    ('07-cardio', 'Cardio with\nthe fields you choose', ['cobalt/29-cardio-log-dark']),
    ('08-themes', 'Three themes,\nlight and dark', [
        'cobalt/01-home-dark',
        'blush/01-home-light',
        'forest/01-home-dark',
    ]),
]
for args in SHOTS:
    screenshot(*args)

# Feature graphic, 1024 x 500.
W, H = 1024, 500
fg = Image.new('RGBA', (W, H), BG)
d = ImageDraw.Draw(fg)
icon = rounded(Image.open(ICON).convert('RGB').resize((132, 132), Image.LANCZOS), 30)
fg.alpha_composite(icon, (64, 92))
d.text((64, 250), 'Workout Tracker', font=font('Bold', 58), fill=TEXT)
d.text((66, 334), 'Log your training. See your progress.', font=font('SemiBold', 24), fill=MUTED)
d.text((66, 372), 'No account. Everything stays on your phone.', font=font('SemiBold', 24), fill=MUTED)
p = phone('cobalt/09-graph-dark', 300)
fg.alpha_composite(p, (W - p.width - 48, 56))  # bleeds off the bottom
fg.convert('RGB').save(f'{OUT}/feature_graphic_1024x500.png')
print('done')
