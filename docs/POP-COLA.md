# The Pop Cola launch pack (step by step)

Nine plugins made for a soft-drink launch: everything is built from the drink itself (fizz, bubbles, ice-cold
condensation, the pour, the "pop"), in **your brand colours**. They are drawn live by the graphics card, so they are
sharp at any canvas size: 1920 × 1080, 4K, 8K or a 6420 × 1682 LED wall.

| In Arena | What it is | Looks |
|---|---|---|
| **CCP Pop Source** | Source: its own clip, see-through or on black | Fizz Rise, Pressure Build, Pop Burst, Fizz Tunnel, Pride Lights |
| **CCP Pop FX** | Effect: on your clips, camera or the client's artwork | Fizz Over, Ice Cold, Can Shine, Pop Punch, Brand Tone, Pour Fill |
| **CCP Fizz Burst** | Transition | A rising front of foam carries the new clip in |
| **CCP Bubble Pop** | Transition | Giant bubbles show the new clip, then pop |
| **CCP Cola Pour** | Transition | The cola pours in and the level rises to the new clip |
| **CCP Frost Wipe** | Transition | The old clip frosts over, one wipe clears it |
| **CCP Fizz Away** | Transition | The old clip breaks into rising bubbles |
| **CCP Twist Off** | Transition | Twists away like a bottle cap, the new clip untwists in |
| **CCP Pop Shock** | Transition | A shockwave ring brings in the new clip |

**No logos, no lettering.** The pack does not draw any brand's logo, script or ribbon shapes. Put the client's own
logo or product clip in a layer and use CCP Pop FX on it (Can Shine, Ice Cold, Pour Fill), or put CCP Pop Source in a
layer behind it.

---

## 1. Set the brand colours (once)

Every Pop plugin has a **Brand colours** group with two colour pickers:

- **Main colour**: the brand's main colour. It starts as a cola red.
- **Accent colour**: the second colour, used for highlights and bubbles. It starts as white.

Set both to the colours in the client's brand guidelines. **Check them against the guidelines:** the exact codes are
not published online, so the starting red is only a good cola red, not the client's official colour.

Each look also has a **Palette** control:

| Palette | Colours |
|---|---|
| **Brand colours (pickers)** | Your Main and Accent colours (normal) |
| **Green-white-green** | Nigeria's national colours, for a team or pride moment (Pride Lights starts on this) |
| **Orange**, **Apple**, **Berries**, **Gold and red** | Flavour colours, for a flavour moment |

---

## 2. A run of show

| Moment | Use | How |
|---|---|---|
| **Doors open, walk-in** | CCP Pop Source → **Fizz Rise** | A calm, endless loop. Background **Black** for full screen, or **See-through** over other content. |
| **Countdown / build-up** | CCP Pop Source → **Pressure Build** | Push **Build** from 0% to 100% over the countdown: more and faster fizz, rings rushing in, a glow going white-hot, a flash at the very top. Put Build on a MIDI fader, or let Arena ramp it (see 3). |
| **The reveal** | CCP Pop Source → **Pop Burst** | **Fire: By hand**. Drag **Burst** from 0% to 100% (or let Arena play it, see 3). Set **Centre X / Centre Y** to where the product or logo appears. Put the product clip in the layer above, or reveal it with **CCP Fizz Burst**. |
| **Product on screen** | CCP Pop FX → **Can Shine** or **Ice Cold** on the product clip | Can Shine sweeps a glint across the bright parts every bar. Ice Cold adds condensation drops and frosted edges. |
| **"Fill it up" moment** | CCP Pop FX → **Pour Fill** on a clip | **Mode: By hand** and drive **Level**, or **Fill every 4 bars** to loop. Above the level the picture goes dark, below it is seen through cola with bubbles. |
| **Speeches, presenter camera** | CCP Pop FX → **Fizz Over** (Density low) or **Brand Tone** (Amount low) | Keep it subtle so faces stay clear. |
| **Performances, drops** | CCP Pop Source → **Fizz Tunnel**; CCP Pop FX → **Pop Punch** | Pop Punch hits on every beat, 2 beats or bar. |
| **Celebration, national pride** | CCP Pop Source → **Pride Lights** | Stadium beams in green-white-green with sparkles and fizz. |
| **Between clips** | The 7 Pop transitions | Pick one in the layer's or deck's transition list and set the transition time (for example 1 to 2 seconds). Suggested: **Fizz Burst** or **Fizz Away** for calm moments, **Cola Pour** into the product, **Frost Wipe** into "ice cold" content, **Bubble Pop** or **Pop Shock** on a drop or reveal, **Twist Off** for "open it" moments. |

**Any footage on-brand:** CCP Pop FX → **Brand Tone** turns stock footage into the brand colours (shadows deep cola,
mid-tones Main colour, highlights Accent).

---

## 3. Fire a one-shot from a clip (Burst, Build, Level)

Pop Burst's **Burst**, Pressure Build's **Build** and Pour Fill's **Level** are made to be moved live. Three ways:

1. **By hand:** drag the slider with the mouse.
2. **MIDI or OSC fader:** right-click the slider → assign it to a fader on your controller.
3. **Let Arena play it:** open the slider's animation settings in Arena (the small arrow next to the slider) and choose
   a timeline from 0% to 100% with a duration (for example 3 seconds for Burst, 30 seconds for Build), playing once.
   Then the move plays by itself every time you launch that clip. Try it in rehearsal first.

Or let them run by themselves: Pop Burst **Fire: Every bar … Every 8 bars**, Pour Fill **Mode: Fill every 2 / 4 /
8 bars**. These follow Arena's BPM.

---

## 4. Good to know

- **Transitions:** Arena moves them by itself over the transition time you set. Their **Brand colours** group and
  **Palette** work like on the other Pop plugins. Their own controls (Bubble size, Foam, Frost and so on) are in the
  transition's settings.

- **Beat:** everything follows Arena's BPM. **Beat punch** (Output group) sets how hard the beat hits; 0% = calm.
- **See-through:** CCP Pop Source with Background **See-through** only covers where it draws light, so it sits over
  other layers like a light overlay.
- **Big canvases:** on a very large canvas, if the frame rate drops, set **Quality** to Medium.
- **Try first in the browser:** the test page has a **Pop Cola** group with all 18 looks and two brand colour boxes
  (Main, Accent) under the picture.

## Controls

Every control of every look is listed in [CONTROLS.md](CONTROLS.md) (search for *IM Pop*).
