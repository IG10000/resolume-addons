# The IMMINENCE Colour & Detail Engine

**In Arena:** the effect **IM Color Engine** (pick the mode with **Style**). The same looks are in the browser test page
under **Engine**. The simpler looks are in **IM Enhance**.

This page explains how the Engine works: first in plain words, then the main algorithms. The complete technical
reference for programmers (every formula, the render pipeline, costs and known limitations) is
[ENGINE-TECHNICAL.md](ENGINE-TECHNICAL.md).

---

## In plain words

Most colour effects do the same thing to every picture. The Engine **looks at the picture first**, every frame, and
then decides what to do:

1. **It measures.** How bright is the whole frame? Is there a colour cast (too orange, too blue)? Where are the edges?
   Where is it flat? What moved since the last frame?
2. **It fixes what is wrong.** Too dark → lift it. Colour cast → neutralise it. Jagged edges → smooth them. Soft →
   rebuild the detail.
3. **It pushes what is right.** Colours go as far as your screen can physically show and stop exactly there. Glowing
   parts glow more. Motion gets streaks and trails.

It does this in **stages**, like an assembly line. Each mode of the Engine uses the stages it needs.

### The six modes

| Mode | Use it for | What it does |
|---|---|---|
| **Auto Master** | Anything. Put it on the composition and forget it. | Measures brightness and colour cast every frame and corrects them, rebuilds detail, adapts contrast to the picture, pushes colour safely, protects highlights |
| **Ultra Detail** | Low-resolution, upscaled or soft clips | Removes jagged edges, rebuilds fine, medium and large detail separately, sharpens without halos, ignores noise, removes colour banding |
| **Chroma Max** | Making colours explode without looking fake | Works in a colour space matched to the human eye, pulls each colour toward its purest version and right up to the edge of the screen, protects skin |
| **HDR Fusion** | Flat or badly lit footage, cameras | Separates large-scale light from fine detail, squeezes the light range, then puts the detail back stronger |
| **Motion Boost** | Motion graphics, dancers, fast camera moves | Finds what moved by comparing with the last frame, then adds streaks and glowing trails to moving parts and sharpens still parts |
| **Neon Amplify** | LED content, neon, light shows | Finds what glows, saturates it and wraps it in a five-level bloom with a coloured edge, while blacks get deeper |

### Where to put it in Arena

- **On the composition:** everything that plays gets it, including the test card, cameras and every layer. This is
  the normal place.
- **On one layer or clip:** only that one gets it. For example, Ultra Detail only on an old low-resolution clip.
- **Mix** blends between the untouched picture and the Engine. **Quality: Low/Medium** makes it lighter on the
  graphics card.

### What it can and cannot do

- It **can** make the picture *look* higher resolution: it rebuilds edges and detail that soft or upscaled clips have
  lost, and removes jaggies and banding.
- It **cannot** invent detail that was never filmed, and it **cannot** change Arena's resolution or your graphics card
  settings. A plugin only gets the picture, not the settings. It works on the picture itself.

---

## How it works (the technical part)

All stages run on the graphics card in one pass per frame, at the layer's resolution. The input is copied into a
**mipmap pyramid** (the picture at 1/2, 1/4, 1/8… size). Reading the pyramid at a chosen level gives an average over
that area in a single texture read. Most of the Engine's measurements come from it.

### 1. Measurement (analysis)

| Measure | How | Cost |
|---|---|---|
| Frame mean colour and brightness | Read the top level of the mip pyramid (one pixel = average of the whole frame) | 1 read |
| Colour cast | Chroma of the frame mean: (max − min) / max of its RGB | free |
| Local contrast | Difference between pyramid levels 2 and 6 at this pixel | 2 reads |
| Flat vs textured | Difference between levels 1 and 2.5: small means flat | 2 reads |
| Local min / max | 3 × 3 neighbourhood (centre + 4 neighbours) | 5 reads |
| Edge direction | Luma of the 4 diagonal neighbours, FXAA-style gradient | 4 reads |
| Motion vector | Block matching against the previous frame (see stage 6) | 196 reads |

### 2. Colour space

- The input is decoded from display gamma to **linear light** (power 2.2), because light adds up correctly only in
  linear.
- Colour work happens in **OKLab** (Björn Ottosson, 2020). It's a perceptual space: equal numeric steps look equal to
  the eye, and changing chroma doesn't shift hue or brightness the way plain RGB saturation does.
- **Lightness (L)** and **chroma (C) with hue (h)** are handled separately (OKLCH).

### 3. Gamut-safe chroma (the "as far as the screen can show" part)

For each pixel's lightness L and hue h, the Engine finds the **largest chroma the screen can display** with a
**bisection search**:

```
lo = 0, hi = 0.37
repeat 8 times:
    mid = (lo + hi) / 2
    if OKLab(L, mid, h) converts to RGB inside [0, 1]:  lo = mid   else:  hi = mid
Cmax = lo                      # within 0.37 / 2^8 ≈ 0.0015 of the true boundary
```

The boosted chroma `C × k` is then passed through a **soft knee**, `Cmax · tanh(C·k / Cmax)`, clamped to avoid overflow.
Colours rise steeply while there's room and approach the screen's limit smoothly, without hard clipping. This is why
Chroma Max can push very hard without colours going flat or banding at the top.

**Hue purification** (Chroma Max): the hues of the six pure screen colours (red, yellow, green, cyan, blue, magenta)
are computed in OKLab. Each pixel's hue is pulled toward the nearest one by the shortest angular distance. **Skin
protection** detects the skin hue band (around 52° in OKLab) and reduces both the boost and the hue pull there.

### 4. Detail reconstruction (the "resolution" part)

**4a. Edge-directed anti-aliasing (FXAA-style).** The luma gradient of the 4 diagonals gives the edge direction. Two
samples along the edge (at ±1/6) and two further out (at ±1/2) are averaged. If the wider average leaves the local
luma range, the narrower one is used. This removes jaggies from upscaled or aliased content.

**4b. Multi-scale detail.** The picture is split into frequency bands from the pyramid:

```
fine   = colour − level1
medium = level1 − level2.5
large  = level2.5 − level4.5
result = colour + fine·Gf·(1 − flatness·NoiseGuard) + medium·Gm + large·Gl
```

Each band has its own gain, so fine texture, edges and broad shapes can be rebuilt separately.

**4c. Halo control.** Strong sharpening normally creates bright or dark halos at edges. The result is **clamped to the
local 3 × 3 min/max**, expanded by a margin that shrinks as Halo control rises. The lower bound never goes below 88%
of the local minimum, so dark outlines can't form.

**4d. Contrast-adaptive sharpening (CAS-style).** The weight is `−sqrt(min(min, 1−max)/max) × amount`. It sharpens more
where local contrast is low and less where it's already high, which avoids over-sharpened edges.

**4e. Debanding.** Where the picture is a soft gradient (low difference between pyramid levels), it blends slightly
toward the level-1.5 average and adds **triangular-distributed dither** of ±1.5/255. This breaks up 8-bit steps
without visible grain.

### 5. Tone

- **Auto exposure:** `gain = clamp(0.2 / frameMeanLuma, 0.4, 3.5)`, blended by the Auto exposure control.
- **Auto white balance (grey world):** channel gains `meanLuma / meanRGB`, limited to 0.7–1.45. They're applied only as
  much as the frame looks neutral. A deliberately red concert scene isn't "corrected" to grey.
- **Adaptive contrast:** the pivot is the frame's own mean brightness, not mid-grey, so dark scenes get lifted, not
  crushed. Strength rises where local contrast is low.
- **HDR Fusion (local tone mapping):** in log2 luminance, `base` is the average of pyramid levels L and L+2, and
  `detail = log − base`. Where the pixel differs from the base by more than ~1 stop, the base follows the pixel. This
  edge-aware step prevents halos at hard edges. The base is compressed toward the frame mean and shadows and highlights
  are reshaped. The detail is multiplied back in, and the result is limited to 8× the original level.
- **Highlight protection:** blend toward the ACES filmic curve (Narkowicz fit).

### 6. Motion analysis (Motion Boost)

- A **48-frame history buffer** keeps the recent past.
- **Block matching:** four luma probes around the pixel (in a small cross pattern, at pyramid level 1) are compared
  with the previous frame at **7 × 7 = 49 candidate offsets**. The cost is the sum of absolute differences plus a small
  penalty for long vectors, so it prefers small, plausible motion. The lowest cost wins. That offset is the motion
  vector.
- **Motion confidence:** frame difference at the pixel × vector length. Still areas score 0.
- **Exaggeration:**
  - **directional streak:** 10 weighted samples along the vector;
  - **streak glow:** the bright part of the streak, boosted;
  - **trails:** the maximum of 4 older history frames offset along the vector;
  - **still areas:** sharpened instead.

### 7. Glow (Neon Amplify, Auto Master)

A **five-level bloom pyramid**: pyramid levels 1.5 to about 6.5 are thresholded, weighted 1/(1 + 0.6·level) and summed.
The glow is chroma-boosted with the same gamut-safe step, so it stays saturated, not white. A **chromatic halo** offsets
red and blue at the widest level. Blacks are crushed with a smooth curve so the glow has something to stand out
against.

### Cost

Every mode is a single fragment-shader pass:

| Mode | Approximate texture reads per pixel |
|---|---|
| Ultra Detail | ~20 |
| Auto Master | ~25 |
| HDR Fusion | ~6 |
| Chroma Max | ~2 (plus 8 colour conversions for the gamut search) |
| Motion Boost | ~210 (it does real motion search; use Quality: Medium on 4K) |
| Neon Amplify | ~10 |

On any graphics card from the last several years, all modes run in real time at 1080p. Use the Quality setting on very
large LED canvases.
