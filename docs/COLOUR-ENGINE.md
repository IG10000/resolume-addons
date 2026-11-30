# The IMMINENCE Colour & Detail Engine

**In Arena:** the effect **IM Color Engine** (pick the mode with **Style**). The same looks are in the browser test page
under **Engine**. The simpler looks are in **IM Enhance**.

This page explains the Engine in plain words. The complete technical reference for programmers (every formula, the
render passes, the tests and what is still open) is [ENGINE-TECHNICAL.md](ENGINE-TECHNICAL.md).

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
| **Neon Amplify** | LED content, neon, light shows | Finds what glows, saturates it and wraps it in a smooth six-level bloom with a coloured edge, while blacks get deeper |

### Where to put it in Arena

- **On the composition:** everything that plays gets it, including the test card, cameras and every layer. This is
  the normal place.
- **On one layer or clip:** only that one gets it. For example, Ultra Detail only on an old low-resolution clip.
- **Mix** blends between the untouched picture and the Engine. **Quality: Low/Medium** makes it lighter on the
  graphics card. Sharpness is never lowered: only the helper steps (glow, metering, motion) get smaller.

### What it can and cannot do

- It **can** make the picture *look* higher resolution: it rebuilds edges and detail that soft or upscaled clips have
  lost, and removes jaggies and banding.
- It **cannot** invent detail that was never filmed, and it **cannot** change Arena's resolution or your graphics card
  settings. A plugin only gets the picture, not the settings. It works on the picture itself.

---

## Built for live shows

These controls exist because every job, canvas and cue is different.

| Control | What it does | When to use it |
|---|---|---|
| **Metering** (Auto Master, HDR Fusion) | What the Engine looks at to decide the exposure. **Ignore black** (normal): the black space between your LED surfaces does not count. **Slices**: only inside the slices you switch on in the **Slices** group (from your Advanced Output preset). **Whole picture**: everything. | A camera feed placed in a thin strip of a big canvas keeps the same exposure as full-screen. |
| **Adaptation speed** | How fast the exposure follows the picture. Brighter scenes are followed faster than darker ones, like the eye. | Slower for calm shows, faster for fast cuts. |
| **Hold Auto** | Freezes the automatic exposure and white balance where they are. | During a programmed red wash, a fade to black or a strobe cue. |
| **Preserve black** (on by default) | True black stays exactly black, whatever lifts, tints or grain are on. Glows still work, because they come from real light. | Always. A blackout cue makes the wall disappear. |
| **Glow fills transparent areas** (off by default) | Lets glows spread onto see-through parts of a layer. Off: the layer's own transparency is kept exactly, so a soft logo edge stays soft. | On only when you want a glow around a cut-out on a transparent layer. |

**Flashes and blackouts.** A sudden jump of more than one stop (a white flash, a strobe, a blackout) is held for
0.4 seconds before the exposure moves. A real scene change is then followed quickly. A flash does not make the faces
dim afterwards.

**After a pause.** When Arena stops calling the effect (bypassed, clip stopped) or you change mode, the Engine starts
fresh: no trails, glows or exposure from the previous cue.

**Any canvas size.** Glow, clarity and local contrast sizes are a share of the picture height, or of your typical slice
height when a slice layout is loaded, so a 6420 × 1682 canvas looks the same as a 1920 × 1080 one.

### Check it yourself in the test page

The browser test page has **Test clips** made for this: **Hues** (hue wheel, gold gradient, near-black ramp), **Gold
logo** (bevels and glow, fades to black every 12 s), **Reds & skin** (three reds that must stay three reds, five skin
tones), **Flash & cut** (white flash every 4 s, hard cut to a concert) and **Strip** (the same presenter full-frame,
then in a thin strip on black). The previous versions are under **Before**, so you can compare.
