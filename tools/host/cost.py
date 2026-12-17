#!/usr/bin/env python3
"""Rank every style of every plugin by how long one frame takes, using the Linux test host.

  DISPLAY=:99 python3 tools/host/cost.py build/linux [size, default 960x540] [frames, default 10]

On the build machine the test host draws with the CPU (no graphics card), so the numbers are only useful to compare
the effects with each other: a style that takes three times longer here will be roughly three times heavier on a
graphics card too. The real number on the show PC is shown in each effect's Quality control (GPU ... ms).
Prints a table sorted from heaviest to lightest and writes it next to the build as gpu-cost.csv.
"""
import os, re, statistics, subprocess, sys

B = sys.argv[1]
size = sys.argv[2] if len(sys.argv) > 2 else '960x540'
frames = int(sys.argv[3]) if len(sys.argv) > 3 else 10
HOST = os.path.join(B, 'imhost')
env = dict(os.environ, IMHOST_TIMES='1')
env.setdefault('IMMINENCE_DOCS', '/tmp/imminence-no-docs')
env.setdefault('IMMINENCE_TEST_CLOCK', '10')
env.setdefault('IMMINENCE_TEST_DT', '0.0333333')

def run(args):
    for _ in range(3):
        r = subprocess.run([HOST] + args, capture_output=True, text=True, env=env)
        if 'glfw init failed' not in r.stderr:
            return r
    return r

rows = []
for so in sorted(f for f in os.listdir(B) if f.startswith('IMMINENCE_') and f.endswith('.so')):
    path = os.path.join(B, so)
    lst = run([path, '--list', '--frames', '1', '--size', size, '--out', '/tmp/_cost_list']).stdout
    head = next((l for l in lst.splitlines() if ' type=' in l and 'params=' in l), '')
    m = re.search(r'^\s*\d+ Style .*?value=(.*?) \((\d+) choices\)', lst, re.M)
    n = int(m.group(2)) if m else 1
    mixer = 'type=2' in head
    plugin = head.split('  (')[0]
    for s in range(n):
        args = [path, '--frames', str(frames), '--size', size, '--out', '/tmp/_cost']
        if n > 1:
            args += ['--style', str(s)]
        if mixer:
            args += ['--progress', '0.5']
        r = run(args)
        # the first frames include start-up work (shaders, first upload): leave them out
        t = [float(v) for f, v in re.findall(r'^frame (\d+): ([\d.]+) ms', r.stdout, re.M) if int(f) >= 2]
        ms = statistics.median(t) if t else float('nan')
        rows.append((ms, plugin, s, r.returncode))
        print('%-18s style %-2d %8.1f ms' % (plugin, s, ms), flush=True)

rows.sort(key=lambda x: -x[0] if x[0] == x[0] else 0)
with open(os.path.join(B, 'gpu-cost.csv'), 'w') as f:
    f.write('plugin,style,ms_per_frame_cpu_renderer\n')
    for ms, p, s, rc in rows:
        f.write('%s,%d,%.2f\n' % (p, s, ms))
print('\nheaviest first:')
for ms, p, s, rc in rows:
    print('%8.1f ms  %s style %d%s' % (ms, p, s, '' if rc == 0 else '  (run failed)'))
