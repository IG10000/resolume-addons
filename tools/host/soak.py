#!/usr/bin/env python3
"""Long-show soak test: does anything jump, drift, leak or error after hours of running?

  DISPLAY=:99 IMMINENCE_KEY_FILE=key.txt python3 tools/host/soak.py build/linux [plugin-filter] [--old]

Hours of running are simulated by starting the plugin clocks late (IMMINENCE_TEST_CLOCK) and stepping them by an
exact 1/30 s per frame (IMMINENCE_TEST_DT). Three checks, for every style of every plugin:

  A. Clock restarts. The clocks start just before 1 hour / 4096 beats, where v1.0.9 restarted them. The picture
     change from one frame to the next across that moment must look like any other frame-to-frame change.
     --old turns the v1.0.9 restarts back on (IMMINENCE_TEST_OLDWRAP) to show this check catches them.
  B. Precision after 8 and 12 hours. Motion must stay as smooth as at the start of the show: the frame-to-frame
     change is compared with the same effect 10 seconds in, allowing for how much it varies anyway (20 minutes in).
  C. Memory and errors over long runs: 1200 frames with style changes and pauses. Process memory (which on the
     software renderer holds every texture) must not grow after the first round of styles; no GL error, ever.
"""
import os, re, subprocess, sys, statistics, tempfile
import numpy as np
from PIL import Image

args = [a for a in sys.argv[1:] if not a.startswith('--')]
OLD = '--old' in sys.argv
build = args[0]
flt = args[1] if len(args) > 1 else ''
host = os.path.join(build, 'imhost')
plugins = sorted(f for f in os.listdir(build) if f.startswith('IMMINENCE_') and f.endswith('.so') and flt in f)
tmp = tempfile.mkdtemp(prefix='soak')
BPM = 124.0
FPS = 30.0
problems, lines = [], []


def call(argv, env_extra):
    env = dict(os.environ)
    env.update(env_extra)
    for _ in range(4):  # the virtual display occasionally refuses a connection
        r = subprocess.run(argv, capture_output=True, text=True, env=env)
        if 'glfw init failed' not in r.stderr:
            return r
    return r


def info(path):
    r = call([host, path, '--list', '--frames', '1', '--out', os.path.join(tmp, '_l')], {})
    first = r.stdout.splitlines()[0]
    m = re.search(r'^\s*(\d+) Style .*\((\d+) choices\)', r.stdout, re.M)
    return (int(m.group(1)), int(m.group(2))) if m else (-1, 1), 'type=2' in first


def frames(path, style, mixer, clock, n, size, tag, extra=None):
    out = os.path.join(tmp, tag)
    argv = [host, path, '--frames', str(n), '--shots', ','.join(map(str, range(n))), '--out', out, '--size', size,
            '--bpm', str(BPM)]
    if style is not None:
        argv += ['--style', str(style)]
    if mixer:
        argv += ['--progress', '0.5']
    env = {'IMMINENCE_TEST_CLOCK': clock, 'IMMINENCE_TEST_DT': repr(1.0 / FPS)}
    if OLD:
        env['IMMINENCE_TEST_OLDWRAP'] = '1'
    r = call(argv + (extra or []), env)
    imgs = []
    for f in range(n):
        p = '%s_f%03d.png' % (out, f)
        imgs.append(np.asarray(Image.open(p).convert('RGB'), dtype=np.float32) if os.path.exists(p) else None)
        if os.path.exists(p):
            os.remove(p)
    return r, imgs


def diffs(imgs):
    return [float(np.mean(np.abs(imgs[f] - imgs[f - 1]))) for f in range(1, len(imgs))]  # d[i] = change into frame i+1


def errs(r):
    e = [l for l in r.stderr.splitlines() if 'GLERROR' in l or 'STATE' in l or 'IMMINENCE: ' in l]
    if r.returncode != 0:
        e.append('exit code %d' % r.returncode)
    return e


worst_jump, worst_prec = [], []
for so in plugins:
    path = os.path.join(build, so)
    name = so[len('IMMINENCE_'):-3]
    (style_idx, nstyles), mixer = info(path)
    for s in range(nstyles):
        style = s if nstyles > 1 else None
        tag = '%s_%d' % (name, s)

        # A. across the old restart moments. Time: 3599 s + f/30 passes 3600 at frame 30. Beats: 1023 bars = 4092
        # beats, plus the host's own beats (f/30 * 124/60), passes 4096 between frames 58 and 59.
        r, imgs = frames(path, style, mixer, '3599.0,1023', 90, '192x108', tag + 'A')
        e = errs(r)
        if any(i is None for i in imgs):
            problems.append((tag, 'A: missing frames ' + '; '.join(e)))
            continue
        d = diffs(imgs)
        # control: the same frames 10 s into the show, on the same beat of the bar, so a beat-timed cut that happens
        # anyway on that frame is not mistaken for a jump
        rc, ctrl = frames(path, style, mixer, '10,3', 90, '192x108', tag + 'Ac')
        dc = diffs(ctrl) if all(i is not None for i in ctrl) else [0.0] * len(d)
        def score(i):  # change across the moment, against the normal change on that frame
            around = [d[k] for k in range(max(0, i - 12), min(len(d), i + 13)) if abs(k - i) > 1]
            ref = max(statistics.median(around), dc[i], 0.15)
            return d[i] / ref
        tA, bA = score(29), score(58)  # d[29]: frame 29 -> 30; d[58]: frame 58 -> 59
        worst_jump.append((max(tA, bA), tag, tA, bA))
        if max(tA, bA) > 4.0:
            problems.append((tag, 'A: jump at the %s restart (%.1fx the normal change)' % ('time' if tA >= bA else 'beat', max(tA, bA))))
        if e:
            problems.append((tag, 'A: ' + '; '.join(e[:3])))

        # B. precision: frame-to-frame motion 8 h and 12 h in, against 10 s in.
        res = {}
        for label, clock in (('10s', '10,0'), ('20m', '1200,%d' % (1200 * BPM / 60 / 4)), ('8h', '28800,%d' % (28800 * BPM / 60 / 4)), ('12h', '43200,%d' % (43200 * BPM / 60 / 4))):
            r, imgs = frames(path, style, mixer, clock, 31, '320x180', tag + 'B' + label)
            if any(i is None for i in imgs):
                problems.append((tag, 'B %s: missing frames' % label))
                break
            d = diffs(imgs)
            # jitter: how much each frame step differs from the average of its neighbours (smooth motion: small)
            jit = [abs(d[k] - 0.5 * (d[k - 1] + d[k + 1])) for k in range(1, len(d) - 1)]
            res[label] = (statistics.mean(d), statistics.mean(jit), float(np.std(imgs[-1])))
            e = errs(r)
            if e:
                problems.append((tag, 'B %s: ' % label + '; '.join(e[:3])))
        if len(res) == 4:
            m0, j0, s0 = res['10s']
            # how much the effect varies anyway between two normal moments of a show (10 s and 20 min in): the hours-in
            # runs may differ by that much, plus a margin, before it counts as a precision problem
            jn = (res['20m'][1] + 0.05) / (j0 + 0.05)
            sn = (res['20m'][2] + 1.0) / (s0 + 1.0)
            jlim = max(2.0, 1.5 * max(jn, 1 / jn))
            slim = max(1.6, 1.5 * max(sn, 1 / sn))
            for label in ('8h', '12h'):
                m1, j1, s1 = res[label]
                jr = (j1 + 0.05) / (j0 + 0.05)           # jitter ratio, with a floor so still pictures don't divide by 0
                sr = (s1 + 1.0) / (s0 + 1.0)              # picture contrast ratio (a broken hash or noise goes flat/blocky)
                worst_prec.append((max(jr / jlim * 2, max(sr, 1 / sr) / slim * 1.6), tag, label, jr, sr, jn, sn))
                if jr > jlim or max(sr, 1 / sr) > slim:
                    problems.append((tag, 'B %s: jitter x%.2f, contrast x%.2f against 10 s in (20 min in: x%.2f, x%.2f)' % (label, jr, sr, jn, sn)))

    # C. memory and errors over a long run, with style changes every 100 frames and two pauses.
    at = []
    if style_idx >= 0 and nstyles > 1:
        at = sum([['--at', '%d:%d=%d' % (k * 100, style_idx, (k % nstyles))] for k in range(1, 12)], [])
    extra = at + ['--pause', '450:1500', '--pause', '900:1500']
    env = {'IMHOST_RSS': '1', 'IMMINENCE_TEST_DT': repr(1.0 / FPS)}
    argv = [host, path, '--frames', '1200', '--shots', '1199', '--size', '320x180', '--out', os.path.join(tmp, name + 'C')]
    if mixer:
        argv += ['--progress', '0.5']
    r = call(argv + extra, env)
    rss = [(int(a), int(b)) for a, b in re.findall(r'rss (\d+): (\d+) KB', r.stdout)]
    e = errs(r)
    if e:
        problems.append((name, 'C: ' + '; '.join(e[:3])))
    # after every style has been seen once (and its pass textures made), memory must stay flat
    settle = (nstyles + 1) * 100 if nstyles > 1 else 100
    after = [kb for f, kb in rss if f >= min(settle, 1000)]
    # settled level at the end against the settled level after warm-up (medians, so one allocator blip is not a leak)
    growth = (statistics.median(after[-4:]) - statistics.median(after[:4])) / 1024.0 if len(after) >= 8 else float('nan')
    lines.append('%-14s %2d style(s)  memory %6.1f MB -> %6.1f MB, growth after warm-up %+.1f MB%s' % (
        name, nstyles, rss[0][1] / 1024.0 if rss else 0, rss[-1][1] / 1024.0 if rss else 0, growth, '' if not e else '  ERRORS'))
    if not (growth <= 2.0):
        problems.append((name, 'C: memory grew %.1f MB after warm-up' % growth))
    print(lines[-1], flush=True)

print()
print('A. worst change across the old restart moments (x the normal frame change; >4 = a visible jump):')
for v, tag, tA, bA in sorted(worst_jump, reverse=True)[:8]:
    print('   %-18s time %.2f  beat %.2f' % (tag, tA, bA))
print('B. worst motion jitter / contrast after hours, against 10 s in (1.00 = identical; 20 min in shows the normal variation):')
for v, tag, label, jr, sr, jn, sn in sorted(worst_prec, reverse=True)[:8]:
    print('   %-18s %-3s jitter x%.2f  contrast x%.2f   (20 min in: x%.2f, x%.2f)' % (tag, label, jr, sr, jn, sn))
print('%d style runs, %d plugins%s' % (len(worst_jump), len(plugins), '  (OLD restarts ON)' if OLD else ''))
for p in problems:
    print('PROBLEM', *p)
print('SOAK %s' % ('FAILED (%d problems)' % len(problems) if problems else 'PASSED'))
sys.exit(1 if problems else 0)
