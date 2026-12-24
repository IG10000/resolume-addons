# IMMINENCE crash isolation test

This build keeps the 24 plugins that closed Arena apart from the 47 that worked, so you can test them on their own.

The release page has:

- **IMMINENCE-Working-47.zip**: the 47 plugins that worked on your PC, with the guides.
- **IMMINENCE-Isolation-24.zip**: the 24 that closed Arena, rebuilt with the fix, and this test sheet.
- **Each of the 24 as its own file** (for example `IMMINENCE_EvBeams.dll`), if you want to try a single one.
- **IMMINENCE-Windows.zip**: all 71 together, as before.

## What changed in the 24 (and in all the others)

Before, each plugin got every one of its looks ready the moment Arena started it, by drawing every look once at your
full composition size (6420 x 1682 on your show PC). Arena starts plugins while it opens, so a plugin with 12 looks drew
12 full-size pictures in one go before Arena had finished opening. Now a plugin does nothing heavy when Arena starts
it: each look is prepared the first time you pick it. You may see a short pause the first time you choose a look,
and never again after that.

The log now also writes a line each time a look is prepared, so if the graphics driver fails on one look, the log
names that look.

## Part 1: all 24 at once (one Arena restart)

1. Close Arena.
2. Download **IMMINENCE-Working-47.zip** and **IMMINENCE-Isolation-24.zip** from the release page.
3. Right-click each zip, choose **Properties**, tick **Unblock** if you see it, and press **OK**.
4. Unzip both to your Desktop.
5. Open `Documents\Resolume Arena\Extra Effects`. Move every `IMMINENCE_` file out of it into a folder on your Desktop
   called `old IMMINENCE`.
6. Copy the 47 DLL files from the unzipped **Working** folder into `Extra Effects`.
7. Copy the 24 DLL files from the unzipped **Isolation** folder into `Extra Effects`.
8. Open Arena.
   **You should see:** Arena opens normally, with your last composition.
9. In the **Sources** tab, drag **IM Beams** onto an empty layer.
   **You should see:** moving light beams.
10. Open its **Style** list and pick another look.
    **You should see:** a short pause the first time, then the new look.

If Arena opened at step 8, the fix works: tell me "it opened", and you can skip the rest.

## Part 2: if Arena still closes at step 8, check your composition (one restart)

11. Move the 24 files from `Extra Effects` into a folder on your Desktop called `isolation 24`.
12. Open Arena. **You should see:** it opens.
13. In the top menu, open **Composition** and choose **New**.
14. Open **Composition** again, choose **Save As**, and save it as `empty test`.
15. Close Arena.
16. Move the 24 files back into `Extra Effects`.
17. Open Arena.
    **If it opens now:** a clip in your old composition is what closes Arena. Send me the log (below) and tell me
    which IMMINENCE effects that composition uses.
    **If it still closes:** go to Part 3.

## Part 3: find the plugin (about five restarts)

Keep the `empty test` composition from Part 2.

18. Move all 24 out of `Extra Effects` into `isolation 24`.
19. Move the first 12 (top half of the list, sorted by name) back into `Extra Effects`. Open Arena.
    **If it opens:** close it, take those 12 out, and use the other 12 for the next step.
    **If it closes:** keep using these 12.
20. Do the same with half of the 12 (6), then half of those (3), then one at a time.
    **You should see:** after about five tries, one file that closes Arena on its own.
21. Send me that file's name, the log and the Event Viewer details (below).

## How to send me the log

1. Press **Windows + R**.
2. Paste `%APPDATA%\IMMINENCE` and press **Enter**.
3. Open **IMMINENCE-log.txt**.
4. Scroll to the bottom.
5. Take a photo of the last 20 lines.

## How to read the Event Viewer

1. Press **Windows + R**.
2. Type `eventvwr.msc` and press **Enter**.
3. On the left, open **Windows Logs**, then click **Application**.
4. In the middle, click the newest **Error** whose Source is **Application Error**.
5. Below it, find **Faulting application name** (it should say Arena.exe), **Faulting module name** and
   **Exception code**.
6. Take a photo of that box.
