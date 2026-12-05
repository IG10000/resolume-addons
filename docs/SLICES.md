# Your slices in the IMMINENCE borders (step by step)

The border plugins can draw around **your real Advanced Output slices**: diamonds, L shapes, rotated slices, strips,
anything you cut in Arena. You pick which slices get a border, the same way you tick slices in Arena's own
**Slice Outline** ("Slice In").

**Which plugins:** IM Slice Trace, IM Halo, IM Borders (effects) and IM Slice Src, IM Halo Src, IM Borders Src
(sources). IM Type Source and IM Caustics Src can also stay **inside** the slices you pick.

---

## The short version

1. In Arena, open **Output → Advanced**, set up your slices, and **save a preset** (the preset menu in the top left of
   Advanced Output → **Save As…**). Give it a name, for example `MY SHOW`.
2. Add **IM Slice Src** (or another border plugin) to your show.
3. That's it. The plugin finds your preset by itself and lists your slices by name under **Slices**.
4. Switch off any slice you don't want a border on.

If you change your slices later, **save the preset again**. The plugin notices within a few seconds and redraws.

---

## The controls (group "Slices")

| Control | What it does |
|---|---|
| **Slice layout** | **Arena's output** (normal): the plugin finds your slices by itself. **From file**: you pick the preset file yourself. **Equal columns**: the old way, side-by-side columns from the Slices slider. The name of this control shows what it found, for example *Slice layout: MY SHOW (7 slices)*. |
| **Layout file** | Only shown with **From file**. Click it and pick a preset `.xml`. |
| **One switch per slice** | Named after your slices (for example Centre Diamond, Left L, …). On = this slice gets the border. Up to 16 slices. |
| **Hue / Saturation / Brightness** | Arena's colour picker. Colours the light. White (Saturation 0, Brightness 100%) leaves the style's own colours alone. |
| **Thickness** | Thinner or thicker lines. 50% = the normal size. |
| **Roundness** (in the Look group) | Square corners at 0%, very round at 100%. Works on your real slice shapes too. |

With a layout, the **Slices** and **Centre slice width** sliders hide, because your real slices are used instead.

### How "Arena's output" finds your slices

It looks in `Documents\Resolume Arena\`:

1. First, Arena's own note of the current setup (`Preferences\AdvancedOutput.xml`). If it names a preset, that
   preset is used.
2. Otherwise, the **preset you saved most recently** under `Documents\Resolume Arena\Presets\`.

So the easy rule is: **the last preset you saved is the one the borders follow.** If you work with several shows on
one computer, use **From file** to pick the right one.

---

## Where to put it

**As a source (recommended for borders):**

1. Drag **IM Slice Src** into a clip slot on a layer **above** your content.
2. Pick the Style, tick your slices, pick a colour.
3. Background **See-through** puts the border over your content. **Black** gives you the border on its own.

**As an effect:** put **IM Slice Trace** on the **composition** (the very top), so the borders sit over everything.

Either way, the plugin must see the **whole composition**, because slice positions are measured on the composition.
That is the normal case for a source clip or a composition effect. If you put it on a single clip that you have moved
or scaled with Transform, the borders move with that clip.

---

## Keep a source inside the slices (IM Type Source, IM Caustics Src)

1. Set **Slice layout** to **Arena's output** (or **From file**).
2. Switch on the slices it should show in.

The type or the water light is then only drawn inside those slices. **Whole picture** turns this off.

---

## IM Round Cut: cut your content to the same shape

Rounded borders, but square video poking out at the corners? Set the border layer's **Blend Mode** to **IM Round Cut**:
everything below is cut to the same rounded slices. See [ROUND-CUT.md](ROUND-CUT.md).

---

## IM Color Engine: measure only your slices

Auto Master and HDR Fusion decide the exposure by measuring the picture. On a mapped canvas, set their **Metering**
control to **Slices**: they then measure only inside the slices switched on in their **Slices** group, and ignore
everything else on the canvas. (The normal setting, **Ignore black**, already ignores the black space between surfaces.)

---

## Good to know

- **Composition size:** the plugin reads it from the preset (for example 3840 × 1080), so the shapes land exactly on
  your slices.
- **Masks** you drew in Advanced Output are not traced, only the slices themselves.
- **More than 16 slices:** the first 16 are used.
- **Two screens with the same slice name** (for example "Slice" on STAGE and on ROOF): the plugin puts the screen name
  in front, like *ROOF - Slice*.

## Troubleshooting

| Problem | Fix |
|---|---|
| *Slice layout: no saved layout found* | Save your Advanced Output as a preset (step 1 above), or use **From file**. |
| The borders are on an old layout | Save the preset again, or pick the right file with **From file**. |
| The borders are shifted | The plugin isn't seeing the whole composition. Use the source version, or put the effect on the composition. |
| *size mismatch: preset … , picture …* in the Slice layout label | The preset was made for a different canvas than the one this plugin receives. Pick the right preset (**From file**), or save the current Advanced Output again. |
| A slice has no border | Check its switch under **Slices** is On. |
