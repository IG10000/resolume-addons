# How heavy is each effect?

Every look of every IMMINENCE plugin was drawn on the build computer (1280 x 720, frames 2 to 7 of a moving test clip)
and timed. That computer draws with its processor instead of a graphics card, so **the numbers only compare the effects
with each other**: "4x" means about four times the work of a typical IMMINENCE look. On a graphics card the order is
much the same, though looks that read the picture many times at low detail (IM Aura) cost relatively less there.

**The real number for your show PC is in each effect's Quality control.** Open the effect in Arena: next to Quality it
shows, for example, `High - in 1920x1080, out 6420x1682, 247 MB, GPU 2.3 ms`. That is the time your graphics card spends on that effect
in each frame, averaged. At 60 frames a second Arena has about 16 ms per frame for everything, so add up the effects
that run at the same time.

- **Light:** less than 1.5x a typical look.
- **Medium:** 1.5x to 3x.
- **Heavy:** 3x or more. On a big LED canvas use Quality **Medium** (about half the pixels) or **Low** (a quarter).
  IM Enhance and IM Color Engine always keep full sharpness; Quality only shrinks their helper passes.
  IM Pixel Map always runs at full size and is light.

To measure again after a change: `DISPLAY=:99 python3 tools/host/cost.py build/linux 1280x720 8`.

## Heaviest and lightest look of each effect (heaviest first)

| Effect | Heaviest look | Cost | Lightest look | Cost |
|---|---|---|---|---|
| IM Aura | Rings | Heavy (8.4x) | Ghost Trail | Light (1.2x) |
| IM Live Looks | Dream Bloom | Heavy (7.9x) | Thermal | Light (0.7x) |
| IM Color Engine | Motion Boost | Heavy (4.5x) | HDR Fusion | Light (1.2x) |
| IM Spectrum | Spectrum Split | Heavy (4.3x) | | |
| IM Flash Burn | Flash Burn | Heavy (4.2x) | | |
| IM Whip Zoom | Whip Zoom | Heavy (3.9x) | | |
| IM Stylize | Edge Neon | Heavy (3.3x) | ASCII | Light (0.6x) |
| IM Enhance | Noir | Medium (2.9x) | Concert Vivid | Medium (2.7x) |
| IM Carousel | Carousel | Medium (2.3x) | | |
| IM Caustics | Prism | Medium (2.1x) | God Rays | Light (1.0x) |
| CCP Twist Off | Twist Off | Medium (2.0x) | | |
| IM Type | Slam | Medium (1.8x) | Cylinder | Light (0.7x) |
| IM Caustics Src | Prism | Medium (1.7x) | God Rays | Light (0.7x) |
| IM Type Source | Slam | Medium (1.6x) | Cylinder | Light (0.6x) |
| CCP Bubble Pop | Bubble Pop | Light (1.5x) | | |
| IM Slice Slide | Slice Slide | Light (1.5x) | | |
| CCP Pop Shock | Pop Shock | Light (1.4x) | | |
| IM Live FX | Hologram | Light (1.4x) | Clone Wall | Light (0.8x) |
| CCP Pop Source | Pride Lights | Light (1.4x) | Pop Burst | Light (0.5x) |
| IM Ink | Watercolour | Light (1.4x) | Burn | Light (1.0x) |
| IM Borders | Chrome Ribbon | Light (1.2x) | Bulb Marquee | Light (0.6x) |
| CCP Frost Wipe | Frost Wipe | Light (1.2x) | | |
| IM Smoke Reveal | Smoke Reveal | Light (1.2x) | | |
| IM Borders Src | Chrome Ribbon | Light (1.2x) | Bulb Marquee | Light (0.5x) |
| IM Melt | Paint | Light (1.1x) | Marble | Light (0.8x) |
| CCP Fizz Away | Fizz Away | Light (1.1x) | | |
| CCP Fizz Burst | Fizz Burst | Light (1.1x) | | |
| IM Echo | Stutter | Light (1.1x) | Tunnel | Light (0.7x) |
| IM Reveal | Type Cutout | Light (1.1x) | Disintegrate | Light (0.7x) |
| CCP Cola Pour | Cola Pour | Light (1.1x) | | |
| IM Halo Iris | Halo Iris | Light (1.0x) | | |
| IM Glow Dissolve | Glow Dissolve | Light (1.0x) | | |
| CCP Pop FX | Pop Punch | Light (1.0x) | Brand Tone | Light (0.7x) |
| IM Slice Trace | Neon Liquid | Light (0.9x) | Liquid | Light (0.8x) |
| IM Time | RGB Time Split | Light (0.9x) | Time Tiles | Light (0.6x) |
| IM Round Cut | Round Cut | Light (0.8x) | | |
| IM Liquid Wipe | Liquid Wipe | Light (0.8x) | | |
| IM Halo | Glass Frame | Light (0.8x) | Corners | Light (0.7x) |
| IM Cube Turn | Cube Turn | Light (0.8x) | | |
| IM Pixel Stream | Pixel Stream | Light (0.8x) | | |
| IM Slice Src | Spill | Light (0.7x) | Mercury | Light (0.6x) |
| IM Pixel Map | Chaser | Light (0.7x) | Solid Colour | Light (0.5x) |
| IM Halo Src | Glass Frame | Light (0.7x) | Corners | Light (0.5x) |

## Every look

- **IM Aura:** Rings 8.4x, Embers 8.2x, Flame 8.1x, Electric 8.0x, Aura Photo 8.0x, Neon Stroke 7.9x, Radiance 5.4x, Edge Flow 1.7x, Ghost Trail 1.2x
- **IM Live Looks:** Dream Bloom 7.9x, VHS Camcorder 1.4x, Pop Duotone 1.2x, Cinema 0.9x, Thermal 0.7x
- **IM Color Engine:** Motion Boost 4.5x, Auto Master 3.3x, Ultra Detail 2.4x, Neon Amplify 1.5x, Chroma Max 1.2x, HDR Fusion 1.2x
- **IM Spectrum:** Spectrum Split 4.3x
- **IM Flash Burn:** Flash Burn 4.2x
- **IM Whip Zoom:** Whip Zoom 3.9x
- **IM Stylize:** Edge Neon 3.3x, Rutt-Etra 2.0x, Contour 0.9x, Op-Art 0.8x, LED Wall 0.7x, ASCII 0.6x
- **IM Enhance:** Noir 2.9x, Golden Hour 2.9x, Bleach Bypass 2.9x, Pro Clean 2.9x, Neon Night 2.9x, Cinema Print 2.8x, Teal & Orange 2.8x, HDR Pop 2.7x, Concert Vivid 2.7x
- **IM Carousel:** Carousel 2.3x
- **IM Caustics:** Prism 2.1x, Classic 1.5x, Raindrops 1.2x, God Rays 1.0x
- **CCP Twist Off:** Twist Off 2.0x
- **IM Type:** Slam 1.8x, Echo Stack 1.2x, Wave 0.9x, Carousel 0.9x, Cylinder 0.7x
- **IM Caustics Src:** Prism 1.7x, Classic 1.4x, Raindrops 0.9x, God Rays 0.7x
- **IM Type Source:** Slam 1.6x, Echo Stack 1.1x, Wave 0.7x, Carousel 0.7x, Cylinder 0.6x
- **CCP Bubble Pop:** Bubble Pop 1.5x
- **IM Slice Slide:** Slice Slide 1.5x
- **CCP Pop Shock:** Pop Shock 1.4x
- **IM Live FX:** Hologram 1.4x, Point Cloud 1.2x, Clone Wall 0.8x
- **CCP Pop Source:** Pride Lights 1.4x, Fizz Tunnel 1.2x, Fizz Rise 1.0x, Pressure Build 0.7x, Pop Burst 0.5x
- **IM Ink:** Watercolour 1.4x, Smoke 1.2x, Ink Bloom 1.0x, Burn 1.0x
- **IM Borders:** Chrome Ribbon 1.2x, Bulb Marquee 0.6x
- **CCP Frost Wipe:** Frost Wipe 1.2x
- **IM Smoke Reveal:** Smoke Reveal 1.2x
- **IM Borders Src:** Chrome Ribbon 1.2x, Bulb Marquee 0.5x
- **IM Melt:** Paint 1.1x, Inferno 1.0x, Drip 0.8x, Marble 0.8x
- **CCP Fizz Away:** Fizz Away 1.1x
- **CCP Fizz Burst:** Fizz Burst 1.1x
- **IM Echo:** Stutter 1.1x, Vortex 0.8x, Kaleido 0.8x, Tunnel 0.7x
- **IM Reveal:** Type Cutout 1.1x, Flip Grid 0.8x, Disintegrate 0.7x
- **CCP Cola Pour:** Cola Pour 1.1x
- **IM Halo Iris:** Halo Iris 1.0x
- **IM Glow Dissolve:** Glow Dissolve 1.0x
- **CCP Pop FX:** Pop Punch 1.0x, Ice Cold 1.0x, Fizz Over 1.0x, Pour Fill 0.9x, Can Shine 0.7x, Brand Tone 0.7x
- **IM Slice Trace:** Neon Liquid 0.9x, Surge 0.9x, Spill 0.9x, Mercury 0.9x, Braid 0.8x, Liquid 0.8x
- **IM Time:** RGB Time Split 0.9x, Slit Scan 0.8x, Time Tiles 0.6x
- **IM Round Cut:** Round Cut 0.8x
- **IM Liquid Wipe:** Liquid Wipe 0.8x
- **IM Halo:** Glass Frame 0.8x, Aurora 0.7x, Corners 0.7x
- **IM Cube Turn:** Cube Turn 0.8x
- **IM Pixel Stream:** Pixel Stream 0.8x
- **IM Slice Src:** Spill 0.7x, Liquid 0.7x, Neon Liquid 0.6x, Braid 0.6x, Surge 0.6x, Mercury 0.6x
- **IM Pixel Map:** Chaser 0.7x, Pixel Map 0.7x, Grid Lines 0.6x, Solid Colour 0.5x
- **IM Halo Src:** Glass Frame 0.7x, Aurora 0.6x, Corners 0.5x

## What drives the cost

- **IM Aura** (all looks except Edge Flow and Ghost Trail): reads the picture about 50 times around every pixel to find
  the person's outline. On a graphics card these reads are cheap low-detail reads, so it is lighter there than here.
- **IM Live Looks, Dream Bloom:** a soft glow built from several blurred copies of the picture.
- **IM Color Engine, Motion Boost and Auto Master:** many passes at full size, in high-precision colour; Motion Boost
  also keeps recent frames.
- **IM Spectrum, IM Flash Burn, IM Whip Zoom:** blur along a line (16 or more reads per pixel) during the transition only.
- **IM Stylize, Edge Neon:** edge detection plus glow.
- **IM Enhance:** a glow (bloom) chain of 11 passes at full size, in high-precision colour.
- **Remembering the past** (IM Time, IM Echo Stutter, IM Aura Ghost Trail, IM Live FX Clone Wall, IM Color Engine
  Motion Boost) costs graphics memory more than time: 48 recent frames, at most 768 pixels wide.
