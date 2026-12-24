**TEST BUILD: crash isolation.** 24 plugins closed Arena while it opened on the show PC. They now have their own download.

- **IMMINENCE-Isolation-24.zip**: only those 24, rebuilt with the fix, plus ISOLATION-TEST.txt with the test steps.
  Each of the 24 is also on this page as its own file.
- **IMMINENCE-Working-47.zip**: the 47 that worked, with the guides.
- **IMMINENCE-Windows.zip**: all 71 together, as before.
- **The fix (in every plugin):** a plugin no longer draws all of its looks at full composition size when Arena starts
  it. Each look is prepared the first time you pick it (a short pause that first time only).
- **Better log:** IMMINENCE-log.txt now names each look as it is prepared, and the graphics driver's message if it
  refuses one. Arena's own log only gets a short line.

---

**IMMINENCE VJ Pack: the install guide now shows every look.** Same 71 plugins as v1.0.30.

- **A preview picture of every look** (415 in all) in IMMINENCE-Install-Guide.html, under each plugin. Keep the
  `guide-img` folder next to the guide so the pictures show.
- **New section: for an artist's live camera feed.** Which looks are made for the camera shot itself (IM IMAG Looks, 12;
  IM Fan Moments, 8) and which go on top of it (IM Titles, IM Event Frames, IM Drop FX, 12 each), each checked one by
  one, plus the original border, overlay and live tools.

---

**IMMINENCE VJ Pack: all 71 plugins in one release, with IM PC Stats and a new install guide.**
Start with **IMMINENCE-Install-Guide.html** in the zip: open it in your web browser.

- **New: IM PC Stats** (Sources). Live readings of the show PC on screen: processor, memory (and Arena's own), graphics
  card load, video memory and temperature, Arena's frame rate and the time. As a footer bar, a header bar, a card in any
  corner or full screen. Numbers turn yellow, then red, when a reading runs high. Readings are taken twice a second on
  a separate thread, so they never hold up Arena. Graphics card readings come from NVIDIA's own library on NVIDIA cards
  (with temperature) and from Windows on other cards (no temperature). A plugin can only draw into the video, so it
  appears in your output and preview, not in Arena's own status bar.
- **Everything in one zip:** the 43 original plugins, the 27 Events pack plugins (284 looks for 20 kinds of events) and
  IM PC Stats. All 71 passed the start-up test (loaded, read and unloaded twice without graphics, no crash), and every
  look was drawn and checked on the build computer. Real speed on your graphics card shows in each plugin's Quality control.
- **New install guide** (IMMINENCE-Install-Guide.html): download, unblock, replace the files in
  `Documents\Resolume Arena\Extra Effects`, what to see in Arena, PC Stats set-up, the log, test groups, and a
  searchable list of every plugin.
- Includes the start-up crash guard and the GPU readout.

---

**TEST BUILD: the IMMINENCE Events pack, 27 new plugins with 284 looks.** Try it on your show PC before using it at a show.
Step-by-step test: **EVENTS-TEST.txt** in the zip ([on GitHub](https://github.com/IG10000/resolume-addons/blob/claude/events-pack/docs/EVENTS-TEST.md)).

- **284 new looks for 20 kinds of events:** concerts, festivals, EDM, weddings, conferences, product launches, awards,
  fashion, sports, esports, TV, church, national events, expos, brand activations, theatre, parties, countdowns,
  immersive art and carnivals. Each plugin has a **Style** list; pick a look there.
- **New effects:** IM IMAG Looks, IM Atmos, IM Titles, IM Fan Moments, IM Event Frames, IM Event Reveal, IM Drop FX,
  IM Sports, IM Runway, IM Kaleido, IM Trails, IM LED Safe, IM Esports
- **New sources:** IM Beams, IM Particles, IM Elements, IM Generative, IM Countdown, IM Corporate, IM Celebrate,
  IM Anamorphic, IM Luxury, IM Worship, IM Patterns, IM Carnival
- **New transitions:** IM Event Wipes, IM Event Cuts
- Every look in **IMMINENCE-Events-Guide.html** (searchable by event and weight) and **EVENTS-PACK.txt**.
- Anything that flashes has **Safe flash** on by default: never more than 3 flashes a second.
- Every new plugin passed the same start-up test as the 43 old ones: loaded, read and unloaded twice with no graphics,
  no crash. Real speed and Arena start-up can only be confirmed on your PC.
- Includes the start-up crash guard and GPU readout below.

---

**TEST BUILD: start-up crash guard and GPU readout.** Try this on your show PC before using it at a show.
Same 43 plugins and the same looks as v1.0.15 (every test picture matches exactly). What changed:

- **An error inside an IMMINENCE plugin should no longer close Arena.** Each plugin now catches its own errors. A plugin that
  hits one stops drawing (its layer shows nothing) instead of taking Arena down, and writes what happened to
  `%APPDATA%\IMMINENCE\IMMINENCE-log.txt`. If Arena still closes, the last lines of that file and Windows Event Viewer
  show where. Steps: *If Arena closes when it starts* in HOW-TO-INSTALL.txt.
- **Reading Arena's slice files is safer.** Odd characters in preset names or slice names no longer cause an error, and
  a big Presets folder is read once for all plugins instead of by every plugin separately.
- **GPU time in the Quality control:** `High - in 1920x1080, out 6420x1682, 247 MB, GPU 2.3 ms`. IM Pixel Map's Quality
  control now shows this too (Pixel Map always runs at full size, so its choice changes nothing).
- **Sources do a little less work** each frame. A ranking of every look by cost is in GPU-COST.txt in the zip and
  [docs/GPU-COST.md](https://github.com/IG10000/resolume-addons/blob/claude/crash-guard-gpu-cost/docs/GPU-COST.md).

---

**IMMINENCE VJ Pack for Resolume Arena 7 (Windows, 64-bit)**

Download **IMMINENCE-Windows.zip** below, unzip it, and copy the `.dll` files into
`Documents\Resolume Arena\Extra Effects`. Then restart Arena. Full steps are in the
[README](https://github.com/IG10000/resolume-addons#readme).

70 plugins: the 27 Events pack plugins above, and these 43:

- **Effects:** IM Color Engine, IM Enhance, CCP Pop FX, IM Slice Trace, IM Halo, IM Borders, IM Aura, IM Live Looks, IM Live FX,
  IM Caustics, IM Ink, IM Reveal, IM Type, IM Stylize, IM Echo, IM Melt, IM Time
- **Sources:** IM Pixel Map, CCP Pop Source, IM Type Source, IM Slice Src, IM Halo Src, IM Borders Src, IM Caustics Src
  (border and overlay looks as their own see-through clips)
- **Transitions:** IM Liquid Wipe, IM Flash Burn, IM Whip Zoom, IM Slice Slide, IM Smoke Reveal, IM Pixel Stream,
  IM Halo Iris, IM Cube Turn, IM Glow Dissolve, IM Spectrum, IM Carousel, CCP Fizz Burst,
  CCP Bubble Pop, CCP Cola Pour, CCP Frost Wipe, CCP Fizz Away, CCP Twist Off, CCP Pop Shock
- **Blend mode:** IM Round Cut

**New: IM Pixel Map** (a source with 4 looks). Save your Advanced Output preset, drop IM Pixel Map on your top layer,
and every slice shows a test picture on the real LED screens:

- **Pixel Map:** each slice in its own colour, the LED panels in a checkerboard with a number on every panel (row letter
  and column, like **B12**), the slice name, its **real LED size** (the size that goes out to the screen, not the size it
  takes from the composition), where it comes from and goes to, its number in the top left corner, a circle, corner-to-corner
  lines and a slanted line that sweeps corner to corner across every slice. Round circle and straight, unbroken lines on the LEDs = right mapping.
- **Chaser:** the slices, or the panels inside every slice, light up one after another (on the beat or every few seconds;
  row by row, column by column or snake order) to check which slice is which and how the panels are wired.
- **Grid Lines:** clean lines on black in a colour and width you pick, for lining up seams.
- **Solid Colour:** red, green, blue, white, grey, black, cyan, magenta, yellow or a cycle, for dead and stuck pixels.
- **Panel size (pixels):** type it, like `128 x 128` (the start value) or `128 x 256`. Panels can be counted from each
  slice's corner or from the output's 0,0. Text always reads the right way up on the LEDs, even when a slice is turned.
  Works with turned slices and free-shape slices; up to 64 slices. Guide: [docs/PIXEL-MAP.md](https://github.com/IG10000/resolume-addons/blob/main/docs/PIXEL-MAP.md).

**New: easy guides in the zip.** Open **IMMINENCE-Guide.html** in your web browser: every tool in simple words, where
to find it in Arena, and a search box. **EASY-GUIDE.txt** is the same guide as plain text.

**New: the Pop Cola launch pack** (9 plugins, 18 looks), built from the drink itself (fizz, ice-cold condensation, the
pour, the pop) in your brand colours, with no logos or lettering. All their names start with **CCP**, so type CCP in Arena's search box to find them:

- **CCP Pop Source:** Fizz Rise (walk-in), Pressure Build (countdown, push Build to 100%), Pop Burst (the reveal, by
  hand or every 1 to 8 bars), Fizz Tunnel (drops), Pride Lights (green-white-green stadium beams).
- **CCP Pop FX** on any clip: Fizz Over, Ice Cold, Can Shine, Pop Punch, Brand Tone, Pour Fill.
- **7 transitions,** each one a drink moment, all in your brand colours:
  - **CCP Fizz Burst:** a rising front of foam carries the new clip up the screen.
  - **CCP Bubble Pop:** giant bubbles show the new clip inside them, then pop one after another.
  - **CCP Cola Pour:** a stream pours in and the level rises with a foam head; the new clip clears through the cola.
  - **CCP Frost Wipe:** the old clip mists over like an ice-cold glass, then one wipe clears it to the new clip.
  - **CCP Fizz Away:** the old clip breaks into bubbles that rise away, uncovering the new clip.
  - **CCP Twist Off:** the old clip twists into the centre like a bottle cap, the new one untwists out.
  - **CCP Pop Shock:** a shockwave ring bends the picture and brings in the new clip (set the centre).
- **Brand colours:** two Arena colour pickers (Main, Accent) on every Pop plugin, plus palettes (green-white-green,
  orange, apple, berries, gold and red). Run of show and how to fire the reveal:
  [docs/POP-COLA.md](https://github.com/IG10000/resolume-addons/blob/main/docs/POP-COLA.md).

**Fixed: motion jumps in long shows.** The plugins' clocks used to restart every hour, and their beat count every
4096 beats (about every 33 minutes at 124 BPM). At each restart, effects that move with time or the beat could jump
for one frame. Both clocks now run on for the whole show. They only restart at a moment nobody can see (a style
change, or the effect coming back after being off), which keeps them precise. The bubble looks were also made steady for very long shows (no shimmer even 12 hours
in). A new long-show soak test checks this
for every style (see [docs/REHEARSAL.md](https://github.com/IG10000/resolume-addons/blob/main/docs/REHEARSAL.md)).

Earlier in 1.0.9:

**New: IM Round Cut** (blend mode). Put it on your border layer and everything on the layers below is cut to the same
rounded shape as the border: your real slices or the frame, outside black or see-through, the border on top. Pick your
border in **Match border** and copy its Inset and Roundness. Step by step:
[docs/ROUND-CUT.md](https://github.com/IG10000/resolume-addons/blob/main/docs/ROUND-CUT.md).
Rounded slice corners (borders and the cut) are now built from up to 14 segments instead of 6: smooth at any size.

**Release candidate for rehearsal** (memory, switching, size readout, alpha, regression tests; no look changes on
opaque layers). What to measure in Arena: [docs/REHEARSAL.md](https://github.com/IG10000/resolume-addons/blob/main/docs/REHEARSAL.md).

- **Memory at 6420 × 1682, per instance:** IM Enhance 687 → 247 MiB, IM Color Engine 393 → 300 MiB.
- **Adding the effect:** identical shaders compiled once (Enhance 108 → 12, Color Engine 43 → 26).
- **Switching styles** costs about one normal frame (measured through every style at 6420 × 1682).
- **Quality control** shows what Arena hands in and the memory used: `High - in 1920x1080, out 6420x1682, 247 MB`.
- **Alpha:** Arena sends premultiplied colour; Color Engine and Enhance now handle it, so soft logo edges stay clean
  (edge error 94/255 → 1.3/255).
- **Every plugin:** an effect only starts fresh after more than 1 s without frames (a short stall no longer wipes
  Echo or Melt trails); output is always valid premultiplied colour.
- **Tests:** 51 of 51 acceptance tests pass, including a hard cut to black in every mode and look.

Earlier in 1.0.7:

New in this version (Color Engine and Enhance v2, from two code reviews, 24 items):

- **Live-show behaviour:** Preserve black (a blackout stays exactly black), Metering (Ignore black / Slices / Whole
  picture), Hold Auto, smooth adaptation that holds through flashes and blackouts.
- **Colour:** saturation that never flattens vivid colours (three reds stay three reds), Hue purify without seams,
  one hue-preserving gamut step at the end, exact screen-limit maths.
- **Detail:** one overshoot limiter after all sharpening (no halos on white text), always full resolution, still
  dither (Grain 0 = a perfectly still picture).
- **Glow:** a smooth six-level bloom added before the highlight curve, sized to the picture on any canvas.
- **HDR Fusion:** edge-preserving base (no halos), shadows lifted, faces kept.
- **Motion Boost:** a new two-level motion search, the same look at 30 or 60 fps, trails reset on a cut.
- **Every plugin:** safe `smoothstep` everywhere, no compile stall when switching styles, effects with trails never
  reuse pictures from before a pause, colour plugins keep the layer's own transparency.
- The Quality control shows the picture size the plugin receives.

Previous version:

- **Your real slices:** the border plugins read your saved Advanced Output preset and draw around every slice
  (diamonds, L shapes, strips), with one on/off switch per slice, named like in Arena.
  See [docs/SLICES.md](https://github.com/IG10000/resolume-addons/blob/main/docs/SLICES.md).
- **Colour picker and Thickness** on every border plugin, effect and source. Type Source and Caustics Src can stay
  inside the slices you pick.
- **Roundness** on every border style, and it rounds your real slice shapes too.
- **IM Color Engine** (Auto Master, Ultra Detail, Chroma Max, HDR Fusion, Motion Boost, Neon Amplify) and
  **IM Enhance** (9 cinematic looks).
- **IM Carousel** transition.

Without the unlock code every plugin works with an IMMINENCE watermark.
