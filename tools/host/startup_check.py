#!/usr/bin/env python3
"""Start every plugin the way Arena does while it opens, at a show-size composition, and check that starting is light.

  DISPLAY=:99 python3 tools/host/startup_check.py build/linux [size, default 6420x1682]

For each plugin: start an instance (FF_INSTANTIATE_GL) at the given size, then draw one frame. The plugin's own log
(IMMINENCE_LOG) must show that no look was prepared (shader compiled) or drawn while the instance was starting; looks
are prepared only when first shown. Starting must also be quick. Before Dec 24 2026 every plugin compiled and drew
all of its looks at full size while starting, which this check reports as a problem.
"""
import os, re, subprocess, sys, tempfile

B = sys.argv[1]
size = sys.argv[2] if len(sys.argv) > 2 else '6420x1682'
limit_ms = float(os.environ.get('STARTUP_LIMIT_MS', '500'))
host = os.path.join(B, 'imhost')
problems = []
plugins = sorted(f for f in os.listdir(B) if f.startswith('IMMINENCE_') and f.endswith('.so'))
for so in plugins:
    log = tempfile.NamedTemporaryFile(delete=False, suffix='.txt').name
    env = dict(os.environ, IMHOST_TIMES='1', IMMINENCE_LOG=log)
    env.setdefault('IMMINENCE_DOCS', '/tmp/imminence-no-docs')
    for _ in range(3):
        r = subprocess.run([host, os.path.join(B, so), '--frames', '1', '--size', size, '--out', '/tmp/_startup'],
                           capture_output=True, text=True, env=env)
        if 'glfw init failed' not in r.stderr:
            break
    m = re.search(r'instantiate: ([\d.]+) ms', r.stdout)
    ms = float(m.group(1)) if m else float('nan')
    lines = open(log, encoding='utf-8', errors='replace').read().splitlines()
    os.unlink(log)
    starting = False
    early = []
    for l in lines:
        if 'starting an instance' in l:
            starting = True
        elif 'instance started' in l or 'instance could not start' in l:
            starting = False
        elif starting and 'preparing' in l:
            early.append(l.split(': ', 1)[-1])
    why = []
    if r.returncode != 0:
        why.append('host exit code %d' % r.returncode)
    if early:
        why.append('%d look(s) prepared while starting' % len(early))
    if not (ms <= limit_ms):
        why.append('starting took %.0f ms (limit %.0f)' % (ms, limit_ms))
    print('%-32s start %8.1f ms  %s' % (so, ms, 'PROBLEM: ' + ', '.join(why) if why else 'ok'), flush=True)
    if why:
        problems.append(so)
print()
if problems:
    print('%d of %d plugins do heavy work while starting: %s' % (len(problems), len(plugins), ' '.join(problems)))
    sys.exit(1)
print('All %d plugins start without preparing or drawing any look (size %s)' % (len(plugins), size))
