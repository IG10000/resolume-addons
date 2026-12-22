#!/usr/bin/env python3
"""Write docs/EVENTS-PACK.md, the catalogue of every Events pack effect, from src/generated/catalog_events.json.

tools/gen/events/cost.json holds each look's cost as a multiple of a typical IMMINENCE look (the median of the 43
original plugins' looks), measured with tools/host/cost.py, the same scale as docs/GPU-COST.md.
Run after tools/gen/generate_events.py.
"""
import collections, json, os

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
CAT = json.load(open(os.path.join(ROOT, 'src', 'generated', 'catalog_events.json')))
cpath = os.path.join(ROOT, 'tools', 'gen', 'events', 'cost.json')
COST = json.load(open(cpath)) if os.path.exists(cpath) else {}

EVENTS = ['Concerts and tours', 'Music festivals', 'EDM and club nights', 'Weddings', 'Corporate conferences',
          'Product launches', 'Award shows and galas', 'Fashion shows', 'Sports and halftime shows', 'Esports',
          'TV and studio shows', 'Church and worship', 'Political and national events', 'Trade shows and expos',
          'Brand activations', 'Theatre and dance', 'Birthdays and private parties', 'Countdowns and New Year',
          'Immersive art', 'Cultural festivals and carnival']
SHORT = ['Concert', 'Festival', 'EDM', 'Wedding', 'Conference', 'Launch', 'Awards', 'Fashion', 'Sports', 'Esports',
         'TV', 'Worship', 'National', 'Expo', 'Activation', 'Theatre', 'Party', 'Countdown', 'Immersive', 'Carnival']
KIND = {'effect': 'Effect (put it on a clip)', 'source': 'Source (its own clip)', 'mixer': 'Transition (layer Transition)'}
WEIGHT = {'light': 'Light', 'medium': 'Medium', 'heavy': 'Heavy'}

fams = collections.OrderedDict()
for i, s in enumerate(CAT):
    fams.setdefault(s['file'], []).append((i, s))

def tag(s, idx):
    return s['id']

out = []
w = out.append
w('# IMMINENCE Events pack: %d new looks in %d plugins' % (len(CAT), len(fams)))
w('')
w('![The plain test clip, then 15 of the new looks](img/events-before-after.jpg)')
w('')
w('Made for 20 kinds of events, from concerts and weddings to church services, sports and carnivals. Every plugin has a')
w('**Style** list at the top of its controls: pick a look there. All of them start with **IM** in Arena\'s lists.')
w('')
w('- **Effects** go on a clip, like any Arena effect. **Sources** are their own clips: black is see-through, so put')
w('  them on a layer above your content (switch **Background** to Black for a solid clip). **Transitions** are chosen in')
w('  the layer\'s Transition settings.')
w('- **Weight** is how hard a look works the graphics card, on the same scale as the 43 original plugins (GPU-COST.txt):')
w('  **Light** is under 1.5 times a typical IMMINENCE look, **Medium** 1.5 to 3 times, **Heavy** 3 times or more. The')
w('  **Cost** column gives the multiple. It was measured on our build computer, which draws without a graphics card, so')
w('  it only compares looks with each other. The real figure for your PC is in each plugin\'s Quality control')
w('  (GPU ... ms). At 60 frames a second Arena has about 16 ms per frame for everything.')
w('- Anything that flashes has a **Safe flash** switch, on by default: never more than 3 flashes a second.')
w('- Every look is original. They are inspired by what works at the world\'s biggest events, not copies of any show,')
w('  artist, brand, logo or character.')
w('')
w('## Which plugins for which event')
w('')
w('| Event | Looks made for it | Plugins to open first |')
w('|---|---|---|')
for e in range(1, 21):
    hits = [s for s in CAT if e in s['events']]
    by = collections.Counter(s['plugin'] for s in hits)
    top = ', '.join(p for p, _ in by.most_common(5))
    w('| %d. %s | %d | %s |' % (e, EVENTS[e - 1], len(hits), top))
w('')
w('## The plugins')
w('')
w('| Plugin | File | Group | Kind | Looks |')
w('|---|---|---|---|---|')
for f, ss in fams.items():
    s0 = ss[0][1]
    w('| %s | %s.dll | %s | %s | %d |' % (s0['plugin'], f, s0['group'], KIND[s0['kind']].split(' (')[0], len(ss)))
w('')
for f, ss in fams.items():
    s0 = ss[0][1]
    w('## %s (%s, %d look%s)' % (s0['plugin'], s0['group'], len(ss), '' if len(ss) == 1 else 's'))
    w('')
    w('%s. File `%s.dll`.' % (KIND[s0['kind']], f))
    w('')
    w('| # | Style | What it does | Events | Weight | Cost |')
    w('|---|---|---|---|---|---|')
    for n, (i, s) in enumerate(ss):
        c = COST.get(tag(s, n))
        cs = ('%.1fx' % c) if c is not None else ''
        ev = ', '.join(SHORT[e - 1] for e in s['events'])
        w('| %d | **%s** | %s | %s | %s | %s |' % (n + 1, s['style'], s['desc'].replace('|', '/'), ev, WEIGHT[s['weight']], cs))
    w('')

open(os.path.join(ROOT, 'docs', 'EVENTS-PACK.md'), 'w').write('\n'.join(out) + '\n')
print('docs/EVENTS-PACK.md: %d looks, %d plugins, %d with cost' % (len(CAT), len(fams), len(COST)))

# ---- the same catalogue as one searchable web page, for the zip (opens in any browser, works offline) ----
import html as H
rows = []
for f, ss in fams.items():
    for n, (i, s) in enumerate(ss):
        c = COST.get(tag(s, n))
        rows.append('<tr data-ev="%s" data-w="%s"><td>%s<br><small>%s</small></td><td><b>%s</b></td><td>%s<br><small>Controls: %s</small></td>'
                    '<td>%s</td><td class="w %s">%s%s</td></tr>' % (
                        ' '.join(str(e) for e in s['events']), s['weight'], H.escape(s['plugin']), H.escape(s['group']),
                        H.escape(s['style']), H.escape(s['desc']), H.escape(', '.join(s['controls'])),
                        H.escape(', '.join(SHORT[e - 1] for e in s['events'])), s['weight'], WEIGHT[s['weight']], ('<br><small>%.1fx</small>' % c) if c is not None else ''))
opts = ''.join('<option value="%d">%d. %s</option>' % (e, e, H.escape(EVENTS[e - 1])) for e in range(1, 21))
page = '''<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>IMMINENCE Events pack</title><style>
body{margin:0;background:#0b0b0f;color:#e8e6e3;font:15px/1.45 "Segoe UI",system-ui,sans-serif}
header{padding:28px 32px 12px;border-bottom:1px solid #26232b}
h1{margin:0;font-size:26px;letter-spacing:.06em}h1 span{color:#d8b25c}
p{color:#a9a5a0;max-width:900px}
.bar{position:sticky;top:0;background:#0b0b0f;padding:12px 32px;display:flex;gap:10px;flex-wrap:wrap;border-bottom:1px solid #26232b}
input,select{background:#16151b;color:#e8e6e3;border:1px solid #34303b;border-radius:6px;padding:8px 10px;font:inherit}
input{flex:1;min-width:220px}#n{align-self:center;color:#a9a5a0}
table{border-collapse:collapse;width:calc(100% - 64px);margin:16px 32px 48px}
td{padding:10px 12px;border-bottom:1px solid #1f1d24;vertical-align:top}small{color:#8d8983}
tr:hover td{background:#131218}.w{white-space:nowrap}.light{color:#7fcf9a}.medium{color:#e0c068}.heavy{color:#ef8a6a}
</style></head><body><header><h1><span>IMMINENCE</span> EVENTS PACK</h1>
<p>@N looks in @F plugins for 20 kinds of events. In Arena, add the plugin, then pick the look in its <b>Style</b> list.
Weight is the load on the graphics card compared with a typical IMMINENCE look: Light (under 1.5x), Medium (1.5x to 3x) or Heavy (3x or more).
The Quality control on every plugin shows its real GPU time on your PC.</p></header>
<div class="bar"><input id="q" placeholder="Search: confetti, wedding, countdown, gold..." autofocus>
<select id="ev"><option value="">Every event</option>@OPTS</select>
<select id="wt"><option value="">Any weight</option><option value="light">Light</option><option value="medium">Medium</option><option value="heavy">Heavy</option></select>
<span id="n"></span></div>
<table><tbody id="t">@ROWS</tbody></table>
<script>
const q=document.getElementById('q'),ev=document.getElementById('ev'),wt=document.getElementById('wt'),n=document.getElementById('n');
const rows=[...document.querySelectorAll('#t tr')];
function f(){const s=q.value.toLowerCase(),e=ev.value,w=wt.value;let k=0;
 for(const r of rows){const ok=(!s||r.textContent.toLowerCase().includes(s))&&(!e||r.dataset.ev.split(' ').includes(e))&&(!w||r.dataset.w==w);
  r.style.display=ok?'':'none';if(ok)k++;}n.textContent=k+' looks';}
q.oninput=ev.onchange=wt.onchange=f;f();
</script></body></html>
'''
page = page.replace('@N', str(len(CAT))).replace('@F', str(len(fams))).replace('@OPTS', opts).replace('@ROWS', '\n'.join(rows))
open(os.path.join(ROOT, 'docs', 'IMMINENCE-Events-Guide.html'), 'w').write(page)
print('docs/IMMINENCE-Events-Guide.html written')
