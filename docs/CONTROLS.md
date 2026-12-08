# Every IMMINENCE plugin, style and control

Generated from the plugin tables. Every plugin also has **Beat punch** (how hard beat-synced moves hit; not on transitions), **Mix** (effects only: 0% = untouched clip, 100% = full effect), **Background** (sources only: See-through or Black), **Quality** (High / Medium / Low; lower is lighter on the graphics card) and **Unlock code**. Transitions also have **Opacity**, which Arena moves for you during a transition.

The border plugins (IM Slice Trace, IM Halo, IM Borders and their sources) also have **Slice layout**, **Layout file**, one on/off switch per slice, a **Hue / Saturation / Brightness** colour picker and **Thickness**. IM Type Source and IM Caustics Src have **Slice layout**, the slice switches and the colour picker. See [SLICES.md](SLICES.md).

The Pop Cola plugins (all names start with **CCP**) also have a **Brand colours** group: **Main colour** and **Accent colour** pickers. See [POP-COLA.md](POP-COLA.md).

IM Pixel Map also has **Panel size (pixels)** (type it, like `128 x 128`), **Slice layout** and **Layout file**. It always draws at full size, so it has no Quality or Beat punch. See [PIXEL-MAP.md](PIXEL-MAP.md).

## IM Slice Trace

Liquid light borders for every LED slice.

- **Liquid**: Rebuilt from your event video: white light flows around each slice like liquid. Streaks stretch, taper, split and drain away unpredictably, thinning to fine tips.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Streak width, Glow
- **Mercury**: Liquid metal running around each slice: rounded silver beads that swell, merge and split, catching a moving highlight.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Streak width, Shine
- **Neon Liquid**: The same liquid flow in colour: streams of neon whose hue drifts along the outline, with a white-hot core and soft bloom.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Hue, Colour spread
- **Surge**: Calm liquid streaks until the beat hits: then a surge pours from the top of each slice and races down both sides before draining away.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Surge strength, Surge speed, Glow
- **Braid**: Two liquid streams, one white and one in an accent colour, weave over and under each other as they flow around every slice.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Braid width, Accent hue
- **Spill**: The liquid outline spills light into each slice: wherever a streak flows, a soft wash bleeds inward and ripples, then fades as the streak moves on.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Spill depth, Tint (0 = white)

## IM Halo

Premium frames for keynotes, award shows and concerts.

- **Glass Frame**: A premium frosted-glass frame: the clip blurs into the glass band, a soft light glides along the inner edge, and the window casts a gentle shadow inward. Built for keynotes, award shows and concerts.  
  _Controls:_ Width, Roundness, Frost, Edge light, Glide speed, Hue, Tint, Beat breathe
- **Aurora**: A fine line of light around the frame with aurora colours flowing along it and soft curtains drifting inward.  
  _Controls:_ Inset, Roundness, Flow speed, Hue, Curtain depth, Beat lift
- **Corners**: Minimal broadcast framing: corner brackets that redraw every 4 bars, a hairline frame, ruler ticks, centre marks and a light that travels the edge.  
  _Controls:_ Inset, Bracket length, Line width, Detail lines, Hue, Colour amount, Beat pulse, Roundness

## IM Borders

Chrome ribbon and theatre bulb borders.

- **Chrome Ribbon**: A liquid-metal frame that flows and ripples on the beat, with thin-film colour and a soft shadow cast onto your content.  
  _Controls:_ Width, Flow, Iridescence, Beat ripple, Inner shadow, Detail, Roundness
- **Bulb Marquee**: A theatre marquee of light bulbs around the frame. The chase pattern changes every bar: run, blink, opposing comets, sparkle.  
  _Controls:_ Inset, Bulb count, Glow, Chase speed, Warm → rainbow, Housing, Roundness

## IM Aura

Energy auras around performers. Works best on a keyed (cut-out) person.

- **Edge Flow**: An energy aura streams off the outline of whoever is on camera, rising and swirling like heat, with colour drifting through it. Kicks flare it up.  
  _Controls:_ Edge sensitivity, Rise, Persistence, Turbulence, Hue, Hue spread, Darken feed
- **Flame**: Flames rise off the performer’s outline and cool from white-hot to deep red as they climb. Set Flame hue for blue or green fire.  
  _Controls:_ Reach, Rise, Turbulence, Height, Flame hue, Darken background, Person in front (on/off), Brightness key
- **Aura Photo**: Inspired by aura-camera portraits: soft clouds of colour bloom around the person like a double exposure, with an instant-film finish.  
  _Controls:_ Reach, Drift, Hue, Darken background, Intensity, Wash over subject, Film finish, Brightness key
- **Electric**: Crackling plasma arcs branch off the performer, flickering between beats and surging outward on every kick.  
  _Controls:_ Reach, Crackle rate, Detail, Hue, Darken background, Beat surge, Person in front (on/off), Brightness key
- **Embers**: Glowing embers drift up through a soft halo around the performer, twinkling as they rise. Kicks brighten them.  
  _Controls:_ Reach, Ember size, Rise speed, Density, Hue, Darken background, Halo glow, Brightness key
- **Rings**: Outline-shaped rings ripple outward from the performer like sonar, with a bright shock ring on every beat.  
  _Controls:_ Reach, Ring count, Speed, Thickness, Hue, Rainbow, Darken background, Brightness key
- **Neon Stroke**: Stacked neon outlines trace the performer at growing distances, each its own colour, breathing outward on the beat.  
  _Controls:_ Reach, Strokes (1 / 2 / 3 / 4), Thickness, Glow, Hue, Rainbow, Beat breathe, Brightness key
- **Ghost Trail**: Coloured ghost silhouettes from the last moments trail behind the performer, so every move leaves a spectral echo.  
  _Controls:_ Ghosts (2 / 3 / 4 / 5 / 6), Spacing, Drift, Rainbow, Hue, Darken background, Ghost opacity, Brightness key
- **Radiance**: Shafts of light burst outward from behind the performer, a heavenly walk-on glow with a shimmer in the rays.  
  _Controls:_ Ray length, Shimmer, Hue, Saturation, Darken background, Centre height, Intensity, Brightness key

## IM Live Looks

Camera looks for live feeds.

- **Cinema**: Turns a live camera into a film: teal-and-orange grade, filmic highlights, red halation glow, grain, gate weave and an optional 2.39 letterbox.  
  _Controls:_ Grade, Letterbox, Halation, Grain, Gate weave, Vignette, Bloom, Exposure
- **Dream Bloom**: A beauty glow for live feeds: soft diffusion, prism fringes, four-point star glints on highlights, a pastel grade and drifting light leaks.  
  _Controls:_ Diffusion, Prism, Star glints, Star length, Pastel grade, Light leak, Glint threshold
- **VHS Camcorder**: The live feed as a 90s camcorder tape: line wobble, a rolling tracking band, chroma bleed, tape noise, dropouts, head-switching at the bottom and a blinking REC dot.  
  _Controls:_ Wobble, Tracking, Chroma bleed, Tape noise, Softness, Colour fade, REC dot (on/off)
- **Pop Duotone**: Screen-print poster look: posterised duotone, halftone dots, bold outlines and off-register ink. The palette can flip every bar.  
  _Controls:_ Hue, Colour levels (2 / 3 / 4 / 5 / 6), Halftone, Outline, Misregister, Swap palette every bar (on/off)
- **Thermal**: Thermal-camera look for live feeds: iron, rainbow or arctic palettes, white-hot or black-hot, a scale bar and crosshair, and a heat pulse on the beat.  
  _Controls:_ Contrast, Palette (Iron / Rainbow / Arctic), Black-hot (on/off), Smoothing, Scale and crosshair, Beat heat, Sensor noise

## IM Live FX

Show-stopping effects for live feeds.

- **Hologram**: The performer as a projected hologram: tinted light, scanlines, edge glow, flicker, glitch tears on the beat, and a projector beam. Dark areas fall away.  
  _Controls:_ Hue, Scanlines, Glitch, Edge glow, Flicker, Background, Beam, Brightness key
- **Point Cloud**: The live feed rebuilt as a 3D cloud of glowing points, pushed forward by brightness and orbiting slowly like a volumetric capture. Kicks punch the depth.  
  _Controls:_ Density, Orbit speed, Orbit angle, Depth, Dot size, Glow, Single colour, Brightness key
- **Clone Wall**: The live feed repeated in a grid, each tile a few frames behind the last so movement ripples across the wall. Pop colours per tile, and the order can reshuffle on the beat.  
  _Controls:_ Grid (2 x 2 / 3 x 3 / 4 x 4 / 5 x 5), Delay per tile, Colour mode (Natural / Rainbow tiles / Pop colours), Gap, Zoom, Shuffle on beat (on/off)

## IM Caustics

Underwater light overlays.

- **Classic**: Underwater light caustics dance across the clip and bend it, like the whole stage is at the bottom of a pool.  
  _Controls:_ Scale, Speed, Intensity, Refraction, Tint, Deep water
- **God Rays**: Deep-water look: caustics on the clip, slanted light shafts falling from the surface and drifting particles.  
  _Controls:_ Scale, Speed, Caustic strength, Ray strength, Particles, Deep water
- **Prism**: Caustics split into red, green and blue so every light line carries a rainbow fringe, over a darkened, refracted clip.  
  _Controls:_ Scale, Speed, Intensity, Dispersion, Darken clip, Refraction
- **Raindrops**: Drops land on the beat and send rippling rings across the clip, bending it and catching highlights, over a faint caustic floor.  
  _Controls:_ Drops (1 per beat / 2 per beat / 4 per beat), Ripple speed, Persistence, Refraction, Highlight, Caustic floor

## IM Ink

Organic reveal masks that open and close on the beat.

- **Ink Bloom**: An organic ink mask that blooms open and closes again over 1, 2, 4 or 8 beats, with a glowing wet edge.  
  _Controls:_ Cycle (1 beat / 2 beats / 4 beats / 8 beats), Detail, Edge, Ink hue, Hidden look, Warp
- **Smoke**: The clip rises out of darkness through drifting smoke and sinks back, with soft lit wisps along the edge.  
  _Controls:_ Cycle (1 beat / 2 beats / 4 beats / 8 beats), Detail, Softness, Smoke tint, Hidden glow, Turbulence
- **Burn**: The clip burns away like paper, with a flame front, charred edge, heat shimmer and embers, then reforms.  
  _Controls:_ Cycle (1 beat / 2 beats / 4 beats / 8 beats), Detail, Flame width, Flame hue, Embers, Heat haze
- **Watercolour**: Three pigment drops bloom across the frame with dark rims and paper grain, revealing the clip tinted in their colours. New drops each cycle.  
  _Controls:_ Cycle (1 beat / 2 beats / 4 beats / 8 beats), Spread, Edge darkening, Pigment hue, Paper, Granulation

## IM Reveal

Type cut-outs, flipping tiles and particle dissolves.

- **Type Cutout**: The clip shows only through a giant word that punches on the beat. Raise Rows to tile it into scrolling lines.  
  _Controls:_ Scale, Outside dim, Motion, Glow, Rows (1 / 2 / 3 / 4 / 5), Hue
- **Flip Grid**: The frame splits into tiles that flip over in a 3D wave every bar, revealing a hue-shifted back side. The wave origin alternates.  
  _Controls:_ Tile rows (2 / 3 / 4 / 5 / 6 / 7 / 8 / 9 / 10), Flip speed, Stagger, Back look, Gap, Perspective
- **Disintegrate**: The clip crumbles into glowing particles that blow away on the wind, then reassembles, over 2 to 16 beats.  
  _Controls:_ Cycle (2 beats / 4 beats / 8 beats / 16 beats), Grain size, Drift, Ember glow, Turbulence, Ember hue

_Text styles also show **Word** (type anything) and **Font**._

## IM Type

Kinetic type over your clip. Type your word in Word.

- **Carousel**: The scrolling word rows from the Kinetic type source, now as an effect: alternating directions, outline rows, a light sweep, and optional beat-snapped motion. Change the word in Word.  
  _Controls:_ Rows (2 / 3 / 4 / 5 / 6 / 7 / 8), Speed, Beat snap, Outline every other row (on/off), Hue, Fill letters with clip, Background, Shine
- **Wave**: Word rows ride a travelling sine wave while they scroll, like a flag in the wind. Kicks make the wave surge.  
  _Controls:_ Rows (1 / 2 / 3 / 4 / 5 / 6), Wave speed, Amplitude, Frequency, Hue, Fill letters with clip, Background, Scroll
- **Cylinder**: The word wrapped around spinning 3D drums, a literal carousel. You see the back of the drum through the gaps.  
  _Controls:_ Drums (1 / 2 / 3 / 4), Speed, Radius, Words around drum (1 / 2 / 3 / 4), Hue, Fill letters with clip, Background, Beat snap
- **Slam**: On every beat a row slams in from alternating sides with overshoot, motion blur and a flash, building a stack.  
  _Controls:_ Rows (2 / 3 / 4 / 5 / 6), Slam time, Overshoot, Motion blur, Hue, Fill letters with clip, Background, Flash
- **Echo Stack**: A solid word at the centre throws a stream of outline copies that grow outward through the colour wheel. Beats push the stream.  
  _Controls:_ Copies (3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12), Speed, Spread, Size, Hue, Rainbow, Fill letters with clip, Background

_Text styles also show **Word** (type anything) and **Font**._

## IM Type Source

Kinetic type generator. Type your word in Word.

- **Carousel**: The scrolling word rows from the Kinetic type source, now as an effect: alternating directions, outline rows, a light sweep, and optional beat-snapped motion. Change the word in Word.  
  _Controls:_ Rows (2 / 3 / 4 / 5 / 6 / 7 / 8), Speed, Beat snap, Outline every other row (on/off), Hue, Fill letters with clip, Background, Shine
- **Wave**: Word rows ride a travelling sine wave while they scroll, like a flag in the wind. Kicks make the wave surge.  
  _Controls:_ Rows (1 / 2 / 3 / 4 / 5 / 6), Wave speed, Amplitude, Frequency, Hue, Fill letters with clip, Background, Scroll
- **Cylinder**: The word wrapped around spinning 3D drums, a literal carousel. You see the back of the drum through the gaps.  
  _Controls:_ Drums (1 / 2 / 3 / 4), Speed, Radius, Words around drum (1 / 2 / 3 / 4), Hue, Fill letters with clip, Background, Beat snap
- **Slam**: On every beat a row slams in from alternating sides with overshoot, motion blur and a flash, building a stack.  
  _Controls:_ Rows (2 / 3 / 4 / 5 / 6), Slam time, Overshoot, Motion blur, Hue, Fill letters with clip, Background, Flash
- **Echo Stack**: A solid word at the centre throws a stream of outline copies that grow outward through the colour wheel. Beats push the stream.  
  _Controls:_ Copies (3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12), Speed, Spread, Size, Hue, Rainbow, Fill letters with clip, Background

_Text styles also show **Word** (type anything) and **Font**._

## IM Stylize

LED wall, contour, edge neon, ASCII, Rutt-Etra and op-art looks.

- **LED Wall**: Rebuilds the clip as an LED panel with RGB sub-pixels, bloom and a beat ripple. Crossfade to a rotated halftone.  
  _Controls:_ Pitch, Bloom, Ripple, LED to halftone, Gap, Saturation
- **Contour**: Topographic lines traced from the clip’s brightness, flowing downhill and cycling through the palette.  
  _Controls:_ Lines, Speed, Width, Black background, Palette, Smoothness
- **Edge Neon**: Traces every outline in the clip as glowing neon tubing, coloured by edge direction, over a dimmed or black background.  
  _Controls:_ Threshold, Glow, Background, Hue, Hue spread, Thickness
- **ASCII**: Rebuilds the clip from text characters by brightness, with glyph flicker and a beat wave rolling down the screen.  
  _Controls:_ Cell size, Clip colours to single colour, Contrast, Flicker, Single colour hue, Background
- **Rutt-Etra**: The classic analogue video-synth look: scanlines lifted into 3D by brightness, tilted like a landscape.  
  _Controls:_ Lines, Height, Thickness, Tilt, Clip colours to neon, Glow
- **Op-Art**: Bold black-and-white line fields bent by the clip’s brightness, with moiré interference and a beat pulse rippling outward.  
  _Controls:_ Density, Warp, Moiré, Pulse, Ink colour (0 = black), Paper from clip

## IM Echo

Feedback trails.

- **Tunnel**: Every frame is fed back into the next, zoomed, rotated and hue-shifted, for endless trails. Key sets what cuts through.  
  _Controls:_ Zoom, Rotate, Hue drift, Decay, Cut-through level, Drift
- **Kaleido**: Feedback folded through a kaleidoscope, so the trails grow into a living mandala.  
  _Controls:_ Segments (3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12), Zoom, Rotate, Hue drift, Decay, Cut-through level
- **Vortex**: Trails get pulled into a spinning vortex at the centre, cycling colour with every generation. Kicks tighten the spin.  
  _Controls:_ Pull, Twist, Hue drift, Decay, Cut-through level, Core glow
- **Stutter**: Beat-quantised freeze-frames: copies of the bright parts are stamped on every 1/2, 1/4 or 1/8 note and trail behind like a multi-exposure photo.  
  _Controls:_ Rate (2 per beat / 4 per beat / 8 per beat), Copies (2 / 3 / 4 / 5), Drift, Persistence, Tint hue, Tint amount

## IM Melt

Liquid feedback that smears, drips, marbles and burns.

- **Paint**: Feedback pushed through a curl-noise flow field, so the clip smears and swirls like wet paint. Beats stir it harder.  
  _Controls:_ Flow, Decay, Scale, Inject, Turbulence, Colour bleed
- **Drip**: Wet paint running down a wall: trails slide downward at uneven speeds with a sideways wobble.  
  _Controls:_ Flow, Decay, Wobble, Inject, Drip variance, Colour bleed
- **Marble**: Orbiting vortices swirl the trails into marbled paper patterns, with the clip combed in as stripes.  
  _Controls:_ Swirl, Decay, Vortices (2 / 3 / 4 / 5 / 6), Inject, Comb density, Colour bleed
- **Inferno**: The clip feeds a fire: heat rises through curling turbulence and cools from white to yellow to red to black.  
  _Controls:_ Rise, Cooling, Turbulence, Fuel, Flame hue, Clip mix

## IM Time

Time effects built on a frame buffer.

- **Slit Scan**: Each slice of the frame shows a different moment in the last second, so motion stretches and bends through time.  
  _Controls:_ Direction (Left to right / Bottom to top / From centre / Organic), Depth, Reverse (on/off), Mix, Wave
- **RGB Time Split**: Red, green and blue each lag by a different number of frames, so anything moving tears into colour ghosts. Beats stretch the gap.  
  _Controls:_ Red delay, Green delay, Blue delay, Beat pump, Echo trails, Saturation
- **Time Tiles**: Datamosh-style tiles, each replaying a different moment from the frame buffer, reshuffled on the beat.  
  _Controls:_ Tiles, Max delay, Amount, Split depth (None / Once / Twice / Three times), Borders, Shuffle (Every beat / 2 per beat / 4 per beat)

## IM Slice Src

Liquid light outlines for LED slices, on a see-through background.

- **Liquid**: Rebuilt from your event video: white light flows around each slice like liquid. Streaks stretch, taper, split and drain away unpredictably, thinning to fine tips.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Streak width, Glow
- **Mercury**: Liquid metal running around each slice: rounded silver beads that swell, merge and split, catching a moving highlight.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Streak width, Shine
- **Neon Liquid**: The same liquid flow in colour: streams of neon whose hue drifts along the outline, with a white-hot core and soft bloom.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Hue, Colour spread
- **Surge**: Calm liquid streaks until the beat hits: then a surge pours from the top of each slice and races down both sides before draining away.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Surge strength, Surge speed, Glow
- **Braid**: Two liquid streams, one white and one in an accent colour, weave over and under each other as they flow around every slice.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Braid width, Accent hue
- **Spill**: The liquid outline spills light into each slice: wherever a streak flows, a soft wash bleeds inward and ripples, then fades as the streak moves on.  
  _Controls:_ Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Inset, Roundness, Amount of light, Flow speed, Spill depth, Tint (0 = white)

## IM Halo Src

Premium frames on a see-through background.

- **Glass Frame**: A premium frosted-glass frame: the clip blurs into the glass band, a soft light glides along the inner edge, and the window casts a gentle shadow inward. Built for keynotes, award shows and concerts.  
  _Controls:_ Width, Roundness, Frost, Edge light, Glide speed, Hue, Tint, Beat breathe
- **Aurora**: A fine line of light around the frame with aurora colours flowing along it and soft curtains drifting inward.  
  _Controls:_ Inset, Roundness, Flow speed, Hue, Curtain depth, Beat lift
- **Corners**: Minimal broadcast framing: corner brackets that redraw every 4 bars, a hairline frame, ruler ticks, centre marks and a light that travels the edge.  
  _Controls:_ Inset, Bracket length, Line width, Detail lines, Hue, Colour amount, Beat pulse, Roundness

## IM Borders Src

Chrome ribbon and theatre bulb borders on a see-through background.

- **Chrome Ribbon**: A liquid-metal frame that flows and ripples on the beat, with thin-film colour and a soft shadow cast onto your content.  
  _Controls:_ Width, Flow, Iridescence, Beat ripple, Inner shadow, Detail, Roundness
- **Bulb Marquee**: A theatre marquee of light bulbs around the frame. The chase pattern changes every bar: run, blink, opposing comets, sparkle.  
  _Controls:_ Inset, Bulb count, Glow, Chase speed, Warm → rainbow, Housing, Roundness

## IM Caustics Src

Underwater light overlays on a see-through background.

- **Classic**: Underwater light caustics dance across the clip and bend it, like the whole stage is at the bottom of a pool.  
  _Controls:_ Scale, Speed, Intensity, Refraction, Tint, Deep water
- **God Rays**: Deep-water look: caustics on the clip, slanted light shafts falling from the surface and drifting particles.  
  _Controls:_ Scale, Speed, Caustic strength, Ray strength, Particles, Deep water
- **Prism**: Caustics split into red, green and blue so every light line carries a rainbow fringe, over a darkened, refracted clip.  
  _Controls:_ Scale, Speed, Intensity, Dispersion, Darken clip, Refraction
- **Raindrops**: Drops land on the beat and send rippling rings across the clip, bending it and catching highlights, over a faint caustic floor.  
  _Controls:_ Drops (1 per beat / 2 per beat / 4 per beat), Ripple speed, Persistence, Refraction, Highlight, Caustic floor

## IM Liquid Wipe

Liquid front with a glossy rim.

- **What it does**: B floods in behind an organic liquid front with a glowing rim that bends both pictures as it passes. Set any angle.  
  _Controls:_ Angle, Turbulence, Rim glow, Rim colour (0 = white)

## IM Flash Burn

Overexposed flash reveal.

- **What it does**: A blows out into a bright overexposed flash with bloom and lens streaks, and B emerges from the light. The classic keynote reveal, turned up.  
  _Controls:_ Warm ↔ cool, Streaks, Bloom, Peak

## IM Whip Zoom

Radial zoom whip.

- **What it does**: A rockets into the screen with radial blur, a twist and colour split, and B whips back out of it. Punchy for drops.  
  _Controls:_ Zoom, RGB split, Twist, Flash

## IM Slice Slide

Sliding strips.

- **What it does**: The frame splits into strips that slide away in alternating directions with a staggered, eased motion and motion blur, carrying B in behind them.  
  _Controls:_ Slices (3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11), Horizontal (on/off), Stagger, Seam glow

## IM Smoke Reveal

Smoke dissolve.

- **What it does**: A dissolves into rising smoke and B forms out of it, with soft lit wisps along the edge.  
  _Controls:_ Detail, Softness, Smoke tint, Turbulence

## IM Pixel Stream

Pixel-sorted streaks.

- **What it does**: Rows of A smear sideways into pixel-sorted streaks at random times, and B is left behind as they rush off. Clean digital chaos.  
  _Controls:_ Row size, Streak length, Glitch colour, Right to left (on/off)

## IM Halo Iris

Expanding ring of light.

- **What it does**: B opens out of the centre inside an expanding ring of light that wobbles like liquid and bends both pictures at its edge.  
  _Controls:_ Ring glow, Refraction, Ring colour (0 = white), Wobble

## IM Cube Turn

3D cube turn.

- **What it does**: A and B on two faces of a 3D cube that swings round, pulling back mid-turn so you feel the depth, with light falling across the faces.  
  _Controls:_ Pull back, Turn left (on/off), Edge light, Background

## IM Glow Dissolve

Light dissolve through brightness.

- **What it does**: B burns through A starting from the brightest parts (or the darkest), with a glowing line of light tracing the dissolve.  
  _Controls:_ Edge glow, Edge colour (0 = white), Darks first (on/off), Softness

## IM Spectrum

RGB channels split and swap.

- **What it does**: Red, green and blue tear apart in three directions, each swapping from A to B at its own moment, then snap back together on B.  
  _Controls:_ Spread, Angle, Smear, Flash

## IM Carousel

The new clip slides in beside the old one, like a cinematic carousel.

- **What it does**: A cinematic carousel: the old clip pulls back and slides away as the new clip slides in beside it on a tilted 3D rail with a floor reflection, then settles full frame.  
  _Controls:_ Depth, Slide to the right (on/off), Gap, 3D tilt, Reflection, Motion blur

## IM Round Cut

Cuts everything below to the same rounded shape as your border, with the border on top.

- **What it does**: A blend mode for your border layer: everything on the layers below is cut to the same rounded shape as your border (your real slices, or the frame), outside goes black or see-through, and the border sits on top. Pick your border in Match border and type the same Inset and Roundness numbers you see on it. Layer opacity fades the cut and the border together.  
  _Controls:_ Match border (Slice Trace / Halo Glass Frame / Halo Aurora / Halo Corners / Chrome Ribbon / Bulb Marquee), Inset (Glass Frame: Width), Roundness, Slices (1 / 2 / 3 / 4 / 5), Centre slice width, Edge softness, Outside (Black / See-through), This layer on top (on/off)

## CCP Pop Source

Cola, fizz and burst looks in your brand colours: walk-in, build-up, reveal, drop and celebration.

- **Fizz Rise**: Walk-in loop: endless carbonation rising through deep, back-lit cola, your Main colour glowing up from below. Far bubbles are soft, near ones sharp. Pulses gently on the beat.  
  _Controls:_ Density, Bubble size, Rise speed, Cola backdrop, Brand glow, Beat pulse, Depth layers (2 / 3 / 4 / 5), Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Pressure Build**: Countdown and build-up: push Build from 0 to 100% as the moment approaches. More and faster fizz, rings rushing to the centre, a glow turning white-hot, a little shake, and a flash at the very top.  
  _Controls:_ Build, Density, Rings, Shake, Centre glow, Beat pulse, Flash at the top, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Pop Burst**: The reveal: a pop of light, a shockwave ring and a spray of cola droplets and fizz from one point. Fire it by hand with the Burst slider (or a fader / timeline), or let it fire every 1 to 8 bars.  
  _Controls:_ Fire (By hand (Burst slider) / Every bar / Every 2 bars / Every 4 bars / Every 8 bars), Burst, Centre X, Centre Y, Size, Spray, Flash, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Fizz Tunnel**: For the drop: flying down a swirling cola vortex with bubbles rushing past the camera. Every beat kicks the speed forward.  
  _Controls:_ Speed, Bubbles, Swirl, Beat punch, Brightness, Centre glow, Twist, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Pride Lights**: Stadium celebration: sweeping light beams from below in green-white-green (or your colours), with haze, falling sparkles and rising fizz. Flashes on the beat.  
  _Controls:_ Beams (3 / 4 / 5 / 6 / 7 / 8 / 9 / 10 / 11 / 12), Sweep speed, Beat flash, Haze, Sparkles, Bubbles, Brightness, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Pop FX

Brand-coloured cola looks on any clip: fizz, condensation, product shine, beat punch, brand tone and pour.

- **Fizz Over**: Carbonation over any clip: real-looking bubbles rise across your picture and bend it like little lenses, with bright rims and a brand glow from below.  
  _Controls:_ Density, Bubble size, Rise speed, Refraction, Highlights, Bottom glow, Beat pulse, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Ice Cold**: The ice-cold bottle look: condensation drops on glass in front of the clip, each one a tiny lens, a few trickling down, frosted mist at the edges and a cold grade.  
  _Controls:_ Drops, Drop size, Trickles, Frost edges, Coldness, Beat frost, Glints, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Can Shine**: Product shine: a bright glint sweeps across the bright parts of the picture (your product shot or artwork) on the beat, with little star flares where it passes.  
  _Controls:_ Cycle (Every beat / Every 2 beats / Every bar / Every 2 bars / Every 4 bars), Angle, Width, Intensity, Sparkles, Shine on (Bright parts / Whole picture), Warmth, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Pop Punch**: Hype hits on the beat: a zoom punch, a burst of bubbles from the centre, a flash of your Main colour and a touch of RGB split. Every beat, every 2 beats or every bar.  
  _Controls:_ Every (Beat / 2 beats / Bar), Zoom punch, Bubble burst, Colour flash, RGB split, Vignette, Shake, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Brand Tone**: Puts any footage on-brand: shadows go deep cola, mid-tones take your Main colour and highlights your Accent, with soft brand-coloured bokeh drifting up and a fine fizz grain.  
  _Controls:_ Amount, Contrast, Keep original, Bokeh, Bokeh size, Grain, Beat pulse, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)
- **Pour Fill**: The picture fills up like a glass being poured: a cola level rises with a foam head, bubbles and a little slosh on the beat. Drive Level by hand, or let it fill every 2 to 8 bars.  
  _Controls:_ Mode (By hand (Level slider) / Fill every 2 bars / Fill every 4 bars / Fill every 8 bars), Level, Cola tint, Foam, Bubbles, Slosh, Above the level, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Fizz Burst

A rising front of foam and bubbles carries the new clip in.

- **What it does**: Transition: a rising front of foam and bubbles carries the new clip up the screen, the old one bending through the bubbles, with a glowing brand-coloured edge.  
  _Controls:_ Foam, Bubble size, Front glow, Wobble, Flash, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Bubble Pop

Giant bubbles show the new clip inside, then pop.

- **What it does**: Transition: giant bubbles grow over the old clip, each a lens showing the new clip inside, then pop one after another with a flash ring until the new clip fills the screen.  
  _Controls:_ Bubble size, Lens, Pop flash, Rim light, Wobble, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Cola Pour

A cola stream pours in and the level rises to the new clip.

- **What it does**: Transition: a glossy stream pours in from the top, the level rises fast with a foam head and a slosh, and the new clip is seen through the cola until it clears.  
  _Controls:_ Stream width, Cola tint, Foam, Slosh, Bubbles, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Frost Wipe

The old clip mists over like a cold glass, a wipe clears it to the new one.

- **What it does**: Transition: the old clip mists over like an ice-cold glass, creeping in from the edges, then one clean wipe clears the glass to the new clip with a wet, shiny edge.  
  _Controls:_ Frost, Wipe angle, Streaks, Edge shine, Coldness, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Fizz Away

The old clip breaks into rising bubbles.

- **What it does**: Transition: the old clip breaks into carbonation, little pieces letting go from the bottom up and rising away as bubbles that carry its colours, uncovering the new clip.  
  _Controls:_ Bubble size, Rise speed, Edge glow, Random order (on/off), Sparkle, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Twist Off

The old clip twists away like a bottle cap, the new one untwists in.

- **What it does**: Transition: like twisting off a bottle cap. The old clip swirls into the centre with a burst of your Main colour, and the new clip untwists out of it.  
  _Controls:_ Twist, Zoom, Turn left (on/off), Centre flash, Blur, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## CCP Pop Shock

A shockwave ring bends the picture and brings in the new clip.

- **What it does**: Transition: a shockwave bursts from one point. The ring bends the picture with a colour fringe and sprays droplets, and the new clip is inside it.  
  _Controls:_ Centre X, Centre Y, Ring glow, Refraction, Spray, Palette (Brand colours (pickers) / Green-white-green / Orange / Apple / Berries / Gold and red)

## IM Pixel Map

A test picture for every slice of your Advanced Output, with its real LED size, the panel grid, panel numbers, names, a chaser, grid lines and solid colours.

- **Pixel Map**: A test picture for every slice of your Advanced Output: its own colour, LED panels in a checkerboard with a grid and a number on every panel (row letter + column, like B12), the slice name, its real LED size, a circle and corner-to-corner lines. If the circle is round and every line is straight and unbroken on the real screens, the mapping is right.  
  _Controls:_ Grid starts at (Slice corner / Output 0,0), Panel numbers (on/off), Slice names (on/off), Circle and diagonals (on/off), Moving line (on/off), Brightness, Colours (One colour per slice / Grey), Details (on/off)
- **Chaser**: Lights the slices up one after another in order, or the panels inside every slice one by one, in time with the beat or every few seconds. Shows at a glance which slice is which, and the order the panels are wired in.  
  _Controls:_ Chase (Slices / Panels), Step every (1/4 beat / 1/2 beat / 1 beat / 2 beats / 1 bar / 1/2 second / 1 second / 2 seconds), Panel order (Row by row / Column by column / Snake rows / Snake columns), Trail, Grid starts at (Slice corner / Output 0,0), Brightness
- **Grid Lines**: Clean lines on black: the panel grid, the slice edges, a circle and corner-to-corner lines, with panel numbers and slice names. Best for lining up seams, projector edges and screen positions.  
  _Controls:_ Grid starts at (Slice corner / Output 0,0), Line colour (White / Red / Green / Blue / Yellow / Cyan / Magenta), Line width (1 pixel / 2 pixels / 3 pixels / 4 pixels), Panel numbers (on/off), Slice names (on/off), Circle and diagonals (on/off)
- **Solid Colour**: Fills every slice with one pure colour: red, green, blue, white, grey, black, cyan, magenta or yellow, or cycles through them. Walk the screens and look for dead, stuck or dim pixels and panels that do not match.  
  _Controls:_ Colour (Red / Green / Blue / White / Grey 50% / Black / Cyan / Magenta / Yellow / Cycle through all), Level, Cycle every (1 second / 2 seconds / 5 seconds / 1 beat / 1 bar), Slice names (on/off), Outline (on/off)

## IM Color Engine

The Colour & Detail Engine. Measures every frame, then corrects and pushes colour, detail and motion.

- **Auto Master**: Set and forget. Meters the picture in real light (only where it counts: not the black between your LED surfaces, or only inside your slices), adapts smoothly like an eye, holds through flashes and blackouts, then corrects exposure and white balance, rebuilds detail and pushes colour to the edge of what the screen can show.  
  _Controls:_ Auto exposure, Auto white balance, Adaptive contrast, Detail, Colour boost, Highlight protection, Shadow detail, Glow, Debanding, Metering (Ignore black / Slices / Whole picture), Adaptation speed, Hold Auto (on/off), Preserve black (on/off)
- **Ultra Detail**: For low-resolution or upscaled content: removes jagged edges, rebuilds fine, medium and large detail separately, sharpens adaptively and limits every overshoot once at the end, so edges get crisp without halos or crawling noise in dark areas. Always runs at full resolution.  
  _Controls:_ Anti-alias edges, Fine detail, Medium detail, Large detail, Halo control, Noise guard, Sharpen, Debanding, Preserve black (on/off)
- **Chroma Max**: Perceptual colour in OKLab: hues are drawn smoothly toward their purest version (no seams in gradients), colours are boosted right up to what the screen can show and eased in once at the very end, so neighbouring colours stay distinct. Skin is protected.  
  _Controls:_ Colour boost, Hue purify, Colour contrast, Skin protection, Gamut safety, Brightness, Shadow tint hue, Highlight tint hue, Split-tone amount, Preserve black (on/off)
- **HDR Fusion**: Local tone mapping: an edge-preserving (bilateral) base separates large-scale light from fine detail, the light range is squeezed toward the metered mid-tone, and the detail goes back stronger. Shadows and highlights both come alive, with no halos at hard edges.  
  _Controls:_ Compression, Detail, Shadow lift, Highlight recovery, Local scale, Colour boost, Contrast, Metering (Ignore black / Slices / Whole picture), Adaptation speed, Hold Auto (on/off), Preserve black (on/off)
- **Motion Boost**: Finds what moves with a two-level motion search at low resolution (fast and stable), then exaggerates it: streaks along the motion, glowing trails behind fast elements, while still parts get crisper. Behaves the same at 30 or 60 frames per second, and resets its trails on a hard cut.  
  _Controls:_ Sensitivity, Streak length, Streak glow, Trail, Still sharpen, Search range
- **Neon Amplify**: For motion graphics and LED content: finds what glows, saturates it and wraps it in a six-level light bloom (no blocky edges, no flicker) with a chromatic fringe, while blacks get deeper.  
  _Controls:_ Glow, Glow size, Threshold, Chromatic halo, Black crush, Colour boost

## IM Enhance

Cinematic colour looks with clarity, sharpness and highlight rolloff for anything that plays.

- **Pro Clean**: Makes anything look sharper and richer without changing its character: adaptive sharpening, local contrast, gentle film curve, smart saturation that protects skin.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Cinema Print**: The look of a feature film print: warm highlights, cool teal shadows, smooth roll-off, soft glow and fine grain.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Teal & Orange**: The blockbuster grade: shadows pushed to teal, skin and highlights warmed to orange, punchy contrast.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Concert Vivid**: For LED walls and stage shots: deep blacks, saturated colour, crisp detail and a glow on every light. Lights pulse slightly on the kick.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Neon Night**: Cyberpunk night: magenta lights, cyan shadows, crushed blacks and bloom.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Golden Hour**: Warm sunset light: golden highlights, soft lifted shadows and a gentle glow. Flattering on faces.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Bleach Bypass**: Gritty silver look: muted colour, hard contrast and strong texture, like skipping the bleach step in film processing.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **HDR Pop**: Pulls detail out of shadows and highlights at once: strong local contrast, lifted shadows, rich colour.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
- **Noir**: Black and white with a red filter for strong skies and skin, deep contrast and film grain.  
  _Controls:_ Exposure, Contrast, Clarity, Sharpness, Vibrance, Warmth, Tint, Highlight rolloff, Shadow lift, Glow, Grain, Preserve black (on/off)
