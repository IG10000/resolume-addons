# IM Color Engine and IM Enhance: technical reference (v2)

This document is for a programmer reviewing the two colour plugins of the IMMINENCE pack. It describes **exactly
what the code does**, in order, with every formula and constant. Section 9 maps every point from the two code reviews
(24 items) to what was done. Section 10 lists what is still open. Section 11 is the full shader source.

v2 replaces the v1.0.6 design that the reviews looked at. The v1.0.6 versions stay in the browser preview, under the
category **Before**, for side-by-side comparison.

---

## Contents

1. [Where the code lives](#1-where-the-code-lives)
2. [The frame in Arena: passes, textures, precision](#2-the-frame-in-arena)
3. [Shader conventions](#3-shader-conventions)
4. [The colour core (shared by every mode and look)](#4-the-colour-core)
5. [Shared passes: meter, bloom, HDR base, motion](#5-shared-passes)
6. [IM Color Engine: the six modes](#6-im-color-engine-the-six-modes)
7. [IM Enhance](#7-im-enhance)
8. [How it is tested](#8-how-it-is-tested)
9. [The review items, one by one](#9-the-review-items-one-by-one)
10. [Still open](#10-still-open)
11. [Appendix: full shader source](#11-appendix-full-shader-source)

---

## 1. Where the code lives

| What | File |
|---|---|
| **Source of truth for every shader** (WebGL2 / GLSL ES 3.00) | [`preview/index.html`](../preview/index.html): `CORE2`, `LIB2`, `METER`, `BLOOM`, `HDRBASE`, `MOTION`, `ENH2_LIB`, the `eng-*` and `enh-*` effects |
| Export → JSON → plugin tables | [`tools/gen/export.js`](../tools/gen/export.js), [`tools/gen/generate.py`](../tools/gen/generate.py) |
| Generated tables (shaders, passes, controls) | [`src/generated/ColorEngine.inc`](../src/generated/ColorEngine.inc), [`src/generated/Enhance.inc`](../src/generated/Enhance.inc), [`src/generated/prelude.inc`](../src/generated/prelude.inc) |
| Runtime (passes, linear input, alpha, warm-up, fresh frames) | [`src/core/ImPlugin.cpp`](../src/core/ImPlugin.cpp): `ProcessOpenGL`, `RunPasses`, `WarmUp`, `SetCommonUniforms` |
| Fixed shaders (copy, linear copy, composite) | [`src/core/ImShaders.h`](../src/core/ImShaders.h) |
| Acceptance tests on the real plugins | [`tools/host/acceptance.py`](../tools/host/acceptance.py) |

The generator only swaps the GLSL header and adds two uniforms. **The maths is the same text in the browser preview
and in Arena.** Both also run the passes with the same rules (`runPasses` in the preview, `RunPasses` in C++).

---

## 2. The frame in Arena

```mermaid
flowchart LR
  A["Arena input<br/>(display-encoded)"] -->|"copy + exact sRGB decode<br/>full size"| S["src: RGBA16F, linear light<br/>full mip chain"]
  S --> P1["meter: 64x64 x2 + 4x1 state<br/>(Auto Master, HDR)"]
  S --> P2["bloom: 6 down + 5 up<br/>(Auto Master, Neon, Enhance)"]
  S --> P3["HDR base: 1/8 size, bilateral"]
  S --> P4["motion: 1/4 and 1/16 size"]
  P1 & P2 & P3 & P4 --> M["style pass at FULL size<br/>out: RGBA16F (display-encoded)"]
  S --> M
  M -->|"composite: Mix, keep alpha, watermark"| R["Arena framebuffer"]
```

1. **Copy (`kImCopyLin`).** Arena hands plugins **premultiplied** colour (Resolume's FFGL sample AddSubtract:
   "The InputTexture contains premultiplied colors"), so the colour is first divided by alpha (where alpha > 0). It is
   then decoded with the **exact piecewise sRGB curve** into **RGBA16F** (`IM_F_LINEAR` families only).
   `glGenerateMipmap` builds the chain, so every mip is an average of real light.
2. **Passes.** Declared per style (section 5) and run in order. Sizes are `1/n` of the *working* size (the Quality
   setting) or fixed. Formats are RGBA16F (filtered) or RGBA32F (state, read with `texelFetch`). Optional mips.
   Optional feedback: a second target, so a pass or the style can read `<pass>@prev`, last frame's result. Pass outputs
   are bound to texture units 8 and up. **Textures are shared** by every style whose pass has the same id, size and
   format (only one style renders per frame): the nine Enhance looks use one set of glow textures. **Identical shaders
   are compiled once** (Enhance: 12 programs instead of 108).
3. **Style pass.** Always at **full size**, whatever the Quality (sharpness is never lost). It reads the passes through
   its declared inputs, writes display-encoded values to RGBA16F, and `MAIN` clamps to [0, 1].
4. **Composite.** Colour plugins (`IM_F_KEEPALPHA`): `rgb = mix(original, clamp(fx) × alpha, Mix)`, so the straight
   result is multiplied back by **the input's own alpha**, which is kept. With **Glow fills transparent areas** on, the
   old rule applies: `rgb = mix(original, fx, Mix)`, `alpha = max(a, maxrgb × Mix)`. Every plugin finally clamps
   `rgb ≤ alpha`, because Arena expects premultiplied output.

**Fresh frames.** `freshFrames` counts frames since the style started. It resets to 0 when the style changes, the size
changes, or Arena has not called the plugin for more than 1 s (bypassed effect, stopped clip; a shorter stall, such as
a heavy clip loading, keeps trails and the meter). On reset, every
feedback target is cleared. Shaders get it as `uFresh`. `hist()` never reads frames older than `uFresh − 1`, and the
meter re-initialises from the current frame.

**Warm-up.** At `InitGL` every style program and pass program is compiled, and each style is **drawn once** into its
own targets. Drivers finish preparing a shader on its first real draw, so this removes the stall on the first switch
(measured: 372 ms → normal frame time).

**History** (Motion Boost, IM Time …): at most 768 px wide, RGBA16F for linear families. Depth per family:
`ImFamilyDef::historyFrames` (Color Engine 16, since Motion Boost reaches back 12; others 48); shaders get it as `uHN`.

**Memory and size readout.** `MemoryBytes()` adds up every texture an instance holds. The **Quality** control shows
`in W×H` (the incoming texture's own size), `out W×H` (the render size) and that figure, for example
`High - in 1920x1080, out 6420x1682, 247 MB`. Measured at 6420 × 1682: Enhance 247 MiB, Color Engine 300 MiB per
instance (v1.0.7: 687 and 393). See [REHEARSAL.md](REHEARSAL.md).

---

## 3. Shader conventions

| Item | Convention |
|---|---|
| `uSrc` | **Linear light** in Color Engine and Enhance (16-bit) |
| `toLin` / `toGam` | Exact sRGB EOTF / OETF (piecewise, 0.04045 / 0.0031308) |
| `lumL(c)` | Rec.709 luminance **of linear values** |
| `luma(c)` | Rec.709 weights on display-encoded values (only used in the grading space and detail stages) |
| Controls | `uP0..uP15`, 0..1. Dropdowns and switches send fixed values (see each table) |
| `uRes` / `uSrcRes` | Size of the target being drawn / size of `src` |
| `uRefH` | Reference height: the picture height, or the **median height of the selected slices** when a slice layout is loaded |
| `lodR(l)` | `l + log2(uRefH / 1080)`: blur sizes are the same share of the picture on any canvas |
| `uDT` | Seconds since the last frame |
| `smoothstep` | Replaced in every shader by `imSS`, defined for edges in either order (GLSL leaves the built-in undefined when edge0 ≥ edge1) |

---

## 4. The colour core

### 4.1 OKLab and the screen's limit

- `lin2ok` / `ok2lin`: Björn Ottosson's OKLab (2020).
- `okMaxC(L, a, b)`: the largest chroma the screen can show at lightness L and hue direction (a, b). It uses Ottosson's
  analytic method from "sRGB gamut clipping" (MIT): `okMaxSat` (a polynomial plus one Halley step) gives the cusp. Below
  the cusp, the boundary is the straight line from black. Above it, a triangle guess plus one Halley step on the three
  channel constraints.
- **Accuracy**, measured against a 40-step bisection on 25 lightness × 72 hue values: max absolute error 0.00027, mean
  0.00001. v1's 8-step bisection had a resolution of 0.0014, and this is also much cheaper.

### 4.2 Chroma boost (`boostC`, `chromaBoost`)

```
boostC(C, k, Cs):                      // C = input chroma, k = boost, Cs = screen limit (x 0.99)
  if k <= 1: return C*k                // exact; k = 1 is a perfect pass-through
  room = max(Cs, C) - C
  return C + room * x/(1+x),   x = (C*k - C) / room
```

- At k = 1 the output is exact.
- The output is never below the input.
- It is strictly increasing in C, so neighbouring colours never merge (acceptance test: three reds keep 100% of their
  separation).
- It approaches the limit slowly. An earlier v2 draft used `tanh` there: it piled colours up against the limit, and
  the limit's structure showed as lines on faces. `x/(1+x)` fixed that.

### 4.3 Final steps (`finish`)

```
shoulder(c, amt):  identity below k = mix(1, 0.6, amt); above it the brightest channel eases into 1 with tanh and all
                   three channels are scaled together, so a bright gold stays gold (hue kept). amt 0 = only a
                   hue-preserving limit at 1.
gamutMap(c):       if any channel is outside [0, 1]: keep OKLab lightness and hue, lower only chroma to okMaxC.
encode:            toGam (exact sRGB)
dither:            interleaved gradient noise (Jimenez 2014), +-0.5/255, STILL (it does not change between frames),
                   scaled by blackW
```

### 4.4 Preserve black

`blackW(l0) = smoothstep(0, 0.0035, maxc(l0))` on the **linear input** (0 at true black, 1 from about 3/255 up).
`keepBlack(c, l0, on) = mix(l0, c, blackW)`. Every mode applies it **after** its lifts, tints and colour work and
**before** the glow. In a blackout there is no light in the picture, so there is no glow either. Grain and dither are
scaled by `blackW` too. Result: **0/255 in a blackout in every mode and look** (acceptance test 1).

### 4.5 Detail (`detailEnc`, display-encoded)

```
c, N, S, E, W = display-encoded centre and cross neighbours;   mn, mx = their min and max
c = mix(c, edgeAA(c), aa)                                   // FXAA 3.11 console style
b1 = enc(mip 1), b2 = enc(mip lodR(2.5)), b3 = enc(mip lodR(4.5))
flatness = 1 - smoothstep(.008, .06, |b1 - b2|)
dark     = mix(.35, 1, smoothstep(.03, .2, luma(c)))        // less fine gain in dark, noisy areas
shift = (b1-b2)*med*1.4 + (b2-b3)*large*1.1                 // smooth bands
hi    = (c-b1)*fine*1.8*(1 - flatness*guard)*dark            // fine band
      + CAS(c, N,S,E,W, amount = sharp*dark, weight cap -0.2)
r     = c + shift + hi
free  = shift * (1 - smoothstep(.04, .2, max(mx - mn)))       // window may move with the smooth bands, not at hard edges
marg  = (mx - mn) * mix(.3, .02, halo) + .002
r     = clamp(r, max(mn - .35*marg, .88*mn) + free, mx + marg + free)    // ONE limiter, after everything (per channel)
r    += clamp(luma(r), same window on the neighbours' brightness) - luma(r)  // and on brightness: between neighbours of
                                                                          // different colours the per-channel window is
                                                                          // too wide (found by the acceptance test)
return clamp(r, 0, 1)   // detail stops at white and black, so the final hue-preserving limit never darkens a pixel
```

`debandEnc` blends toward mip 1.5 only in soft gradients. The dither is added at the very end (4.3), not here.

---

## 5. Shared passes

### 5.1 Meter (`METER(mode, speed, hold)`, Auto Master and HDR Fusion)

| Pass | Size | Content |
|---|---|---|
| `mA` | 64 × 64, mips | per cell, 4 sub-samples: `(rgb·w, w)` |
| `mB` | 64 × 64, mips | `(log2(Y)·w, Y⁴·w)` |
| `st` | 4 × 1, RGBA32F, feedback | adapted state (below) |

**Weights.** **Ignore black**: `w = smoothstep(0.0002, 0.0015, Y)`, so the black between LED surfaces does not count.
**Slices**: `w = sliceCover(uv)`, inside the slices switched on in the Slices group (falls back to Ignore black with no
layout). **Whole picture**: `w = 1`.

**Statistics** come from the 1 × 1 top mips (exact averages, 64 is a power of two):
- log-average luminance `B.x / A.w`
- mean colour `A.rgb / A.w`
- highlight level `(B.y / A.w)^(1/4)`

**State update** (per frame, `uDT` seconds):

```
init (first frames after a reset): adapt = measurement
Hold Auto on, or nothing valid metered (blackout with Ignore black): keep the state
diff = meas - adapt (stops)
if |diff| > 1 stop: hold += dt; while hold < 0.4 s nothing moves (a flash or a blackout); after that tau = 0.25 s
else:               hold = 0; tau = 0.6 s brighter / 1.4 s darker (like the eye: Unreal's Speed Up / Speed Down idea)
a = 1 - exp(-dt * mix(0.25, 4, Adaptation speed) / tau);   adapt += diff*a;  colour and highlight follow with a
frames-since-cut = 0 when the raw measurement jumps > 1.5 stops frame to frame
```

### 5.2 Bloom (`BLOOM(threshold, spread)`)

Jimenez, "Next Generation Post Processing in Call of Duty: Advanced Warfare" (SIGGRAPH 2014):
- `b1` (½ size): 13-tap downsample with a **Karis average**, which weights the 5 groups by 1/(1+luminance) so single
  bright pixels don't flicker. Then a **soft-knee threshold**.
- `b2…b6`: 13-tap downsamples, each half the size of the last.
- `u5…u1`: 3 × 3 tent upsample of the coarser level × spread, plus this level, ÷ (1 + spread).

The chain is relative to the picture, so the glow covers the same share of a 1080 or a 6420-wide canvas.

### 5.3 HDR base (`HDRBASE(scale)`)

- `hl` (⅛ size): log2 luminance averaged from 4 taps.
- `hx`, `hy`: separable cross-bilateral filter, 9 taps. The spatial step is set so the radius is
  `mix(1.5%, 8%, Local scale)` of the reference height. Range σ = 0.8 stops.
- The style then rebuilds the base at full size with a **joint bilateral upsample**: the 4 nearest low-res values,
  weighted by bilinear distance × `exp(−(log Y − base)² / 0.72)`.

### 5.4 Motion (`MOTION(range)`)

| Pass | Size | Content |
|---|---|---|
| `ml` | ¼, mips, feedback | display-encoded luma (so `ml@prev` is last frame) |
| `mc` | 1/16 | full search, 9 × 9 candidates, 3 × 3 block SAD at mip 2 of `ml`, small-vector prior |
| `mf` | ¼, feedback | 7 predictors (zero, coarse at centre + 4 neighbours, last frame's vector), then ±2 texel refine; confidence from SAD and block contrast |
| `ms` | ¼ | 3 × 3 confidence-weighted smoothing |
| `md` / `mst` | 1/16 + 1 × 1 | mean frame difference → frames since a hard cut |

---

## 6. IM Color Engine: the six modes

Every mode starts from `l0 = lin(uv)` (linear input) and ends with `finish`.

### 6.1 Auto Master

| Slot | Control | Default |
|---|---|---|
| uP0 | Auto exposure | 0.60 |
| uP1 | Auto white balance | 0.50 |
| uP2 | Adaptive contrast | 0.55 |
| uP3 | Detail | 0.50 |
| uP4 | Colour boost | 0.45 |
| uP5 | Highlight protection | 0.60 |
| uP6 | Shadow detail | 0.35 |
| uP7 | Glow | 0.15 |
| uP8 | Debanding | 0.50 |
| uP9 | Metering: Ignore black / Slices / Whole picture | Ignore black |
| uP10 | Adaptation speed | 0.50 |
| uP11 | Hold Auto | off |
| uP12 | Preserve black | on |

Passes: meter + bloom (threshold 0.35, spread 0.65).

```
e = detailEnc(fine .8d, med .6d, large .25d, halo .9, guard .7, sharp .6d)   (d = Detail);  e = debandEnc(e, Debanding)
c = toLin(e)
expo = clamp(.18 / adaptedMean, .4, 3.5);  expo = min(expo, max(1, 1.15 / highlight));  c *= mix(1, expo, AutoExposure)
white balance: grey-world gains from the adapted mean colour, clamp .7–1.45, only when the metered frame is neutral
contrast: display-encoded, pivot = the adapted mid-tone after exposure, slope 1 + .6·AC·need + .15·AC
shadow detail lift, chromaBoost(1 + 1.2·ColourBoost), keepBlack
c += bloom * Glow * 1.5                       // glow before the highlight shoulder
finish(rolloff = Highlight protection, dither = Debanding)
```

### 6.2 Ultra Detail

`detailEnc(all eight controls) → debandEnc → keepBlack → finish(dither = Debanding)`.

### 6.3 Chroma Max

```
lab = lin2ok(l0);  C, h
skin = (1 - smoothstep(0, .45, |h - 0.9 rad|)) * smoothstep(.02, .06, C) * SkinProtection
h = purifyHue(h, HuePurify * (1 - skin))       // see below
Cw = C·(1 + 1.6·Boost·(1 - .7·skin)) + (C - C_local)·1.5·ColourContrast      (C_local from mip lodR(5))
L  = lab.L * mix(.8, 1.2, Brightness)
ab = Cw·dir(h) + split-tone tints (shadows / highlights)     // tint BEFORE the one gamut step
C2 = |ab|;  Cf = C2 <= C ? C2 : C + room·x/(1+x)  (room to okMaxC·.99)
Cf = mix(C2, Cf, GamutSafety);   keepBlack;   finish
```

**`purifyHue`.** The hues of the 6 screen primaries and secondaries in OKLab (R 0.510, Y 1.916, G 2.487, C 3.399,
B 4.609, M 5.731 rad) cut the circle into 6 intervals. Inside one, `t ∈ [0, 1]` and
`t' = t − k·sin(2πt)/(2π)`. The shift is zero at both anchors **and at the midpoint**, largest at the quarter points,
and monotonic for k ≤ 1. A gradient stays a gradient (v1 jumped by up to ±24° at the midpoint).

### 6.4 HDR Fusion

| Slot | Control | Default |
|---|---|---|
| uP0 | Compression | 0.55 |
| uP1 | Detail | 0.55 |
| uP2 | Shadow lift | 0.45 |
| uP3 | Highlight recovery | 0.55 |
| uP4 | Local scale | 0.50 |
| uP5 | Colour boost | 0.35 |
| uP6 | Contrast | 0.50 |
| uP7 | Metering | Ignore black |
| uP8 | Adaptation speed | 0.50 |
| uP9 | Hold Auto | off |
| uP10 | Preserve black | on |

```
base = joint-bilateral(hy, log2 Y);   det = clamp(log2 Y - base, -2.5, 2.5)
pivot = clamp(mix(adaptedMean, log2 .18, .7), log2 .06, log2 .3)
nb = pivot + (base - pivot)·mix(1, .3, Compression)
nb += .45·ShadowLift·max(0, pivot-2 - base) - .45·HighlightRecovery·max(0, base - (pivot+1.5))
nb = pivot + (nb - pivot)·mix(.8, 1.3, Contrast)
c = l0 · clamp(2^(nb + det·mix(1, 2.4, Detail)) / Y, 0, 16)      // RGB scaled together: hue kept
chromaBoost(1 + ColourBoost), keepBlack, finish(rolloff .7)
```

### 6.5 Motion Boost

```
mv = ms.xy (uv per frame), conf = ms.z
ref = mv · (1/60) / dt                       // the same look at 30 or 60 fps
moving = smoothstep(lo, hi, |ref| in picture heights) · conf
streak: 10 samples along ref·mix(1, 8, StreakLength); glow from the streak above .17 linear
trails: hist(age 3, 6, 9, 12) only if the age is newer than min(uFresh, frames since cut)
still areas: detailEnc sharpen;   finish
```

### 6.6 Neon Amplify

Black crush, `chromaBoost(1 + 1.3·Colour)`, then bloom (threshold `mix(.15, .8, Threshold)²`, spread from Glow size).
The bloom's R and B are offset by `0.006·Chromatic halo` for the fringe. `finish(rolloff .75)`.

---

## 7. IM Enhance

Each look = `#define LOOK n` + `ENH2_LIB`. Controls: Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint,
Highlight rolloff, Shadow lift, Glow, Grain, **Preserve black** (new). Bloom pass: threshold 0.26 linear, spread 0.7.

```
1. clarity gain g = 2^clamp((log2 Y(mip 1) - log2 Y(blur lodR 3.5/5.5)) · mix(0, 1.1, Clarity), -1.2, 1.2)
   (from the MEDIUM band: the fine detail is not in it, so it cannot amplify the sharpening)
2. CAS sharpen (encoded, weight cap -0.2, less in dark areas), times g, then ONE limiter against the
   clarity-adjusted neighbourhood (margin 25% of the local range)
3. exposure in stops: x 2^((Exposure - .5)·4 + look offset)  (+-2 stops);  white balance as linear gains (old gamma gains ^2.2)
4. grading space (display-encoded): shadow lift, the LOOK grade (table), contrast pivoting at mid grey (.46 = 18%)
5. vibrance in OKLab: k = 1 + 1.3·Vibrance·(1 - C/Cmax)·(1 - .65·skin), boostC
6. keepBlack;  + bloom · Glow · 1.4 · (1 + .3·kick);  finish(rolloff = .8·Highlight rolloff, dither 1)
7. grain only if Grain > 0 (moving), scaled by blackW
```

The nine looks keep their v1 grade (Cinema Print warm highlights and teal shadows, and so on: see the appendix). Their
default slider values and a per-look exposure offset were **re-fitted numerically** to the v1.0.6 look: a coordinate
search on exposure, contrast, vibrance, shadow lift and rolloff, minimising the mean OKLab ΔE against v1.0.6 over three
test pictures (stage scene, test card, neon loop). Exposure stays centred at 50% for every look. The remaining
differences are intended: highlights are no longer clipped flat, and black stays black.

---

## 8. How it is tested

[`tools/host/acceptance.py`](../tools/host/acceptance.py) runs the **real plugins** in the Linux test host (which loads
them like Arena does) on test clips that are also in the browser preview (**Test clips**: Hues, Gold logo,
Reds & skin, Flash & cut, Strip).

| Test | Clip | Pass condition |
|---|---|---|
| Preserve black, every mode and look | Gold logo (blackout at 8–10 s) | brightest value 0/255 (control: v1 behaviour gives 3/255) |
| Hard cut to black, every mode and look | Cut to black (moving neon, then black) | 0/255 two frames and two seconds after the cut |
| Soft logo edge (premultiplied input, as Arena sends) | soft white logo over black, grey, red | edge error ≤ 8/255 beyond the logo itself |
| Size readout | 320×180 input into 640×360 | Quality shows "in 320x180, out 640x360" |
| Pause vs stall | IM Time | a 1.5 s pause resets; a 0.6 s stall does not |
| Memory / switching at 6420 × 1682 | any | Enhance ≤ 260 MiB, Color Engine ≤ 320 MiB; switch frame < 1.6 × a normal frame |
| Flash hold | Flash & cut | face brightness after a white flash = before, within 4% |
| Strip metering | Strip | Ignore black: same exposure full-frame and in a thin strip (±8%); Whole picture visibly fooled (control) |
| Three reds | Reds & skin | the closest pair keeps > 70% of its OKLab separation, at default and full boost |
| Hue seams | Hues | largest neighbour-pixel step with Hue purify 100% < 2.5 × the one with purify 0 |
| Alpha | stage scene with an alpha ramp | output alpha = input alpha within 1.5/255 |
| No old frames | IM Time after a 0.6 s pause | the first frame uses only the current picture |
| Overshoot | test card, fine + sharpen at 100% | brightness overshoot < 25/255, never below 88% of the local minimum |
| Still picture | Reds & skin, Grain 0 | consecutive frames identical |
| Style switch | any | the switch frame is not a compile stall |

The test host cannot measure GPU time (it renders in software). **Frame time on a real GPU is still to be measured in
Arena** (section 10).

---

## 9. The review items, one by one

| # | Item | Done |
|---|---|---|
| 1 | Reversed `smoothstep` | `imSS` replaces the built-in in every shader of every plugin (works in both directions; equal edges = step) |
| 2 | Alpha raised by brightness | Color Engine and Enhance keep the input's alpha; **Glow fills transparent areas** switch (off by default) |
| 3 | 8-bit intermediate | input decoded to linear in RGBA16F; mips of real light; history RGBA16F |
| 4 | First-use compile stall | everything compiled **and drawn once** at load (`WarmUp`) |
| 5 | Old frames reused | `uFresh` resets on style change, size change, or > 0.25 s without a call; history and meter respect it; trails also reset on a detected cut |
| 6 | Sharpen ceiling | CAS weight capped at −0.2 (AMD's range) |
| 7 | Wrong slice preset for this canvas | Slice layout label: "size mismatch: preset W×H, picture W×H" |
| 8 | Saturation not neutral | `boostC`: exact at 1, never below the input, strictly increasing, eases into the limit |
| 9 | Hue Purify seams | continuous `purifyHue` (zero at midpoints) |
| 10 | Tint after the gamut step | tint first, one gamut step; final `gamutMap` keeps lightness and hue |
| 11 | Repeated work | constant anchor hues; analytic gamut boundary instead of the bisection |
| 12 | Preserve black | on by default everywhere; 0/255 measured |
| 13 | Meter in gamma, box mips | linear 16-bit, log-average + highlight level from exact 64 × 64 means |
| 14 | Meter fooled by black canvas | **Metering**: Ignore black / Slices / Whole picture |
| 15 | Exposure pumping | time-based smoothing, brighter faster than darker, 0.4 s hold for flashes and blackouts |
| 16 | Hold Auto | switch, freezes the state |
| 17 | Sharpen after the limiter / clarity amplifies sharpening | one limiter after all detail; clarity from the medium band; less fine gain in dark areas |
| 18 | Quality also lowers detail | style pass always full size; Quality only scales the helper passes |
| 19 | Noise placement, moving noise at Grain 0 | still IGN dither at the very end; grain only when asked for |
| 20 | Glow after the rolloff | glow before one hue-preserving shoulder |
| 21 | Blocky bloom | 13-tap / tent chain with Karis average |
| 22 | Pixel-fixed sizes | `lodR` and `uRefH`: relative to picture height or median slice height |
| 23 | Colour maths v2 | exact sRGB, linear light, exposure in stops, grading space for the looks, bilateral HDR base; looks re-fitted |
| 24 | Motion Boost | two-level search at ¼ and 1/16 with predictors, confidence, smoothing, frame-rate independent |

---

## 10. Still open

- **Speed on a real GPU** (RTX 4060 at 6420 × 1682). The pass costs are small (meter 2 × 64², bloom ≈ ⅓ of a frame in
  total, HDR ⅛, motion ¼), but this must be measured in Arena. The Quality setting scales the helper passes.
- **Premultiplied alpha:** resolved. Resolume's FFGL sample states the input is premultiplied and the output must be;
  the colour plugins now un-premultiply, work, and multiply back (soft-edge error 94/255 → 1.3/255). To confirm visually
  in Arena with a soft logo (REHEARSAL.md, step 4).
- **Real resolution increase (review 8.15).** A plugin only sees the picture Arena hands it, already scaled to the
  layer or composition size. The **Quality** control now shows the incoming size (for example
  "High - in 1280x720, out 6420x1682, 247 MB"), so you can check in Arena whether a clip effect receives the clip's own
  size. If it does, an edge-adaptive upscale (FSR 1
  EASU-like) before Arena's own scaling becomes possible. Temporal super-resolution needs real sub-pixel motion and
  jitter control, and learned super-resolution (ESRGAN class) is too heavy for live use. Not implemented: research
  only.
- **HDR base** uses a separable approximation of the bilateral filter (fast, small cross artefacts possible on thin
  diagonal edges at large Local scale).
- **Motion vectors** are integer-texel at ¼ size (no sub-pixel refinement), so very slow motion reads as still.

---

## 11. Appendix: full shader source

Copied from `tools/gen/effects.json`, the exact text the plugins compile. The shared prelude (uniforms, `imSS`,
`luma`, `hist`, `sliceCover` …) is in [`src/generated/prelude.inc`](../src/generated/prelude.inc).

### 11.1 Colour core: CORE2 + LIB2 (shared by every mode and look)

```glsl
/* ---------- IMMINENCE colour core v2 ----------
   uSrc holds LINEAR light in these effects: the plugin converts the input with the exact sRGB curve first, into a
   16-bit texture with a full mip chain, so every blur and average below is an average of real light. */
vec3 toLin(vec3 c){c=max(c,0.);return mix(c/12.92,pow((c+.055)/1.055,vec3(2.4)),step(vec3(.04045),c));}
vec3 toGam(vec3 c){c=max(c,0.);return mix(c*12.92,1.055*pow(c,vec3(1./2.4))-.055,step(vec3(.0031308),c));}
float lumL(vec3 c){return dot(c,vec3(.2126,.7152,.0722));}
float maxc(vec3 c){return max(c.r,max(c.g,c.b));}
float minc(vec3 c){return min(c.r,min(c.g,c.b));}
// mip level scaled to the picture: the same blur covers the same share of a 1080-high or a 4K-high picture
// (uRefH = picture height, or the typical slice height when a slice layout is loaded)
float lodR(float l){return max(l+log2(max(uRefH,64.)/1080.),0.);}
vec3 lin(vec2 uv){return textureLod(uSrc,uv,0.).rgb;}
vec3 linL(vec2 uv,float l){return textureLod(uSrc,uv,l).rgb;}
vec3 gam(vec2 uv){return toGam(textureLod(uSrc,uv,0.).rgb);}
// ---- OKLab (Ottosson 2020): a perceptual colour space where equal steps look equal ----
vec3 lin2ok(vec3 c){
  c=max(c,0.);
  float l=.4122214708*c.r+.5363325363*c.g+.0514459929*c.b;
  float m=.2119034982*c.r+.6806995451*c.g+.1073969566*c.b;
  float s=.0883024619*c.r+.2817188376*c.g+.6299787005*c.b;
  l=pow(l,1./3.);m=pow(m,1./3.);s=pow(s,1./3.);
  return vec3(.2104542553*l+.7936177850*m-.0040720468*s,1.9779984951*l-2.4285922050*m+.4505937099*s,.0259040371*l+.7827717662*m-.8086757660*s);
}
vec3 ok2lin(vec3 c){
  float l=c.x+.3963377774*c.y+.2158037573*c.z,m=c.x-.1055613458*c.y-.0638541728*c.z,s=c.x-.0894841775*c.y-1.2914855480*c.z;
  l=l*l*l;m=m*m*m;s=s*s*s;
  return vec3(4.0767416621*l-3.3077115913*m+.2309699292*s,-1.2684380046*l+2.6097574011*m-.3413193965*s,-.0041960863*l-.7034186147*m+1.7076147010*s);
}
// ---- the screen's colour limit, analytically (Ottosson, "sRGB gamut clipping", MIT) ----
// largest saturation S = C/L for a hue direction (a, b), |(a, b)| = 1: polynomial guess + one Halley step
float okMaxSat(float a,float b){
  float k0,k1,k2,k3,k4,wl,wm,ws;
  if(-1.8817030993*a-.8093650130*b>1.){k0=1.19086277;k1=1.76576728;k2=.59662641;k3=.75515197;k4=.56771245;wl=4.0767416621;wm=-3.3077115913;ws=.2309699292;}
  else if(1.8144407988*a-1.1944526678*b>1.){k0=.73956515;k1=-.45954404;k2=.08285427;k3=.12541073;k4=-.14503204;wl=-1.2684380046;wm=2.6097574011;ws=-.3413193965;}
  else{k0=1.35733652;k1=-.00915799;k2=-1.1513021;k3=-.50559606;k4=.00692167;wl=-.0041960863;wm=-.7034186147;ws=1.7076147010;}
  float S=k0+k1*a+k2*b+k3*a*a+k4*a*b;
  float kl=.3963377774*a+.2158037573*b,km=-.1055613458*a-.0638541728*b,ks=-.0894841775*a-1.2914855480*b;
  float l_=1.+S*kl,m_=1.+S*km,s_=1.+S*ks;
  float l=l_*l_*l_,m=m_*m_*m_,s=s_*s_*s_;
  float f=wl*l+wm*m+ws*s;
  float f1=wl*3.*kl*l_*l_+wm*3.*km*m_*m_+ws*3.*ks*s_*s_;
  float f2=wl*6.*kl*kl*l_+wm*6.*km*km*m_+ws*6.*ks*ks*s_;
  return S-f*f1/(f1*f1-.5*f*f2);
}
// the cusp: the lightness and chroma of the most saturated colour of this hue
vec2 okCusp(float a,float b){float S=okMaxSat(a,b);vec3 r=ok2lin(vec3(1.,S*a,S*b));float L=pow(1./max(maxc(r),1e-6),1./3.);return vec2(L,L*S);}
// largest chroma the screen can show at lightness L and hue direction (a, b)
float okMaxC(float L,float a,float b){
  if(L<=0.||L>=1.)return 0.;
  vec2 cu=okCusp(a,b);
  if(L<=cu.x)return cu.y*L/cu.x;                 // lower half: a straight line from black to the cusp
  float t=cu.y*(L-1.)/(cu.x-1.);                 // upper half: the triangle guess, then one Halley step
  float kl=.3963377774*a+.2158037573*b,km=-.1055613458*a-.0638541728*b,ks=-.0894841775*a-1.2914855480*b;
  float l_=L+t*kl,m_=L+t*km,s_=L+t*ks;
  vec3 q=vec3(l_*l_*l_,m_*m_*m_,s_*s_*s_);
  vec3 q1=vec3(3.*kl*l_*l_,3.*km*m_*m_,3.*ks*s_*s_);
  vec3 q2=vec3(6.*kl*kl*l_,6.*km*km*m_,6.*ks*ks*s_);
  vec3 R=vec3(4.0767416621,-3.3077115913,.2309699292),G=vec3(-1.2684380046,2.6097574011,-.3413193965),B=vec3(-.0041960863,-.7034186147,1.7076147010);
  float best=1e9,r0,r1,r2,u;
  r0=dot(R,q)-1.;r1=dot(R,q1);r2=dot(R,q2);u=r1/(r1*r1-.5*r0*r2);if(u>=0.)best=min(best,-r0*u);
  r0=dot(G,q)-1.;r1=dot(G,q1);r2=dot(G,q2);u=r1/(r1*r1-.5*r0*r2);if(u>=0.)best=min(best,-r0*u);
  r0=dot(B,q)-1.;r1=dot(B,q1);r2=dot(B,q2);u=r1/(r1*r1-.5*r0*r2);if(u>=0.)best=min(best,-r0*u);
  return max(t+(best<1e8?best:0.),0.);
}
// ---- chroma boost: exact at k = 1, never below the input; the extra chroma is eased into the room left before the
// screen's limit with x/(1+x), which approaches the limit slowly. Strictly increasing in C, so neighbouring colours
// (three different reds) never merge, and colours are not all piled up against the limit (that shows noise as lines).
float easeRoom(float x){return x/(1.+x);}
float boostC(float C,float k,float Cs){
  float Cn=C*k;if(k<=1.)return Cn;
  float room=max(Cs,C)-C;if(room<1e-5)return C;
  return C+room*easeRoom((Cn-C)/room);
}
vec3 chromaBoost(vec3 c,float k,float safety){
  vec3 lab=lin2ok(c);float C=length(lab.yz);if(C<1e-5)return c;
  vec2 d=lab.yz/C;float Cs=okMaxC(clamp(lab.x,0.,1.),d.x,d.y)*.99;
  float Cf=mix(C*k,boostC(C,k,Cs),safety);
  return ok2lin(vec3(lab.x,Cf*d));
}
// ---- final gamut map: keeps lightness and hue and only lowers chroma, instead of clipping each channel ----
vec3 gamutMap(vec3 c){
  if(minc(c)>=0.&&maxc(c)<=1.)return c;
  vec3 lab=lin2ok(c);float L=clamp(lab.x,0.,1.);float C=length(lab.yz);
  if(C<1e-6)return vec3(L*L*L);
  vec2 d=lab.yz/C;
  return clamp(ok2lin(vec3(L,min(C,okMaxC(L,d.x,d.y))*d)),0.,1.);
}
// ---- highlight shoulder: identity below the knee, then eases into 1. Works on the brightest channel and scales
// all three together, so a bright gold stays gold instead of turning yellow-white. amt 0 = no curve.
vec3 shoulder(vec3 c,float amt){
  float m=maxc(c);float k=mix(1.,.6,clamp(amt,0.,1.));
  if(m<=k)return c;
  float room=1.-k;float mm=room<1e-4?1.:k+room*tanh((m-k)/room);
  return c*(mm/m);
}
// ---- Preserve black: 0 at true black, 1 from about 3/255 up. Lifts, tints, grain and dither fade out smoothly at
// black, so a blackout cue stays black. Glows are added afterwards: they come from real light in the picture.
float blackW(vec3 l0){return smoothstep(0.,.0035,maxc(l0));}
vec3 keepBlack(vec3 c,vec3 l0,float on){return mix(l0,c,mix(1.,blackW(l0),step(.5,on)));}
// interleaved gradient noise (Jimenez 2014): a still, fine dither pattern for 8-bit outputs (no moving noise)
float ign(vec2 p){return fract(52.9829189*fract(dot(p,vec2(.06711056,.00583715))));}
// the last steps of every mode: highlight shoulder -> gamut map -> encode -> still dither
vec3 finish(vec3 c,float rolloff,vec3 l0,float pb,float dither){
  c=gamutMap(shoulder(max(c,0.),rolloff));
  vec3 g=toGam(c);
  g+=(ign(gl_FragCoord.xy)-.5)*(dither/255.)*mix(1.,blackW(l0),step(.5,pb));
  return g;
}
// ---- detail (on display-encoded values) ----
// edge-directed anti-aliasing (FXAA 3.11 console style)
vec3 edgeAA(vec2 uv,vec2 px,vec3 c){
  float lNW=luma(gam(uv+vec2(-px.x,px.y))),lNE=luma(gam(uv+px)),lSW=luma(gam(uv-px)),lSE=luma(gam(uv+vec2(px.x,-px.y)));
  float lM=luma(c);
  float lMin=min(lM,min(min(lNW,lNE),min(lSW,lSE))),lMax=max(lM,max(max(lNW,lNE),max(lSW,lSE)));
  if(lMax-lMin<max(.03,lMax*.1))return c;
  vec2 dir=vec2(-((lNW+lNE)-(lSW+lSE)),(lNW+lSW)-(lNE+lSE));
  float red=max((lNW+lNE+lSW+lSE)*.03125,1./128.);
  dir=clamp(dir/(min(abs(dir.x),abs(dir.y))+red),-8.,8.)*px;
  vec3 a=.5*(gam(uv+dir*(1./3.-.5))+gam(uv+dir*(2./3.-.5)));
  vec3 b=a*.5+.25*(gam(uv-dir*.5)+gam(uv+dir*.5));
  float lb=luma(b);
  return(lb<lMin||lb>lMax)?a:b;
}
// detail rebuild in three bands + adaptive sharpening, then ONE overshoot limiter after everything.
// The medium and large bands are smooth, so in smooth areas the limiter's window moves with them; at hard edges
// it does not, so no halos. Fine detail and sharpening are reduced in dark, noisy areas.
vec3 detailEnc(vec2 uv,float aa,float fine,float med,float large,float halo,float guard,float sharp){
  vec2 px=1./uRes;
  vec3 c=gam(uv),N=gam(uv+vec2(0.,px.y)),S=gam(uv-vec2(0.,px.y)),E=gam(uv+vec2(px.x,0.)),W=gam(uv-vec2(px.x,0.));
  vec3 mn=min(c,min(min(N,S),min(E,W))),mx=max(c,max(max(N,S),max(E,W)));
  if(aa>0.)c=mix(c,edgeAA(uv,px,c),aa);
  vec3 b1=toGam(linL(uv,1.)),b2=toGam(linL(uv,lodR(2.5))),b3=toGam(linL(uv,lodR(4.5)));
  float flatness=1.-smoothstep(.008,.06,length(b1-b2));
  float dark=mix(.35,1.,smoothstep(.03,.2,luma(c)));
  vec3 shift=(b1-b2)*med*1.4+(b2-b3)*large*1.1;
  vec3 hi=(c-b1)*fine*1.8*(1.-flatness*guard)*dark;
  vec3 amp=sqrt(clamp(min(mn,1.-mx)/max(mx,vec3(1e-4)),0.,1.));
  vec3 w=-amp*mix(0.,.2,sharp*dark);
  hi+=(c+(N+S+E+W)*w)/(1.+4.*w)-c;
  vec3 r=c+shift+hi;
  vec3 free=shift*(1.-smoothstep(.04,.2,maxc(mx-mn)));
  vec3 marg=(mx-mn)*mix(.3,.02,halo)+.002;
  r=clamp(r,max(mn-marg*.35,mn*.88)+free,mx+marg+free);
  // and the same limit on brightness: between neighbours of different colours the per-channel window is too wide
  // (a dark grey pixel between two colour bars could drop to black), so brightness is held to the neighbours' range too
  float lc=luma(c),lN=luma(N),lS=luma(S),lE=luma(E),lW=luma(W);
  float lmn=min(lc,min(min(lN,lS),min(lE,lW))),lmx=max(lc,max(max(lN,lS),max(lE,lW)));
  float lm=(lmx-lmn)*mix(.3,.02,halo)+.002,lf=luma(free),lr=luma(r);
  r+=clamp(lr,max(lmn-lm*.35,lmn*.88)+lf,lmx+lm+lf)-lr;
  // detail works on screen values: it stops at white and black (otherwise the final hue-preserving limit would
  // darken the whole colour of a sharpened pixel that went past white)
  return clamp(r,0.,1.);
}
// gradient debanding: smooths 8-bit steps in soft gradients (the dither itself is added at the very end)
vec3 debandEnc(vec2 uv,vec3 c,float amt){
  vec3 b1=toGam(linL(uv,1.5)),b2=toGam(linL(uv,3.));
  float sm=1.-smoothstep(.004,.03,length(c-b1)+length(b1-b2)*.5);
  return mix(c,b1,sm*amt*.7);
}
```

### 11.2 Meter (mA, mB, st)

```glsl
// ---- pass mA  size ['fixed', 64, 64], mips  inputs {}
#define METER_MODE (uP9)

float meterW(vec2 uv,float Y){
  float m=floor(clamp(METER_MODE,0.,1.)*2.99);
  if(m>1.5)return 1.;
  if(m>.5&&uLayout>.5)return sliceCover(uv);
  return smoothstep(.0002,.0015,Y);
}
vec2 meterOff(int i){vec2 q=.25/uRes;return vec2(i==0||i==2?-q.x:q.x,i<2?-q.y:q.y);}
float meterLod(){return max(log2(max(uSrcRes.x,uSrcRes.y)/64.)-1.,0.);}

vec4 pass(vec2 uv){vec4 a=vec4(0.);for(int i=0;i<4;i++){vec2 p=uv+meterOff(i);vec3 c=textureLod(uSrc,p,meterLod()).rgb;float w=meterW(p,lumL(c));a+=vec4(c*w,w);}return a*.25;}
// ---- pass mB  size ['fixed', 64, 64], mips  inputs {}
#define METER_MODE (uP9)

float meterW(vec2 uv,float Y){
  float m=floor(clamp(METER_MODE,0.,1.)*2.99);
  if(m>1.5)return 1.;
  if(m>.5&&uLayout>.5)return sliceCover(uv);
  return smoothstep(.0002,.0015,Y);
}
vec2 meterOff(int i){vec2 q=.25/uRes;return vec2(i==0||i==2?-q.x:q.x,i<2?-q.y:q.y);}
float meterLod(){return max(log2(max(uSrcRes.x,uSrcRes.y)/64.)-1.,0.);}

vec4 pass(vec2 uv){vec4 a=vec4(0.);for(int i=0;i<4;i++){vec2 p=uv+meterOff(i);float Y=lumL(textureLod(uSrc,p,meterLod()).rgb);float w=meterW(p,Y);a+=vec4(log2(max(Y,1e-5))*w,Y*Y*Y*Y*w,0.,0.);}return a*.25;}
// ---- pass st  size ['fixed', 4, 1], f32, feedback  inputs {'uMA': 'mA', 'uMB': 'mB', 'uSt': 'st@prev'}
#define SPEED (uP10)
#define HOLD (uP11)

// texel 0: adapted log2 brightness, hold timer, frames since a hard change, ready
// texel 1: adapted mean colour (for white balance), valid
// texel 2: adapted log2 highlight level, -, last raw measurement, ready
vec4 pass(vec2 uv){
  int x=int(gl_FragCoord.x);
  vec4 A=textureLod(uMA,vec2(.5),12.),B=textureLod(uMB,vec2(.5),12.);
  bool valid=A.w>.02;
  float meas=valid?B.x/A.w:0.;vec3 rgb=valid?A.rgb/A.w:vec3(0.);float p4=valid?.25*log2(max(B.y/A.w,1e-20)):0.;
  vec4 s0=texelFetch(uSt,ivec2(0,0),0),s1=texelFetch(uSt,ivec2(1,0),0),s2=texelFetch(uSt,ivec2(2,0),0);
  bool init=uFresh<1.5||s0.w<.5;
  float adapt=s0.x,hold=s0.y;vec3 argb=s1.rgb;float ap4=s2.x;
  float ready=init?0.:1.;
  if(init){if(valid){adapt=meas;argb=rgb;ap4=p4;hold=0.;ready=1.;}}
  else if(HOLD<.5&&valid){
    float diff=meas-adapt;
    bool big=abs(diff)>1.;
    hold=big?hold+uDT:0.;
    float tau=diff>0.?.6:1.4;
    if(big)tau=hold<.4?1e9:.25;
    float a=1.-exp(-uDT*mix(.25,4.,clamp(SPEED,0.,1.))/tau);
    adapt+=diff*a;argb=mix(argb,rgb,a);ap4=mix(ap4,p4,a);
  }
  float since=(!init&&valid&&abs(meas-s2.z)>1.5)?0.:s0.z+1.;
  if(x==0)return vec4(adapt,hold,since,ready);
  if(x==1)return vec4(argb,valid?1.:s1.w);
  return vec4(ap4,0.,valid?meas:s2.z,ready);
}
```

### 11.3 Bloom (b1 … b6, u5 … u1)

```glsl
// ---- pass b1  size ['div', 2]  inputs {}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}
#define TH (.35)

vec3 pre(vec3 c){float th=max(TH,0.);float kn=th*.5+1e-4;float br=maxc(c);float rq=clamp(br-th+kn,0.,2.*kn);rq=rq*rq/(4.*kn);return c*max(rq,br-th)/max(br,1e-5);}
vec4 pass(vec2 uv){return vec4(pre(down13(uSrc,uv,true)),1.);}
// ---- pass b2  size ['div', 4]  inputs {'uIn': 'b1'}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}

vec4 pass(vec2 uv){return vec4(down13(uIn,uv,false),1.);}
// ---- pass b3  size ['div', 8]  inputs {'uIn': 'b2'}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}

vec4 pass(vec2 uv){return vec4(down13(uIn,uv,false),1.);}
// ---- pass b4  size ['div', 16]  inputs {'uIn': 'b3'}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}

vec4 pass(vec2 uv){return vec4(down13(uIn,uv,false),1.);}
// ---- pass b5  size ['div', 32]  inputs {'uIn': 'b4'}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}

vec4 pass(vec2 uv){return vec4(down13(uIn,uv,false),1.);}
// ---- pass b6  size ['div', 64]  inputs {'uIn': 'b5'}
vec3 bx(sampler2D t,vec2 uv,vec2 d,vec2 o){return textureLod(t,uv+d*o,0.).rgb;}
vec3 down13(sampler2D t,vec2 uv,bool karis){
  vec2 d=1./vec2(textureSize(t,0));
  vec3 A=bx(t,uv,d,vec2(-2.,2.)),B=bx(t,uv,d,vec2(0.,2.)),C=bx(t,uv,d,vec2(2.,2.)),D=bx(t,uv,d,vec2(-1.,1.)),E=bx(t,uv,d,vec2(1.,1.));
  vec3 F=bx(t,uv,d,vec2(-2.,0.)),G=bx(t,uv,d,vec2(0.)),H=bx(t,uv,d,vec2(2.,0.)),I=bx(t,uv,d,vec2(-1.,-1.)),J=bx(t,uv,d,vec2(1.,-1.));
  vec3 K=bx(t,uv,d,vec2(-2.,-2.)),L=bx(t,uv,d,vec2(0.,-2.)),M=bx(t,uv,d,vec2(2.,-2.));
  vec3 g0=(D+E+I+J)*.25,g1=(A+B+F+G)*.25,g2=(B+C+G+H)*.25,g3=(F+G+K+L)*.25,g4=(G+H+L+M)*.25;
  if(!karis)return g0*.5+(g1+g2+g3+g4)*.125;
  float w0=.5/(1.+lumL(g0)),w1=.125/(1.+lumL(g1)),w2=.125/(1.+lumL(g2)),w3=.125/(1.+lumL(g3)),w4=.125/(1.+lumL(g4));
  return(g0*w0+g1*w1+g2*w2+g3*w3+g4*w4)/(w0+w1+w2+w3+w4);
}
vec3 tent(sampler2D t,vec2 uv){
  vec2 d=1./vec2(textureSize(t,0));
  return(bx(t,uv,d,vec2(-1.,1.))+bx(t,uv,d,vec2(1.,1.))+bx(t,uv,d,vec2(-1.,-1.))+bx(t,uv,d,vec2(1.,-1.))
    +2.*(bx(t,uv,d,vec2(0.,1.))+bx(t,uv,d,vec2(0.,-1.))+bx(t,uv,d,vec2(-1.,0.))+bx(t,uv,d,vec2(1.,0.)))+4.*bx(t,uv,d,vec2(0.)))/16.;
}

vec4 pass(vec2 uv){return vec4(down13(uIn,uv,false),1.);}
```

### 11.4 HDR base (hl, hx, hy)

```glsl
// ---- pass hl  size ['div', 8]  inputs {}
vec4 pass(vec2 uv){
  float l=max(log2(uSrcRes.x/uRes.x)-2.,0.);vec2 d=exp2(l)/uSrcRes;float s=0.;
  s+=log2(max(lumL(textureLod(uSrc,uv+vec2(-d.x,-d.y),l).rgb),1e-5));
  s+=log2(max(lumL(textureLod(uSrc,uv+vec2(d.x,-d.y),l).rgb),1e-5));
  s+=log2(max(lumL(textureLod(uSrc,uv+vec2(-d.x,d.y),l).rgb),1e-5));
  s+=log2(max(lumL(textureLod(uSrc,uv+vec2(d.x,d.y),l).rgb),1e-5));
  return vec4(s*.25,0.,0.,1.);
}
// ---- pass hx  size ['div', 8]  inputs {'uIn': 'hl'}
#define DIR vec2(1.,0.)
#define SCALE (uP4)

vec4 pass(vec2 uv){
  vec2 ts=vec2(textureSize(uIn,0));
  float frac=mix(.015,.08,clamp(SCALE,0.,1.))*(uRefH/uSrcRes.y);
  float stp=max(frac*ts.y/4.,.5);
  float c=textureLod(uIn,uv,0.).r;float s=0.,ws=0.;
  for(int i=-4;i<=4;i++){float fi=float(i);float v=textureLod(uIn,uv+DIR*fi*stp/ts,0.).r;float w=exp(-fi*fi/8.)*exp(-(v-c)*(v-c)/1.28);s+=v*w;ws+=w;}
  return vec4(s/ws,0.,0.,1.);
}
// ---- pass hy  size ['div', 8]  inputs {'uIn': 'hx'}
#define DIR vec2(0.,1.)
#define SCALE (uP4)

vec4 pass(vec2 uv){
  vec2 ts=vec2(textureSize(uIn,0));
  float frac=mix(.015,.08,clamp(SCALE,0.,1.))*(uRefH/uSrcRes.y);
  float stp=max(frac*ts.y/4.,.5);
  float c=textureLod(uIn,uv,0.).r;float s=0.,ws=0.;
  for(int i=-4;i<=4;i++){float fi=float(i);float v=textureLod(uIn,uv+DIR*fi*stp/ts,0.).r;float w=exp(-fi*fi/8.)*exp(-(v-c)*(v-c)/1.28);s+=v*w;ws+=w;}
  return vec4(s/ws,0.,0.,1.);
}
```

### 11.5 Motion (ml, mc, mf, ms, md, mst)

```glsl
// ---- pass ml  size ['div', 4], mips, feedback  inputs {}
vec4 pass(vec2 uv){return vec4(luma(toGam(textureLod(uSrc,uv,max(log2(uSrcRes.x/uRes.x),0.)).rgb)),0.,0.,1.);}
// ---- pass mc  size ['div', 16]  inputs {'uML': 'ml', 'uMP': 'ml@prev'}
#define RANGE (uP5)

vec4 pass(vec2 uv){
  vec2 d=4./vec2(textureSize(uML,0));
  float cur[9];
  for(int k=0;k<9;k++){vec2 q=vec2(float(k%3)-1.,float(k/3)-1.)*d;cur[k]=textureLod(uML,uv+q,2.).r;}
  float stp=mix(.5,1.5,clamp(RANGE,0.,1.));
  float bc=1e9;vec2 bo=vec2(0.);
  for(int j=-4;j<=4;j++)for(int i=-4;i<=4;i++){
    vec2 o=vec2(float(i),float(j))*stp*d;float c=0.;
    for(int k=0;k<9;k++){vec2 q=vec2(float(k%3)-1.,float(k/3)-1.)*d;c+=abs(cur[k]-textureLod(uMP,uv+q+o,2.).r);}
    c+=.003*length(vec2(float(i),float(j)));
    if(c<bc){bc=c;bo=o;}
  }
  return vec4(bo,bc/9.,1.);
}
// ---- pass mf  size ['div', 4], feedback  inputs {'uML': 'ml', 'uMP': 'ml@prev', 'uMC': 'mc', 'uMF': 'mf@prev'}
float costAt(vec2 uv,vec2 o,float cur[9],vec2 d){float c=0.;for(int k=0;k<9;k++){vec2 q=vec2(float(k%3)-1.,float(k/3)-1.)*d;c+=abs(cur[k]-textureLod(uMP,uv+q+o,0.).r);}return c;}
vec4 pass(vec2 uv){
  vec2 d=1./vec2(textureSize(uML,0));
  float cur[9];float lo=1e9,hi=-1e9;
  for(int k=0;k<9;k++){vec2 q=vec2(float(k%3)-1.,float(k/3)-1.)*d;cur[k]=textureLod(uML,uv+q,0.).r;lo=min(lo,cur[k]);hi=max(hi,cur[k]);}
  vec2 dc=1./vec2(textureSize(uMC,0));
  vec2 cand[7];
  cand[0]=vec2(0.);cand[1]=textureLod(uMC,uv,0.).xy;
  cand[2]=textureLod(uMC,uv+vec2(dc.x,0.),0.).xy;cand[3]=textureLod(uMC,uv-vec2(dc.x,0.),0.).xy;
  cand[4]=textureLod(uMC,uv+vec2(0.,dc.y),0.).xy;cand[5]=textureLod(uMC,uv-vec2(0.,dc.y),0.).xy;
  cand[6]=uFresh>1.5?textureLod(uMF,uv,0.).xy:vec2(0.);
  float bc=1e9;vec2 bo=vec2(0.);
  for(int i=0;i<7;i++){float c=costAt(uv,cand[i],cur,d)+.0002*length(cand[i]/d);if(c<bc){bc=c;bo=cand[i];}}
  vec2 b0=bo;
  for(int j=-2;j<=2;j++)for(int i=-2;i<=2;i++){vec2 o=b0+vec2(float(i),float(j))*d;float c=costAt(uv,o,cur,d)+.0002*length(o/d);if(c<bc){bc=c;bo=o;}}
  float conf=(1.-smoothstep(.01,.06,bc/9.))*smoothstep(.01,.05,hi-lo);
  return vec4(bo,bc/9.,conf);
}
// ---- pass ms  size ['div', 4]  inputs {'uMF': 'mf'}
vec4 pass(vec2 uv){
  vec2 d=1./vec2(textureSize(uMF,0));vec2 s=vec2(0.);float ws=0.,cs=0.;
  for(int j=-1;j<=1;j++)for(int i=-1;i<=1;i++){vec4 m=textureLod(uMF,uv+vec2(float(i),float(j))*d,0.);float w=m.w+1e-3;s+=m.xy*w;ws+=w;cs+=m.w;}
  return vec4(s/ws,cs/9.,1.);
}
// ---- pass md  size ['div', 16], mips  inputs {'uML': 'ml', 'uMP': 'ml@prev'}
vec4 pass(vec2 uv){return vec4(abs(textureLod(uML,uv,2.).r-textureLod(uMP,uv,2.).r),0.,0.,1.);}
// ---- pass mst  size ['fixed', 1, 1], f32, feedback  inputs {'uMD': 'md', 'uSelf': 'mst@prev'}
vec4 pass(vec2 uv){float diff=textureLod(uMD,vec2(.5),12.).r;float prev=texelFetch(uSelf,ivec2(0),0).x;return vec4((uFresh<1.5||diff>.12)?0.:prev+1.,diff,0.,1.);}
```

### 11.6 Auto Master (`eng-auto`)

```glsl
vec3 fx(vec2 uv){
  vec3 l0=lin(uv);
  float dt=uP3;
  vec3 e=detailEnc(uv,0.,dt*.8,dt*.6,dt*.25,.9,.7,dt*.6);
  e=debandEnc(uv,e,uP8);
  vec3 c=toLin(e);
  vec4 s0=texelFetch(uSt,ivec2(0,0),0),s1=texelFetch(uSt,ivec2(1,0),0),s2=texelFetch(uSt,ivec2(2,0),0);
  float has=step(.5,s0.w);
  float mean=exp2(s0.x),p4=exp2(s2.x);
  // exposure: bring the metered mid-tone to 18% grey, but never lift so far that the brightest parts blow out
  float expo=clamp(.18/max(mean,1e-4),.4,3.5);
  expo=min(expo,max(1.,1.15/max(p4,1e-4)));
  expo=mix(1.,expo,uP0*has);
  c*=expo;
  // white balance (grey world), only when the metered picture is roughly neutral: a red concert wash is left alone
  vec3 avg=s1.rgb;float aY=max(lumL(avg),1e-4);
  float castAmt=(maxc(avg)-minc(avg))/max(maxc(avg),1e-4);
  float neutral=1.-smoothstep(.12,.45,castAmt);
  vec3 gains=clamp(vec3(aY)/max(avg,vec3(1e-4)),.7,1.45);
  c*=mix(vec3(1.),gains,uP1*neutral*has);
  // adaptive contrast around the picture's own mid-tone, stronger where the picture is flat
  float lc=length(linL(uv,lodR(2.))-linL(uv,lodR(6.)));
  float need=1.-smoothstep(.02,.25,lc);
  float pv=toGam(vec3(has>.5?clamp(mean*expo,.02,.3):.18)).x;
  vec3 g=toGam(c);g=pv+(g-pv)*(1.+uP2*.6*need+uP2*.15);c=toLin(g);
  float Y=lumL(c);
  c+=uP6*.25*(1.-smoothstep(0.,.25,Y))*(c+.01);
  c=chromaBoost(c,1.+uP4*1.2,1.);
  c=keepBlack(c,l0,uP12);
  c+=texture(uBloom,uv).rgb*uP7*1.5;
  return finish(c,uP5,l0,uP12,uP8);
}
```

### 11.7 Ultra Detail (`eng-detail`)

```glsl
vec3 fx(vec2 uv){
  vec3 l0=lin(uv);
  vec3 e=detailEnc(uv,uP0,uP1,uP2,uP3,uP4,uP5,uP6);
  e=debandEnc(uv,e,uP7);
  return finish(keepBlack(toLin(e),l0,uP8),0.,l0,uP8,uP7);
}
```

### 11.8 Chroma Max (`eng-chroma`)

```glsl
// hues of the six screen primaries and secondaries in OKLab (R, Y, G, C, B, M), in order around the circle
const float H0=.5102275,H1=1.9158346,H2=2.4870129,H3=3.3993597,H4=4.6085772,H5=5.7310228;
// smooth pull toward the nearest anchors: zero at each anchor and exactly at the midpoint between two, strongest in
// between, never folds hues over each other (k <= 1). A gradient stays a gradient.
float purifyHue(float h,float k){
  h=mod(h,TAU);float a,b;
  if(h<H0){a=H5-TAU;b=H0;}else if(h<H1){a=H0;b=H1;}else if(h<H2){a=H1;b=H2;}
  else if(h<H3){a=H2;b=H3;}else if(h<H4){a=H3;b=H4;}else if(h<H5){a=H4;b=H5;}else{a=H5;b=H0+TAU;}
  float t=(h-a)/(b-a);t-=k*sin(TAU*t)/TAU;return a+t*(b-a);
}
vec3 fx(vec2 uv){
  vec3 l0=lin(uv);vec3 lab=lin2ok(l0);float C=length(lab.yz);float h=atan(lab.z,lab.y);
  float skin=(1.-smoothstep(0.,.45,abs(atan(sin(h-.9),cos(h-.9)))))*smoothstep(.02,.06,C)*uP3;
  h=purifyHue(h,clamp(uP1,0.,1.)*(1.-skin));
  float Cl=length(lin2ok(linL(uv,lodR(5.))).yz);
  float L=lab.x*mix(.8,1.2,uP5);
  float Cw=max(C*(1.+uP0*1.6*(1.-skin*.7))+(C-Cl)*uP2*1.5,0.);
  // the split-tone tint is added to the wanted colour BEFORE the one gamut step
  vec2 ab=Cw*vec2(cos(h),sin(h));
  float tA=uP6*TAU,tB=uP7*TAU;
  ab+=vec2(cos(tA),sin(tA))*.04*uP8*(1.-smoothstep(.1,.55,L))+vec2(cos(tB),sin(tB))*.04*uP8*smoothstep(.45,.9,L);
  float C2=length(ab);vec2 d=C2>1e-6?ab/C2:vec2(1.,0.);
  float Cs=okMaxC(clamp(L,0.,1.),d.x,d.y)*.99;
  float Cf=C2;
  if(C2>C){float room=max(Cs,C)-C;Cf=room<1e-5?C:C+room*easeRoom((C2-C)/room);}
  Cf=mix(C2,Cf,uP4);
  vec3 c=ok2lin(vec3(L,Cf*d));
  return finish(keepBlack(c,l0,uP9),0.,l0,uP9,0.);
}
```

### 11.9 HDR Fusion (`eng-hdr`)

```glsl
// joint bilateral upsample: the 4 nearest low-res base values, weighted by distance AND by how close their
// brightness is to this pixel's, so the base follows edges at full resolution
float baseAt(vec2 uv,float lY){
  vec2 ts=vec2(textureSize(uHB,0));vec2 f=uv*ts-.5;vec2 i0=floor(f);vec2 fr=f-i0;float s=0.,ws=0.;
  for(int j=0;j<2;j++)for(int i=0;i<2;i++){
    ivec2 q=ivec2(clamp(i0+vec2(float(i),float(j)),vec2(0.),ts-1.));
    float b=texelFetch(uHB,q,0).r;
    float wb=(i==0?1.-fr.x:fr.x)*(j==0?1.-fr.y:fr.y);
    float w=wb*exp(-(lY-b)*(lY-b)/.72)+1e-4*wb;
    s+=b*w;ws+=w;
  }
  return s/max(ws,1e-6);
}
vec3 fx(vec2 uv){
  vec3 l0=lin(uv);float Y=max(lumL(l0),1e-5);float lY=log2(Y);
  float base=baseAt(uv,lY);
  float det=clamp(lY-base,-2.5,2.5);
  vec4 s0=texelFetch(uSt,ivec2(0,0),0);
  float mean=s0.w>.5?s0.x:log2(.18);
  // the anchor the light range is squeezed toward: near 18% grey in a dark show, near the picture's own mid-tone in
  // a bright one, so shadows come up and the subject (a face, a logo) keeps its brightness
  float pivot=clamp(mix(mean,log2(.18),.7),log2(.06),log2(.3));
  float nb=pivot+(base-pivot)*mix(1.,.3,uP0);
  nb+=.45*uP2*max(0.,(pivot-2.)-base)-.45*uP3*max(0.,base-(pivot+1.5));
  nb=pivot+(nb-pivot)*mix(.8,1.3,uP6);
  float oY=exp2(nb+det*mix(1.,2.4,uP1));
  vec3 c=l0*clamp(oY/Y,0.,16.);
  c=chromaBoost(c,1.+uP5,1.);
  return finish(keepBlack(c,l0,uP10),.7,l0,uP10,0.);
}
```

### 11.10 Motion Boost (`eng-motion`)

```glsl
vec3 fx(vec2 uv){
  vec3 c=lin(uv);
  vec3 m=texture(uMS,uv).xyz;
  float dt=clamp(uDT,1./240.,.1);
  vec2 ref=m.xy*(1./60.)/dt;
  float sp=length(ref*vec2(uRes.x/uRes.y,1.));
  float moving=smoothstep(mix(.006,.0008,uP0),mix(.03,.006,uP0),sp)*m.z;
  vec3 acc=vec3(0.);float ws=0.;
  for(int k=0;k<10;k++){float t=float(k)/9.;float w=1.-t*.7;acc+=textureLod(uSrc,uv+ref*t*mix(1.,8.,uP1),0.).rgb*w;ws+=w;}
  vec3 streak=acc/ws;
  vec3 col=mix(c,streak,moving);
  col+=max(streak-.17,0.)*moving*uP2*2.;
  float fresh=min(uFresh,texelFetch(uMst,ivec2(0),0).x+1.);
  vec3 tr=vec3(0.);
  for(int k=1;k<=4;k++){float fk=float(k);if(fk*3.<fresh)tr=max(tr,hist(uv+ref*fk*.5,fk*3.)*(1.-fk*.2));}
  col=max(col,tr*uP3*moving*1.2);
  vec3 sh=toLin(detailEnc(uv,0.,0.,0.,0.,.8,0.,uP4));
  col=mix(col,sh,1.-moving);
  return finish(col,0.,c,0.,0.);
}
```

### 11.11 Neon Amplify (`eng-neon`)

```glsl
vec3 fx(vec2 uv){
  vec3 c=lin(uv);float Y=lumL(c);
  c*=mix(1.,smoothstep(0.,.12,Y),uP4);
  c=chromaBoost(c,1.+uP5*1.3,1.);
  vec3 g=texture(uBloom,uv).rgb;
  float o=.006*uP3;
  vec3 halo=vec3(texture(uBloom,uv+vec2(o,0.)).r,g.g,texture(uBloom,uv-vec2(o,0.)).b);
  c+=chromaBoost(mix(g,halo,min(uP3*1.5,1.)),1.4,1.)*uP0*3.*(1.+kick()*.35);
  return finish(c,.75,c,0.,0.);
}
```

### 11.12 ENH2_LIB (every Enhance look = `#define LOOK n` + `#define LOOK_EV x` + this)

```glsl
#ifndef LOOK_EV
#define LOOK_EV 0.
#endif
vec3 satv(vec3 c,float s){return mix(vec3(luma(c)),c,s);}
vec3 lookGrade(vec3 c){
  float l=luma(c);
#if LOOK==1
  c=mix(c,c*vec3(1.07,.99,.88),smoothstep(.35,1.,l));
  c=mix(c,c*vec3(.84,1.,1.1)+vec3(0.,.012,.022),smoothstep(.5,0.,l));
  c=satv(c,.92);
#elif LOOK==2
  c=mix(c,c*vec3(.78,1.03,1.16)+vec3(0.,.01,.02),smoothstep(.6,0.,l)*.8);
  c=mix(c,c*vec3(1.14,1.,.8),smoothstep(.25,.9,l)*.7);
  c=satv(c,1.12);
#elif LOOK==3
  c=pow(max(c,0.),vec3(1.08));
  c=satv(c,1.32);
  c*=vec3(1.02,1.,1.04);
#elif LOOK==4
  c=max(c-.025,0.)*1.04;
  c=mix(c,c*vec3(1.12,.82,1.22),smoothstep(.15,.7,l)*.6);
  c=mix(c,c*vec3(.75,1.05,1.25),smoothstep(.5,0.,l)*.7);
  c=satv(c,1.28);
#elif LOOK==5
  c*=vec3(1.1,1.,.8);
  c=c*.93+vec3(.05,.035,.015);
  c=satv(c,1.08);
#elif LOOK==6
  c=mix(c,vec3(l),.48);
  c=mix(c,c*(.6+l*1.1),.5);
#elif LOOK==7
  c=satv(c,1.1);
#elif LOOK==8
  float bw=dot(c,vec3(.55,.35,.1));
  c=vec3(bw)*vec3(1.02,1.,.97);
#endif
  return c;
}
// Enhance v2: real light values for exposure, white balance, vibrance, glow and highlights; the creative look and the
// contrast in the display-encoded grading space (like a colourist's log/video space), contrast pivoting at mid grey.
vec3 enhance(vec2 uv){
  vec2 px=1./uRes;vec3 l0=lin(uv);
  // 1. clarity: medium-scale local contrast in log light, smooth by construction (the fine detail is not in it)
  float Ym=max(lumL(linL(uv,1.)),1e-5);
  float Yb=max(lumL(linL(uv,lodR(3.5)))*.6+lumL(linL(uv,lodR(5.5)))*.4,1e-5);
  float cg=exp2(clamp((log2(Ym)-log2(Yb))*mix(0.,1.1,uP2),-1.2,1.2));
  // 2. sharpen (encoded) on top, then ONE limiter against the clarity-adjusted neighbourhood: no halo on white text
  vec3 c=gam(uv),N=gam(uv+vec2(0.,px.y)),S=gam(uv-vec2(0.,px.y)),E=gam(uv+vec2(px.x,0.)),W=gam(uv-vec2(px.x,0.));
  vec3 mn=min(c,min(min(N,S),min(E,W))),mx=max(c,max(max(N,S),max(E,W)));
  float dark=mix(.35,1.,smoothstep(.03,.2,luma(c)));
  vec3 amp=sqrt(clamp(min(mn,1.-mx)/max(mx,vec3(1e-4)),0.,1.));
  vec3 w=-amp*mix(0.,.2,uP3*dark);
  vec3 sh=(c+(N+S+E+W)*w)/(1.+4.*w);
  vec3 e=toGam(toLin(sh)*cg);
  vec3 mn2=toGam(toLin(mn)*cg),mx2=toGam(toLin(mx)*cg);
  vec3 marg=(mx2-mn2)*.25+.003;
  e=clamp(e,max(mn2-marg*.35,mn2*.88),mx2+marg);
  vec3 cc=toLin(e);
  // 3. exposure in stops (+-2) and white balance, in real light
  cc*=exp2((uP0-.5)*4.+LOOK_EV);
  float wt=(uP5-.5)*2.,ti=(uP6-.5)*2.;
  cc*=pow(vec3(1.+wt*.13,1.+ti*.08,1.-wt*.13),vec3(2.2));
  // 4. shadow lift, the look and contrast (pivot at mid grey) in the grading space
  vec3 g=toGam(cc);
  g+=uP8*.3*(1.-smoothstep(0.,.42,luma(g)))*(g+.035);
  g=lookGrade(g);
  g=.46+(g-.46)*mix(.7,1.55,uP1);
  cc=toLin(g);
  // 5. vibrance: OKLab chroma, more for dull colours, skin protected, eased into the screen's limit
  vec3 lab=lin2ok(max(cc,0.));float C=length(lab.yz);
  if(C>1e-5){
    vec2 d=lab.yz/C;float Cs=okMaxC(clamp(lab.x,0.,1.),d.x,d.y);
    float sat=clamp(C/max(Cs,1e-4),0.,1.);float hh=atan(d.y,d.x);
    float skin=(1.-smoothstep(0.,.4,abs(atan(sin(hh-.9),cos(hh-.9)))))*smoothstep(.02,.06,C);
    C=boostC(C,1.+uP4*1.3*(1.-sat)*(1.-skin*.65),Cs*.99);
    cc=ok2lin(vec3(lab.x,C*d));
  }
  // 6. Preserve black, then the glow (before the highlight shoulder, so the shoulder protects it), then finish
  cc=keepBlack(cc,l0,uP11);
  cc+=texture(uBloom,uv).rgb*uP9*1.4*(1.+kick()*.3);
  vec3 o=finish(cc,uP7*.8,l0,uP11,1.);
  // film grain only when Grain is up (moving); at 0 the picture is perfectly still
  o+=(h21(uv*uRes+fract(uTime*24.)*97.)-.5)*uP10*.09*mix(1.,blackW(l0),step(.5,uP11));
  return o;
}
vec3 fx(vec2 uv){return enhance(uv);}
```

| Look | LOOK | LOOK_EV (stops) |
|---|---|---|
| Pro Clean | 0 | 1.28 |
| Cinema Print | 1 | 1.60 |
| Teal & Orange | 2 | 1.28 |
| Concert Vivid | 3 | 1.12 |
| Neon Night | 4 | 1.04 |
| Golden Hour | 5 | 1.40 |
| Bleach Bypass | 6 | 0.96 |
| HDR Pop | 7 | 1.28 |
| Noir | 8 | 1.28 |
