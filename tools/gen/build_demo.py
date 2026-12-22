#!/usr/bin/env python3
"""Builds preview/demo.html: one browser page that shows every IMMINENCE look working.

It starts from preview/index.html (the FX Lab: the 43 original plugins' looks and their engine) and adds the
284 looks of the Events pack (tools/gen/events/*.fx) with the same shader code the plugins use, so what you see
is the same maths that runs in Arena. It also adds: filters by pack, event type, kind and weight, a search box,
each look's measured GPU weight, the device camera as a source, a "show over the picture" view for sources,
transition controls, and an automatic resolution that keeps phones smooth.

    python3 tools/gen/build_demo.py            # writes preview/demo.html
"""
import ast, csv, json, os, re, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.dirname(__file__))
import generate_events as GE   # noqa: E402  (load(), control(), fix_pow() and LIB come from the plugin generator)

LAB = open(os.path.join(ROOT, 'preview', 'index.html')).read()
GEN_PY = open(os.path.join(ROOT, 'tools', 'gen', 'generate.py')).read()
EVCAT = open(os.path.join(ROOT, 'tools', 'gen', 'events_catalogue.py')).read()
COST = json.load(open(os.path.join(ROOT, 'tools', 'gen', 'events', 'cost.json')))
TYPICAL_MS = 30.25   # median time of the original looks in tools/host/cost.py (same scale as docs/GPU-COST.md)


def literal(src, name):
    tree = ast.parse(src)
    for node in tree.body:
        if isinstance(node, ast.Assign) and any(getattr(t, 'id', None) == name for t in node.targets):
            return ast.literal_eval(node.value)
    raise SystemExit('could not read %s' % name)


def weight_of(x):
    return 'light' if x < 1.5 else 'medium' if x < 3 else 'heavy'


def js_tpl(s):
    """A JS template literal holding GLSL."""
    return '`' + s.replace('\\', '\\\\').replace('`', '\\`').replace('${', '\\${') + '`'


# ---- the original 43 plugins: which plugin each look lives in, its kind and its measured cost ----
FAMILIES = literal(GEN_PY, 'FAMILIES')
EVENT_NAMES = literal(EVCAT, 'EVENTS')
ms = {}
cpath = os.path.join(ROOT, 'build', 'full', 'gpu-cost.csv')
if os.path.exists(cpath):
    for row in csv.DictReader(open(cpath)):
        ms[(row['plugin'], int(row['style']))] = float(row['ms_per_frame_cpu_renderer'])
orig = {}
for fam in FAMILIES:
    name, kind, looks = fam[2], fam[3], fam[5]
    for si, (lid, label) in enumerate(looks):
        o = orig.setdefault(lid, {'plugins': [], 'kinds': [], 'cost': None})
        o['plugins'].append(name + ' > ' + label if len(looks) > 1 else name)
        o['kinds'].append(kind)
        c = ms.get((name, si))
        if c is not None:
            x = round(c / TYPICAL_MS, 1)
            o['cost'] = x if o['cost'] is None else max(o['cost'], x)
ORIG_INFO = {}
for lid, o in orig.items():
    kind = 'effect' if 'effect' in o['kinds'] else o['kinds'][0]
    d = {'plugins': o['plugins'], 'kind': kind}
    if o['cost'] is not None:
        d['cost'] = o['cost']; d['weight'] = weight_of(o['cost'])
    ORIG_INFO[lid] = d
if not ms:
    print('note: build/full/gpu-cost.csv not found, the original looks show no weight '
          '(run tools/host/cost.py to measure them)')

# ---- the Events pack ----
fams = GE.load()
errs = GE.validate(fams)
if errs:
    raise SystemExit('\n'.join(errs))
EV_PRE = 'uniform float uBeatAmt;\nuniform float uProgress;\nuniform float uSwap;\n' + GE.LIB
# transitions: the demo plays old -> new on the beat, then new -> old, like the FX Lab's own transitions
EV_MIX = '''
vec4 TA(vec2 uv){return uSwap>.5?texture(uSrc2,uv):texture(uSrc,uv);}
vec4 TB(vec2 uv){return uSwap>.5?texture(uSrc,uv):texture(uSrc2,uv);}
vec4 TAl(vec2 uv,float l){return uSwap>.5?textureLod(uSrc2,uv,l):textureLod(uSrc,uv,l);}
vec4 TBl(vec2 uv,float l){return uSwap>.5?textureLod(uSrc,uv,l):textureLod(uSrc2,uv,l);}
float prog(){return clamp(uProgress,0.,1.);}
float ease3(float x){return x<.5?4.*x*x*x:1.-pow(-2.*x+2.,3.)/2.;}
'''
assert 'TA(' in GE.MIXLIB and 'prog()' in GE.MIXLIB and 'ease3' in GE.MIXLIB

out = []
out.append('const EV_PRE = ' + js_tpl(EV_PRE) + ';')
out.append('const EV_MIX = ' + js_tpl(EV_MIX) + ';')
out.append('const EV_COMMON = {')
for F in fams:
    if 'IM_F_STATS' in F.get('features', ''):
        continue
    out.append('  %s: %s,' % (json.dumps(F['family']), js_tpl(GE.fix_pow(F.get('common') or ''))))
out.append('};')
out.append('const EV_NAMES = ' + json.dumps(EVENT_NAMES) + ';')
out.append('const ORIG_INFO = ' + json.dumps(ORIG_INFO, separators=(',', ':')) + ';')
out.append('const EV_EFFECTS = [')
n = 0
for F in sorted((f for f in fams if 'IM_F_STATS' not in f.get('features', '')), key=lambda f: (f['group'], f['family'])):
    for S in F['styles']:
        params, ctl = [], []
        for p in S['params']:
            lab, kind, d, L, V = GE.control(p)
            if kind == 'option':
                params.append([lab, V[d]]); ctl.append({'t': 'opt', 'l': L, 'v': V})
            elif kind == 'toggle':
                params.append([lab, float(d)]); ctl.append({'t': 'tog'})
            else:
                params.append([lab, float(d)]); ctl.append({'t': 'sl'})
        x = COST.get(S['id'])
        meta = {'id': 'ev-' + S['id'], 'name': S['label'], 'cat': F['group'], 'pack': 'ev', 'fam': F['family'],
                'plugins': [F['name'] + ' > ' + S['label']], 'kind': F['kind'], 'events': S['events'],
                'weight': weight_of(x) if x is not None else S['weight'], 'desc': S['desc'], 'params': params, 'ctl': ctl,
                'trans': F['kind'] == 'mixer', 'isNew': True}
        if x is not None:
            meta['cost'] = round(x, 1)
        m = json.dumps(meta, separators=(',', ':'))
        body = 'EV_PRE+' + ('EV_MIX+' if F['kind'] == 'mixer' else '') + 'EV_COMMON[%s]+' % json.dumps(F['family'])
        out.append('{...%s, glsl:%s%s},' % (m, body, js_tpl('\n' + GE.fix_pow(S['glsl']))))
        n += 1
out.append('];')
EVJS = '\n'.join(out)

# ---------------------------------------------------------------- page changes
html = LAB


def sub(old, new, count=1):
    global html
    k = html.count(old)
    if k != count:
        raise SystemExit('expected %d of %r, found %d' % (count, old[:80], k))
    html = html.replace(old, new)


if not html.lstrip().lower().startswith('<!doctype'):
    html = '<!DOCTYPE html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n' \
           '<meta name="viewport" content="width=device-width,initial-scale=1">\n' + html
sub('<title>IMMINENCE FX Lab</title>', '<title>IMMINENCE Demo: every effect</title>\n'
    '<meta name="claude:search" content="A live WebGL demo of every IMMINENCE video effect for Resolume Arena: the 43 original '
    'tools and the 284 looks of the Events pack. Pick a look, move its controls and watch it play on a sample stage clip, '
    'your own video or a camera clip. Looks can be filtered by event type, kind and GPU weight. A VJ effects browser and '
    'shader preview.">')

CSS = r'''
/* ---- demo additions (tools/gen/build_demo.py) ---- */
.navf{display:grid;grid-template-columns:1fr 1fr;gap:6px;margin-bottom:8px}
.navf input,.navf select{width:100%;min-width:0;font:inherit;font-size:13px;color:var(--ink,#e8eaf2);background:var(--panel-2);border:1px solid var(--line);border-radius:4px;padding:7px 8px}
.navf input{grid-column:1/-1;text-transform:none}
.navf .count{grid-column:1/-1;font-family:var(--mono);font-size:10px;letter-spacing:.12em;text-transform:uppercase;color:var(--muted)}
#fxlist details{border-top:1px solid var(--line);padding:6px 0}
#fxlist summary{cursor:pointer;font-family:var(--mono);font-size:11px;letter-spacing:.12em;text-transform:uppercase;color:var(--muted);padding:4px 0;list-style-position:outside}
#fxlist summary b{color:#ffb36b;font-weight:500}
#fxlist .chips{padding-top:6px}
.wd{display:inline-block;width:7px;height:7px;border-radius:50%;margin-left:6px;vertical-align:middle;background:#3ddc84}
.wd.medium{background:#ffc145}.wd.heavy{background:#ff5d5d}.wd.none{background:#555}
.pinfo{display:grid;gap:4px;margin:0 0 12px;font-size:12px;color:var(--muted)}
.pinfo b{color:#e8eaf2;font-weight:600}
.pinfo .tag{display:inline-block;margin:2px 4px 0 0;padding:2px 6px;border:1px solid var(--line);border-radius:10px;font-size:11px}
.ctlrow{display:grid;grid-template-columns:1fr auto;gap:4px 8px;align-items:center;margin-bottom:10px;font-size:13px}
.ctlrow select{grid-column:1/-1;font:inherit;color:#e8eaf2;background:var(--panel-2);border:1px solid var(--line);border-radius:4px;padding:6px}
.ctlrow input[type=checkbox]{width:22px;height:22px}
.osd.br{right:10px;bottom:8px}
.demohead{margin:0 0 12px;font-size:13px;color:var(--muted);max-width:80ch}
.demohead b{color:#e8eaf2}
details.slicebox>summary{cursor:pointer;font-family:var(--mono);font-size:11px;letter-spacing:.12em;text-transform:uppercase;color:var(--muted)}
@media (max-width:960px){
  .monitor{position:sticky;top:0;z-index:5}
  .rack .params{order:-1}
  .transport{gap:8px 12px}
  .seg button{padding:8px 10px}
}
'''
sub('</style>', CSS + '</style>')

sub('<span>FX Lab · FFGL preview</span>', '<span>Demo · every effect, live</span>')
sub('<main class="grid">', '<p class="demohead"><b>Every IMMINENCE look, running live in your browser:</b> the 43 original '
    'tools and the 284 looks of the Events pack. Pick a look on the right (on a phone, below), change its controls, '
    'and switch the source to your own clip or your camera. The coloured dot is how heavy the look is for the graphics '
    'card: green light, yellow medium, red heavy. This page uses the same shader code as the plugins, but real speed '
    'and crash safety can only be confirmed in Arena on your PC.</p>\n  <main class="grid">')
sub('<div class="osd bl" id="osdBypass" hidden>Bypass</div>',
    '<div class="osd bl" id="osdBypass" hidden>Bypass</div>\n        <div class="osd br" id="osdPerf"></div>')
sub('<button id="srcClip" data-src="clip" aria-pressed="false">Your clip…</button>',
    '<button id="srcClip" data-src="clip" aria-pressed="false">Your clip…</button>\n'
    '            <button id="srcCam" data-src="cam" aria-pressed="false">Camera</button>\n'
    '            <input id="camFile" type="file" accept="video/*,image/*" capture="environment" hidden>')
sub('''          <button id="fs">Fullscreen</button>
        </div>''', '''          <button id="fs">Fullscreen</button>
        </div>
        <div class="tgroup">
          <label class="tlabel" for="resSel">Resolution</label>
          <select id="resSel"><option value="auto" selected>Auto (keeps it smooth)</option><option value="1">Full</option><option value="0.75">75%</option><option value="0.5">50%</option><option value="0.33">33%</option></select>
          <button id="overBtn" aria-pressed="true" title="Sources: show them over the source picture, the way black is see-through in Arena. Off shows them on black.">Sources over picture</button>
        </div>''')
sub('<div class="slicebox" aria-label="Slices">',
    '<details class="slicebox" aria-label="Slices"><summary>Slices, panel size and brand colours</summary>')
sub('</div>\n      <p class="note">', '</details>\n      <p class="note">')
sub('<p id="pDesc"></p>', '<p id="pDesc"></p>\n        <div class="pinfo" id="pInfo"></div>')

# the Events pack joins the list after the original looks
sub("EFFECTS.sort((a,b)=>CAT_ORDER.indexOf(a.cat)-CAT_ORDER.indexOf(b.cat));",
    "EFFECTS.sort((a,b)=>CAT_ORDER.indexOf(a.cat)-CAT_ORDER.indexOf(b.cat));\n"
    "/* ---------- IMMINENCE Events pack (added by tools/gen/build_demo.py from tools/gen/events/*.fx) ---------- */\n"
    + EVJS + "\n"
    "EFFECTS.forEach(e => { const o = ORIG_INFO[e.id] || {}; e.pack = 'orig'; e.plugins = o.plugins || []; "
    "e.kind = o.kind || (e.trans ? 'mixer' : 'effect'); if (o.cost != null) { e.cost = o.cost; e.weight = o.weight; } });\n"
    "EFFECTS.push(...EV_EFFECTS);\n")

# list: filters + groups that fold, so 409 looks stay usable on a phone
OLD_LIST = html[html.index("const cats = [...new Set(EFFECTS.map(e => e.cat))];"):html.index("$('meta').textContent")]
OLD_LIST += html[html.index("$('meta').textContent"):].split('\n', 1)[0] + '\n'
sub(OLD_LIST, r'''const fxButtons = [];
const isPhone = !!(window.matchMedia && window.matchMedia('(pointer:coarse)').matches);
const KIND_NAME = { effect:'Effect (on a clip)', source:'Source (its own clip)', mixer:'Transition' };
const nav = { q:'', pack:'all', ev:'all', kind:'all', w:'all' };
let order = [];
const navBox = document.createElement('div'); navBox.className = 'navf';
navBox.innerHTML = '<input id="nq" type="search" placeholder="Search looks, plugins, descriptions" aria-label="Search">' +
  '<select id="npack" aria-label="Pack"><option value="all">All packs</option><option value="orig">Original 43 tools</option><option value="ev">Events pack</option></select>' +
  '<select id="nev" aria-label="Event type"><option value="all">Every event type</option>' + EV_NAMES.map((n, i) => '<option value="' + (i + 1) + '">' + n + '</option>').join('') + '</select>' +
  '<select id="nkind" aria-label="Kind"><option value="all">Effects, sources, transitions</option><option value="effect">Effects only</option><option value="source">Sources only</option><option value="mixer">Transitions only</option></select>' +
  '<select id="nw" aria-label="Weight"><option value="all">Any weight</option><option value="light">Light only</option><option value="medium">Medium only</option><option value="heavy">Heavy only</option></select>' +
  '<div class="count" id="ncount"></div>';
list.appendChild(navBox);
const groupsBox = document.createElement('div'); list.appendChild(groupsBox);
const groups = [];
function groupOf(e){ return (e.pack === 'ev' ? 'Events · ' : 'Original · ') + e.cat; }
EFFECTS.forEach((e, i) => {
  const key = groupOf(e);
  let g = groups.find(x => x.key === key);
  if (!g) {
    const d = document.createElement('details'); const s = document.createElement('summary');
    const c = document.createElement('div'); c.className = 'chips';
    d.append(s, c); groupsBox.appendChild(d);
    g = { key, d, s, c, items:[] }; groups.push(g);
  }
  const b = document.createElement('button'); b.id = 'fx-' + e.id; b.textContent = e.name; b.setAttribute('aria-pressed', 'false');
  b.title = (e.plugins || []).join(', ');
  const dot = document.createElement('span'); dot.className = 'wd ' + (e.weight || 'none'); dot.title = e.weight ? e.weight + ' (' + e.cost + 'x)' : 'not measured';
  b.appendChild(dot);
  b.addEventListener('click', () => select(i));
  fxButtons[i] = b; g.c.appendChild(b); g.items.push(i);
});
function matches(e){
  if (nav.pack !== 'all' && e.pack !== nav.pack) return false;
  if (nav.ev !== 'all' && !(e.events || []).includes(+nav.ev)) return false;
  if (nav.kind !== 'all' && e.kind !== nav.kind) return false;
  if (nav.w !== 'all' && e.weight !== nav.w) return false;
  if (nav.q) { const t = (e.name + ' ' + e.cat + ' ' + (e.plugins || []).join(' ') + ' ' + e.desc).toLowerCase(); if (!nav.q.split(/\s+/).every(w => t.includes(w))) return false; }
  return true;
}
function applyNav(){
  order = []; let shown = 0;
  const filtering = nav.q || nav.ev !== 'all' || nav.kind !== 'all' || nav.w !== 'all';
  groups.forEach(g => {
    let k = 0;
    g.items.forEach(i => { const on = matches(EFFECTS[i]); fxButtons[i].hidden = !on; if (on) { k++; order.push(i); } });
    g.d.hidden = k === 0; shown += k;
    g.s.innerHTML = g.key.replace(/&/g, '&amp;').replace(/</g, '&lt;') + ' <b>' + k + '</b>';
    if (filtering && k && k <= 40) g.d.open = true;
  });
  $('ncount').textContent = shown + ' of ' + EFFECTS.length + ' looks' + (nav.ev !== 'all' ? ' (only the Events pack is sorted by event type)' : '');
}
[['nq', 'q', 'input'], ['npack', 'pack', 'change'], ['nev', 'ev', 'change'], ['nkind', 'kind', 'change'], ['nw', 'w', 'change']].forEach(([id, k, evn]) =>
  $(id).addEventListener(evn, () => { nav[k] = id === 'nq' ? $(id).value.trim().toLowerCase() : $(id).value; applyNav(); }));
function stepFx(d){
  if (!order.length) return;
  let k = order.indexOf(state.fx);
  k = k < 0 ? 0 : (k + d + order.length) % order.length;
  select(order[k]);
}
$('meta').textContent = EFFECTS.length + ' looks · 70 plugins';
''')
sub('const reduceMotion', 'const EVN_SHORT = EV_NAMES;\nconst reduceMotion')
sub("params: Object.fromEntries(EFFECTS.map(e => [e.id, e.params.map(p => p[1])]))",
    "params: Object.fromEntries(EFFECTS.map(e => [e.id, e.params.map(p => p[1])])),\n"
    "  tAuto: true, tPos: 0.5, tprog: 0, tswap: 0, res: 'auto', autoS: 1, over: true")

# controls: Events pack looks have dropdowns and on/off switches, like in Arena
OLD_RS = html[html.index('function renderSliders(){'):html.index('function select(i){')]
sub(OLD_RS, r'''function renderSliders(){
  const e = EFFECTS[state.fx]; const vals = state.params[e.id];
  const box = $('sliders'); box.innerHTML = '';
  if (e.pack === 'ev' && e.trans) {
    const row = document.createElement('div'); row.className = 'ctlrow';
    const lab = document.createElement('label'); lab.textContent = 'Play on the beat (off: drag the position below)'; lab.htmlFor = 'tAuto';
    const cb = document.createElement('input'); cb.type = 'checkbox'; cb.id = 'tAuto'; cb.checked = state.tAuto;
    cb.addEventListener('change', () => { state.tAuto = cb.checked; });
    row.append(lab, cb); box.appendChild(row);
    const wrap = document.createElement('div'); wrap.className = 'slider';
    const l2 = document.createElement('label'); l2.htmlFor = 'tPos'; l2.textContent = 'Transition position';
    const o2 = document.createElement('output'); o2.textContent = state.tPos.toFixed(2);
    const i2 = document.createElement('input'); i2.type = 'range'; i2.min = 0; i2.max = 1; i2.step = 0.001; i2.value = state.tPos; i2.id = 'tPos';
    i2.addEventListener('input', () => { state.tPos = parseFloat(i2.value); o2.textContent = state.tPos.toFixed(2); state.tAuto = false; cb.checked = false; });
    wrap.append(l2, o2, i2); box.appendChild(wrap);
  }
  e.params.forEach((p, i) => {
    const c = e.ctl && e.ctl[i]; const id = 'p-' + e.id + '-' + i;
    if (c && c.t === 'opt') {
      const row = document.createElement('div'); row.className = 'ctlrow';
      const lab = document.createElement('label'); lab.htmlFor = id; lab.textContent = p[0];
      const sel = document.createElement('select'); sel.id = id;
      c.l.forEach((name, k) => { const o = document.createElement('option'); o.value = k; o.textContent = name; sel.appendChild(o); });
      let best = 0; c.v.forEach((v, k) => { if (Math.abs(v - vals[i]) < Math.abs(c.v[best] - vals[i])) best = k; }); sel.value = best;
      sel.addEventListener('change', () => { vals[i] = c.v[+sel.value]; });
      row.append(lab, sel); box.appendChild(row); return;
    }
    if (c && c.t === 'tog') {
      const row = document.createElement('div'); row.className = 'ctlrow';
      const lab = document.createElement('label'); lab.htmlFor = id; lab.textContent = p[0];
      const cb = document.createElement('input'); cb.type = 'checkbox'; cb.id = id; cb.checked = vals[i] > 0.5;
      cb.addEventListener('change', () => { vals[i] = cb.checked ? 1 : 0; });
      row.append(lab, cb); box.appendChild(row); return;
    }
    const wrap = document.createElement('div'); wrap.className = 'slider';
    const lab = document.createElement('label'); lab.htmlFor = id; lab.textContent = p[0];
    const out = document.createElement('output'); out.htmlFor = id; out.textContent = vals[i].toFixed(2);
    const inp = document.createElement('input'); inp.type = 'range'; inp.min = 0; inp.max = 1; inp.step = 0.001; inp.value = vals[i]; inp.id = id;
    inp.addEventListener('input', () => { vals[i] = parseFloat(inp.value); out.textContent = vals[i].toFixed(2); });
    wrap.append(lab, out, inp); box.appendChild(wrap);
  });
}
function esc(s){ return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;'); }
function renderInfo(e){
  const rows = [];
  if (e.plugins && e.plugins.length) rows.push('<div>In Arena: <b>' + e.plugins.map(esc).join('</b>, <b>') + '</b></div>');
  rows.push('<div>' + esc(KIND_NAME[e.kind] || e.kind) + (e.kind === 'source' ? ': black is see-through' : '') + '</div>');
  rows.push('<div>Weight: <b>' + (e.weight ? esc(e.weight[0].toUpperCase() + e.weight.slice(1)) + '</b>, about ' + e.cost + 'x a typical IMMINENCE look' : 'not measured</b>') + '</div>');
  if (e.events && e.events.length) rows.push('<div>Made for: ' + e.events.map(n => '<span class="tag">' + esc(EVN_SHORT[n - 1]) + '</span>').join('') + '</div>');
  $('pInfo').innerHTML = rows.join('');
}
function warmNext(){
  // compile the next look ahead of time, so the arrow keys and the showreel switch without a pause
  const k = order.indexOf(state.fx); if (k < 0) return;
  const w = EFFECTS[order[(k + 1) % order.length]];
  setTimeout(() => { program('fx:' + w.id, samplerDecls(w.inputs) + w.glsl); }, isPhone ? 900 : 300);
}
''')
sub("  state.reelStart = Math.floor(beatsNow());\n  state.fresh = 0;\n}",
    "  state.reelStart = Math.floor(beatsNow());\n  state.fresh = 0;\n"
    "  renderInfo(e);\n  const g = groups.find(x => x.items.includes(state.fx)); if (g) g.d.open = true;\n  warmNext();\n}")
sub('select(state.fx + 1)', 'stepFx(1)', 2)
sub('select(state.fx - 1)', 'stepFx(-1)')

# camera as a source
sub("function setSource(s){\n", r'''let camStream = null;
$('camFile').addEventListener('change', ev => {
  const f = ev.target.files && ev.target.files[0]; if (!f) return;
  try { const dt = new DataTransfer(); dt.items.add(f); $('clipFile').files = dt.files; $('clipFile').dispatchEvent(new Event('change')); }
  catch (e) { showErr('That clip could not be opened here. Use Your clip instead.'); }
});
function startCam(){
  // inside the Claude app the page may not use the live camera, so the phone's camera app records a clip instead
  let framed = true; try { framed = window.self !== window.top; } catch (e) {}
  if (framed || !navigator.mediaDevices || !navigator.mediaDevices.getUserMedia) { $('camFile').click(); return; }
  navigator.mediaDevices.getUserMedia({ video:{ facingMode:'environment', width:{ ideal:1280 }, height:{ ideal:720 } }, audio:false }).then(stream => {
    if (camStream) camStream.getTracks().forEach(t => t.stop());
    camStream = stream;
    const v = document.createElement('video'); v.muted = true; v.playsInline = true; v.setAttribute('playsinline', ''); v.srcObject = stream;
    v.addEventListener('loadeddata', () => { clip = { el:v, video:true }; clipAspect = v.videoWidth / v.videoHeight || 16/9; $('srcClip').textContent = 'Your clip…'; $('srcCam').textContent = 'Camera (on)'; setSource('clip'); }, { once:true });
    v.play().catch(() => {});
  }).catch(() => { $('camFile').click(); });
}
function setSource(s){
  if (s === 'cam') { startCam(); return; }
''')

# transitions: progress and swap; the Events pack's beat punch is on full
sub("  gl.uniform1f(L.uFPB, fpsS * 60 / state.bpm);",
    "  gl.uniform1f(L.uFPB, fpsS * 60 / state.bpm);\n"
    "  { const a = dynLoc(prog, 'uProgress'); if (a) gl.uniform1f(a, state.tprog); const s2 = dynLoc(prog, 'uSwap'); if (s2) gl.uniform1f(s2, state.tswap); "
    "const k = dynLoc(prog, 'uBeatAmt'); if (k) gl.uniform1f(k, 1); }")
sub("  // 2. effect (reads previous output for feedback)\n",
    "  // 2. effect (reads previous output for feedback)\n"
    "  { const eT = EFFECTS[state.fx]; if (eT.pack === 'ev' && eT.trans) {\n"
    "      if (state.tAuto) { const t = ((b % 8) + 8) % 8; state.tswap = t >= 4 ? 1 : 0; state.tprog = Math.min(1, (t % 4) / 2); }\n"
    "      else { state.tswap = 0; state.tprog = state.tPos; } } }\n")
sub("const COPY = `vec3 fx(vec2 uv){return texture(uSrc,uv).rgb;}`;",
    "const COPY = `vec3 fx(vec2 uv){return texture(uSrc,uv).rgb;}`;\n"
    "// a source over the picture, the way Arena layers it: brightness makes it solid, black is see-through\n"
    "const OVER = `vec3 fx(vec2 uv){vec3 c=texture(uSrc,uv).rgb;float a=clamp(max(max(c.r,c.g),c.b)*2.,0.,1.);c=min(c,vec3(a));return c+texture(uPrev,uv).rgb*(1.-a);}`;")
sub("  else draw(program('copy', COPY), null, outTex[cur], null, null);",
    "  else if (e.kind === 'source' && state.over && !state.bypass) draw(program('over', OVER), null, outTex[cur], srcTex, null);\n"
    "  else draw(program('copy', COPY), null, outTex[cur], null, null);")

# resolution: automatic on phones and slow computers
OLD_RZ = html[html.index('function resize(){'):html.index('function frame(now){')]
sub(OLD_RZ, r'''let perfT = 0, autoT = 0, upHold = 0;
function resize(){
  const dpr = Math.min(window.devicePixelRatio || 1, 2);
  const cw = Math.max(1, canvas.clientWidth * dpr), ch = Math.max(1, canvas.clientHeight * dpr);
  let s = state.res === 'auto' ? Math.min(state.autoS, 1080 / ch) : parseFloat(state.res);
  s = Math.min(s, 3840 / cw);
  const w = Math.max(2, Math.round(cw * s)), h = Math.max(2, Math.round(ch * s));
  if (w !== canvas.width || h !== canvas.height || w !== W || h !== H) { canvas.width = w; canvas.height = h; allocTargets(w, h); }
}
function autoRes(now){
  if (now - perfT > 500) { perfT = now; $('osdPerf').textContent = W + 'x' + H + ' · ' + Math.round(fpsS) + ' fps'; }
  if (state.res !== 'auto' || state.paused || now - autoT < 1500) return;
  autoT = now;
  if (fpsS < 40 && state.autoS > 0.25) { state.autoS = Math.max(0.25, state.autoS * 0.8); upHold = 0; }
  else if (fpsS > 56 && state.autoS < 1) { if (++upHold >= 3) { state.autoS = Math.min(1, state.autoS * 1.15); upHold = 0; } }
  else upHold = 0;
}
state.autoS = isPhone ? 0.5 : 1;
$('resSel').addEventListener('change', () => { state.res = $('resSel').value; });
$('overBtn').addEventListener('click', () => { state.over = !state.over; $('overBtn').setAttribute('aria-pressed', String(state.over)); });
''')
sub("  resize();\n  const b = beatsNow();", "  resize();\n  autoRes(now);\n  const b = beatsNow();")

# no bulk warm-up of all 409 shaders (too much for a phone): the next look is compiled ahead instead
sub("setTimeout(warmup, 400);", "applyNav();\nsetTimeout(() => program('src:type', SOURCES.type), 1500);")
sub("/* boot */\nselect(0);", "/* boot */\napplyNav();\nselect(0);")
sub("effects: EFFECTS.map(e => e.id),", "effects: EFFECTS.map(e => e.id), compileAll: () => EFFECTS.map(e => [e.id, !!program('fx:' + e.id, samplerDecls(e.inputs) + e.glsl)]),")

if '</html>' not in html.lower():
    html = html.rstrip() + '\n</html>\n'
dst = os.path.join(ROOT, 'preview', 'demo.html')
open(dst, 'w').write(html)
print('wrote %s: the FX Lab looks + %d Events pack looks, %d KB' % (os.path.relpath(dst, ROOT), n, len(html) // 1024))
