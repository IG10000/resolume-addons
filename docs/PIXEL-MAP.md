# IM Pixel Map: check your LED screens

**IM Pixel Map** is a **source** (its own clip). It reads the slices you made in **Advanced Output** and draws a test
picture inside **every slice**. Play it on the real screens before the show. You will see at once if a screen is cut
off, stretched, swapped, upside down or in the wrong place.

---

## 1. Get it on the screens

1. Make your slices in **Advanced Output** like you always do.
2. **Save** the preset (Advanced Output → **Presets** → **Save**). The pixel map reads the saved file.
3. In the **Browser**, click the **Sources** tab and type **IM Pixel Map**.
4. **Drag** it into an **empty box** in the clip grid, on your **top layer**. Click it to play it.

That's it. It finds your saved slices by itself (**Slice layout** = **Arena's output**).
If it picks the wrong file, set **Slice layout** to **From file** and choose your preset in **Layout file**.

**Did you change the slices?** Save the preset again. The pixel map updates by itself in a few seconds.

---

## 2. What you see in every slice

- **Its own colour**, so you can tell the slices apart.
- **Panels** in a checkerboard (light, dark, light, dark) with thin lines between them.
- **A number on every panel**, like **B12**. The letter is the row (A is the top row). The number is the column
  (1 is the left). On the radio you can say: "Panel B12 on Stage Left is dead."
- **The slice name** in big letters, and its **real LED size**, like **2560 x 508 px**.
- **Details** (small, under the size): where the slice takes its picture from (**In**) and where it goes out (**Out**).
- **The slice number** in a box in its **top left** corner.
- **A circle** and **lines from corner to corner**.
- **A slanted white line** that starts at the top-left corner of every slice and sweeps across to the far corner every few seconds, like the Resolume test card. All slices move together.

### Why the size is the "real LED size"

Your slice can take a picture of one size and send it out at another size. The pixel map shows the size that goes
**out to the LED screen**, and it draws the panels in **real LED pixels**. So the panels line up with the real panels
on the screen.

---

## 3. How to check the screens

Walk to the screens (or look at the camera) and check:

| Look for | If it's right | If it's wrong |
|---|---|---|
| **The circle** | Perfectly round | Oval: the slice is stretched |
| **The corner lines** | Straight and unbroken from corner to corner | Broken or bent: a part is in the wrong place |
| **The panel lines** | Lie exactly on the seams between the real LED panels | Cut through panels: the panel size or the start point is wrong |
| **The panel numbers** | A1 is top left, then A2, A3 ... to the right | Jumbled: the LED processor mapping is wrong |
| **The slice number box** | In the top left corner | In another corner: the screen is turned or flipped |
| **The sweeping line** | Moves smoothly, in one piece, at the same moment on every slice | Jumps, stutters or tears: frames are dropped or a screen is late |
| **The names** | Each screen shows its own name | Wrong name: two outputs are swapped |

**Important:** Inside Resolume the pixel map always looks right, because it is drawn from your slices. Its real job
is to show the truth **on the real LED screens**. Always check it there, not on the computer screen.

---

## 4. The 4 looks (Style)

### Pixel Map
Everything above: colours, panels, numbers, names, sizes, circle and lines.

- **Grid starts at:** **Slice corner** counts panels from each slice's own top left corner (most screens).
  **Output 0,0** counts them from the top left corner of the output, for screens that share one panel grid.
- **Panel numbers**, **Slice names**, **Circle and diagonals**, **Moving line**, **Details:** turn each part on or off.
- **Brightness:** turn it down if the screens are too bright for the crew.
- **Colours:** **One colour per slice** or **Grey**.

### Chaser
Lights things up **one after another**.

- **Chase: Slices** lights each slice in turn and shows its name. Great to learn which slice is which.
- **Chase: Panels** lights the panels inside every slice one by one (A1, A2, A3 ...). Great to check the order the
  panels are wired in.
- **Step every:** how fast, in time with the music (**1/4 beat** to **1 bar**) or in seconds (**1/2 second** to **2 seconds**).
- **Panel order:** **Row by row**, **Column by column**, **Snake rows** or **Snake columns**.
- **Trail:** how long the last ones keep glowing. **0%** means only one lights at a time.

### Grid Lines
Clean lines on black: panel lines, slice edges, circle, corner lines, panel numbers and names.
Pick the **Line colour** and **Line width** (1 to 4 pixels). Best for lining up seams and edges.

### Solid Colour
Fills every slice with one pure colour: **Red**, **Green**, **Blue**, **White**, **Grey 50%**, **Black**, **Cyan**,
**Magenta** or **Yellow**. Or **Cycle through all** (pick the speed in **Cycle every**).
Walk the screens and look for **dead pixels** (dark dots), **stuck pixels** (wrong colour) and **panels that don't
match** the others. Use **Level** to check at low brightness too. Turn on **Slice names** or **Outline** if you need them.

---

## 5. Panel size

Type your LED panel size in **Panel size (pixels)**, like `128 x 128` (that is the start value).

- Other examples: `168 x 168`, `192 x 192`, `128 x 256`, `256`.
- One number means a square panel.
- Ask the LED company for the panel size **in pixels**, not in centimetres.

---

## 6. If something goes wrong

- **I only see one big slice called COMPOSITION.** No saved slices were found. Save your Advanced Output preset, or
  set **Slice layout** to **From file** and pick it.
- **The names or sizes are old.** Save the preset again and wait a few seconds.
- **The text is upside down on a screen.** That screen is turned around in Advanced Output (or on the truss).
  The pixel map shows what really happens: fix the output slice, or check the screen is hung the right way.
- **More than 64 slices.** The pixel map shows the first 64.
- **Black around the slices.** That's normal. Set **Background** to **See-through** to see the layers under it.
