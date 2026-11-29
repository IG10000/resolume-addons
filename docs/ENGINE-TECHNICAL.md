# IM Color Engine and IM Enhance: technical reference for review

This document is for a programmer reviewing the two colour plugins of the IMMINENCE pack. It describes **exactly
what the code does today**, in order, with every formula, every control and every constant. Section 8 is our own list
of weak spots and candidate improvements, so a reviewer can agree, disagree or add to it.

The plain-language overview for users is [COLOUR-ENGINE.md](COLOUR-ENGINE.md). Where the two differ, this document is
the accurate one.

---

## Contents

1. [Where the code lives](#1-where-the-code-lives)
2. [The frame pipeline in Arena (rasterization, textures, precision)](#2-the-frame-pipeline-in-arena)
3. [Shader conventions](#3-shader-conventions)
4. [Shared building blocks (ENGINE_LIB)](#4-shared-building-blocks-engine_lib)
5. [IM Color Engine: the six modes, step by step](#5-im-color-engine-the-six-modes)
6. [IM Enhance: the pipeline and the nine looks](#6-im-enhance)
7. [Cost, memory and precision](#7-cost-memory-and-precision)
8. [Known limitations and candidate improvements](#8-known-limitations-and-candidate-improvements)
9. [How to change and test something](#9-how-to-change-and-test-something)
10. [Appendix: full shader source](#10-appendix-full-shader-source)

---

## 1. Where the code lives

| What | File |
|---|---|
| **Source of truth for every shader** (WebGL2 / GLSL ES 3.00) | [`preview/index.html`](../preview/index.html): `ENH_LIB` (line ~543), `ENGINE_LIB` (line ~616), the effect entries `enh-*` (~2409) and `eng-*` (~2494) |
| Export of the shaders to JSON | [`tools/gen/export.js`](../tools/gen/export.js) → [`tools/gen/effects.json`](../tools/gen/effects.json) |
| Conversion to GLSL 4.10 and the plugin tables | [`tools/gen/generate.py`](../tools/gen/generate.py) |
| Generated plugin tables + shaders | [`src/generated/ColorEngine.inc`](../src/generated/ColorEngine.inc), [`src/generated/Enhance.inc`](../src/generated/Enhance.inc), [`src/generated/prelude.inc`](../src/generated/prelude.inc) |
| The runtime that every plugin shares (render passes, textures, parameters) | [`src/core/ImPlugin.cpp`](../src/core/ImPlugin.cpp), `ProcessOpenGL` (line ~838) |
| Fixed shaders (vertex, copy, composite + watermark) | [`src/core/ImShaders.h`](../src/core/ImShaders.h) |

The generator only rewrites the header (`#version 300 es` → `#version 410 core`), adds two uniforms (`uBeatAmt`,
`uProgress`) and scales `kick()` by the Beat punch control. **The shader maths is byte-for-byte the same in the browser
preview and in Arena.** So any change is made in `preview/index.html`, checked in the browser, then exported.

Each plugin is one FFGL 2.1 **effect** (`FF_EFFECT`, one input), built as a 64-bit Windows DLL, OpenGL 4.1 core.
The **Style** dropdown picks which fragment program runs. Each style is its own compiled program:
`IM Color Engine` has 6, `IM Enhance` has 9.

---

## 2. The frame pipeline in Arena

There is no geometry. Each pass rasterizes **one full-screen quad** (two triangles from `ffglex::FFGLScreenQuad`), so the
rasterizer produces exactly one fragment per pixel of the render target, at the pixel centre. All the work is in the
fragment shaders. The only anti-aliasing is in the shaders themselves (the FXAA-style edge pass in Ultra Detail).

```mermaid
flowchart LR
  A["Arena input texture<br/>(layer / clip / composition)"] -->|"pass 1: copy<br/>bilinear, scaled by Quality"| S["src: RGBA8 + full mip chain<br/>MIRRORED_REPEAT, trilinear"]
  S -->|"glGenerateMipmap"| S
  S -->|"blit (Motion Boost only)"| H["history: 48 x RGBA8 layers<br/>max 768 px wide"]
  S --> F["pass 2: style program<br/>(one Engine mode / one Enhance look)"]
  H --> F
  F --> O["out: RGBA16F<br/>CLAMP_TO_EDGE, bilinear"]
  O -->|"pass 3: composite<br/>Mix, alpha, watermark"| R["Arena's framebuffer<br/>(full resolution)"]
  A -->|"original, for Mix"| R
```

### Pass 1: copy (`ImPlugin::CopyInput`, `kImCopy`)

- Render size: `IW = round(W × q)`, `IH = round(H × q)`, where W × H is Arena's viewport and q is the **Quality**
  control (High 1.0, Medium 0.75, Low 0.5).
- The input texture is sampled with `texture(uIn, vUv * uMaxUV)` (bilinear; `uMaxUV` handles hosts that pad textures).
  At q = 0.5 a bilinear tap at the midpoint of 2 × 2 texels is an exact box filter. At q = 0.75 it is plain bilinear
  resampling, with some aliasing.
- Target `src`: **GL_RGBA8**, min filter `LINEAR_MIPMAP_LINEAR`, mag `LINEAR`, wrap `MIRRORED_REPEAT`.
- Then `glGenerateMipmap` builds the full chain every frame. The filter is driver-defined: in practice a 2 × 2 box per
  level. Non-power-of-two sizes are floored per level. **The mips average display-encoded (gamma) values**, not linear
  light (see 8.2).

### Pass 1b: history (Motion Boost only, `ImPlugin::PushHistory`)

- A `GL_TEXTURE_2D_ARRAY` of 48 RGBA8 layers, width `min(src.w, 768)`, height keeping the aspect ratio.
- Every frame, the ring head advances and `src` level 0 is blitted into that layer (`glBlitFramebuffer`, LINEAR).
- `hist(uv, age)` reads layer `head − age`, linearly interpolating between two layers for fractional ages.
  Age 0 = this frame, age 1 = the previous frame.

### Pass 2: the style program

- Fragment shader = `prelude` + style body + `MAIN`. Target `out`: **GL_RGBA16F** at IW × IH, viewport IW × IH.
- `MAIN` calls `fx(vUv)` and writes `vec4(clamp(c, 0, 1), 1)`. **The style output is clamped to [0, 1]**, but it is
  stored as half float, so there is no 8-bit quantisation at this step.
- Uniforms set every frame: `uP0..uP11` (the controls), `uRes = (IW, IH)`, `uTime` (seconds, wrapped at 3600),
  `uBeats` and `uBeat` (from Arena's BPM / bar phase), `uBeatAmt` (Beat punch), `uHead`, `uFPB`.
  Texture units: 0 `uSrc`, 1 `uPrev` (dummy here), 4 `uHist`, the others dummies.
- **Programs are compiled lazily** the first time a style is drawn (`ImPlugin::StyleProgram`), which can cause a one-time
  stall when a style is first selected live (see 8.14).

### Pass 3: composite (`kImComposite`, `ImShaders.h`)

- Draws into Arena's FBO at Arena's own viewport (full resolution).
- `fx = texture(uFx, vUv)`: a **bilinear upscale** when Quality < High.
- Effect rule: `rgb = mix(original, fx, Mix)`. The original is sampled at full resolution, so at Mix 0 the output is
  bit-exact. Alpha: `max(original.a, max(fx.r, fx.g, fx.b) × Mix)`.
- If the pack is locked, the IMMINENCE watermark is blended in (24% ink).
- Final `clamp(…, 0, 1)`, then written to Arena's framebuffer, whatever its format.

---

## 3. Shader conventions

| Item | Convention |
|---|---|
| `uv` | 0..1, origin bottom-left (GL), pixel centres at `(i + 0.5) / IW` |
| `px` | `1 / uRes`, one texel of the render target |
| Encoding of `src` | **display-encoded** (whatever Arena sends; assumed sRGB-like) |
| `toLin(c)` / `toGam(c)` | `pow(max(c,0), 2.2)` / `pow(max(c,0), 1/2.2)`. A pure 2.2 power, not the piecewise sRGB curve |
| `luma(c)` | `dot(c, (0.2126, 0.7152, 0.0722))` (Rec.709 weights). **Used on both gamma and linear values** depending on the place |
| Controls | Every control is a 0..1 float in `uP0..uP11`, in the order listed per mode below. Defaults are shown |
| `kick()` | `exp(−5 × beatPhase) × BeatPunch`: 1 on the beat, decaying |
| Hash noise | `h21`: the "hash without sine" (Dave Hoskins), `fract` based |
| Mip reads | `textureLod(uSrc, uv, L)` with fractional L = trilinear blend of two levels. Level L is roughly a box average over 2^L × 2^L texels |

---

## 4. Shared building blocks (ENGINE_LIB)

All six Engine modes include this library. Formulas are exactly as in the code.

### 4.1 OKLab conversions: `lin2ok`, `ok2lin`

Björn Ottosson's OKLab (2020), with the published matrices. Input is linear sRGB primaries. The cube root uses
`pow(x, 1/3)` on non-negative values (inputs are clamped at 0 first).

### 4.2 Gamut test and maximum chroma: `inGamut`, `maxChroma`

```
inGamut(lab):  rgb = ok2lin(lab);  true if  min(rgb) >= -1e-4  and  max(rgb) <= 1.0001

maxChroma(L, h):              // largest chroma at this lightness and hue that stays displayable
  lo = 0, hi = 0.37, d = (cos h, sin h)
  repeat 8:  m = (lo+hi)/2;  if inGamut(L, m·d) lo = m  else hi = m
  return lo                   // resolution 0.37 / 256 ≈ 0.0014
```

The cost is 8 OKLab→linear conversions per call (3 cubes and a 3 × 3 matrix each).

### 4.3 Gamut-safe chroma boost: `chromaSafe(lin, k, safety)`

```
lab = lin2ok(lin);  C = |lab.ab|;  if C < 1e-5 return lin
h  = atan(b, a)
Cn = C · k                                  // wanted chroma
Cs = max(maxChroma(L, h) · 0.97, 1e-4)      // 3% margin under the boundary
Cf = mix(Cn,  Cs · tanh(min(Cn / Cs, 8)),  safety)
return max(ok2lin(L, Cf·cos h, Cf·sin h), 0)
```

The `tanh` gives a soft knee: below the boundary chroma rises almost linearly, and it approaches `Cs` asymptotically
without hard clipping. The `min(…, 8)` avoids a NaN from `tanh` overflow on some drivers (seen in testing). Note:
`Cs·tanh(C/Cs) < C` for every C > 0, so **even k = 1 slightly compresses already-saturated colours** (see 8.6).

### 4.4 Frame statistics: `frameMean()`

```
frameMean() = toLin( textureLod(uSrc, (0.5, 0.5), 14) )
```

Level 14 is clamped by GL to the top (1 × 1) level, so this is the **average of the gamma-encoded frame**, then
linearised. One texture read. No temporal smoothing (see 8.1 and 8.2).

### 4.5 Neighbourhood: `neigh(uv, px, …)`

Reads the centre and its 4 direct neighbours (N, S, E, W) and returns them plus the per-channel min and max of those
5 values. These are gamma-encoded values.

### 4.6 Edge anti-aliasing: `edgeAA(uv, px, c)` (FXAA 3.11 "console" style)

```
lNW, lNE, lSW, lSE = luma of the 4 diagonal neighbours;  lM = luma(c)
lMin, lMax over these 5
if lMax − lMin < max(0.03, 0.1·lMax): return c          // not an edge
dir   = ( −((lNW+lNE) − (lSW+lSE)),  (lNW+lSW) − (lNE+lSE) )
red   = max((lNW+lNE+lSW+lSE) · 0.03125, 1/128)
dir   = clamp(dir / (min(|dir.x|, |dir.y|) + red), −8, 8) · px
A     = ½ ( src(uv + dir·(1/3 − ½)) + src(uv + dir·(2/3 − ½)) )
B     = ½ A + ¼ ( src(uv − ½dir) + src(uv + ½dir) )
return luma(B) outside [lMin, lMax] ? A : B
```

That is 4 + 4 extra texture reads. It runs on gamma luma.

### 4.7 Multi-scale detail reconstruction: `detailRecon(uv, c, mn, mx, fine, med, large, halo, guard)`

```
b1 = mip(1),  b2 = mip(2.5),  b3 = mip(4.5)             // gamma values
flatness = 1 − smoothstep(0.008, 0.06, |b1 − b2|)        // 1 = flat area (probably noise)
d = (c − b1)·fine·1.8·(1 − flatness·guard)               // fine band, suppressed in flat areas
  + (b1 − b2)·med·1.4                                    // medium band
  + (b2 − b3)·large·1.1                                  // large band
r = c + d
marg = (mx − mn)·mix(0.5, 0.03, halo) + 0.003
return clamp(r,  max(mn − 0.35·marg,  0.88·mn),  mx + marg)
```

This is a 3-band Laplacian-style boost built from the mip pyramid, followed by a **halo limiter**: the result may not
leave the local 3 × 3 cross range by more than a margin. The lower bound has an extra floor at 88% of the local
minimum, so dark outlines (undershoot) can't form. That was a real artefact we fixed during testing.

### 4.8 Contrast-adaptive sharpening: `adaptiveSharpen(c, N, S, E, W, mn, mx, amt)`

```
amp = sqrt( clamp( min(mn, 1 − mx) / max(mx, 1e-4), 0, 1 ) )     // per channel
w   = −amp · mix(0, 0.24, amt)
return max( (c + (N+S+E+W)·w) / (1 + 4w), 0 )
```

This is the AMD FidelityFX CAS idea, simplified to the 4-neighbour cross (CAS uses a 3 × 3 window). The weight is
largest where local contrast is low and shrinks near strong edges. With `amt = 1`, `w` reaches −0.24 and the
denominator 0.04: **stronger than CAS's maximum** (about −0.2, denominator 0.2). See 8.10.

Note: N, S, E, W are the original neighbours, while `c` may already be reconstructed (Auto Master, Ultra Detail).

### 4.9 Debanding: `deband(uv, c, amt)`

```
b1 = mip(1.5),  b2 = mip(3)
smooth = 1 − smoothstep(0.004, 0.03, |c − b1| + 0.5·|b1 − b2|)     // 1 = soft gradient
n = h21(…) + h21(…) − 1                                            // triangular noise in [−1, 1], changes every frame
return mix(c, b1, smooth·amt·0.7) + n · amt · 1.5/255
```

The blur toward `b1` is limited to gradients. **The dither is added everywhere**, at ±1.5/255 (gamma domain).

### 4.10 Filmic curve: `filmic(x)`

Krzysztof Narkowicz's ACES fit: `clamp( x(2.51x + 0.03) / (x(2.43x + 0.59) + 0.14), 0, 1 )`, applied per channel to
linear values.

---

## 5. IM Color Engine: the six modes

Every mode is one `fx(uv)` in one pass. "Gamma" means display-encoded values, "linear" means after `toLin`.

### 5.1 Auto Master (`eng-auto`)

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

Order of operations:

1. **Neighbourhood** (gamma): `neigh` → c, N, S, E, W, mn, mx.
2. **Detail** (gamma): `detailRecon(fine = 0.8·uP3, med = 0.6·uP3, large = 0.25·uP3, halo = 0.9, guard = 0.7)`.
3. **Sharpen** (gamma): `adaptiveSharpen(amt = 0.6·uP3)` (w ≥ −0.144).
4. **Deband** (gamma): `deband(amt = uP8)`. Note: this is *before* the tone and colour steps (see 8.4).
5. `lin = toLin(c)`.
6. **Measure**: `avg = frameMean()`, `avgY = max(luma(avg), 1e-3)`.
7. **Auto exposure**: `expo = clamp(0.2 / avgY, 0.4, 3.5)`; `lin *= mix(1, expo, uP0)`.
   The target is a mean linear luminance of 0.2 (≈ 0.48 encoded). The gain range is −1.3 to +1.8 stops.
8. **Auto white balance (grey world, guarded)**:
   `cast = (max(avg) − min(avg)) / max(avg)`; `neutral = 1 − smoothstep(0.12, 0.45, cast)`;
   `gains = clamp(avgY / avg, 0.7, 1.45)` (per channel); `lin *= mix(1, gains, uP1·neutral)`.
   A strongly coloured frame (a red concert wash) has a big `cast`, so `neutral` → 0 and it is left alone.
9. **Adaptive contrast** (gamma, pivoted at the frame's own mean):
   `lc = |lin(mip 2) − lin(mip 6)|`; `need = 1 − smoothstep(0.02, 0.25, lc)` (1 = flat-looking area);
   `pivot = clamp(luma(toGam(avg · mix(1, expo, uP0))), 0.15, 0.55)` (note: exposure applied, white balance not);
   `g = pivot + (g − pivot)·(1 + 0.6·uP2·need + 0.15·uP2)`.
10. **Shadow detail** (linear): `Y = luma(lin)`; `lin += 0.25·uP6·(1 − smoothstep(0, 0.25, Y))·(lin + 0.01)`.
11. **Colour**: `lin = chromaSafe(lin, 1 + 1.2·uP4, 1)`.
12. **Highlights**: `lin = mix(min(lin, 1), filmic(1.1·lin), uP5)`.
13. **Glow** (linear): `b = ½ lin(mip 4) + ½ lin(mip 6)`; `lin += max(b − 0.35, 0)·1.5·uP7`.
14. `return toGam(lin)` → MAIN clamps to [0, 1].

About 15 texture reads, plus about 10 OKLab conversions (1 forward, 8 in the gamut search, 1 back).

### 5.2 Ultra Detail (`eng-detail`)

| Slot | Control | Default |
|---|---|---|
| uP0 | Anti-alias edges | 0.60 |
| uP1 | Fine detail | 0.55 |
| uP2 | Medium detail | 0.45 |
| uP3 | Large detail | 0.30 |
| uP4 | Halo control | 0.75 |
| uP5 | Noise guard | 0.60 |
| uP6 | Sharpen | 0.50 |
| uP7 | Debanding | 0.50 |

All in the gamma domain:

```
neigh → c, N, S, E, W, mn, mx
c = mix(c, edgeAA(uv, px, c), uP0)
c = detailRecon(uv, c, mn, mx, uP1, uP2, uP3, uP4, uP5)
c = adaptiveSharpen(c, N, S, E, W, mn, mx, uP6)
return deband(uv, c, uP7)
```

About 18 texture reads. **It doesn't increase resolution.** It restores apparent sharpness that a soft or upscaled
picture has lost (see 8.15).

### 5.3 Chroma Max (`eng-chroma`)

| Slot | Control | Default |
|---|---|---|
| uP0 | Colour boost | 0.55 |
| uP1 | Hue purify | 0.35 |
| uP2 | Colour contrast | 0.40 |
| uP3 | Skin protection | 0.70 |
| uP4 | Gamut safety | 1.00 |
| uP5 | Brightness | 0.50 |
| uP6 | Shadow tint hue | 0.55 |
| uP7 | Highlight tint hue | 0.10 |
| uP8 | Split-tone amount | 0.20 |

```
lin = toLin(src);  lab = lin2ok(lin);  C = |lab.ab|;  h = atan(b, a)
// hue purify: the nearest of the 6 screen primaries/secondaries, by shortest signed angle
for pc in (R, Y, G, C, B, M):  ph = hue(lin2ok(pc));  dd = wrap(ph − h);  keep the smallest |dd| as best
skin = smoothstep(0.45, 0, |wrap(h − 0.9)|) · smoothstep(0.02, 0.06, C) · uP3   // 0.9 rad ≈ 52° = skin hue in OKLab
h  += best · 0.6·uP1 · (1 − skin)
// chroma: global boost plus local colour contrast against a blurred neighbourhood
Cl  = |lin2ok(lin(mip 5)).ab|
Cn  = max( C·(1 + 1.6·uP0·(1 − 0.7·skin)) + (C − Cl)·1.5·uP2,  0 )
L   = lab.L · mix(0.8, 1.2, uP5)
Cs  = max(maxChroma(L, h)·0.97, 1e-4)
Cf  = mix(Cn, Cs·tanh(min(Cn/Cs, 8)), uP4)
o   = (L, Cf·cos h, Cf·sin h)
// split toning, added after the gamut limit
o.ab += 0.04·uP8 · ( dir(uP6·2π)·smoothstep(0.55, 0.1, L) + dir(uP7·2π)·smoothstep(0.45, 0.9, L) )
return toGam(max(ok2lin(o), 0))
```

2 texture reads. OKLab work per pixel: 2 forward conversions, 6 more for the primary hues (recomputed every pixel, see 8.9), 8 in the gamut search and 1 back.

### 5.4 HDR Fusion (`eng-hdr`)

| Slot | Control | Default |
|---|---|---|
| uP0 | Compression | 0.55 |
| uP1 | Detail | 0.55 |
| uP2 | Shadow lift | 0.45 |
| uP3 | Highlight recovery | 0.55 |
| uP4 | Local scale | 0.50 |
| uP5 | Colour boost | 0.35 |
| uP6 | Contrast | 0.50 |

Local tone mapping in log2 luminance (base / detail decomposition):

```
lin = toLin(src);  Y = max(luma(lin), 1e-4);  lY = log2(Y)
l1 = mix(3, 5, uP4);  l2 = l1 + 2                       // pyramid levels for the "base" (large-scale light)
b1 = log2(luma(toLin(mip(l1))));  b2 = log2(luma(toLin(mip(l2))))
base = ½(b1 + b2)
base = mix(base, lY, smoothstep(0.8, 2.5, |lY − b1|))   // edge-aware: across a big step the base follows the pixel (no halos)
det  = clamp(lY − base, −2, 2)                          // detail in stops
mean = log2(luma(frameMean()))
nb   = mean + (base − mean)·mix(1, 0.3, uP0)            // compress the base toward the frame mean
nb  += 0.45·uP2·max(0, −2 − base)  −  0.45·uP3·max(0, base + 0.6)   // lift deep shadows, pull bright areas
oY   = exp2(nb + det·mix(1, 2.4, uP1))                  // put detail back, amplified
o    = lin · clamp(oY / Y, 0, 8)                        // scale RGB together: hue and chroma ratios kept
o    = chromaSafe(o, 1 + uP5, 1)
g    = toGam(filmic(1.2·o))
return 0.5 + (g − 0.5)·mix(0.8, 1.4, uP6)
```

4 texture reads. The "base" is the log of a box-averaged (gamma) mip, not a true log-average or a bilateral filter
(see 8.2 and 8.12).

### 5.5 Motion Boost (`eng-motion`)

| Slot | Control | Default |
|---|---|---|
| uP0 | Sensitivity | 0.55 |
| uP1 | Streak length | 0.55 |
| uP2 | Streak glow | 0.45 |
| uP3 | Trail | 0.40 |
| uP4 | Still sharpen | 0.50 |
| uP5 | Search range | 0.50 |

**1. Motion estimation (per pixel, full search):**

```
stp = mix(1.5, 6, uP5) px                 // candidate spacing: search window ±3·stp = ±4.5 … ±18 px
probes: q0..q3 = luma(mip 1) at uv, uv + 3px·x, uv + 3px·y, uv − 3px·(x + y)     // 4-sample "block"
for j, i in −3..3 (49 candidates):
   o = (i, j)·stp
   cost = Σ_k |q_k − luma(hist(probe_k + o, age 1))|  +  0.004·|(i, j)|          // SAD + small-vector prior
   keep the lowest cost → mv
```

`hist(…, 1)` is the previous frame, from the 768-px-wide history. The probes come from `src` mip 1 (half the render
size), so the two sides are at slightly different scales (see 8.8). `mv` points to where the content was in the
previous frame.

**2. Is this pixel moving?**
`diff = |luma(c) − luma(hist(uv, 1))|`;
`moving = smoothstep(mix(0.12, 0.01, uP0), mix(0.3, 0.06, uP0), diff) · smoothstep(0.2, 1.5, |mv/px| / stp)`.

**3. Exaggerate:**

```
streak = weighted average of 10 src samples along  uv + mv·t·mix(1, 8, uP1),  t = 0…1,  weight 1 − 0.7t
col  = mix(c, streak, moving)
col += max(streak − 0.45, 0) · 2·uP2 · moving                        // streak glow
tr   = max over k = 1..4 of  hist(uv + 0.5k·mv, age 3k) · (1 − 0.2k)  // frames 3, 6, 9, 12 ago
col  = max(col, tr · 1.2·uP3 · moving)                               // light trails
col  = mix(col, adaptiveSharpen(c, …, uP4), 1 − moving)              // still areas: sharpened instead
```

About 220 texture reads per pixel (196 of them in the search). This is the expensive mode.

### 5.6 Neon Amplify (`eng-neon`)

| Slot | Control | Default |
|---|---|---|
| uP0 | Glow | 0.55 |
| uP1 | Glow size | 0.50 |
| uP2 | Threshold | 0.45 |
| uP3 | Chromatic halo | 0.40 |
| uP4 | Black crush | 0.35 |
| uP5 | Colour boost | 0.45 |

```
lin = toLin(src);  th = mix(0.15, 0.8, uP2)                      // compared against th² in linear
glow: for i = 0..4:  lod = 1.5 + i·mix(0.6, 1.25, uP1)  (1.5 … up to 6.5)
      g += max(toLin(mip(lod)) − th², 0) · 1/(1 + 0.6i);   g /= Σ weights
halo = ( R of lin(mip 5) at uv + o,  G at uv,  B at uv − o ),  o = 0.006·uP3 (uv units, horizontal only)
Y = luma(lin);  lin *= mix(1, smoothstep(0, 0.12, Y), uP4)       // black crush
lin  = chromaSafe(lin, 1 + 1.3·uP5, 1)
lin += chromaSafe(g, 1.4, 1) · 3·uP0 · (1 + 0.35·kick())  +  max(halo − th², 0) · 0.8·uP3
return toGam(filmic(1.05·lin))
```

9 texture reads, 2 gamut searches. The glow pulses slightly on the beat (Beat punch).

---

## 6. IM Enhance

One shared pipeline (`ENH_LIB`). Each look is the same code compiled with a different `#define LOOK n` (0..8) and
different default slider values. **Enhance works mostly on display-encoded values.** It was designed by eye as a
grading tool, not as a scene-referred pipeline (see 8.5).

### 6.1 Controls (same for every look)

| Slot | Control | What it drives |
|---|---|---|
| uP0 | Exposure | `c *= 2^((uP0 − 0.5)·2)` on gamma values |
| uP1 | Contrast | slope `mix(0.7, 1.55, uP1)` |
| uP2 | Clarity | local contrast gain `mix(0, 2.4, uP2)` |
| uP3 | Sharpness | CAS weight `mix(0, 0.22, uP3)` |
| uP4 | Vibrance | saturation of less-saturated colours |
| uP5 | Warmth | R/B balance ±13% |
| uP6 | Tint | G ±8% |
| uP7 | Highlight rolloff | blend to ACES fit |
| uP8 | Shadow lift | additive lift below ~0.42 luma |
| uP9 | Glow | bloom from mips 3 and 5 |
| uP10 | Grain | per-frame noise, ±0.045 at 100% |

### 6.2 Order of operations (`enhance(uv)`)

```
// 1. sharpen (gamma), CAS on the 4-neighbour cross
amp = sqrt(clamp(min(mn, 1 − mx) / mx, 0, 1));  w = −amp·mix(0, 0.22, uP3)
c   = max((c0 + (N+S+E+W)·w) / (1 + 4w), 0)
// 2. clarity (gamma luma): ratio against a blurred luma, applied to RGB as a gain
L  = luma(c);  Lb = 0.6·luma(mip 3.5) + 0.4·luma(mip 5.5)
c *= clamp(1 + (L − Lb)·mix(0, 2.4, uP2) / max(L, 0.08),  0.4, 2.5)
// 3. exposure (gamma values: ×2 here equals about ×4.6 in linear light)
c *= 2^((uP0 − 0.5)·2)
// 4. white balance
wt = 2·uP5 − 1,  ti = 2·uP6 − 1;   c *= (1 + 0.13·wt,  1 + 0.08·ti,  1 − 0.13·wt)
// 5. shadow lift
c += 0.3·uP8 · (1 − smoothstep(0, 0.42, luma(c))) · (c + 0.035)
// 6. the look (table 6.3)
c = lookGrade(c)
// 7. contrast: the code raises to 1/2.2 and back, treating c as if it were linear (see 8.5)
g = c^(1/2.2);  g = 0.5 + (g − 0.5)·mix(0.7, 1.55, uP1);  c = g^2.2
// 8. highlight rolloff
c = mix(min(c, 1), aces(1.15·c), uP7)
// 9. vibrance with skin protection (HSV of the clamped colour)
skin = smoothstep(0.13, 0.04, |hue − 0.06|) · smoothstep(0.1, 0.3, sat)
c = mix(luma(c), c, 1 + 1.3·uP4·(1 − sat)·(1 − 0.65·skin))
// 10. glow (gamma values), pulses with the beat
c += max(0.5·mip(3) + 0.5·mip(5) − 0.55, 0) · 1.4·uP9 · (1 + 0.3·kick())
// 11. grain + dither (white noise, new every frame)
c += (h21(…) − 0.5) · (0.09·uP10 + 1/255)
```

9 texture reads per pixel, one RGB→HSV conversion.

### 6.3 The nine looks (`lookGrade`, `l` = luma at the start of the grade)

| LOOK | Look | Grade (applied at step 6) |
|---|---|---|
| 0 | Pro Clean | none (only the shared pipeline) |
| 1 | Cinema Print | highlights ×(1.07, 0.99, 0.88) weighted `smoothstep(0.35, 1, l)`; shadows ×(0.84, 1, 1.1) + (0, 0.012, 0.022) weighted `smoothstep(0.5, 0, l)`; saturation 0.92 |
| 2 | Teal & Orange | shadows ×(0.78, 1.03, 1.16) + (0, 0.01, 0.02) weighted `0.8·smoothstep(0.6, 0, l)`; highlights ×(1.14, 1, 0.8) weighted `0.7·smoothstep(0.25, 0.9, l)`; saturation 1.12 |
| 3 | Concert Vivid | `c^1.08`; saturation 1.32; ×(1.02, 1, 1.04) |
| 4 | Neon Night | `max(c − 0.025, 0)·1.04`; mids/highs ×(1.12, 0.82, 1.22) weighted `0.6·smoothstep(0.15, 0.7, l)`; shadows ×(0.75, 1.05, 1.25) weighted `0.7·smoothstep(0.5, 0, l)`; saturation 1.28 |
| 5 | Golden Hour | ×(1.1, 1, 0.8); then `0.93c + (0.05, 0.035, 0.015)`; saturation 1.08 |
| 6 | Bleach Bypass | `mix(c, l, 0.48)`; then `mix(c, c·(0.6 + 1.1l), 0.5)` |
| 7 | HDR Pop | saturation 1.1 (its character comes from the defaults: Clarity 0.8, Shadow lift 0.45, Rolloff 0.8) |
| 8 | Noir | monochrome `dot(c, (0.55, 0.35, 0.1))` (red-filter weights) × (1.02, 1, 0.97) |

"Saturation s" = `mix(luma(c), c, s)`.

### 6.4 Default slider values per look

| Look | Expo | Contr | Clarity | Sharp | Vibr | Warm | Tint | Rolloff | Shadow | Glow | Grain |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Pro Clean | .50 | .55 | .45 | .55 | .35 | .50 | .50 | .55 | .20 | .12 | .05 |
| Cinema Print | .50 | .62 | .35 | .45 | .20 | .55 | .50 | .85 | .15 | .25 | .25 |
| Teal & Orange | .50 | .65 | .45 | .50 | .40 | .50 | .50 | .70 | .12 | .15 | .12 |
| Concert Vivid | .52 | .70 | .55 | .60 | .55 | .50 | .50 | .50 | .05 | .45 | .03 |
| Neon Night | .50 | .68 | .50 | .50 | .50 | .45 | .60 | .60 | .05 | .50 | .12 |
| Golden Hour | .53 | .50 | .30 | .40 | .30 | .62 | .48 | .75 | .30 | .35 | .10 |
| Bleach Bypass | .50 | .72 | .65 | .60 | .10 | .47 | .50 | .60 | .08 | .10 | .30 |
| HDR Pop | .50 | .52 | .80 | .65 | .55 | .50 | .50 | .80 | .45 | .10 | .03 |
| Noir | .50 | .68 | .55 | .55 | .00 | .50 | .50 | .70 | .10 | .15 | .35 |

---

## 7. Cost, memory and precision

### 7.1 Per-pixel work (one pass each)

| Mode | Texture reads | Heavy ALU |
|---|---|---|
| Auto Master | ~15 | 1 gamut search (8 conversions) |
| Ultra Detail | ~18 | – |
| Chroma Max | 2 | 1 gamut search + 6 primary-hue conversions |
| HDR Fusion | 4 | 1 gamut search, log2 / exp2 |
| Motion Boost | ~220 | – |
| Neon Amplify | 9 | 2 gamut searches |
| Enhance (any look) | 9 | 1 RGB→HSV |

Plus per frame: the copy pass (1 read per pixel), `glGenerateMipmap` on `src`, the composite (2 reads per pixel), and
for Motion Boost one blit into the history.

**These have not been timed on a real Windows GPU yet.** They were verified for correctness in a Linux test host
(Mesa llvmpipe), which can't give meaningful timings.

### 7.2 Memory at the user's biggest canvas (6420 × 1682 = 10.8 Mpx, Quality High)

| Texture | Size |
|---|---|
| `src` RGBA8 + mips | ≈ 58 MB |
| `out` RGBA16F | ≈ 86 MB |
| Motion history (48 × 768 × 201 × RGBA8) | ≈ 30 MB (Motion Boost only) |

### 7.3 Precision chain

Arena texture (whatever Arena uses) → **8-bit** `src` (quantised here) → mips (8-bit, box-filtered gamma values)
→ shader maths in fp32 → **half-float** `out`, clamped to [0, 1] → composite → Arena's framebuffer.
The 8-bit `src` is the weakest link (see 8.3).

---

## 8. Known limitations and candidate improvements

This is our own review of the current code, ranked roughly by value for the effort. Each has a **status** to agree or
argue with.

| # | Issue | Why it matters | Candidate fix | Effort | Our view |
|---|---|---|---|---|---|
| 8.1 | **No temporal smoothing of frame statistics** (auto exposure, white balance, the HDR mean) | Strobes, blackouts and hard cuts make the whole picture re-expose on the next frame: pumping and flicker on LED | Keep the stats in a 1 × 1 RGBA16F feedback texture with an exponential moving average, with a faster attack than release, and maybe a scene-cut detector that snaps | Low | **Do it first** |
| 8.2 | **Stats come from box-filtered *gamma* mips** | Mean of encoded values ≠ mean light (Jensen's inequality): the exposure target is biased, and bright highlights count too little. NPOT mip filtering is driver-defined, and the HDR "base" is the log of a box average, not a log-average | Add a reduction pass on linear light (RGBA16F), computing log-average luminance and, ideally, a luminance histogram (median and 95th percentile instead of the mean) | Medium | Agree |
| 8.3 | **8-bit intermediate `src`** | Input is quantised before shadow lift, exposure gain and contrast, so lifting shadows can reveal banding. The mips are 8-bit too | `src` as RGBA16F for these two plugins (about 2× its memory and bandwidth) | Low | Agree |
| 8.4 | **Auto Master dithers before grading** | `deband` adds ±1.5/255 noise at step 4, then exposure gain (up to 3.5×), contrast and chroma amplify it | Move the dither to the very end (keep the gradient smoothing where it is) | Trivial | Agree (it's a bug) |
| 8.5 | **Enhance mixes encodings** | Exposure, clarity, looks and ACES run on gamma values. Contrast does `c^(1/2.2)` on already-encoded values, so its pivot sits at ≈ 0.22 encoded instead of mid-grey. Sliders feel uneven across the range | Rebuild as linearise → exposure in stops → grade in a log space (ACEScct-like) → tone map → encode. The looks would need re-tuning by eye | Medium | Partly: it looks good as tuned; a rewrite must match the current looks |
| 8.6 | **Not neutral at neutral settings** | `chromaSafe(k = 1)` still compresses saturated colours (`Cs·tanh(C/Cs) < C`). HDR Fusion and Neon always apply the filmic curve | Start the knee above a threshold (e.g. linear up to 0.8·Cs, then tanh), and add a true "0 = bypass" for the tone curve | Low | Agree |
| 8.7 | **Bloom from box mips** | The glow in Auto Master, Neon and Enhance reads box-filtered mips: blocky, and it can shimmer ("mip popping") as content moves | A proper bloom chain: 13-tap downsample + tent upsample (Jimenez, CoD: AW, 2014) or dual Kawase, on linear light | Medium | Agree; visible on LED walls |
| 8.8 | **Motion estimation is brute force and mismatched** | 196 reads per pixel; the 4-probe "block" is tiny (aperture problem, noisy vectors); probes come from mip 1 while the history is 768 px wide; no spatial or temporal coherence; thresholds are per frame, so behaviour depends on the frame rate | A separate motion-vector pass at ¼–⅛ resolution (hierarchical block matching or pyramidal Lucas–Kanade) into an RG16F texture, smoothed, with last frame's vectors as predictors; normalise by frame time | Medium–high | Agree; the biggest speed and quality win for Motion Boost |
| 8.9 | **Repeated constant work** | Chroma Max recomputes the 6 primary hues per pixel; every `chromaSafe` runs an 8-step bisection | Hard-code the 6 hues; replace the bisection with Ottosson's analytic gamut intersection (`find_cusp` / `find_gamut_intersection`) or a small precomputed (L, h) → Cmax texture | Low | Agree |
| 8.10 | **Sharpening strength ceiling** | At 100%, CAS weight −0.24 gives a ÷0.04 normalisation: strong ringing risk, beyond AMD's CAS range | Cap at about −0.2, and/or use the full 3 × 3 CAS window | Trivial | Agree |
| 8.11 | **Transfer function and luma** | `pow 2.2` instead of the piecewise sRGB curve; Rec.709 luma weights applied to encoded values in several places | Use the exact sRGB EOTF/OETF; compute luminance in linear light | Low | Minor; agree |
| 8.12 | **Single pass, so limited filters** | HDR Fusion's base is a mip blend plus an edge hack, not edge-preserving | Two or three passes: a guided filter or bilateral grid for the base (Durand–Dorsey / Paris), or exposure fusion with Laplacian pyramids (Mertens) | Medium–high | Worth it for HDR Fusion |
| 8.13 | **Quality < High also lowers detail** | Everything renders at q × size and is bilinear-upscaled in the composite, which defeats Ultra Detail | For the detail modes, keep the detail stages at full size and only lower the cost of the expensive stages | Medium | Agree |
| 8.14 | **Lazy shader compilation** | The first switch to a style mid-show compiles a big shader: a visible hitch | Compile all styles at `InitGL`, or warm up in the background | Low | Agree |
| 8.15 | **"Resolution" is perceptual only** | No real super-resolution: the plugin only sees the already-upscaled frame | Spatial: edge-adaptive reconstruction like FSR 1 EASU *before* Arena's upscale would need the clip's native frame (to check: what resolution does a clip effect receive?). Temporal: jittered accumulation needs real sub-pixel motion. Learned SR (ESRGAN-class) is too heavy for this setting | Research | Open question |
| 8.16 | **Alpha convention** | Colour maths is done on RGB as if alpha were straight; if Arena hands over premultiplied RGB, keyed or transparent edges get graded as darker colours | Confirm Arena's convention; if premultiplied: un-premultiply → process → re-premultiply | Low | Needs checking in Arena |
| 8.17 | **Output clamped to [0, 1]** | No HDR or over-white output even on float compositions | Optional unclamped path when Arena's composition is 16-bit float | Low | Low priority |

---

## 9. How to change and test something

1. Edit the shader in [`preview/index.html`](../preview/index.html) (`ENGINE_LIB`, `ENH_LIB` or the `eng-*` / `enh-*`
   entries). Open the page in a browser: **Test card**, **Your clip…** and **Split view** let you compare.
2. Export and generate:
   ```bash
   node tools/gen/export.js preview/index.html tools/gen/effects.json
   ```
   ```bash
   python3 tools/gen/generate.py
   ```
3. Linux test build (renders every style through the real plugin and checks GL state):
   ```bash
   cmake -S . -B build/linux -DIM_BUILD_TEST_HOST=ON && cmake --build build/linux -j
   ```
   ```bash
   DISPLAY=:99 python3 tools/host/run_all.py build/linux build/linux/shots ColorEngine
   ```
4. Push to `main`: GitHub Actions builds the Windows DLLs and publishes a release.

**For a reviewer:** please refer to the item numbers in section 8 (agree / disagree / change), and add new items with
the same columns (issue, why it matters, fix, effort).

---

## 10. Appendix: full shader source

Copied from `tools/gen/effects.json` (the exact text the plugins compile), so line-level comments can refer to it.
The shared prelude (uniforms, `luma`, `src`, `h21`, `kick` …) is in [`src/generated/prelude.inc`](../src/generated/prelude.inc).

### 10.1 ENGINE_LIB (shared by all six Engine modes)

```glsl
/* ---------- IMMINENCE Colour & Detail Engine: shared stages ---------- */
vec3 toLin(vec3 c){return pow(max(c,0.),vec3(2.2));}
vec3 toGam(vec3 c){return pow(max(c,0.),vec3(1./2.2));}
// OKLab: a perceptual colour space where equal steps look equal to the eye (Ottosson 2020)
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
bool inGamut(vec3 lab){vec3 r=ok2lin(lab);return min(r.r,min(r.g,r.b))>=-1e-4&&max(r.r,max(r.g,r.b))<=1.0001;}
// largest chroma the screen can show for this lightness and hue: bisection search, 8 steps
float maxChroma(float L,float h){
  float lo=0.,hi=.37;vec2 d=vec2(cos(h),sin(h));
  for(int i=0;i<8;i++){float m=(lo+hi)*.5;if(inGamut(vec3(L,m*d)))lo=m;else hi=m;}
  return lo;
}
// raise chroma by k but never past what the screen can show (soft knee with tanh)
vec3 chromaSafe(vec3 lin,float k,float safety){
  vec3 lab=lin2ok(lin);float C=length(lab.yz);
  if(C<1e-5)return lin;
  float h=atan(lab.z,lab.y);
  float Cn=C*k;
  float Cs=max(maxChroma(lab.x,h)*.97,1e-4);
  float Cf=mix(Cn,Cs*tanh(min(Cn/Cs,8.)),safety);
  return max(ok2lin(vec3(lab.x,Cf*cos(h),Cf*sin(h))),0.);
}
// whole-frame statistics from the top of the mip pyramid: one texture read per pixel
vec3 frameMean(){return toLin(textureLod(uSrc,vec2(.5),14.).rgb);}
// local min / max of the 3x3 neighbourhood: used to stop sharpening from making halos
void neigh(vec2 uv,vec2 px,out vec3 c,out vec3 N,out vec3 S,out vec3 E,out vec3 W,out vec3 mn,out vec3 mx){
  c=src(uv).rgb;N=src(uv+vec2(0.,px.y)).rgb;S=src(uv-vec2(0.,px.y)).rgb;E=src(uv+vec2(px.x,0.)).rgb;W=src(uv-vec2(px.x,0.)).rgb;
  mn=min(c,min(min(N,S),min(E,W)));mx=max(c,max(max(N,S),max(E,W)));
}
// edge-directed anti-aliasing (FXAA-style): finds the edge direction and averages along it to remove jaggies
vec3 edgeAA(vec2 uv,vec2 px,vec3 c){
  float lNW=luma(src(uv+vec2(-px.x,px.y)).rgb),lNE=luma(src(uv+px).rgb),lSW=luma(src(uv-px).rgb),lSE=luma(src(uv+vec2(px.x,-px.y)).rgb);
  float lM=luma(c);
  float lMin=min(lM,min(min(lNW,lNE),min(lSW,lSE))),lMax=max(lM,max(max(lNW,lNE),max(lSW,lSE)));
  if(lMax-lMin<max(.03,lMax*.1))return c;
  vec2 dir=vec2(-((lNW+lNE)-(lSW+lSE)),(lNW+lSW)-(lNE+lSE));
  float red=max((lNW+lNE+lSW+lSE)*.03125,1./128.);
  dir=clamp(dir/(min(abs(dir.x),abs(dir.y))+red),-8.,8.)*px;
  vec3 a=.5*(src(uv+dir*(1./3.-.5)).rgb+src(uv+dir*(2./3.-.5)).rgb);
  vec3 b=a*.5+.25*(src(uv-dir*.5).rgb+src(uv+dir*.5).rgb);
  float lb=luma(b);
  return(lb<lMin||lb>lMax)?a:b;
}
// multi-scale detail reconstruction: boosts fine, medium and large detail separately, guards flat noisy areas,
// then clamps to the local min/max so edges get crisper without bright or dark halos
vec3 detailRecon(vec2 uv,vec3 c,vec3 mn,vec3 mx,float fine,float med,float large,float halo,float guard){
  vec3 b1=textureLod(uSrc,uv,1.).rgb,b2=textureLod(uSrc,uv,2.5).rgb,b3=textureLod(uSrc,uv,4.5).rgb;
  float flatness=1.-smoothstep(.008,.06,length(b1-b2));
  vec3 d=(c-b1)*fine*1.8*(1.-flatness*guard)+(b1-b2)*med*1.4+(b2-b3)*large*1.1;
  vec3 r=c+d;
  vec3 marg=(mx-mn)*mix(.5,.03,halo)+.003;
  return clamp(r,max(mn-marg*.35,mn*.88),mx+marg);
}
// contrast-adaptive sharpening (CAS-style): sharpens more where there is little contrast already
vec3 adaptiveSharpen(vec3 c,vec3 N,vec3 S,vec3 E,vec3 W,vec3 mn,vec3 mx,float amt){
  vec3 amp=sqrt(clamp(min(mn,1.-mx)/max(mx,vec3(1e-4)),0.,1.));
  vec3 w=-amp*mix(0.,.24,amt);
  return max((c+(N+S+E+W)*w)/(1.+4.*w),0.);
}
// gradient-aware debanding: smooths 8-bit steps in soft gradients and adds triangle-shaped dither
vec3 deband(vec2 uv,vec3 c,float amt){
  vec3 b1=textureLod(uSrc,uv,1.5).rgb,b2=textureLod(uSrc,uv,3.).rgb;
  float smooth_=1.-smoothstep(.004,.03,length(c-b1)+length(b1-b2)*.5);
  float n=h21(uv*uRes+fract(uTime*7.)*91.)+h21(uv*uRes*1.37+fract(uTime*5.)*53.)-1.;
  return mix(c,b1,smooth_*amt*.7)+n*amt*(1.5/255.);
}
vec3 filmic(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
```

### 10.2 Auto Master (`eng-auto`)

```glsl
vec3 fx(vec2 uv){
  vec2 px=1./uRes;
  vec3 c,N,S,E,W,mn,mx;neigh(uv,px,c,N,S,E,W,mn,mx);
  c=detailRecon(uv,c,mn,mx,uP3*.8,uP3*.6,uP3*.25,.9,.7);
  c=adaptiveSharpen(c,N,S,E,W,mn,mx,uP3*.6);
  c=deband(uv,c,uP8);
  vec3 lin=toLin(c);
  vec3 avg=frameMean();float avgY=max(luma(avg),1e-3);
  float expo=clamp(.2/avgY,.4,3.5);
  lin*=mix(1.,expo,uP0);
  float castAmt=(max(avg.r,max(avg.g,avg.b))-min(avg.r,min(avg.g,avg.b)))/max(max(avg.r,max(avg.g,avg.b)),1e-3);
  float neutral=1.-smoothstep(.12,.45,castAmt);
  vec3 gains=clamp(vec3(avgY)/max(avg,vec3(1e-3)),.7,1.45);
  lin*=mix(vec3(1.),gains,uP1*neutral);
  float lc=length(toLin(textureLod(uSrc,uv,2.).rgb)-toLin(textureLod(uSrc,uv,6.).rgb));
  float need=1.-smoothstep(.02,.25,lc);
  float pivot=clamp(luma(toGam(avg*mix(1.,expo,uP0))),.15,.55);
  vec3 g=toGam(lin);g=pivot+(g-pivot)*(1.+uP2*.6*need+uP2*.15);lin=toLin(g);
  float Y=luma(lin);
  lin+=uP6*.25*(1.-smoothstep(0.,.25,Y))*(lin+.01);
  lin=chromaSafe(lin,1.+uP4*1.2,1.);
  lin=mix(min(lin,1.),filmic(lin*1.1),uP5);
  vec3 b=toLin(textureLod(uSrc,uv,4.).rgb)*.5+toLin(textureLod(uSrc,uv,6.).rgb)*.5;
  lin+=max(b-.35,0.)*uP7*1.5;
  return toGam(lin);
}
```

### 10.3 Ultra Detail (`eng-detail`)

```glsl
vec3 fx(vec2 uv){
  vec2 px=1./uRes;
  vec3 c,N,S,E,W,mn,mx;neigh(uv,px,c,N,S,E,W,mn,mx);
  c=mix(c,edgeAA(uv,px,c),uP0);
  c=detailRecon(uv,c,mn,mx,uP1,uP2,uP3,uP4,uP5);
  c=adaptiveSharpen(c,N,S,E,W,mn,mx,uP6);
  return deband(uv,c,uP7);
}
```

### 10.4 Chroma Max (`eng-chroma`)

```glsl
vec3 fx(vec2 uv){
  vec3 lin=toLin(src(uv).rgb);
  vec3 lab=lin2ok(lin);
  float C=length(lab.yz),h=atan(lab.z,lab.y);
  float best=1e3,target=h;
  for(int i=0;i<6;i++){
    vec3 pc=i==0?vec3(1.,0.,0.):i==1?vec3(1.,1.,0.):i==2?vec3(0.,1.,0.):i==3?vec3(0.,1.,1.):i==4?vec3(0.,0.,1.):vec3(1.,0.,1.);
    vec3 pl=lin2ok(pc);float ph=atan(pl.z,pl.y);
    float dd=atan(sin(ph-h),cos(ph-h));
    if(abs(dd)<abs(best)){best=dd;target=ph;}
  }
  float skin=smoothstep(.45,0.,abs(atan(sin(h-.9),cos(h-.9))))*smoothstep(.02,.06,C)*uP3;
  h+=best*uP1*.6*(1.-skin);
  vec3 lc=lin2ok(toLin(textureLod(uSrc,uv,5.).rgb));float Cl=length(lc.yz);
  float Cn=C*(1.+uP0*1.6*(1.-skin*.7))+(C-Cl)*uP2*1.5;
  Cn=max(Cn,0.);
  float L=lab.x*mix(.8,1.2,uP5);
  float Cs=max(maxChroma(L,h)*.97,1e-4);
  float Cf=mix(Cn,Cs*tanh(min(Cn/Cs,8.)),uP4);
  vec3 o=vec3(L,Cf*cos(h),Cf*sin(h));
  float tA=uP6*TAU,tB=uP7*TAU;
  o.yz+=vec2(cos(tA),sin(tA))*.04*uP8*smoothstep(.55,.1,L)+vec2(cos(tB),sin(tB))*.04*uP8*smoothstep(.45,.9,L);
  return toGam(max(ok2lin(o),0.));
}
```

### 10.5 HDR Fusion (`eng-hdr`)

```glsl
vec3 fx(vec2 uv){
  vec3 lin=toLin(src(uv).rgb);
  float Y=max(luma(lin),1e-4),lY=log2(Y);
  float l1=mix(3.,5.,uP4),l2=l1+2.;
  float b1=log2(max(luma(toLin(textureLod(uSrc,uv,l1).rgb)),1e-4));
  float b2=log2(max(luma(toLin(textureLod(uSrc,uv,l2).rgb)),1e-4));
  float base=mix(b1,b2,.5);
  base=mix(base,lY,smoothstep(.8,2.5,abs(lY-b1)));
  float det=clamp(lY-base,-2.,2.);
  float mean=log2(max(luma(frameMean()),1e-4));
  float nb=mean+(base-mean)*mix(1.,.3,uP0);
  nb+=uP2*max(0.,-2.-base)*.45-uP3*max(0.,base+.6)*.45;
  float oY=exp2(nb+det*mix(1.,2.4,uP1));
  vec3 o=lin*clamp(oY/Y,0.,8.);
  o=chromaSafe(o,1.+uP5,1.);
  vec3 g=toGam(filmic(o*1.2));
  g=.5+(g-.5)*mix(.8,1.4,uP6);
  return g;
}
```

### 10.6 Motion Boost (`eng-motion`)

```glsl
vec3 fx(vec2 uv){
  vec2 px=1./uRes;
  vec3 c,N,S,E,W,mn,mx;neigh(uv,px,c,N,S,E,W,mn,mx);
  float stp=mix(1.5,6.,uP5);
  vec2 t1=vec2(px.x*3.,0.),t2=vec2(0.,px.y*3.);
  float q0=luma(textureLod(uSrc,uv,1.).rgb),q1=luma(textureLod(uSrc,uv+t1,1.).rgb),q2=luma(textureLod(uSrc,uv+t2,1.).rgb),q3=luma(textureLod(uSrc,uv-t1-t2,1.).rgb);
  vec2 mv=vec2(0.);float best=1e9;
  for(int j=-3;j<=3;j++)for(int i=-3;i<=3;i++){
    vec2 o=vec2(float(i),float(j))*stp*px;
    float cost=abs(q0-luma(hist(uv+o,1.)))+abs(q1-luma(hist(uv+o+t1,1.)))+abs(q2-luma(hist(uv+o+t2,1.)))+abs(q3-luma(hist(uv+o-t1-t2,1.)));
    cost+=length(vec2(float(i),float(j)))*.004;
    if(cost<best){best=cost;mv=o;}
  }
  float diff=abs(luma(c)-luma(hist(uv,1.)));
  float moving=smoothstep(mix(.12,.01,uP0),mix(.3,.06,uP0),diff)*smoothstep(.2,1.5,length(mv/px)/stp);
  vec3 acc=vec3(0.);float ws=0.;
  for(int k=0;k<10;k++){
    float t=float(k)/9.;
    float w=1.-t*.7;
    acc+=src(uv+mv*t*mix(1.,8.,uP1)).rgb*w;ws+=w;
  }
  vec3 streak=acc/ws;
  vec3 col=mix(c,streak,moving);
  col+=max(streak-.45,0.)*moving*uP2*2.;
  vec3 tr=vec3(0.);
  for(int k=1;k<=4;k++){float fk=float(k);tr=max(tr,hist(uv+mv*fk*.5,fk*3.)*(1.-fk*.2));}
  col=max(col,tr*uP3*moving*1.2);
  col=mix(col,adaptiveSharpen(c,N,S,E,W,mn,mx,uP4),(1.-moving));
  return col;
}
```

### 10.7 Neon Amplify (`eng-neon`)

```glsl
vec3 fx(vec2 uv){
  vec3 c=src(uv).rgb;vec3 lin=toLin(c);
  float th=mix(.15,.8,uP2);
  vec3 g=vec3(0.);float tot=0.;
  for(int i=0;i<5;i++){
    float fi=float(i);float lod=1.5+fi*mix(.6,1.25,uP1);
    vec3 b=toLin(textureLod(uSrc,uv,lod).rgb);
    float w=1./(1.+fi*.6);
    g+=max(b-th*th,0.)*w;tot+=w;
  }
  g/=tot;
  float o=.006*uP3;
  vec3 halo=vec3(toLin(textureLod(uSrc,uv+vec2(o,0.),5.).rgb).r,toLin(textureLod(uSrc,uv,5.).rgb).g,toLin(textureLod(uSrc,uv-vec2(o,0.),5.).rgb).b);
  float Y=luma(lin);
  lin*=mix(1.,smoothstep(0.,.12,Y),uP4);
  lin=chromaSafe(lin,1.+uP5*1.3,1.);
  lin+=chromaSafe(g,1.4,1.)*uP0*3.*(1.+kick()*.35)+max(halo-th*th,0.)*uP3*.8;
  return toGam(filmic(lin*1.05));
}
```

### 10.8 ENH_LIB (shared by all nine Enhance looks; each look prepends `#define LOOK n`)

```glsl
vec3 rgb2hsv(vec3 c){vec4 K=vec4(0.,-1./3.,2./3.,-1.);vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g));
  vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r));float d=q.x-min(q.w,q.y);float e=1.0e-10;
  return vec3(abs(q.z+(q.w-q.y)/(6.*d+e)),d/(q.x+e),q.x);}
vec3 satv(vec3 c,float s){return mix(vec3(luma(c)),c,s);}
vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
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
vec3 enhance(vec2 uv){
  vec2 px=1./uRes;
  vec3 c0=src(uv).rgb;
  vec3 n=src(uv+vec2(0.,px.y)).rgb,s=src(uv-vec2(0.,px.y)).rgb,e=src(uv+vec2(px.x,0.)).rgb,w=src(uv-vec2(px.x,0.)).rgb;
  vec3 mn=min(c0,min(min(n,s),min(e,w))),mx=max(c0,max(max(n,s),max(e,w)));
  vec3 amp=sqrt(clamp(min(mn,1.-mx)/max(mx,vec3(1e-4)),0.,1.));
  vec3 wgt=-amp*mix(0.,.22,uP3);
  vec3 c=max((c0+(n+s+e+w)*wgt)/(1.+4.*wgt),0.);
  float L=luma(c);
  float Lb=luma(textureLod(uSrc,uv,3.5).rgb)*.6+luma(textureLod(uSrc,uv,5.5).rgb)*.4;
  float det=(L-Lb)*mix(0.,2.4,uP2);
  c*=clamp(1.+det/max(L,.08),.4,2.5);
  c*=exp2((uP0-.5)*2.);
  float wt=(uP5-.5)*2.,ti=(uP6-.5)*2.;
  c*=vec3(1.+wt*.13,1.+ti*.08,1.-wt*.13);
  L=luma(c);
  c+=uP8*.3*(1.-smoothstep(0.,.42,L))*(c+.035);
  c=lookGrade(c);
  vec3 g=pow(max(c,0.),vec3(1./2.2));
  g=.5+(g-.5)*mix(.7,1.55,uP1);
  c=pow(max(g,0.),vec3(2.2));
  c=mix(min(c,1.),aces(c*1.15),uP7);
  vec3 hsv=rgb2hsv(clamp(c,0.,1.));
  float skin=smoothstep(.13,.04,abs(hsv.x-.06))*smoothstep(.1,.3,hsv.y);
  c=satv(c,1.+uP4*1.3*(1.-hsv.y)*(1.-skin*.65));
  vec3 b1=textureLod(uSrc,uv,3.).rgb,b2=textureLod(uSrc,uv,5.).rgb;
  c+=max(b1*.5+b2*.5-.55,0.)*uP9*1.4*(1.+kick()*.3);
  float gr=h21(uv*uRes+fract(uTime*24.)*97.)-.5;
  c+=gr*(uP10*.09+1./255.);
  return c;
}
vec3 fx(vec2 uv){return enhance(uv);}
```
