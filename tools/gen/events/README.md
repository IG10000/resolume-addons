# Writing styles for the IMMINENCE Events pack

Every file `tools/gen/events/<Family>.fx` becomes one plugin, `IMMINENCE_Ev<Family>.dll`, with a **Style**
dropdown that holds all its styles. `tools/gen/generate_events.py` turns the files into C++; the plugin base
(`src/core/ImPlugin`) is shared with the original 43 plugins.

## File format

```
@family {"family":"Beams","fid":"IEBM","name":"IM Beams","kind":"source","group":"Beams & Light","desc":"IMMINENCE: ..."}
@common
// optional GLSL shared by every style of this file
@style {"id":"bm-sky","label":"Sky Trackers","desc":"One plain sentence.","events":[1,2,13,18],"weight":"medium","params":[["Beams",4,{"ints":[2,12]}],["Speed",0.4],["Mode",0,{"steps":["Sweep","Cross","Random"]}],["Safe flash",1,"toggle"]]}
vec3 fx(vec2 uv){
  ...
}
@style {...}
...
```

- The `@family` and `@style` lines are one-line JSON: numbers need a leading zero (`0.5`, never `.5`).
- `kind`: `effect` (on a clip, reads it with `src(uv)`), `source` (its own clip, nothing to read), `mixer` (transition).
- `events`: the event types (numbers 1 to 20 below) the style is made for. `weight`: `light`, `medium` or `heavy`,
  set from measurement: `tools/host/cost.py` times every look, and a look under 1.5x a typical IMMINENCE look (median of
  the 43 original plugins' looks) is light, 1.5x to 3x medium, 3x or more heavy. The multiples are in `cost.json`.
- `id` must be unique across all files. `label` is what the VJ sees (keep it short, plain English).
- **Controls** (`params`), at most 8 per style, in order they become `uP0`, `uP1`, ...:
  - `["Speed", 0.4]`: slider 0..1, read `uP0`.
  - `["Beams", 4, {"ints":[2,12]}]`: dropdown 2..12, default is the **index** (4 means 6). Read `irange(uP0,2.,12.)`.
  - `["Mode", 0, {"steps":["A","B","C"]}]`: dropdown of names, default index. Read `opt(uP1,3)` (0, 1 or 2).
  - `["Safe flash", 1, "toggle"]`: on/off, read `uP2>.5`.

## What every style gets

The shader prelude (`tools/gen/effects.json` PRELUDE) and `lib.glsl` are added before each style. Useful pieces:

- Inputs: `uv` 0..1, `uRes` (pixels), `aspect()` (vec2(w/h,1)); `vec2 p=(uv-.5)*aspect();` gives centred coordinates
  with the picture 1 tall. `src(uv)` = the clip (effects). Transitions: `TA(uv)` old clip, `TB(uv)` new clip, `prog()` 0..1.
- Time: `uTime` seconds; for slow cyclic motion that must stay exact for hours use `tmod(rate, period)`.
  Beat: `uBeats` (beats since start, follows Arena's BPM), `uBeat` (0..1 inside the beat), `kick()` (a hit on each
  beat that the user's **Beat punch** control scales). `bphase(n)` / `bindex(n)`: phase / index of n-beat cycles.
  `secPerBeat()`, `sinceLaunch()`.
- Noise and hash: `h11 h21 h22 vnoise fbm fbmT warp`. Colour: `hsv(h,s,v) pal(t) luma hue gold(t) aces screenB`.
- Shapes (signed distance, negative inside): `sdCircle sdBox sdRB(rounded box) sdSeg sdStar sdHeart sdHex`,
  `fillAA(d)` (antialiased fill), `lineAA(d,w)`, `glow(d,w)`. Digits: `sdDigit`, `sdNumber(p,value,digits,stroke)`.
- Text: `wordAt(p,centre,height)` samples the word the VJ types in the **Word** box (0..1). Using it adds the Word
  and Font controls to the plugin.
- Previous frame (trails, feedback): `prevf(uv)`; using it turns on the feedback buffer.
- Flash safety: `flashEnv(beatsPer, decayPerSecond, safe)` gives a flash envelope that never goes faster than
  **3 flashes per second** when `safe` is on, at any tempo.
- Return value: `vec3 fx(vec2 uv)` returns the colour. Sources are drawn on a see-through background: black is
  see-through, and brightness makes it solid (the VJ can switch **Background** to Black).

## House rules (world standard and safe on a show PC)

1. **Original work only.** Learn from the peak shows, never copy a show's, artist's or brand's visuals, logos,
   characters or lettering. No religious, national or cultural symbols drawn as exact copies; patterns are
   original families *inspired by* a craft (weaving, resist dye, beadwork) and named that way.
2. **Flash safety.** Anything that flashes or strobes has a `Safe flash` toggle (default on) and uses
   `flashEnv` or an equivalent cap: no more than 3 flashes per second, no full-screen saturated red flashes,
   no high-contrast stripe patterns that flicker.
3. **IMAG respect.** Effects for live camera keep faces readable and skin tones natural by default; strong looks
   sit behind a Mix or Amount control. Never replace the performer.
4. **Beat and phrase.** Big changes land on bars or 4/8/16-bar phrases (`bindex(4.)`, `bindex(16.)`), accents on
   beats (`kick()`); slow motion uses `uTime`.
5. **Performance budget** at 1920x1080 on a mid-range GPU: light < 0.5 ms, medium < 1.5 ms, heavy < 3 ms. In
   practice: keep loops small (<= 24 iterations, nested <= 64 total), texture reads per pixel <= 16 for light,
   <= 40 for heavy, use `textureLod(uSrc,uv,lod)` mipmaps for blur instead of many taps, no `for` loops with
   bounds read from uniforms (use a constant bound and `break`).
6. **Antialiasing everywhere**: edges with `fillAA` / `smoothstep` over ~1.5 pixels, no aliasing shimmer.
7. **No NaN or black holes**: guard `pow`, `log`, `sqrt` and divisions; clamp the result to 0..1+.
8. **Plain-English labels** and a one-sentence `desc` saying what the VJ sees.

## Test

```
DISPLAY=:99 python3 tools/gen/evtest.py --build build/<yours> --family Beams        # compile, build, render
```
It compiles every shader with glslangValidator, builds the plugin, loads it in the test host (the same way Arena
loads it), checks the GL state, and saves `build/evshots/sheet_<Family>.png` (one picture per style; the faint
IMMINENCE watermark is the lock, not a bug).

## Event types (numbers for "events")

1 Concerts and tours · 2 Music festivals · 3 EDM and club nights · 4 Weddings · 5 Corporate conferences ·
6 Product launches · 7 Award shows and galas · 8 Fashion shows · 9 Sports and halftime · 10 Esports ·
11 TV and live studio · 12 Church and worship · 13 Political and national · 14 Trade shows · 15 Brand activations ·
16 Theatre and dance · 17 Birthdays and private parties · 18 Countdowns and New Year · 19 Immersive art ·
20 Cultural and carnival
