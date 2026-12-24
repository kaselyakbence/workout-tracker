"""Builds the README images from capture_test.dart screenshots.

1. Capture into <dir>/cobalt, <dir>/blush, <dir>/forest and <dir>/neon (the
   folders must exist), one run per palette, with CAPTURE_UNITS=metric,
   CAPTURE_PALETTE=<palette> and CAPTURE_DIR=<dir>/<palette>:

     flutter test test/fidelity/capture_test.dart --name '<regex>'

   cobalt: ^(log|graph|home, unfinished sheet, discard|tools, history all,
           calendar|sprint 3: statistics 39|records list.*|stopwatch running|
           intervals three and sheet|intervals history and edit|superset .*|
           finished routine .*|weight line .*|weight cards .*) ?\\(dark
   blush:  ^home, unfinished sheet, discard \\(light
   forest and neon: ^home, unfinished sheet, discard \\(dark

2. python docs/readme/build_images.py <dir>
"""
import os
import sys
from PIL import Image, ImageDraw

CAP = sys.argv[1]
OUT = os.path.dirname(os.path.abspath(__file__))
OUTLINE = '#36435A'
# Captures with the sample ad end above it, at this height (dp).
ABOVE_AD = 772.8


def phone(path, width, height_dp=None):
    """A capture scaled to [width], with rounded corners and an outline."""
    shot = Image.open(f'{CAP}/{path}.png').convert('RGB')
    shot = shot.resize((width, round(shot.height * width / shot.width)), Image.LANCZOS)
    if height_dp is not None:
        shot = shot.crop((0, 0, width, round(height_dp * width / 390)))
    radius, pad = round(width * 0.075), 5
    # Corners are drawn four times larger, then scaled down, to be smooth.
    size = (shot.width + 2 * pad, shot.height + 2 * pad)
    big = (size[0] * 4, size[1] * 4)
    outer, inner = Image.new('L', big, 0), Image.new('L', big, 0)
    ImageDraw.Draw(outer).rounded_rectangle(
        (0, 0, big[0] - 1, big[1] - 1), (radius + pad) * 4, fill=255)
    ImageDraw.Draw(inner).rounded_rectangle(
        (pad * 4, pad * 4, big[0] - 1 - pad * 4, big[1] - 1 - pad * 4), radius * 4, fill=255)
    frame = Image.new('RGB', size, OUTLINE)
    content = Image.new('RGB', size, OUTLINE)
    content.paste(shot, (pad, pad))
    frame.paste(content, (0, 0), inner.resize(size, Image.LANCZOS))
    frame.putalpha(outer.resize(size, Image.LANCZOS))
    return frame


IMAGES = {
    'log': ('07-log', None),
    'stopwatch': ('139-stopwatch-running', None),
    'home': ('01-home', None),
    'graph': ('09-graph', None),
    'records': ('106-records-list', None),
    'calendar': ('10-calendar', None),
    'statistics': ('39-statistics-3m', None),
    'routine-run': ('165-superset-run', ABOVE_AD),
    'superset': ('167-superset-rest', ABOVE_AD),
    'finished': ('172-finished-ads-off', ABOVE_AD),
    'cardio-intervals': ('157-intervals-three', ABOVE_AD),
    'cardio-graph': ('161b-intervals-graph', ABOVE_AD),
    'weight-log': ('188-weight-four-noads', None),
    'weight-graph': ('190-weight-3m-noads', None),
}
for name, (capture, height) in IMAGES.items():
    phone(f'cobalt/{capture}-dark', 540, height).save(f'{OUT}/{name}.png', optimize=True)

THEMES = ['cobalt/01-home-dark', 'blush/01-home-light', 'forest/01-home-dark', 'neon/01-home-dark']
phones = [phone(path, 380) for path in THEMES]
row = Image.new('RGBA', (4 * 390 + 3 * 30, phones[0].height), (0, 0, 0, 0))
for i, image in enumerate(phones):
    row.alpha_composite(image, (i * 420, 0))
row.save(f'{OUT}/themes.png', optimize=True)
