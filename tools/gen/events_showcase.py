#!/usr/bin/env python3
"""Make docs/img/events-before-after.jpg: the plain test clip, then a selection of Events pack looks on it.

  DISPLAY=:99 python3 tools/gen/events_showcase.py build/linux
"""
import os, subprocess, sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
B = sys.argv[1]
OUT = os.path.join(ROOT, 'build', 'showcase'); os.makedirs(OUT, exist_ok=True)
W, H, FR = 480, 270, 48

# (label, plugin file, style index, extra args). The first tile is the clip with nothing on it (a cut at 0%).
TILES = [
    ('BEFORE: the plain clip', 'Cuts', 0, ['--progress', '0', '--sourceB', 'loop']),
    ('IM IMAG Looks: Teal Orange', 'IMAG', 10, []),
    ('IM Atmos: Light Rays', 'Atmos', 1, []),
    ('IM Event Frames: Gold Filigree', 'Frames', 0, []),
    ('IM Event Reveal: Curtain Open', 'Reveals', 0, []),
    ('IM Kaleido: Kaleido Classic', 'Kaleido', 0, []),
    ('IM Runway: Monochrome Chic', 'Runway', 1, []),
    ('IM Fan Moments: Heart Rain', 'FanMoments', 0, []),
    ('IM Celebrate: Confetti Burst', 'Celebrate', 0, []),
    ('IM Celebrate: Fireworks Peony', 'Celebrate', 2, []),
    ('IM Celebrate: Foil Number Balloons', 'Celebrate', 11, []),
    ('IM Countdown: Flip Clock', 'Countdown', 2, []),
    ('IM Luxury: Gold Bokeh', 'Luxury', 0, []),
    ('IM Worship: Heavenly Rays', 'Worship', 0, []),
    ('IM Patterns: Indigo Resist', 'Patterns', 1, []),
    ('IM Anamorphic: Corner Room Box', 'Anamorph', 0, []),
]

tiles = []
for i, (label, fam, st, extra) in enumerate(TILES):
    tag = 'sc%02d' % i
    args = [os.path.join(B, 'imhost'), os.path.join(B, 'IMMINENCE_Ev%s.so' % fam), '--style', str(st), '--size', '%dx%d' % (W, H),
            '--frames', str(FR), '--shots', str(FR - 1), '--out', os.path.join(OUT, tag)] + extra
    r = subprocess.run(args, capture_output=True, text=True)
    png = os.path.join(OUT, '%s_f%03d.png' % (tag, FR - 1))
    if r.returncode != 0 or not os.path.exists(png):
        sys.exit('failed: %s\n%s' % (label, r.stderr[-800:]))
    tiles.append((label, Image.open(png).convert('RGB')))

cols = 4; rows = (len(tiles) + cols - 1) // cols; bar = 30
sheet = Image.new('RGB', (cols * W, rows * (H + bar)), (11, 11, 15))
d = ImageDraw.Draw(sheet)
try:
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 15)
except OSError:
    font = ImageFont.load_default()
for i, (label, im) in enumerate(tiles):
    x, y = (i % cols) * W, (i // cols) * (H + bar)
    sheet.paste(im, (x, y + bar))
    d.text((x + 10, y + 7), label, fill=(216, 178, 92) if i == 0 else (232, 230, 227), font=font)
os.makedirs(os.path.join(ROOT, 'docs', 'img'), exist_ok=True)
dst = os.path.join(ROOT, 'docs', 'img', 'events-before-after.jpg')
sheet.save(dst, quality=86)
print(dst)
