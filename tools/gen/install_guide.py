#!/usr/bin/env python3
"""Writes docs/IMMINENCE-Install-Guide.html: how to install and update every IMMINENCE plugin in Resolume Arena,
how to check they work, the PC Stats plugin, where the log is, and a short section per plugin group.

The plugin lists come from the same tables that build the plugins (tools/gen/generate.py and tools/gen/events/*.fx),
so the guide always names the files that are in the zip.

    python3 tools/gen/install_guide.py
"""
import ast, html, json, os, sys

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), '..', '..'))
sys.path.insert(0, os.path.dirname(__file__))
import generate_events as GE   # noqa: E402

GEN_PY = open(os.path.join(ROOT, 'tools', 'gen', 'generate.py')).read()
FAMILIES = next(ast.literal_eval(n.value) for n in ast.parse(GEN_PY).body
                if isinstance(n, ast.Assign) and getattr(n.targets[0], 'id', '') == 'FAMILIES')
EV = GE.load()
E = html.escape
KIND = {'effect': 'Effect', 'source': 'Source', 'mixer': 'Transition'}
REPO = 'https://github.com/IG10000/resolume-addons'


def desc(d):
    for p in ('IMMINENCE source: ', 'IMMINENCE transition: ', 'IMMINENCE blend mode: ', 'IMMINENCE: '):
        if d.startswith(p):
            d = d[len(p):]
    d = d[0].upper() + d[1:]
    return d


# ---- the original plugins, in groups a VJ thinks in ----
ORIG_GROUPS = [
    ('Borders and frames', 'Light outlines and frames that follow your LED slices. The "Src" versions are sources on a see-through background.',
     ['SliceTrace', 'SliceTraceSrc', 'Halo', 'HaloSrc', 'Borders', 'BordersSrc']),
    ('Colour and camera', 'Colour correction, cinematic grades and live-camera looks.',
     ['ColorEngine', 'Enhance', 'LiveLooks', 'LiveFX', 'Aura']),
    ('Overlays, masks and type', 'Light overlays, reveal masks and moving words.',
     ['Caustics', 'CausticsSrc', 'Ink', 'Reveal', 'Type', 'TypeSource']),
    ('Stylize, feedback and time', 'Graphic looks, trails and frame-buffer effects.',
     ['Stylize', 'Echo', 'Melt', 'Time']),
    ('Transitions and the blend mode', 'Set in a layer\'s Transition settings. IM Round Cut is a blend mode for your border layer.',
     ['TrLiquidWipe', 'TrFlashBurn', 'TrWhipZoom', 'TrSliceSlide', 'TrSmokeReveal', 'TrPixelStream', 'TrHaloIris',
      'TrCubeTurn', 'TrGlowDissolve', 'TrSpectrum', 'TrCarousel', 'RoundCut']),
    ('CCP launch pack', 'The Pop Cola brand looks and transitions (search "CCP" in Arena).',
     ['PopSource', 'PopFX', 'TrFizzBurst', 'TrBubblePop', 'TrColaPour', 'TrFrostWipe', 'TrFizzDissolve', 'TrTwistOff', 'TrPopShock']),
    ('LED check', 'A test picture for every slice of your Advanced Output.', ['PixelMap']),
]
byfam = {f[0]: f for f in FAMILIES}
used = [k for g in ORIG_GROUPS for k in g[2]]
missing = sorted(set(byfam) - set(used))
if missing:
    raise SystemExit('add these to a group in install_guide.py: %s' % missing)

rows = []   # (section, file, arena name, kind, looks, what it does, pack)
for title, _, keys in ORIG_GROUPS:
    for k in keys:
        f = byfam[k]
        rows.append((title, 'IMMINENCE_%s.dll' % k, f[2], KIND[f[3]], len(f[5]), desc(f[4]), 'orig', [x[1] for x in f[5]]))
ev_groups = {}
for F in EV:
    ev_groups.setdefault(F['group'], []).append(F)
for g in sorted(ev_groups, key=lambda g: (g == 'Show tools', g)):
    for F in ev_groups[g]:
        rows.append(('Events: ' + g if g != 'Show tools' else 'Show tools', 'IMMINENCE_Ev%s.dll' % F['family'], F['name'],
                     KIND[F['kind']], len(F['styles']), desc(F['desc']), 'ev', [S['label'] for S in F['styles']]))
N = len(rows)
n_orig = sum(1 for r in rows if r[6] == 'orig')
n_ev = N - n_orig
looks = sum(r[4] for r in rows)
stats = next(F for F in EV if F['family'] == 'Stats')

# test groups, used only if Arena does not open
TEST_GROUPS = [
    ('1', 'the %d original plugins (every file without "Ev" in its name)' % n_orig, None),
    ('2', None, ['LEDSafe', 'IMAG', 'Runway', 'Trails', 'Kaleido', 'Esports', 'Stats']),
    ('3', None, ['Titles', 'Frames', 'FanMoments', 'DropFX', 'Reveals', 'Sports', 'Atmos']),
    ('4', None, ['Beams', 'Particles', 'Elements', 'Generative', 'Countdown', 'Corporate', 'Celebrate']),
    ('5', None, ['Luxury', 'Worship', 'Patterns', 'Carnival', 'Anamorph', 'Wipes', 'Cuts']),
]
evfams = {F['family'] for F in EV}
tested = {x for g in TEST_GROUPS if g[2] for x in g[2]}
if tested != evfams:
    raise SystemExit('test groups and Events families differ: %s' % sorted(tested ^ evfams))


def files(lst):
    return ', '.join('<code>IMMINENCE_Ev%s</code>' % E(x) for x in lst)


def step(text, see=None):
    s = '<li><p>%s</p>' % text
    if see:
        s += '<p class="see"><b>You should see:</b> %s</p>' % see
    return s + '</li>'


install = [
    step('Close Resolume Arena if it is open.'),
    step('Open the <a href="%s/releases/latest">newest IMMINENCE release</a> and click <b>IMMINENCE-Windows.zip</b> to download it.' % REPO,
         'the zip in your Downloads folder, about 25 MB.'),
    step('Right-click the zip and choose <b>Properties</b>. If there is an <b>Unblock</b> box at the bottom, tick it. Press <b>OK</b>.',
         'the Properties window closes. (No Unblock box means Windows did not block it: carry on.)'),
    step('Right-click the zip again and choose <b>Extract All</b>, then <b>Extract</b>.',
         'a new window with a folder called <code>IMMINENCE</code>. Inside it are %d files ending in <code>.dll</code> and the guides.' % N),
    step('Open File Explorer and go to <span class="path">Documents\\Resolume Arena\\Extra Effects</span>. '
         'If there is no <code>Extra Effects</code> folder, make one with that exact name.',
         'your old IMMINENCE files here (names start with <code>IMMINENCE_</code>), or an empty folder on a new PC.'),
    step('Make a folder on your Desktop called <code>old IMMINENCE</code>. Select every <code>IMMINENCE_*.dll</code> file in '
         '<code>Extra Effects</code> and drag them into it. Leave any other plugins where they are.',
         'no IMMINENCE files left in <code>Extra Effects</code>. Your old ones are safe on the Desktop if you ever need them.'),
    step('Open the unzipped <code>IMMINENCE</code> folder. Type <code>.dll</code> in the search box at the top right of the window. '
         'When only the <code>.dll</code> files are listed, press <b>Ctrl + A</b>, then <b>Ctrl + C</b>.',
         'the bottom of the window says <b>%d items selected</b>.' % N),
    step('Go back to <code>Extra Effects</code> and paste (<b>Ctrl + V</b>).',
         'the bottom of the window says <b>%d items</b> (more if you have other plugins there too).' % N),
    step('Open Arena.', 'Arena opens normally. If it closes on its own, go to <a href="#problems">If Arena closes</a>.'),
    step('Click the <b>Effects</b> tab and type <code>IM</code> in the search box.',
         'the IMMINENCE effects, for example <b>IM Color Engine</b>, <b>IM IMAG Looks</b> and <b>IM Event Frames</b>.'),
    step('Click the <b>Sources</b> tab and type <code>IM</code>.',
         'the IMMINENCE sources, including <b>IM PC Stats</b>, <b>IM Celebrate</b> and <b>IM Pixel Map</b>.'),
    step('Drag <b>IM Color Engine</b> onto any playing clip and look at its controls. Click <b>Quality</b> near the bottom.',
         'a line such as <code>High - in 1920x1080, out 1920x1080, 60 MB, GPU 0.8 ms</code>. That means the plugin is running.'),
]

statsteps = [
    step('In the <b>Sources</b> tab, search <code>PC Stats</code> and drag <b>IM PC Stats</b> onto an empty layer at the top of your composition.',
         'a new clip on that layer.'),
    step('Click the clip to play it.',
         'a dark bar along the bottom of the output with CPU, RAM, GPU, VRAM, GPU TEMP, ARENA (frame rate) and TIME. '
         'The numbers change twice a second.'),
    step('In its controls, open <b>Layout</b> and pick where it goes: <b>Footer bar</b>, <b>Header bar</b>, one of four '
         '<b>Card</b> corners, or <b>Full screen</b> for a monitor.',
         'the readings move to that place. Cards show a small bar under each reading.'),
    step('Use <b>Size</b> to make the text bigger or smaller, and <b>Panel opacity</b> to make the dark panel lighter or solid.'),
    step('Switch off any reading you do not need (CPU, Memory, GPU load, Video memory, GPU temperature, Frame rate, Clock).',
         'that reading disappears and the bar gets shorter.'),
    step('Leave <b>Warning colours</b> on.',
         'numbers turn <span style="color:#ffbd29">yellow</span> when a reading runs high and '
         '<span style="color:#ff4540">red</span> when it is close to the limit (for example the processor above 90%, '
         'or Arena under 30 frames a second).'),
]

problems = [
    step('Open the Windows search box, paste <code>%APPDATA%\\IMMINENCE\\IMMINENCE-log.txt</code> and press <b>Enter</b>.',
         'a log in Notepad. The last lines name the plugin that was starting or drawing, and any error it caught.'),
    step('Close Arena. Move every <code>IMMINENCE_*.dll</code> out of <code>Extra Effects</code> into a folder on your Desktop.'),
    step('Put back <b>group 1</b> below, then open Arena.', 'Arena opens. Close it again.'),
    step('Put back the next group, open Arena, close it. Do this for each group.',
         'Arena opens each time. When it closes instead, the plugin that causes it is in the group you just added.'),
    step('Take that group out again, then put its files back one at a time, opening Arena after each one.',
         'Arena closes after one particular file. Send me that file\'s name and the last lines of the log.'),
]


def group_html():
    out = []
    for g, text, fams in TEST_GROUPS:
        out.append('<div class="grp"><b>Group %s</b><span>%s</span></div>' % (g, text if text else files(fams)))
    return '\n'.join(out)


IMG_DIR = 'guide-img'
LOOKS = {r[1][:-4]: r[7] for r in rows}   # file (no .dll) -> look names in Style order
KINDS = {r[1][:-4]: r[3] for r in rows}


def tile(file, i):
    """one look: its preview (a slice of the plugin's strip of pictures, loaded only when it scrolls into view) and name"""
    n = len(LOOKS[file])
    return ('<figure class="lk"><div class="th"><img loading="lazy" decoding="async" src="%s/%s.webp" alt="" '
            'style="width:%d%%;left:-%d%%"></div><figcaption>%s</figcaption></figure>' % (IMG_DIR, file, n * 100, i * 100, E(LOOKS[file][i])))



# ---- the live camera feed of an artist: every look below was checked one by one on the build computer's stage shot ----
def L(file, names):
    idx = [LOOKS[file].index(n) for n in names]
    return file, idx


LIVE = [
    ('On the artist\'s camera shot', 'IM IMAG Looks: all 12 are made for the live camera on the big screens. In all 12 the face '
     'stays readable. Black & White Drama and Tour Poster restyle the whole picture; the other 10 keep skin tones natural.',
     [L('IMMINENCE_EvIMAG', LOOKS['IMMINENCE_EvIMAG'])]),
    ('Crowd and fan moments', 'IM Fan Moments: 8 looks. Seven play over the artist\'s shot. Spotlight Search drops the picture '
     'into darkness while spots hunt across it, so it suits a crowd shot better.',
     [L('IMMINENCE_EvFanMoments', LOOKS['IMMINENCE_EvFanMoments'])]),
    ('Names and words over the feed', 'IM Titles: 12 looks that use the word you type in the Word box. Four are straps that keep '
     'the artist clear (first row below). Six put a big word across the middle, for an intro or a song title. Two take over '
     'the whole screen for a title moment and hide the artist.',
     [L('IMMINENCE_EvTitles', ['Lower Third Bar', 'Name Plate Gold', 'Typewriter Wipe', 'Outline Scroll Ticker']),
      L('IMMINENCE_EvTitles', ['Big Title Reveal', 'Kinetic Pop', 'Neon Sign Word', 'Word Glow Pulse', 'Chrome Title', 'Center Stamp']),
      L('IMMINENCE_EvTitles', ['Stacked Repeat', 'Spotlight Word'])]),
    ('Frames around the feed', 'IM Event Frames: all 12 keep the whole artist in view. Split Screen Frame shows the shot as two to '
     'four crops; Rounded Card shrinks it onto a blurred copy of itself. The original border tools work over the feed too: '
     'IM Slice Trace (6), IM Halo (3) and IM Borders (2) as effects, or their Src versions on a layer above.',
     [L('IMMINENCE_EvFrames', LOOKS['IMMINENCE_EvFrames']), L('IMMINENCE_SliceTrace', LOOKS['IMMINENCE_SliceTrace']),
      L('IMMINENCE_Halo', LOOKS['IMMINENCE_Halo']), L('IMMINENCE_Borders', LOOKS['IMMINENCE_Borders'])]),
    ('Hits for the drop', 'IM Drop FX: 12 looks that hit on the beat. Seven keep the artist recognisable during the hit (first row). '
     'Five take over the whole picture for a moment (second row); Strobe Cut and Invert Pulse have Safe flash on.',
     [L('IMMINENCE_EvDropFX', ['Bass Shake', 'Zoom Punch', 'RGB Split Hit', 'Shockwave Ring', 'Freeze Stutter', 'Light Burst Rays', 'Build-up Riser']),
      L('IMMINENCE_EvDropFX', ['Strobe Cut (safe)', 'Invert Pulse (safe)', 'Glitch Burst', 'Tunnel Slam', 'Kaleido Drop'])]),
    ('Light overlays', 'IM Caustics: 4 looks of moving light over the shot (also as IM Caustics Src on a layer above). Classic, God '
     'Rays and Raindrops keep the artist clear; Prism washes strong colour over the whole picture.',
     [L('IMMINENCE_Caustics', LOOKS['IMMINENCE_Caustics'])]),
    ('Show moments from the original tools', 'IM Live Looks (5): Cinema, Dream Bloom and VHS Camcorder keep the face; Pop Duotone '
     'and Thermal recolour the person. IM Live FX (3) turns the artist into a graphic: Hologram, Point Cloud, Clone Wall. '
     'IM Aura (9) draws energy round a keyed (cut-out) performer.',
     [L('IMMINENCE_LiveLooks', LOOKS['IMMINENCE_LiveLooks']), L('IMMINENCE_LiveFX', LOOKS['IMMINENCE_LiveFX']),
      L('IMMINENCE_Aura', LOOKS['IMMINENCE_Aura'])]),
]
live_new = len(LOOKS['IMMINENCE_EvIMAG']) + len(LOOKS['IMMINENCE_EvFanMoments'])
live_top = sum(len(LOOKS[f]) for f in ('IMMINENCE_EvTitles', 'IMMINENCE_EvFrames', 'IMMINENCE_EvDropFX'))
live_html = []
for head, text, strips in LIVE:
    live_html.append('<h3 style="margin-top:22px">%s</h3><p class="sub">%s</p>' % (E(head), E(text)))
    for f, idx in strips:
        live_html.append('<div class="strip">%s</div>' % ''.join(tile(f, i) for i in idx))
live_steps = [
    step('Put your camera input (the clip from your capture card) on a layer and play it.', 'the artist on the output.'),
    step('From the <b>Effects</b> tab, drag <b>IM IMAG Looks</b> onto that clip.', 'the camera shot with the first look, Clean Broadcast.'),
    step('Open <b>Style</b> at the top of its controls and pick a look.', 'the picture change; the controls under Style change to that look\'s own.'),
    step('Drag a second effect onto the same clip, for example <b>IM Titles</b> or <b>IM Event Frames</b>, and type the artist\'s name in <b>Word</b> for Titles.',
         'the name strap or frame on top of the graded shot. Arena runs a clip\'s effects from top to bottom, so the one you add last sits on top.'),
    step('For the drop, add <b>IM Drop FX</b> last and keep it bypassed (switched off) until the drop.', 'the hits land on the beat when you switch it on; the shot comes back between them.'),
]

sections = []
for sec in dict.fromkeys(r[0] for r in rows):
    rs = [r for r in rows if r[0] == sec]
    intro = next((g[1] for g in ORIG_GROUPS if g[0] == sec), None)
    if intro is None:
        intro = 'Show tools for the operator.' if sec == 'Show tools' else \
                'From the Events pack: looks made for 20 kinds of events, each plugin with a Style list.'
    cards = []
    for r in rs:
        f = r[1][:-4]
        q = ' '.join([r[1], r[2], r[5], sec] + r[7]).lower()
        cards.append('<article class="pc" data-q="%s"><div class="ph"><div><b>%s</b> <span class="k k%s">%s</span><br><code>%s</code></div>'
                     '<span class="cnt">%d look%s</span></div><p>%s</p><div class="strip">%s</div></article>' % (
                         E(q), E(r[2]), r[3][0], E(r[3]), E(r[1]), r[4], '' if r[4] == 1 else 's', E(r[5]),
                         ''.join(tile(f, i) for i in range(len(r[7])))))
    sections.append('<section class="pg"><h3>%s <small>%d plugin%s</small></h3><p class="sub">%s</p>%s</section>' % (
        E(sec), len(rs), '' if len(rs) == 1 else 's', E(intro), ''.join(cards)))

page = r'''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>IMMINENCE install guide</title>
<meta name="claude:search" content="Install and update guide for the IMMINENCE VJ Pack, @N@ FFGL plugins for Resolume Arena 7 on Windows. Step-by-step: download the zip, unblock it, replace the DLL files in Extra Effects, check the plugins in Arena, set up the IM PC Stats footer, find the log and test in groups. Searchable list of every plugin by group.">
<style>
:root{color-scheme:light dark;--bg:#0b0d12;--bg2:#10131a;--card:#151922;--card2:#1b2030;--line:#262c3b;--text:#eef1f7;--muted:#9aa3b5;--soft:#c9cfdb;--b1:#ff3d8b;--b2:#33d6ff;--ok:#5be3a0;--fx:#33d6ff;--src:#ffb547;--tr:#ff5fa8}
@media (prefers-color-scheme:light){:root:not([data-theme=dark]){--bg:#f6f7fb;--bg2:#eef0f6;--card:#fff;--card2:#f3f5fa;--line:#dfe3ec;--text:#141824;--muted:#5b6478;--soft:#2c3344;--fx:#0a8fb8;--src:#b86e00;--tr:#c2187a;--ok:#13915a}}
:root[data-theme=light]{--bg:#f6f7fb;--bg2:#eef0f6;--card:#fff;--card2:#f3f5fa;--line:#dfe3ec;--text:#141824;--muted:#5b6478;--soft:#2c3344;--fx:#0a8fb8;--src:#b86e00;--tr:#c2187a;--ok:#13915a}
*{box-sizing:border-box;min-width:0}
html{scroll-behavior:smooth;scroll-padding-top:64px}
body{margin:0;background:var(--bg);color:var(--text);font:16px/1.6 "Segoe UI",system-ui,-apple-system,Roboto,Helvetica,Arial,sans-serif;overflow-x:clip}
a{color:var(--b2)}
.wrap{max-width:1080px;margin:0 auto;padding:0 18px}
header{border-bottom:1px solid var(--line);background:radial-gradient(900px 400px at 85% -10%,rgba(255,61,139,.22),transparent 60%),radial-gradient(800px 380px at 0% 0%,rgba(51,214,255,.18),transparent 60%),var(--bg2)}
header .wrap{padding:44px 18px 34px}
.logo{font-weight:800;letter-spacing:.32em;font-size:13px;color:var(--muted)}
.logo b{background:linear-gradient(90deg,var(--b1),var(--b2));-webkit-background-clip:text;background-clip:text;color:transparent}
h1{font-size:clamp(32px,6vw,52px);line-height:1.05;margin:12px 0 10px;letter-spacing:-.02em}
.lead{font-size:clamp(17px,2.2vw,19px);color:var(--soft);max-width:700px;margin:0}
.stats{display:flex;flex-wrap:wrap;gap:10px;margin-top:22px}
.stat{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:10px 16px}
.stat b{font-size:22px;display:block;line-height:1.1}.stat span{font-size:13px;color:var(--muted)}
.dl{display:inline-block;margin-top:22px;padding:13px 20px;border-radius:12px;font-weight:700;color:#0b0d12;text-decoration:none;background:linear-gradient(90deg,var(--b1),var(--b2))}
nav{position:sticky;top:0;z-index:5;background:color-mix(in srgb,var(--bg) 90%,transparent);backdrop-filter:blur(10px);border-bottom:1px solid var(--line)}
nav .wrap{display:flex;gap:6px;overflow-x:auto;padding:9px 18px;scrollbar-width:none}
nav a{flex:none;white-space:nowrap;text-decoration:none;color:var(--soft);font-size:14px;font-weight:600;padding:7px 12px;border-radius:999px}
nav a:hover{background:var(--card)}
section.main{padding:44px 0 8px}
h2{font-size:clamp(25px,3.4vw,32px);margin:0 0 6px;letter-spacing:-.01em}
h3{font-size:20px;margin:0 0 4px}h3 small{font-size:13px;color:var(--muted);font-weight:600;margin-left:6px}
.sub{color:var(--muted);margin:0 0 18px;max-width:720px}
ol.steps{counter-reset:s;list-style:none;margin:0;padding:0;display:grid;gap:10px}
ol.steps>li{counter-increment:s;position:relative;background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px 16px 14px 60px}
ol.steps>li::before{content:counter(s);position:absolute;left:14px;top:13px;width:32px;height:32px;border-radius:50%;display:grid;place-items:center;font-weight:800;font-size:15px;color:#0b0d12;background:linear-gradient(135deg,var(--b1),var(--b2))}
ol.steps p{margin:0}
.see{margin-top:6px!important;color:var(--soft);font-size:15px}.see b{color:var(--ok)}
code,.path{font-family:Consolas,"Cascadia Mono",ui-monospace,monospace;font-size:.9em;background:var(--card2);border:1px solid var(--line);padding:1px 6px;border-radius:6px;overflow-wrap:anywhere}
.note{background:var(--card);border:1px solid var(--line);border-left:4px solid var(--b2);border-radius:12px;padding:12px 16px;margin:16px 0;color:var(--soft)}
.note.warn{border-left-color:var(--src)}
.grp{display:grid;grid-template-columns:90px 1fr;gap:10px;padding:10px 0;border-top:1px solid var(--line)}
.grp span{color:var(--soft)}
.search{width:100%;font:inherit;font-size:16px;color:var(--text);background:var(--card);border:1px solid var(--line);border-radius:12px;padding:12px 14px;margin:0 0 18px}
.pg{margin:0 0 30px}
.tw{overflow-x:auto;border:1px solid var(--line);border-radius:14px;background:var(--card)}
table{border-collapse:collapse;width:100%;font-size:14px}
th,td{text-align:left;padding:10px 12px;border-bottom:1px solid var(--line);vertical-align:top}
th{font-size:12px;color:var(--muted);font-weight:700;background:var(--card2)}
tr:last-child td{border-bottom:0}
td:first-child{min-width:200px}td:last-child{color:var(--soft);min-width:260px}
.k{display:inline-block;font-size:12px;font-weight:700;padding:2px 9px;border-radius:999px;border:1px solid currentColor}
.kE{color:var(--fx)}.kS{color:var(--src)}.kT{color:var(--tr)}
.pc{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:14px 14px 10px;margin:0 0 12px}
.ph{display:flex;justify-content:space-between;gap:10px;align-items:flex-start}.ph b{font-size:17px}
.cnt{flex:none;font-size:13px;color:var(--muted);font-weight:600}
.pc>p{margin:6px 0 10px;color:var(--soft);font-size:14px}
.strip{display:flex;gap:10px;overflow-x:auto;padding-bottom:6px;scroll-snap-type:x proximity}
.lk{flex:none;width:168px;margin:0;scroll-snap-align:start}
.th{position:relative;width:168px;aspect-ratio:16/9;overflow:hidden;border-radius:8px;background:#000;border:1px solid var(--line)}
.th img{position:absolute;top:0;height:100%;max-width:none}
.lk figcaption{font-size:13px;line-height:1.3;margin-top:5px;color:var(--soft)}
.shot{display:block;width:100%;height:auto;border-radius:14px;border:1px solid var(--line);margin:4px 0 16px}
footer{padding:40px 0 60px;color:var(--muted);font-size:14px}
@media(max-width:600px){ol.steps>li{padding-left:54px}.grp{grid-template-columns:1fr}td:last-child{min-width:200px}}
</style>
</head>
<body>
<header><div class="wrap">
<div class="logo"><b>IMMINENCE</b> VJ PACK</div>
<h1>Install and update guide</h1>
<p class="lead">Every IMMINENCE plugin for Resolume Arena 7 on Windows: how to put the new files in the right folder, check that they work, set up the PC stats footer, and what each plugin does.</p>
<div class="stats"><div class="stat"><b>@N@</b><span>plugins</span></div><div class="stat"><b>@LOOKS@</b><span>looks</span></div><div class="stat"><b>@NO@ + @NE@</b><span>original + Events pack</span></div></div>
<a class="dl" href="@REPO@/releases/latest">Download the newest release</a>
</div></header>
<nav><div class="wrap"><a href="#install">Install</a><a href="#stats">PC Stats</a><a href="#live">Artist's live feed</a><a href="#problems">If Arena closes</a><a href="#unlock">Unlock</a><a href="#plugins">Every plugin</a><a href="#more">More guides</a></div></nav>
<main class="wrap">
<section class="main" id="install"><h2>Install or update</h2>
<p class="sub">About 5 minutes. Each step is one thing to do, then what you should see.</p>
<ol class="steps">@INSTALL@</ol>
<div class="note">Updating from an older version works the same way: the new files take the place of the old ones you moved to the Desktop.</div>
</section>
<section class="main" id="stats"><h2>IM PC Stats: your computer's readings on screen</h2>
<p class="sub">A source that shows the processor, memory, graphics card, video memory, temperature, Arena's frame rate and the time, as a footer or header bar, a corner card or a full-screen monitor.</p>
<img class="shot" src="data:image/jpeg;base64,@STATSIMG@" alt="IM PC Stats as a footer bar and as a corner card over a clip">
<p class="sub" style="margin-top:-8px;font-size:14px">A footer bar and a corner card over a clip, on the build computer while it was busy testing (so the processor reads red). It has no graphics card, so GPU, VRAM and TEMP show <code>--</code> there. The IMMINENCE watermark goes away when the pack is unlocked.</p>
<ol class="steps">@STATS@</ol>
<div class="note warn"><b>It sits in the picture, not in Arena's own window.</b> A plugin can only draw into the video, so IM PC Stats cannot appear in Arena's status bar at the bottom of the program. It shows wherever that layer goes: the preview, your outputs and your LED. To keep it off the LED, turn its layer on only while you check, or ask me for the steps to send it to an operator monitor only.</div>
<div class="note">GPU load and video memory come from NVIDIA's own reading on NVIDIA cards (temperature too), and from Windows on other cards (no temperature: it shows <code>--</code>). Readings are taken twice a second on a separate thread, so they never slow Arena down. Its own cost is tiny: about a third of a typical IMMINENCE look.</div>
</section>
<section class="main" id="live"><h2>For an artist's live camera feed</h2>
<p class="sub">@LIVENEW@ new looks are made for the camera shot itself and @LIVETOP@ more go on top of it (names, frames and drop hits), plus the original tools below. Each look was checked one by one on a sample stage camera shot; the notes say which keep the artist clear.</p>
<ol class="steps">@LIVESTEPS@</ol>
@LIVE@
</section>
<section class="main" id="problems"><h2>If Arena closes when it starts</h2>
<p class="sub">Every IMMINENCE plugin catches its own errors and writes them to a log, so this should be rare. If it happens:</p>
<ol class="steps">@PROBLEMS@</ol>
<h3 style="margin-top:22px">Test groups</h3>
@GROUPS@
</section>
<section class="main" id="unlock"><h2>Unlock</h2>
<ol class="steps">@UNLOCK@</ol>
</section>
<section class="main" id="plugins"><h2>Every plugin</h2>
<p class="sub">Every look with a preview from the build computer (effects on a sample stage camera shot, sources on black, transitions half way). Swipe a row sideways to see all the looks of that plugin. The IMMINENCE watermark in the previews goes away when the pack is unlocked. Search by name, look, file or what it does. Effects go on a clip, sources are clips of their own (black is see-through), transitions are picked in a layer's Transition settings.</p>
<input class="search" id="q" type="search" placeholder="Search, for example: wedding, border, countdown, IM Halo" aria-label="Search plugins">
<div id="list">@SECTIONS@</div>
</section>
<section class="main" id="more"><h2>More guides in the zip</h2>
<div class="tw"><table><tbody>
<tr><td><code>IMMINENCE-Guide.html</code></td><td>The easy guide to the original tools, with a search box.</td></tr>
<tr><td><code>IMMINENCE-Events-Guide.html</code></td><td>Every Events pack look, searchable by event type and weight.</td></tr>
<tr><td><code>EVENTS-PACK.txt</code></td><td>The same looks as plain text.</td></tr>
<tr><td><code>GPU-COST.txt</code></td><td>How heavy each look is for the graphics card.</td></tr>
<tr><td><code>PIXEL-MAP-GUIDE.txt</code></td><td>IM Pixel Map step by step.</td></tr>
<tr><td><code>HOW-TO-INSTALL.txt</code></td><td>This guide's install steps as plain text.</td></tr>
</tbody></table></div>
</section>
</main>
<footer><div class="wrap">IMMINENCE VJ Pack for Resolume Arena 7 (Windows, 64-bit). <a href="@REPO@">Source and releases on GitHub</a>.</div></footer>
<script>
{const q=document.getElementById('q'),rows=[...document.querySelectorAll('#list .pc')],secs=[...document.querySelectorAll('#list .pg')];
q.addEventListener('input',()=>{const w=q.value.trim().toLowerCase().split(/\s+/).filter(Boolean);
rows.forEach(r=>{r.hidden=!w.every(x=>r.dataset.q.includes(x))});
secs.forEach(s=>{s.hidden=![...s.querySelectorAll('.pc')].some(r=>!r.hidden)})});}
</script>
</body>
</html>
'''
unlock = [
    step('Drag any IMMINENCE effect onto a clip and scroll to the bottom of its controls.', 'a box called <b>Unlock code</b>.'),
    step('Type your code in the box and press <b>Enter</b>.',
         'the box\'s name changes to <b>Unlocked</b>. Every IMMINENCE plugin on this computer unlocks and stays unlocked. '
         'Without the code everything still works, with an IMMINENCE watermark.'),
]
img_path = os.path.join(ROOT, 'docs', 'img', 'pc-stats.jpg')
import base64
img = base64.b64encode(open(img_path, 'rb').read()).decode() if os.path.exists(img_path) else ''
out = page
for k, v in {'@N@': str(N), '@LOOKS@': str(looks), '@NO@': str(n_orig), '@NE@': str(n_ev), '@REPO@': REPO,
             '@INSTALL@': ''.join(install), '@STATS@': ''.join(statsteps), '@PROBLEMS@': ''.join(problems),
             '@GROUPS@': group_html(), '@UNLOCK@': ''.join(unlock), '@SECTIONS@': ''.join(sections), '@LIVE@': ''.join(live_html), '@LIVESTEPS@': ''.join(live_steps), '@LIVENEW@': str(live_new), '@LIVETOP@': str(live_top), '@STATSIMG@': img}.items():
    out = out.replace(k, v)
if not img:
    raise SystemExit('docs/img/pc-stats.jpg is missing')
dst = os.path.join(ROOT, 'docs', 'IMMINENCE-Install-Guide.html')
open(dst, 'w').write(out)
print('wrote %s: %d plugins, %d looks, %d KB' % (os.path.relpath(dst, ROOT), N, looks, len(out) // 1024))
