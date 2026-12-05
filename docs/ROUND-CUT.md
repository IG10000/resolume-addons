# IM Round Cut: cut your content to the border (step by step)

**The problem:** you give your border round corners, but the video underneath is still square, so its corners poke out
past the border.

**IM Round Cut** fixes that. It is a **blend mode**: you put it on your **border layer**, and it cuts **everything on the
layers below** to the same rounded shape as the border. Outside the shape goes black (or see-through), and the border sits
on top, exactly on the edge.

---

## Set it up (one time)

1. **Put your border at the top.** The border must be a clip in the **top layer**, for example **IM Slice Src**, **IM Halo
   Src** or **IM Borders Src**. Your videos, cameras and graphics are in the layers below it.
2. **Set that layer's Blend Mode to IM Round Cut.** On the border layer, open the **Blend Mode** list (where you normally
   see Alpha, Add, Lighten …) and pick **IM Round Cut**.
3. **Tell it which border you use.** In IM Round Cut's controls, set **Match border** to the border style you picked:

   | Your border | Match border |
   |---|---|
   | IM Slice Trace / IM Slice Src (any of the 6 styles) | **Slice Trace** |
   | IM Halo / Halo Src, Glass Frame | **Halo Glass Frame** |
   | IM Halo / Halo Src, Aurora | **Halo Aurora** |
   | IM Halo / Halo Src, Corners | **Halo Corners** |
   | IM Borders / Borders Src, Chrome Ribbon | **Chrome Ribbon** |
   | IM Borders / Borders Src, Bulb Marquee | **Bulb Marquee** |

4. **Copy two numbers from your border.** Look at your border clip's controls and type the **same numbers** into IM
   Round Cut:
   - **Inset** → Inset (for Glass Frame, use its **Width**)
   - **Roundness** → Roundness

   When the numbers are the same, the cut lands exactly under the border line. With Slice Trace **without** a slice
   layout, also copy **Slices** and **Centre slice width**.

5. **Slices.** IM Round Cut reads your Advanced Output slices by itself, like the border plugins (**Slice layout →
   Arena's output**). Switch the same slices on as on your border.

That's it. Everything below the border layer is now cut to your rounded slices.

---

## The controls

| Control | What it does |
|---|---|
| **Match border** | Which border's maths to use, so the same numbers give the same shape |
| **Inset** | How far inside the slice edge the cut is (copy from your border) |
| **Roundness** | How round the corners are (copy from your border) |
| **Slices / Centre slice width** | Only for Slice Trace without a slice layout (copy from your border) |
| **Edge softness** | 0 = a crisp edge. Raise it a little for a soft fade at the edge |
| **Outside** | **Black** (normal): outside the shape is black. **See-through**: outside is transparent |
| **This layer on top** | On (normal): your border is drawn on top. Off: only the cut, the border layer's own picture is hidden |
| **Opacity** (the layer's opacity) | Fades the cut **and** the border together. At 0 everything is back to normal |
| **Slice layout, Layout file, the slice switches** | Same as on the border plugins: which slices are used |

---

## Good to know

- **Keep the border layer at the top.** IM Round Cut cuts the layers **below** it. Anything in a layer above it is not
  cut.
- **The border layer needs a clip playing.** A blend mode only works while its layer plays something. That's your
  border clip.
- **No border, just the cut?** Put any clip in the top layer (for example a black colour), set its Blend Mode to IM
  Round Cut, and switch **This layer on top** off.
- **Border as a composition effect?** If your border is **IM Slice Trace** on the composition (not a source), use the
  "just the cut" setup above in the top layer. The composition effect draws the border after the cut, so it lands on
  top.
- **Inside a group:** it cuts the layers below it in that group.
- **Fading out:** drag the border layer's opacity down and both the border and the cut fade away together.

## Troubleshooting

| What you see | Fix |
|---|---|
| A thin gap or a sliver of video between the cut and the border | The numbers don't match. Check **Match border**, **Inset** and **Roundness** against your border clip |
| Nothing is cut | Check the layer's Blend Mode is **IM Round Cut**, the layer's opacity is up, and a clip is playing in it |
| Some content is not cut | That content is in a layer **above** the border layer. Move the border layer to the top |
| The cut follows the wrong slices | See [SLICES.md](SLICES.md): pick the right preset with **Slice layout → From file** |

You can try it in the browser test page: **Blend → Round Cut** (the page shows a demo border on top of the picture).
