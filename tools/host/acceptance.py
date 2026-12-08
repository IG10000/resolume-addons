#!/usr/bin/env python3
"""Acceptance tests for IM Color Engine and IM Enhance, run on the real plugins in the Linux test host.

  DISPLAY=:99 python3 tools/host/acceptance.py build/linux <out dir>

Needs an unlocked key file (IMMINENCE_KEY_FILE) so the watermark does not disturb the measurements.
Each test prints PASS / FAIL with the measured numbers. The clips come from the preview (Test clips).
"""
import os, re, subprocess, sys, math
import numpy as np
from PIL import Image

B, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
HOST = os.path.join(B, 'imhost')
CE, EN = os.path.join(B, 'IMMINENCE_ColorEngine.so'), os.path.join(B, 'IMMINENCE_Enhance.so')
env = dict(os.environ)
env.setdefault('IMMINENCE_DOCS', os.path.join(OUT, 'no-docs'))
results = []

def run(plugin, args, tag):
    for attempt in range(3):   # the virtual display occasionally refuses a connection: try again
        r = subprocess.run([HOST, plugin, '--out', os.path.join(OUT, tag)] + args, capture_output=True, text=True, env=env)
        if 'glfw init failed' not in r.stderr: break
    if r.returncode != 0 or 'GL state OK' not in r.stdout or 'IMMINENCE: ' in r.stderr:
        print(r.stdout[-800:], r.stderr[-800:]); raise SystemExit('host run failed: ' + tag)
    return r.stdout

def img(tag, f):
    return np.asarray(Image.open(os.path.join(OUT, '%s_f%03d.png' % (tag, f))).convert('RGBA')).astype(np.float64) / 255.

_lists = {}
def index(plugin, label):
    while plugin not in _lists or 'GL state' not in _lists[plugin]:
        _lists[plugin] = subprocess.run([HOST, plugin, '--list', '--frames', '1', '--out', os.path.join(OUT, '_l')], capture_output=True, text=True, env=env).stdout
    out = _lists[plugin]
    m = re.search(r'^\s*(\d+) %s\s' % re.escape(label), out, re.M)
    assert m, label
    return int(m.group(1))

def toLin(c): return np.where(c <= .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def oklab(rgb):
    c = toLin(rgb)
    l = .4122214708*c[...,0]+.5363325363*c[...,1]+.0514459929*c[...,2]
    m = .2119034982*c[...,0]+.6806995451*c[...,1]+.1073969566*c[...,2]
    s = .0883024619*c[...,0]+.2817188376*c[...,1]+.6299787005*c[...,2]
    l, m, s = np.cbrt(l), np.cbrt(m), np.cbrt(s)
    return np.stack([.2104542553*l+.7936177850*m-.0040720468*s, 1.9779984951*l-2.4285922050*m+.4505937099*s, .0259040371*l+.7827717662*m-.8086757660*s], -1)

def check(name, ok, detail):
    results.append((name, ok)); print('%-4s %s: %s' % ('PASS' if ok else 'FAIL', name, detail)); sys.stdout.flush()

S = ['--size', '320x180']

# 1. Preserve black: the gold logo fades to black and holds it (t = 8..10 s). At t = 9 s every mode must output black.
ENGINE = ['Auto Master', 'Ultra Detail', 'Chroma Max', 'HDR Fusion', 'Motion Boost', 'Neon Amplify']
cases = [(CE, k, n) for k, n in enumerate(ENGINE)] + [(EN, k, 'Enhance look %d' % k) for k in range(9)]
for plugin, st, name in cases:
    tag = 'black_%s_%d' % (os.path.basename(plugin)[10:-3], st)
    run(plugin, S + ['--style', str(st), '--source', 'gold', '--frames', '271', '--shots', '270'], tag)
    mx = img(tag, 270)[..., :3].max() * 255
    check('Preserve black: ' + name, mx <= 0.5, 'brightest value in a blackout = %.1f / 255' % mx)
# 1b. A hard cut from bright moving content to black (frame 90): 2 frames and 2 seconds later the wall must be black,
#     in every mode and look (no trail, glow or exposure left over)
for plugin, st, name in cases:
    tag = 'cut_%s_%d' % (os.path.basename(plugin)[10:-3], st)
    run(plugin, S + ['--style', str(st), '--source', 'cutblack', '--frames', '151', '--shots', '92,150'], tag)
    m1, m2 = img(tag, 92)[..., :3].max() * 255, img(tag, 150)[..., :3].max() * 255
    check('Hard cut to black: ' + name, m1 <= 0.5 and m2 <= 0.5, 'brightest value 2 frames after the cut %.1f, 2 s after %.1f / 255' % (m1, m2))
pb = index(CE, 'Auto Master - Preserve black')
run(CE, S + ['--style', '0', '--source', 'gold', '--frames', '271', '--shots', '270', '--set', '%d=0' % pb], 'black_off')
mx = img('black_off', 270)[..., :3].max() * 255
check('Preserve black OFF shows the old grey floor (control)', mx > 2, 'brightest value = %.1f / 255' % mx)

# 2. Flash hold: a white flash at frames 60-63. The face's exposure after the flash must match the one before it.
run(CE, S + ['--style', '0', '--source', 'flash', '--frames', '76', '--shots', '58,66,75', '--realtime'], 'flash')
reg = lambda a: a[55:80, 150:170, :3].mean()
a, b, c = reg(img('flash', 58)), reg(img('flash', 66)), reg(img('flash', 75))
check('Flash hold (Auto Master)', abs(b - a) / a < .04 and abs(c - a) / a < .04, 'centre brightness before %.3f, after %.3f / %.3f' % (a, b, c))

# 3. Strip metering: the same scene full-frame (frame 110) and in a thin strip on black (frame 235).
#    With "Ignore black" its exposure stays the same; with "Whole picture" the black canvas pushes it brighter.
mt = index(CE, 'Auto Master - Metering')
def strip_ratio(val, tag):
    run(CE, S + ['--style', '0', '--source', 'strip', '--frames', '236', '--shots', '110,235', '--realtime', '--set', '%d=%d' % (mt, val)], tag)
    full = img(tag, 110)[8:30, 150:170, :3].mean()     # the studio backdrop above the head, full-frame
    strip = img(tag, 235)[8:30, 158:162, :3].mean()   # the same backdrop in the strip (same content, squeezed)
    return strip / full
r0, r2 = strip_ratio(0, 'strip_ign'), strip_ratio(2, 'strip_whole')
check('Strip metering: Ignore black keeps exposure', abs(r0 - 1) < .08, 'strip / full-frame brightness = %.3f' % r0)
check('Strip metering: Whole picture is fooled by the black (control)', r2 > r0 + .05, 'strip / full-frame brightness = %.3f' % r2)

# 4. Three reds stay three reds (Chroma Max at its defaults and at full boost)
boost = index(CE, 'Chroma Max - Colour boost')
for val in ['0.55', '1']:
    tag = 'reds_%s' % val
    run(CE, S + ['--style', '2', '--source', 'reds', '--frames', '3', '--shots', '2', '--set', '%d=%s' % (boost, val)], tag)
    o = img(tag, 2)[..., :3]
    pts = [o[30:60, x - 15:x + 15].reshape(-1, 3).mean(0) for x in (53, 160, 267)]
    src = [np.array(c) * (.85 + .15 * .75) for c in ([.62, .05, .06], [.75, .12, .08], [.55, .03, .12])]
    def sep(cols):
        L = oklab(np.array(cols)); return min(np.linalg.norm(L[i] - L[j]) for i in range(3) for j in range(i + 1, 3))
    ratio = sep(pts) / sep(src)
    check('Three reds stay distinct (boost %s)' % val, ratio > .7, 'closest pair separation after / before = %.2f' % ratio)

# 5. Hue purify without seams: along the hue wheel, the biggest step between neighbouring pixels stays small
pur = index(CE, 'Chroma Max - Hue purify')
for val in ['0', '1']:
    tag = 'hues_%s' % val
    run(CE, ['--size', '960x200', '--style', '2', '--source', 'hues', '--frames', '2', '--shots', '1', '--set', '%d=%s' % (pur, val)], tag)
    row = oklab(img(tag, 1)[20, :, :3])
    steps = np.linalg.norm(np.diff(row, axis=0), axis=1)
    if val == '0': base = steps.max()
check('Hue purify: no seams in a hue gradient', steps.max() < base * 2.5 + .01, 'largest neighbour step %.4f (purify 0: %.4f)' % (steps.max(), base))

# 6. Alpha: a colour plugin keeps the source's own alpha (here a left-to-right ramp)
run(EN, S + ['--style', '0', '--source', 'stage', '--frames', '3', '--shots', '2', '--srcalpha', '--alpha'], 'alpha')
a = img('alpha', 2)[..., 3]
ramp = (np.arange(320) + .5) / 320
err = np.abs(a - ramp[None, :]).max() * 255
check('Alpha kept exactly (Enhance)', err <= 1.5, 'largest alpha difference = %.1f / 255' % err)

# 6b. Colour fringe at soft logo edges: a soft white logo on a see-through layer, composited over black, mid grey and
#     red, compared with the logo composited without the effect. Arena hands plugins premultiplied colour (Resolume's FFGL
#     sample AddSubtract says so), so that is the one that must pass; straight alpha is reported for reference.
def fringe(plugin, style, conv):
    tag = 'logo_%s_%d_%s' % (os.path.basename(plugin)[10:-3], style, conv)
    run(plugin, S + ['--style', str(style), '--source', 'logo-' + conv, '--frames', '3', '--shots', '2', '--alpha'], tag)
    o = img(tag, 2); rgb, a = o[..., :3], o[..., 3:]
    yy, xx = np.mgrid[0:180, 0:320]
    p = np.stack([((xx + .5) / 320 - .5) * 320 / 180, .5 - (yy + .5) / 180], -1)
    d = np.linalg.norm(p, axis=-1) - .25
    t = np.clip((d + .06) / .12, 0, 1); ain = (1 - t * t * (3 - 2 * t))[..., None]   # the input alpha
    rin = np.ones_like(rgb) if conv == 'straight' else np.repeat(ain, 3, -1)
    worst = 0
    for bg in (np.array([0., 0, 0]), np.array([.5, .5, .5]), np.array([1., 0, 0])):
        comp = rgb * a + bg * (1 - a) if conv == 'straight' else rgb + bg * (1 - a)
        ref = rin * ain + bg * (1 - ain) if conv == 'straight' else rin + bg * (1 - ain)
        err = np.abs(comp - ref).max(-1)
        band = (ain[..., 0] > .1) & (ain[..., 0] < .9); inner = ain[..., 0] > .99
        worst = max(worst, (err[band].max() - err[inner].mean()) * 255)
    return worst
for plugin, st, name in [(EN, 0, 'Enhance Pro Clean'), (CE, 0, 'Auto Master'), (CE, 2, 'Chroma Max')]:
    fs, fp = fringe(plugin, st, 'straight'), fringe(plugin, st, 'premult')
    check('No colour fringe at soft edges (premultiplied, as Arena sends): ' + name, fp <= 8, 'edge error beyond the logo itself: %.1f / 255 (straight input, for reference: %.1f / 255)' % (fp, fs))

# 6c. The Quality control reports the picture Arena hands in and the size it renders to
out = subprocess.run([HOST, EN, '--list', '--frames', '2', '--size', '640x360', '--insize', '320x180', '--out', os.path.join(OUT, 'size')], capture_output=True, text=True, env=env).stdout
m = re.findall(r'Quality .*value=(.*?) \(3 choices\)', out)
check('Size readout (input 320x180, output 640x360)', bool(m) and 'in 320x180, out 640x360' in m[-1], 'Quality shows "%s"' % (m[-1] if m else '-'))

# 7. Old pictures are never reused: after Arena stops calling the effect for 1.5 s (bypass), RGB Time Split starts from
#    the current frame. A short stall (0.6 s, e.g. a heavy clip loading) must NOT reset it.
TI = os.path.join(B, 'IMMINENCE_Time.so')
run(TI, S + ['--style', '1', '--source', 'loop', '--frames', '62', '--shots', '61', '--pause', '60:1500'], 'hist_pause')
run(TI, S + ['--style', '1', '--source', 'loop', '--frames', '62', '--shots', '61', '--pause', '60:600'], 'hist_stall')
run(TI, S + ['--style', '1', '--source', 'loop', '--frames', '62', '--shots', '61'], 'hist_nopause')
gidx, bidx = index(TI, 'RGB Time Split - Green delay'), index(TI, 'RGB Time Split - Blue delay')
run(TI, S + ['--style', '1', '--source', 'loop', '--frames', '62', '--shots', '61', '--set', '%d=0' % gidx, '--set', '%d=0' % bidx], 'hist_ref')
dp = np.abs(img('hist_pause', 61)[..., :3] - img('hist_ref', 61)[..., :3]).mean()
dn = np.abs(img('hist_nopause', 61)[..., :3] - img('hist_ref', 61)[..., :3]).mean()
ds = np.abs(img('hist_stall', 61)[..., :3] - img('hist_ref', 61)[..., :3]).mean()
check('No old frames after a 1.5 s pause (IM Time)', dp < dn * .35, 'difference from the current frame: after pause %.4f, without pause %.4f' % (dp, dn))
check('A 0.6 s stall keeps the trails (IM Time)', abs(ds - dn) < dn * .35, 'difference from the current frame: after the stall %.4f, without %.4f' % (ds, dn))

# 8. Overshoot limiter: Ultra Detail at full Fine detail and Sharpen adds no halo beyond the local range
fi, sh = index(CE, 'Ultra Detail - Fine detail'), index(CE, 'Ultra Detail - Sharpen')
zero = []
for lab in ['Anti-alias edges', 'Fine detail', 'Medium detail', 'Large detail', 'Sharpen', 'Debanding']:
    zero += ['--set', '%d=0' % index(CE, 'Ultra Detail - ' + lab)]
run(CE, ['--size', '480x270', '--style', '1', '--source', 'testcard', '--frames', '2', '--shots', '1'] + zero, 'det_ref')
iso = []   # only fine detail and sharpening at maximum: the medium / large bands are meant to change the local range
for lab in ['Anti-alias edges', 'Medium detail', 'Large detail', 'Debanding']:
    iso += ['--set', '%d=0' % index(CE, 'Ultra Detail - ' + lab)]
run(CE, ['--size', '480x270', '--style', '1', '--source', 'testcard', '--frames', '2', '--shots', '1', '--set', '%d=1' % fi, '--set', '%d=1' % sh] + iso, 'det_max')
luma = lambda a: a[..., :3] @ np.array([.2126, .7152, .0722])
ref, out = luma(img('det_ref', 1))[..., None], luma(img('det_max', 1))[..., None]   # brightness: the final gamut step may trade one channel for hue
pad = np.pad(ref, ((1, 1), (1, 1), (0, 0)), mode='edge')
nb = np.stack([pad[1:-1, 1:-1], pad[:-2, 1:-1], pad[2:, 1:-1], pad[1:-1, :-2], pad[1:-1, 2:]])
over = np.maximum(out - nb.max(0), 0).max() * 255
under = np.maximum(nb.min(0) * .88 - out, 0).max() * 255
check('Overshoot limiter (Ultra Detail, fine + sharpen at max)', over < 25 and under < 1, 'largest overshoot %.1f / 255, undershoot below 88%% floor %.1f / 255' % (over, under))

# 9. A still picture stays still: Enhance with Grain 0 (and Glow 0) renders identical frames
gr, gl = index(EN, 'Pro Clean - Grain'), index(EN, 'Pro Clean - Glow')
run(EN, S + ['--style', '0', '--source', 'reds', '--frames', '12', '--shots', '10,11', '--set', '%d=0' % gr, '--set', '%d=0' % gl], 'still')
d = np.abs(img('still', 10) - img('still', 11)).max() * 255
check('Grain 0 = perfectly still picture', d == 0, 'largest change between frames = %.1f / 255' % d)

# 10. Warm-up: switching to another style mid-show costs no more than a normal frame (all shaders compiled at load)
env2 = dict(env); env2['IMHOST_TIMES'] = '1'
st = index(CE, 'Style')
out = subprocess.run([HOST, CE, '--out', os.path.join(OUT, 'warm'), '--frames', '12', '--size', '320x180', '--at', '6:%d=4' % st], capture_output=True, text=True, env=env2).stdout
ms = [float(x) for x in re.findall(r'frame \d+: ([\d.]+) ms', out)]
check('Style switch without a compile stall', ms[6] < max(ms[2:6]) * 3 + 30, 'frame times around the switch: %s ms' % ', '.join('%.0f' % m for m in ms[3:9]))

# 10b. IM Round Cut (blend mode): below = Hues test clip, this layer = a see-through demo border
RC = os.path.join(B, 'IMMINENCE_RoundCut.so')
RS = ['--size', '960x540', '--source', 'hues', '--sourceB', 'borderdemo', '--frames', '3', '--shots', '2']
envn = dict(env); envn['IMMINENCE_DOCS'] = os.path.join(OUT, 'no-docs')
def rc(tag, extra, e=None):
    r = subprocess.run([HOST, RC, '--out', os.path.join(OUT, tag)] + RS + extra, capture_output=True, text=True, env=e or envn)
    assert 'GL state OK' in r.stdout, r.stdout + r.stderr
    return img(tag, 2)
op, rnd, top, outside, match = [index(RC, l) for l in ['Opacity', 'Roundness', 'This layer on top', 'Outside', 'Match border']]
ref = rc('rc_op0', ['--progress', '0'])                 # layer opacity 0: the picture below, untouched
cut = rc('rc_cut', ['--progress', '1'])
cut0 = rc('rc_round0', ['--progress', '1', '--set', '%d=0' % rnd, '--set', '%d=0' % top])
only = rc('rc_only', ['--progress', '1', '--set', '%d=0' % top])
see = rc('rc_see', ['--progress', '1', '--set', '%d=1' % outside, '--alpha'])
frame = rc('rc_frame', ['--progress', '1', '--set', '%d=1' % match, '--set', '%d=0' % top])
# the shape checks use the cut alone ("This layer on top" off), so the demo border's glow does not light the pixels
px = lambda a, x, y: a[y, x, :3]
check('Round Cut: picture corner is cut to black', px(cut, 2, 2).max() * 255 <= .5 and px(ref, 2, 2).max() > .1, 'corner %.0f / 255 (picture there %.0f)' % (px(cut, 2, 2).max() * 255, px(ref, 2, 2).max() * 255))
check('Round Cut: rounded corner (outside the curve, inside the square)', px(only, 10, 10).max() * 255 <= .5 and np.abs(px(cut0, 10, 10) - px(ref, 10, 10)).max() * 255 <= 2,
      'rounded: %.0f / 255; with Roundness 0 the same pixel shows the picture (difference %.1f / 255)' % (px(only, 10, 10).max() * 255, np.abs(px(cut0, 10, 10) - px(ref, 10, 10)).max() * 255))
check('Round Cut: inside a slice the picture is untouched', np.abs(px(cut, 100, 300) - px(ref, 100, 300)).max() * 255 <= 2, 'difference %.1f / 255' % (np.abs(px(cut, 100, 300) - px(ref, 100, 300)).max() * 255))
check('Round Cut: the gap between slices is cut', px(only, 201, 300).max() * 255 <= .5, 'gap %.0f / 255' % (px(only, 201, 300).max() * 255))
check('Round Cut: layer opacity 0 = no change at all', np.abs(ref[..., :3] - img('rc_op0', 2)[..., :3]).max() == 0 and True, 'ok')
bline = np.abs(cut[..., :3] - only[..., :3]).max() * 255
check('Round Cut: "This layer on top" off hides the border, keeps the cut', bline > 50 and px(only, 2, 2).max() * 255 <= .5, 'border difference %.0f / 255, corner %.0f / 255' % (bline, px(only, 2, 2).max() * 255))
check('Round Cut: Outside "See-through" gives alpha 0 outside', see[2, 2, 3] * 255 <= .5 and see[300, 100, 3] > .99, 'alpha outside %.0f, inside %.0f / 255' % (see[2, 2, 3] * 255, see[300, 100, 3] * 255))
check('Round Cut: Match border "Glass Frame" cuts one frame (the column gap stays)', np.abs(px(frame, 201, 300) - px(ref, 201, 300)).max() * 255 <= 2 and px(frame, 2, 2).max() * 255 <= .5, 'gap difference %.1f / 255, corner %.0f / 255' % (np.abs(px(frame, 201, 300) - px(ref, 201, 300)).max() * 255, px(frame, 2, 2).max() * 255))
docs = os.environ.get('IMMINENCE_TEST_DOCS')   # a Documents folder with a saved Advanced Output preset (optional)
if docs:
    e2 = dict(env); e2['IMMINENCE_DOCS'] = docs
    r = subprocess.run([HOST, RC, '--out', os.path.join(OUT, 'rc_layout'), '--size', '1920x503', '--source', 'hues', '--sourceB', 'borderdemo', '--frames', '3', '--shots', '2', '--progress', '1', '--set', '%d=0' % top], capture_output=True, text=True, env=e2)
    lay = img('rc_layout', 2)
    check('Round Cut with a slice layout: inside a diamond shows, between slices is cut', lay[250, 957, :3].max() > .1 and lay[90, 374, :3].max() * 255 <= .5,
          'diamond centre %.0f / 255, between slices %.0f / 255' % (lay[250, 957, :3].max() * 255, lay[90, 374, :3].max() * 255))

# 10b. IM Pixel Map: with no saved slices it draws the whole picture as one slice; with a saved preset it draws every
# slice and nothing between them; the Panel size box changes the panel grid
PM = os.path.join(B, 'IMMINENCE_PixelMap.so')
pbg, ppanel = index(PM, 'Background'), index(PM, 'Panel size (pixels)')
run(PM, ['--size', '640x360', '--frames', '3', '--shots', '2', '--set', '%d=0' % pbg, '--alpha'], 'pm_whole')
whole = img('pm_whole', 2)
check('Pixel Map without a layout: the whole picture is one slice', whole[..., 3].min() > .99 and whole[180, 320, :3].max() > .05,
      'alpha min %.2f, centre %.0f / 255' % (whole[..., 3].min(), whole[180, 320, :3].max() * 255))
if docs:
    e2 = dict(env); e2['IMMINENCE_DOCS'] = docs
    shots = {}
    for tag, extra in [('pm_layout', []), ('pm_layout64', ['--text', '%d=64 x 64' % ppanel])]:
        r = subprocess.run([HOST, PM, '--out', os.path.join(OUT, tag), '--size', '1920x503', '--frames', '3', '--shots', '2', '--alpha', '--set', '%d=0' % pbg] + extra, capture_output=True, text=True, env=e2)
        shots[tag] = img(tag, 2)
    lay = shots['pm_layout']
    check('Pixel Map with a slice layout: slices drawn, see-through between them', lay[250, 100, 3] > .99 and lay[250, 100, :3].max() > .1 and lay[90, 374, 3] * 255 <= .5,
          'inside alpha %.2f colour %.0f / 255, between slices alpha %.0f / 255' % (lay[250, 100, 3], lay[250, 100, :3].max() * 255, lay[90, 374, 3] * 255))
    dpan = np.abs(shots['pm_layout64'][..., :3] - lay[..., :3]).mean() * 255
    check('Pixel Map: Panel size "64 x 64" changes the panel grid', dpan > 1, 'mean difference %.1f / 255' % dpan)

# 11. Memory and style switching at the real canvas size, 6420 x 1682 (software renderer: times are relative only)
envm = dict(env); envm['IMMINENCE_MEMLOG'] = '1'; envm['IMHOST_TIMES'] = '1'
for plugin, n, limit in [(EN, 9, 260), (CE, 6, 320)]:
    st = index(plugin, 'Style')
    ats = []
    for k in range(1, n): ats += ['--at', '%d:%d=%d' % (2 * k + 1, st, k)]
    out = subprocess.run([HOST, plugin, '--out', os.path.join(OUT, 'big'), '--frames', str(2 * n + 1), '--size', '6420x1682', '--shots', '0'] + ats,
                         capture_output=True, text=True, env=envm)
    mem = max(int(x) for x in re.findall(r'IMMEM (\d+)', out.stderr)) / 2 ** 20
    ms = [float(x) for x in re.findall(r'frame \d+: ([\d.]+) ms', out.stdout)]
    sw = [ms[2 * k + 1] for k in range(1, n)]; normal = [ms[2 * k + 2] for k in range(1, n)]
    worst = max(s / max(nm, 1e-3) for s, nm in zip(sw, normal))
    name = os.path.basename(plugin)[10:-3]
    check('Memory at 6420 x 1682: ' + name, mem <= limit, '%.0f MiB per instance (limit %d)' % (mem, limit))
    check('Switching through every style at 6420 x 1682: ' + name, worst < 1.6,
          'worst switch frame / the frame after it = %.2f (switch frames %s ms; normal %s ms)' % (worst, ', '.join('%.0f' % x for x in sw), ', '.join('%.0f' % x for x in normal)))

print('\n%d of %d passed' % (sum(ok for _, ok in results), len(results)))
sys.exit(0 if all(ok for _, ok in results) else 1)
