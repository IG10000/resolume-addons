#!/usr/bin/env python3
"""Generate the IMMINENCE Events pack (the plugins whose names start with IMMINENCE_Ev) from tools/gen/events/*.json.

This is separate from generate.py on purpose: it never touches the original 43 plugins. It reuses the same shader
prelude and main() (from tools/gen/effects.json) and the same plugin base (src/core/ImPlugin), so every crash-safety
fix to the base applies to these plugins too.

  python3 tools/gen/generate_events.py            # everything
  python3 tools/gen/generate_events.py --check    # also fail on any spec problem without writing (used by tests)

One .fx file per plugin (family) in tools/gen/events/. The fields below are given as JSON on '@family {...}' and
'@style {...}' lines (one line each; numbers need a leading zero: 0.5, not .5); the GLSL follows each line as plain text.
An optional '@common' block (GLSL) after the @family line is shared by every style. Shape of the fields:
{
  "family": "Beams",              # file name part: src/plugins/EvBeams.cpp -> IMMINENCE_EvBeams.dll
  "fid": "IEBM",                  # 4 character FFGL id, unique across ALL IMMINENCE plugins
  "name": "IM Beams",             # shown in Arena, 16 characters at most
  "kind": "effect" | "source" | "mixer",
  "group": "Beams & Light",       # the category in the guide
  "desc": "IMMINENCE: ...",
  "features": "0",                # optional IM_F_* flags (e.g. "IM_F_COLOR")
  "common": "...glsl...",         # optional helpers shared by every style of this family
  "styles": [ {
      "id": "bm-sky", "label": "Sky Trackers", "desc": "one plain sentence",
      "events": [1, 2, 13],        # the event types (1..20, see docs/EVENTS-RESEARCH) it is made for
      "weight": "light" | "medium" | "heavy",
      "params": [ ["Speed", 0.4],                          # slider, default 0..1 -> uP0
                  ["Beams", 4, {"ints": [2, 12]}],         # dropdown of whole numbers: default is the INDEX
                  ["Mode", 0, {"steps": ["A", "B", "C"]}], # dropdown of labels: default is the INDEX
                  ["Safe flash", 1, "toggle"] ],           # on/off
      "glsl": "vec3 fx(vec2 uv){ ... }"
  } ]
}
In the shader: slider uPk; ints -> irange(uPk, a, b); steps -> opt(uPk, n); toggle -> uPk > .5
"""
import glob, json, os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
SRC = json.load(open(os.path.join(ROOT, 'tools', 'gen', 'effects.json')))
EVDIR = os.path.join(ROOT, 'tools', 'gen', 'events')
LIB = open(os.path.join(EVDIR, 'lib.glsl')).read()
MIXLIB = '''
vec4 TA(vec2 uv){return texture(uSrc,uv);}
vec4 TB(vec2 uv){return texture(uSrc2,uv);}
vec4 TAl(vec2 uv,float l){return textureLod(uSrc,uv,l);}
vec4 TBl(vec2 uv,float l){return textureLod(uSrc2,uv,l);}
// transition position 0..1 (Arena moves it during the transition)
float prog(){return clamp(uProgress,0.,1.);}
float ease3(float x){return x<.5?4.*x*x*x:1.-pow(-2.*x+2.,3.)/2.;}
'''
# FFGL ids already used by the original pack (read from generate.py so the two can never collide)
GEN_PY = open(os.path.join(ROOT, 'tools', 'gen', 'generate.py')).read()
USED_IDS = set(re.findall(r"\('\w+', '(\w{4})', '", GEN_PY))
ORIG_FAMS = set(re.findall(r"^\s*\('(\w+)', '\w{4}', '", GEN_PY, re.M))

PRELUDE = SRC['PRELUDE']
head = '#version 300 es\nprecision highp float;\nprecision highp sampler2DArray;\n'
assert PRELUDE.startswith(head)
PRELUDE = '#version 410 core\n#define IM_PLUGIN 1\n' + PRELUDE[len(head):]
PRELUDE = PRELUDE.replace('uniform float uP15;\n', 'uniform float uP15;\nuniform float uBeatAmt;\nuniform float uProgress;\n')
PRELUDE = PRELUDE.replace('float kick(){return exp(-uBeat*5.);}', 'float kick(){return exp(-uBeat*5.)*uBeatAmt;}')
assert 'uBeatAmt;}' in PRELUDE
MAIN = SRC['MAIN']

def chunks(s, n=6000):
    out = []
    while s:
        cut = s[:n]
        if len(s) > n:
            k = cut.rfind('\n')
            if k > 0: cut = s[:k + 1]
        out.append(cut); s = s[len(cut):]
    return out

def cstr(s): return '"' + s.replace('\\', '\\\\').replace('"', '\\"') + '"'
def raw(s):
    assert ')IMSH' not in s
    return 'R"IMSH(' + s + ')IMSH"'
def ident(s): return re.sub(r'[^A-Za-z0-9]', '_', s)

def flags_for(body):
    f = []
    if 'uPrev' in body or 'prevf(' in body: f.append('IM_FEEDBACK')
    if 'hist(' in body or 'uHist' in body: f.append('IM_HISTORY')
    if 'uText' in body or 'wordAt(' in body: f.append('IM_TEXT')
    if 'uSrc2' in body or 'TB(' in body or 'TBl(' in body: f.append('IM_SECOND')
    return ' | '.join(f) if f else '0'

def control(p):
    """-> (label, kind, default float or index, labels, values)"""
    name, d = p[0], p[1]
    spec = p[2] if len(p) > 2 else None
    if spec is None: return name, 'slider', float(d), None, None
    if spec == 'toggle': return name, 'toggle', 1.0 if d else 0.0, None, None
    if isinstance(spec, dict) and 'ints' in spec:
        a, b = spec['ints']; fmt = spec.get('fmt', '{}')
        return name, 'option', int(d), [fmt.format(n) for n in range(a, b + 1)], [(n - a) / (b - a) for n in range(a, b + 1)]
    if isinstance(spec, dict) and 'steps' in spec:
        L = spec['steps']; n = len(L)
        return name, 'option', int(d), L, [(k + .5) / n for k in range(n)]
    raise ValueError('bad control spec %r' % (p,))

def write(path, text):
    """write only when changed, atomically (several test runs may generate at the same time)"""
    if os.path.exists(path) and open(path).read() == text: return
    tmp = path + '.tmp%d' % os.getpid()
    open(tmp, 'w').write(text); os.replace(tmp, path)

def parse_fx(fn):
    """A .fx file: '@family {json}' line, optional '@common' block, then '@style {json}' lines each followed by its GLSL."""
    F = None; cur = None; common = []
    for ln, line in enumerate(open(fn).read().split('\n'), 1):
        if line.startswith('@family '):
            F = json.loads(line[8:]); F['styles'] = []; cur = common
        elif line.strip() == '@common':
            cur = common
        elif line.startswith('@style '):
            try: S = json.loads(line[7:])
            except Exception as e: raise SystemExit('%s:%d: %s' % (os.path.basename(fn), ln, e))
            S['_glsl'] = []; F['styles'].append(S); cur = S['_glsl']
        else:
            if cur is None:
                if line.strip(): raise SystemExit('%s:%d: text before @family' % (os.path.basename(fn), ln))
                continue
            cur.append(line)
    if F is None: raise SystemExit('%s: no @family line' % os.path.basename(fn))
    if F.get('family') != os.path.basename(fn)[:-3]: raise SystemExit('%s: family must match the file name' % os.path.basename(fn))
    F['common'] = '\n'.join(common)
    for S in F['styles']: S['glsl'] = '\n'.join(S.pop('_glsl'))
    return F

def only():
    for i, x in enumerate(sys.argv):
        if x == '--only' and i + 1 < len(sys.argv): return set(sys.argv[i + 1].split(','))
    return None

def load():
    fams = []; o = only()
    for fn in sorted(glob.glob(os.path.join(EVDIR, '*.fx'))):
        if o is not None and os.path.basename(fn)[:-3] not in o: continue
        try: fams.append(parse_fx(fn))
        except json.JSONDecodeError as e: raise SystemExit('%s: %s' % (os.path.basename(fn), e))
    fams.sort(key=lambda f: (f.get('order', 999), f['family']))
    return fams

def validate(fams):
    errs = []; ids = {}; sids = {}
    for F in fams:
        fn = F.get('family', '?')
        for k in ('family', 'fid', 'name', 'kind', 'group', 'desc', 'styles'):
            if k not in F: errs.append('%s: missing %s' % (fn, k))
        if len(F.get('name', '')) > 16: errs.append('%s: name longer than 16: %s' % (fn, F['name']))
        if not re.fullmatch(r'[A-Z0-9]{4}', F.get('fid', '')): errs.append('%s: bad fid' % fn)
        if F.get('fid') in USED_IDS: errs.append('%s: fid %s used by the original pack' % (fn, F['fid']))
        if F.get('fid') in ids: errs.append('%s: fid %s also used by %s' % (fn, F['fid'], ids[F['fid']]))
        ids[F.get('fid')] = fn
        if fn in ORIG_FAMS or ('Ev' + fn) in ORIG_FAMS: errs.append('%s: family name clashes' % fn)
        if F.get('kind') not in ('effect', 'source', 'mixer'): errs.append('%s: bad kind' % fn)
        for S in F.get('styles', []):
            sid = S.get('id', '?')
            if sid in sids: errs.append('%s: style id %s also in %s' % (fn, sid, sids[sid]))
            sids[sid] = fn
            for k in ('id', 'label', 'desc', 'events', 'weight', 'params', 'glsl'):
                if k not in S: errs.append('%s/%s: missing %s' % (fn, sid, k))
            if S.get('weight') not in ('light', 'medium', 'heavy'): errs.append('%s/%s: bad weight' % (fn, sid))
            if len(S.get('params', [])) > 16: errs.append('%s/%s: more than 16 controls' % (fn, sid))
            if 'vec3 fx(vec2 uv)' not in S.get('glsl', ''): errs.append('%s/%s: no vec3 fx(vec2 uv)' % (fn, sid))
            for e in S.get('events', []):
                if not (1 <= e <= 20): errs.append('%s/%s: bad event %r' % (fn, sid, e))
            for p in S.get('params', []):
                try:
                    lab, kind, d, L, V = control(p)
                    if kind == 'option' and not (0 <= d < len(L)): errs.append('%s/%s: default index out of range for %s' % (fn, sid, lab))
                except Exception as e: errs.append('%s/%s: %s' % (fn, sid, e))
    return errs

POWFIX = {'2': 'pw2', '3': 'pw3'}

def fix_pow(code):
    """pow(x,2.) and pow(x,3.) become x*x and x*x*x: GLSL leaves pow undefined for a negative x, and some GPUs
    return NaN there (a squared distance inside exp(-...) is the usual case). Other powers are left alone."""
    out = []; i = 0
    while True:
        j = code.find('pow(', i)
        if j < 0: out.append(code[i:]); break
        if j > 0 and (code[j - 1].isalnum() or code[j - 1] == '_'):
            out.append(code[i:j + 4]); i = j + 4; continue
        depth = 0; k = j + 4; comma = -1
        while k < len(code):
            c = code[k]
            if c == '(': depth += 1
            elif c == ')':
                if depth == 0: break
                depth -= 1
            elif c == ',' and depth == 0: comma = k
            k += 1
        arg = code[j + 4:comma].strip() if comma > 0 else ''
        ex = code[comma + 1:k].strip().rstrip('0').rstrip('.') if comma > 0 else ''
        if comma > 0 and ex in POWFIX:
            out.append(code[i:j] + POWFIX[ex] + '(' + fix_pow(arg) + ')'); i = k + 1
        else:
            out.append(code[i:j + 4]); i = j + 4
    return ''.join(out)

def body_of(F, S):
    b = LIB + (MIXLIB if F['kind'] == 'mixer' else '') + fix_pow((F.get('common') or '') + '\n' + S['glsl'])
    return b

def main():
    fams = load()
    errs = validate(fams)
    if errs:
        print('\n'.join(errs)); raise SystemExit(1)
    if '--check' in sys.argv:
        print('ok', len(fams), 'plugins', sum(len(f['styles']) for f in fams), 'styles'); return
    GEN = os.path.join(ROOT, 'src', 'generated'); PLUG = os.path.join(ROOT, 'src', 'plugins')
    catalog = []
    for F in fams:
        fname = 'Ev' + F['family']
        lines = ['// Generated by tools/gen/generate_events.py from tools/gen/events/%s.json. Do not edit by hand.' % F['family'],
                 '#pragma once', '#include "core/ImDefs.h"', '']
        rows = []
        for S in F['styles']:
            sym = ident(fname + '_' + S['id'])
            own = (F.get('common') or '') + S['glsl']
            lines.append('static const char* const kSrc_%s[] = {' % sym)
            for c in chunks(body_of(F, S)): lines.append('  ' + raw(c) + ',')
            lines.append('  nullptr };')
            prow = []
            for pi, p in enumerate(S['params']):
                lab, kind, d, L, V = control(p)
                if kind == 'option':
                    osym = 'kOpt_%s_%d' % (sym, pi)
                    lines.append('static const char* const %s_l[] = {%s};' % (osym, ', '.join(cstr(x) for x in L)))
                    lines.append('static const float %s_v[] = {%s};' % (osym, ', '.join('%.6ff' % v for v in V)))
                    prow.append('  { %s, %d, IM_OPTION, %d.0f, %d, %s_l, %s_v, IM_LR_NONE }' % (cstr(lab), pi, d, len(L), osym, osym))
                elif kind == 'toggle':
                    prow.append('  { %s, %d, IM_TOGGLE, %.1ff, 0, nullptr, nullptr, IM_LR_NONE }' % (cstr(lab), pi, d))
                else:
                    prow.append('  { %s, %d, IM_SLIDER, %.4ff, 0, nullptr, nullptr, IM_LR_NONE }' % (cstr(lab), pi, d))
            lines.append('static const ImParamDef kPar_%s[] = {' % sym)
            lines.append(',\n'.join(prow) if prow else '  { "unused", 15, IM_SLIDER, 0.0f, 0, nullptr, nullptr, IM_LR_NONE }')
            lines.append('};')
            rows.append('  { %s, %s, kSrc_%s, kPar_%s, %d, %s, nullptr, 0, nullptr, nullptr, 0 }' % (
                cstr(S['label']), cstr(S['desc']), sym, sym, len(prow), flags_for(own)))
            catalog.append(dict(plugin=F['name'], file='IMMINENCE_%s' % fname, group=F['group'], kind=F['kind'], style=S['label'],
                                id=S['id'], desc=S['desc'], events=S['events'], weight=S['weight'],
                                controls=[control(p)[0] for p in S['params']]))
        lines.append('static const ImStyleDef kStyles_%s[] = {' % fname)
        lines.append(',\n'.join(rows)); lines.append('};')
        kc = {'effect': 'IM_KIND_EFFECT', 'source': 'IM_KIND_SOURCE', 'mixer': 'IM_KIND_MIXER'}[F['kind']]
        lines.append('static const ImFamilyDef kFamily = { %s, %s, %s, %s, kStyles_%s, %d, %s, %d };' % (
            cstr(F['fid']), cstr(F['name']), cstr(F['desc']), kc, fname, len(F['styles']), F.get('features', '0'), F.get('history', 0)))
        write(os.path.join(GEN, fname + '.inc'), '\n'.join(lines) + '\n')
        CATD = os.path.join(ROOT, 'build', 'evcat'); os.makedirs(CATD, exist_ok=True)
        write(os.path.join(CATD, F['family'] + '.json'), json.dumps([c for c in catalog if c['file'] == 'IMMINENCE_' + fname], indent=1))
    # the plugin list and the tiny .cpp files come from the file names alone, so a half-written file of another family
    # never breaks this build (--only regenerates just some families while others are being written)
    names = sorted(os.path.basename(fn)[:-3] for fn in glob.glob(os.path.join(EVDIR, '*.fx')))
    for nm in names:
        write(os.path.join(PLUG, 'Ev' + nm + '.cpp'), '// Generated by tools/gen/generate_events.py. Do not edit by hand.\n'
              '#include "core/ImPlugin.h"\n#include "generated/Ev%s.inc"\nIM_DEFINE_PLUGIN( kFamily )\n' % nm)
    write(os.path.join(GEN, 'plugins_events.cmake'), '# Generated by tools/gen/generate_events.py\nlist(APPEND IM_PLUGINS\n' +
          '\n'.join('  Ev' + nm for nm in names) + '\n)\n')
    # standalone shaders, for checking with a GLSL compiler (for the families generated in this run)
    VAL = os.path.join(ROOT, 'build', 'shader-check-events'); os.makedirs(VAL, exist_ok=True)
    for F in fams:
        for S in F['styles']:
            write(os.path.join(VAL, 'Ev%s__%s.frag' % (F['family'], S['id'])), PRELUDE + body_of(F, S) + MAIN)
    if only() is not None:
        print('events (only %s): %d plugins, %d styles' % (','.join(sorted(only())), len(fams), len(catalog))); return
    write(os.path.join(GEN, 'catalog_events.json'), json.dumps(catalog, indent=1) + '\n')
    print('events: %d plugins, %d styles' % (len(fams), len(catalog)))

if __name__ == '__main__':
    main()
