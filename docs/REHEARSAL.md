# Rehearsal guide: IM Color Engine and IM Enhance (release candidate)

This release candidate fixes memory, style switching, the size readout and alpha. Nothing changes how a look renders on
an opaque layer. Below are **what was measured here**, then **what to measure in Arena** on the show machine.

---

## Measured here (Linux test host, software renderer)

The test host loads the plugins the way Arena does, but renders on the CPU. **Memory figures are exact** (the plugin
adds up every texture it holds). **Times are only meaningful as ratios**: they show whether a switch costs more than a
normal frame, not how fast a GPU is.

### Graphics memory per instance, at 6420 × 1682, Quality High

| Plugin | v1.0.7 | This version | Change |
|---|---|---|---|
| IM Enhance | 687 MiB | **247 MiB** | −64% |
| IM Color Engine | 393 MiB | **300 MiB** | −24% |

How: the nine Enhance looks now share one set of glow textures (only one look renders at a time), and passes that are
the same in different modes share their textures too. Color Engine keeps 16 history frames instead of 48 (Motion Boost
reaches back 12). The rest is the 16-bit input with its mip chain (110 MiB) and the output (82 MiB), which each
instance needs. **Each extra instance adds the same amount.**

### Shaders compiled when the effect is added to a layer

| Plugin | v1.0.7 | This version |
|---|---|---|
| IM Enhance | 108 | **12** |
| IM Color Engine | 43 | **26** |

Identical shaders are now compiled once. Adding an effect still takes a moment, so **add Color Engine / Enhance
before the show, not on cue**.

### Switching styles at 6420 × 1682

| Plugin | Switch frame ÷ the normal frame after it (worst of all switches) |
|---|---|
| IM Enhance (through all 9 looks) | **1.05** |
| IM Color Engine (through all 6 modes) | **1.25** (the switch into HDR Fusion, whose helper passes start fresh) |

A ratio near 1 means no stall. In v1.0.7 a switch could take 30× a normal frame.

### Acceptance tests: 63 of 63 pass (now with IM Pixel Map: whole picture, slice layout, panel size)

[`tools/host/acceptance.py`](../tools/host/acceptance.py), including the new ones:

- **Hard cut to black from moving content**, every mode and look, 2 frames and 2 seconds after the cut: 0/255.
- **Blackout (slow fade)** now also for Motion Boost and Neon Amplify: 0/255.
- **Soft logo edge** composited over black, grey and red, with **premultiplied** input (what Arena sends, according to
  Resolume's own FFGL sample): edge error 1.3/255 or less. *Before this fix it was 94/255.*
- **Size readout**: input 320×180 into a 640×360 output shows "in 320x180, out 640x360".
- **A 1.5 s pause resets** trails and the meter; **a 0.6 s stall does not** (a heavy clip loading no longer wipes
  Echo or Melt trails).
- Memory limits and switching at 6420 × 1682 (above).

### Long-show soak test: passed (42 plugins, 126 looks)

[`tools/host/soak.py`](../tools/host/soak.py) plays every look as if the show had been running for hours:

- **At the old restart moments** (1 hour, and 4096 beats): with the old clocks the picture jumped by up to
  **17.6×** a normal frame's change. Now the worst is **1.23×** (time) and **1.53×** (beat): no visible jump.
- **8 and 12 hours in:** motion and contrast stay like 10 seconds in. Worst jitter **1.96×** (the moving words, which
  vary that much on their own). The Pop bubbles used to shimmer **2.5×** at 12 hours; after the fix they are steady.
- **Memory:** 1200 frames with style switches and pauses: no growth in 41 of 42 plugins, +1 MB once in the last
  (a one-time allocation, flat after that).

---

## What to measure in Arena

Use your RTX 4060 show machine, your real composition (6420 × 1682) and your normal layers playing.

**1. Memory.** Open Windows Task Manager → Performance → GPU → *Dedicated GPU memory*. Note it, add **IM Enhance** to a
layer, note it again, add a second IM Enhance, note it again. Each instance should add roughly **250 MB** at full
size. The **Quality** control of each instance also shows its own figure, for example
`High - in 1920x1080, out 6420x1682, 247 MB`.

**2. The size Arena hands in.** Put **IM Color Engine** on a clip that plays a known **1280×720** file. Read the
**Quality** control: `in 1280x720` means a clip effect receives the clip's own size; `in 6420x1682` means Arena scales
the clip up first. Send me what it says.

**3. Switching on cue.** With the show running, switch Color Engine through its modes and Enhance through its looks.
Watch for a hitch. If you can, use Arena's frame-rate display (or a GPU overlay) and note the **worst frame time** at
the moment of a switch.

**4. Soft logo.** A soft white logo with transparency on a layer above **black**, then **mid grey**, then **saturated
red**. Turn IM Enhance on and off. The edge must look the same, with no dark or bright ring.

**5. Gold logo and blackout.** The **Gold logo** test clip from the test page (or your own gold logo), with Enhance
Glow up: the gold stays smooth, the lettering stays readable, and on a blackout cue the wall goes fully black.

**6. A warm-lit face.** Auto Master on a camera feed: the face keeps its exposure through a white flash or strobe.

Send back: the memory numbers (1), the readout (2), the worst switch frame time (3), and anything that looked wrong
in 4–6.
