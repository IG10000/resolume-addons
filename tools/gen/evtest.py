#!/usr/bin/env python3
"""Build and test the Events pack on Linux (needs Xvfb, GLFW, GLEW; see tools/host).

  DISPLAY=:99 python3 tools/gen/evtest.py [--build build/linux] [--out build/evshots] [--family Beams[,Celebrate]]
                                         [--cost] [--frames 48] [--nobuild]

For each style of each family it: builds the plugin, loads it in the test host (no Arena), renders it on the stage
camera clip (effects), on its own (sources) or between two clips (transitions), checks that the GL state is left as
FFGL requires and that the shader compiled, and makes one contact sheet per plugin: build/evshots/sheet_<Family>.png.
With --cost it also times each style (software GL: the numbers are RELATIVE, not the speed of a real graphics card)
and writes build/evshots/cost.json.
"""
import argparse, json, os, re, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
ap = argparse.ArgumentParser()
ap.add_argument('--build', default=os.path.join(ROOT, 'build', 'linux'))
ap.add_argument('--out', default=os.path.join(ROOT, 'build', 'evshots'))
ap.add_argument('--family', default='')
ap.add_argument('--cost', action='store_true')
ap.add_argument('--frames', type=int, default=48)
ap.add_argument('--nobuild', action='store_true')
ap.add_argument('--jobs', type=int, default=3)
a = ap.parse_args()
os.makedirs(a.out, exist_ok=True)

def sh(cmd, **kw):
    return subprocess.run(cmd, capture_output=True, text=True, **kw)

r = sh([sys.executable, os.path.join(ROOT, 'tools', 'gen', 'generate_events.py')] + (['--only', a.family] if a.family else []))
print(r.stdout.strip() or r.stderr.strip())
if r.returncode: sys.exit(1)

import glob
cat = []
for cf in sorted(glob.glob(os.path.join(ROOT, 'build', 'evcat', '*.json'))):
    if os.path.exists(os.path.join(ROOT, 'tools', 'gen', 'events', os.path.basename(cf)[:-5] + '.fx')):
        cat += json.load(open(cf))
# every shader through a GLSL compiler first: errors here are shader bugs (Arena would show the clip untouched)
import glob as _g
VAL = os.path.join(ROOT, 'build', 'shader-check-events')
bad = []
for c_ in cat:
    fam_ = c_['file'][len('IMMINENCE_Ev'):]
    if a.family and fam_ not in a.family.split(','): continue
    fr = os.path.join(VAL, 'Ev%s__%s.frag' % (fam_, c_['id']))
    rr = sh(['glslangValidator', '-S', 'frag', fr])
    if rr.returncode:
        bad.append(os.path.basename(fr)); print('SHADER ERROR', os.path.basename(fr)); print('\n'.join(l for l in rr.stdout.splitlines() if 'ERROR' in l)[:1500])
if bad: sys.exit('%d shader(s) failed to compile' % len(bad))
fams = []
for c in cat:
    f = c['file'][len('IMMINENCE_Ev'):]
    if f not in fams: fams.append(f)
if a.family:
    want = a.family.split(',')
    fams = [f for f in fams if f in want]
    if not fams: sys.exit('no such family: ' + a.family)

if not a.nobuild:
    if not os.path.exists(os.path.join(a.build, 'CMakeCache.txt')):
        os.makedirs(a.build, exist_ok=True)
        r = sh(['cmake', ROOT, '-DCMAKE_BUILD_TYPE=Release', '-DIM_BUILD_TEST_HOST=ON'], cwd=a.build)
        if r.returncode: print(r.stdout[-3000:], r.stderr[-3000:]); sys.exit(1)
    sh(['cmake', '.'], cwd=a.build)   # pick up new plugin files
    r = sh(['cmake', '--build', a.build, '--parallel', '4', '--target', 'imhost'] + ['Ev' + f for f in fams])
    if r.returncode:
        print(r.stdout[-6000:], r.stderr[-4000:]); sys.exit('BUILD FAILED')

HOST = os.path.join(a.build, 'imhost')
def host(args):
    for _ in range(4):
        r = sh([HOST] + args)
        if 'glfw init failed' not in r.stderr: return r
        time.sleep(1)
    return r

problems, cost = [], {}
cpath = os.path.join(a.out, 'cost.json')
if os.path.exists(cpath): cost = json.load(open(cpath))

def run_style(job):
    fam, so, si, label, kind = job
    tag = '%s_%02d' % (fam, si)
    args = [so, '--style', str(si), '--size', '480x270', '--frames', str(a.frames), '--shots', '%d,%d' % (a.frames // 2, a.frames - 1),
            '--out', os.path.join(a.out, tag)]
    if kind == 'mixer': args += ['--sweep', '--sourceB', 'loop', '--shots', '%d,%d,%d' % (a.frames // 4, a.frames // 2, 3 * a.frames // 4)]
    r = host(args)
    ok = r.returncode == 0 and 'GL state OK' in r.stdout and 'IMMINENCE: ' not in r.stderr
    msg = '' if ok else (r.stderr + r.stdout)[-1500:]
    res = dict(ok=ok, msg=msg)
    if ok and a.cost:
        # time the full HD picture against a tiny one with the same number of frames: the difference is the per-pixel work
        def timed(size, n):
            t0 = time.time(); rr = host([so, '--style', str(si), '--size', size, '--frames', str(n), '--shots', str(n - 1), '--out', os.path.join(a.out, '_cost_' + tag)] +
                                        (['--progress', '0.5', '--sourceB', 'loop'] if kind == 'mixer' else []))
            return time.time() - t0
        big = timed('1920x1080', 12); small = timed('64x36', 12)
        res['ms_per_frame_sw'] = round(max(big - small, 0) / 12 * 1000, 1)
    return tag, res

jobs = []
for fam in fams:
    so = os.path.join(a.build, 'IMMINENCE_Ev%s.so' % fam)
    styles = [c for c in cat if c['file'] == 'IMMINENCE_Ev' + fam]
    for si, c in enumerate(styles):
        jobs.append((fam, so, si, c['style'], c['kind']))

results = {}
with ThreadPoolExecutor(a.jobs) as ex:
    for tag, res in ex.map(run_style, jobs):
        results[tag] = res
        if not res['ok']: problems.append((tag, res['msg']))
        if 'ms_per_frame_sw' in res: cost[tag] = res['ms_per_frame_sw']

from PIL import Image, ImageDraw
for fam in fams:
    styles = [c for c in cat if c['file'] == 'IMMINENCE_Ev' + fam]
    cols = 4; W, H = 360, 203
    rows = (len(styles) + cols - 1) // cols
    sheet = Image.new('RGB', (cols * W, rows * (H + 18)), (16, 16, 16))
    d = ImageDraw.Draw(sheet)
    for si, c in enumerate(styles):
        tag = '%s_%02d' % (fam, si)
        x, y = (si % cols) * W, (si // cols) * (H + 18)
        shot = os.path.join(a.out, '%s_f%03d.png' % (tag, a.frames - 1 if c['kind'] != 'mixer' else a.frames // 2))
        if os.path.exists(shot): sheet.paste(Image.open(shot).convert('RGB').resize((W, H)), (x, y))
        ok = results[tag]['ok']
        extra = (' %.0fms' % cost[tag]) if tag in cost else ''
        d.text((x + 4, y + H + 3), '%d %s%s%s' % (si, c['style'], extra, '' if ok else '  FAILED'), fill=(255, 230, 80) if ok else (255, 60, 60))
    sheet.save(os.path.join(a.out, 'sheet_%s.png' % fam))
    nbad = sum(1 for si in range(len(styles)) if not results['%s_%02d' % (fam, si)]['ok'])
    print('%-14s %2d styles  %s' % (fam, len(styles), 'ok' if not nbad else '%d FAILED' % nbad))
if a.cost:
    json.dump(cost, open(cpath, 'w'), indent=1, sort_keys=True)
for t, m in problems:
    print('PROBLEM', t, m)
sys.exit(1 if problems else 0)
