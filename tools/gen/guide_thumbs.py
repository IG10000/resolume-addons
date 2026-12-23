#!/usr/bin/env python3
"""Draws one preview picture of every look of every plugin with the Linux test host, for the install guide.

Effects are shown on the test host's stage camera picture, sources on black, transitions half way (progress 0.5).
The pictures are packed into one strip per plugin (docs/guide-img/<file>.webp, 320 x 180 per look), which the guide
shows lazily, so a phone only downloads the plugins it scrolls to.

    DISPLAY=:99 python3 tools/gen/guide_thumbs.py build/full          # all plugins
    DISPLAY=:99 python3 tools/gen/guide_thumbs.py build/full EvTitles,Ink  # only these plugins
"""
import json, os, re, subprocess, sys
from multiprocessing import Pool
from PIL import Image, ImageStat

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
B = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, 'build', 'full'))
FLT = sys.argv[2] if len(sys.argv) > 2 else ''
HOST = os.path.join(B, 'imhost')
RAW = os.path.join(ROOT, 'build', 'thumbs')
DST = os.path.join(ROOT, 'docs', 'guide-img')
TW, TH = 320, 180
FRAME = 60
# looks caught between moments at the usual frame are drawn at a frame where they show what they do (picked by trying
# several frames and keeping the brightest), and a few need a control set
FRAME_FOR = {'Ink_0': 45, 'Ink_1': 45, 'Ink_3': 90, 'EvCelebrate_0': 90, 'EvCelebrate_2': 45, 'EvCelebrate_3': 30,
             'EvParticles_7': 150, 'EvParticles_8': 30, 'EvCorporate_4': 150, 'EvReveals_10': 150, 'EvReveals_11': 45,
             'Echo_1': 90, 'EvKaleido_0': 30, 'EvStats_0': 90}
EXTRA = {'EvStats_0': ['--realtime', '--set', '0=6'],   # Full screen layout, real time so the readings have arrived
         'PopSource_2': ['--set', '18=0.25']}           # Pop Burst fires by hand: the Burst slider a quarter of the way


def run(args):
    for _ in range(4):
        r = subprocess.run([HOST] + args, capture_output=True, text=True)
        if 'glfw init failed' not in r.stderr:
            return r
    return r


def info(so):
    lst = run([os.path.join(B, so), '--list', '--frames', '1', '--out', os.path.join(RAW, '_list_' + so)]).stdout
    head = lst.splitlines()[0] if lst else ''
    m = re.search(r'^\s*\d+ Style .*\((\d+) choices\)', lst, re.M)
    return (int(m.group(1)) if m else 1), ('type=2' in head)


def job(a):
    so, s, n, mixer = a
    name = so[len('IMMINENCE_'):-3]
    tag = '%s_%d' % (name, s)
    f = FRAME_FOR.get(tag, FRAME)
    args = [os.path.join(B, so), '--size', '640x360', '--frames', str(f + 1), '--shots', str(f), '--out', os.path.join(RAW, tag)]
    if n > 1:
        args += ['--style', str(s)]
    if mixer:
        args += ['--progress', '0.5']
    ex = EXTRA.get(tag, [])
    for old in [x for x in os.listdir(RAW) if x.startswith(tag + '_f')]:
        os.remove(os.path.join(RAW, old))
    r = run(args + ex)
    png = [f for f in os.listdir(RAW) if f.startswith(tag + '_f') and f.endswith('.png')]
    ok = r.returncode == 0 and 'GL state OK' in r.stdout and png
    return so, s, os.path.join(RAW, sorted(png)[-1]) if png else None, ok


if __name__ == '__main__':
    os.makedirs(RAW, exist_ok=True)
    os.makedirs(DST, exist_ok=True)
    plugins = sorted(f for f in os.listdir(B) if f.startswith('IMMINENCE_') and f.endswith('.so') and (not FLT or f[10:-3] in FLT.split(',')))
    jobs = []
    for so in plugins:
        n, mixer = info(so)
        jobs += [(so, s, n, mixer) for s in range(n)]
    with Pool(4) as p:
        res = p.map(job, jobs, chunksize=1)
    by = {}
    bad = []
    for so, s, png, ok in res:
        by.setdefault(so, {})[s] = png
        if not ok:
            bad.append((so, s))
    report = {}
    for so, looks in by.items():
        name = so[len('IMMINENCE_'):-3]
        n = max(looks) + 1
        strip = Image.new('RGB', (TW * n, TH), (0, 0, 0))
        for s in range(n):
            if looks.get(s):
                im = Image.open(looks[s]).convert('RGB').resize((TW, TH), Image.LANCZOS)
                strip.paste(im, (s * TW, 0))
                st = ImageStat.Stat(im.convert('L'))
                report['%s_%d' % (name, s)] = [round(st.mean[0], 1), round(st.stddev[0], 1)]
        strip.save(os.path.join(DST, 'IMMINENCE_%s.webp' % name), 'WEBP', quality=62, method=6)
    old = {}
    rp = os.path.join(RAW, 'report.json')
    if os.path.exists(rp):
        old = json.load(open(rp))
    old.update(report)
    json.dump(old, open(rp, 'w'), indent=1, sort_keys=True)
    print('%d looks, %d plugins, %d failed' % (len(res), len(by), len(bad)))
    for b in bad:
        print('FAILED', *b)
