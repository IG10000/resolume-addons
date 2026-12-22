# How to test the IMMINENCE Events pack in Arena

This is a test build. Please run these steps on your show PC before you use any of it at a show. It takes about
30 to 45 minutes. Each step is one thing to do, then what you should see.

You need: Resolume Arena 7 on Windows, the zip from the release, and any normal video clip (a stage shot or a crowd
shot with a face in it is best).

The zip has **71 plugins**: the 43 you know (`IMMINENCE_` files without `Ev`), **27 Events pack plugins** whose names start
with `IMMINENCE_Ev`, and **IM PC Stats** (`IMMINENCE_EvStats`, add it with group A). The new ones hold 284 looks.

## Part 1: install in small groups, to catch any plugin that stops Arena from opening

1. Close Arena.
2. Right-click the downloaded zip, choose **Properties**, tick **Unblock** if you see it, and press **OK**.
3. Unzip it to your Desktop.
4. Open `Documents\Resolume Arena\Extra Effects`. Move any old `IMMINENCE_*.dll` files out of it into a folder on your
   Desktop called `old IMMINENCE`.
5. Copy the 43 files whose names do **not** start with `IMMINENCE_Ev` from the unzipped folder into `Extra Effects`.
6. Open Arena.
   **You should see:** Arena opens normally. (If it closes here, it is one of the original 43: follow
   *If Arena closes when it starts* in HOW-TO-INSTALL.txt, and tell me what the log says.)
7. Close Arena.
8. Copy **group A** into `Extra Effects`: `IMMINENCE_EvLEDSafe`, `IMMINENCE_EvIMAG`, `IMMINENCE_EvRunway`,
   `IMMINENCE_EvTrails`, `IMMINENCE_EvKaleido`, `IMMINENCE_EvEsports`, `IMMINENCE_EvStats`.
9. Open Arena. **You should see:** Arena opens normally. Close it again.
10. Do the same with **group B**: `IMMINENCE_EvTitles`, `IMMINENCE_EvFrames`, `IMMINENCE_EvFanMoments`,
    `IMMINENCE_EvDropFX`, `IMMINENCE_EvReveals`, `IMMINENCE_EvSports`, `IMMINENCE_EvAtmos`. Open Arena, check it opens, close it.
11. **Group C**: `IMMINENCE_EvBeams`, `IMMINENCE_EvParticles`, `IMMINENCE_EvElements`, `IMMINENCE_EvGenerative`,
    `IMMINENCE_EvCountdown`, `IMMINENCE_EvCorporate`, `IMMINENCE_EvCelebrate`. Open, check, close.
12. **Group D**: `IMMINENCE_EvLuxury`, `IMMINENCE_EvWorship`, `IMMINENCE_EvPatterns`, `IMMINENCE_EvCarnival`,
    `IMMINENCE_EvAnamorph`. Open, check, close.
13. **Group E**: `IMMINENCE_EvWipes`, `IMMINENCE_EvCuts`. Open Arena.
    **You should see:** Arena opens with all 71 plugins in place.

If Arena closes after one group: the culprit is in that group. Take that group's files back out, then put them back
**one at a time**, opening Arena after each, until it closes. Send me that file's name and the last lines of
`%APPDATA%\IMMINENCE\IMMINENCE-log.txt`.

## Part 2: find the new plugins

14. In Arena's **Effects** tab, type `IM` in the search box.
    **You should see:** the new effects among the old ones, for example **IM IMAG Looks**, **IM Drop FX**, **IM Titles**,
    **IM Event Frames**, **IM Event Reveal**, **IM Kaleido**, **IM LED Safe**.
15. In the **Sources** tab, type `IM`.
    **You should see:** new sources such as **IM Celebrate**, **IM Countdown**, **IM Beams**, **IM Particles**,
    **IM Luxury**, **IM Worship**, **IM Patterns**, **IM Carnival**, **IM Anamorphic**.

## Part 3: one quick look from each kind

16. Put your video clip on layer 1 and play it.
17. Drag **IM IMAG Looks** onto the clip. At the top of its controls, open **Style** and pick **Clean Broadcast**.
    **You should see:** the same picture, slightly cleaner and crisper, with natural skin. Then pick another look in
    Style: the controls under it change to that look's own controls.
18. Remove it. Drag **IM Event Frames** onto the clip and try a few Styles.
    **You should see:** a frame or border drawn over your clip.
19. Drag **IM Celebrate** from Sources onto layer 2, above your clip, and play it. Pick **Confetti Burst** in Style.
    **You should see:** confetti blasting up on the beat and falling, with your clip visible behind it (black is see-through).
20. Change Style to **Foil Number Balloons**, and set **Number** to your own number.
    **You should see:** shiny foil balloon digits showing that number.
21. Drag **IM Countdown** onto layer 2 instead. Leave **Count by** on Seconds and **Start at** on 10. Launch the clip
    and start a stopwatch on your phone at the same moment.
    **You should see:** 10, 9, 8 ... 0, each number changing once a second, landing on 0 when your stopwatch says 10.
    Tell me if it runs fast or slow.
22. Drag **IM Event Reveal** onto your clip, pick **Curtain Open**, and turn **Auto play** off. Move the **Reveal**
    slider from left to right.
    **You should see:** red theatre curtains opening to show the clip.

## Part 4: transitions

23. Open layer 1's **Transition** settings and set the blend to **IM Event Wipes**.
24. Put a second clip in the next cell of layer 1 and click it to change clips.
    **You should see:** a bright sweeping bar of light carries in the new clip.
25. Look at the transition's controls for a **Style** list. **Tell me if you can see it and change it here.** (This is
    the one thing I could not check without Arena: whether Arena shows a style list on a transition.)
26. Repeat with **IM Event Cuts**.

## Part 5: speed on your graphics card

27. Click any IMMINENCE plugin you have on a layer and find its **Quality** control in the Output group.
    **You should see:** a line like `High - in 1920x1080, out 1920x1080, 16 MB, GPU 0.4 ms`. The **GPU ... ms** is that
    plugin's real cost on your card.
28. Try the three heaviest new looks: **IM Event Reveal > Particle Assemble**, **IM Atmos > Light Rays from Bright**
    and **IM Carnival > Ribbon Dance**. Write down the GPU ms of each.
    **You should see:** a few ms each on a good card. Over 8 ms on any single look is too slow: tell me which.
29. Run your normal show composition with six of the new looks on at once.
    **You should see:** Arena's frame rate stays at your usual rate (look at the FPS in Arena's status bar).

## Part 6: safety checks that need your eyes

30. Drag **IM Drop FX** onto your clip and pick **Invert Pulse (safe)**. Set Arena's BPM to 180.
    **You should see:** the picture flips to its negative on the beat, but never more than 3 times a second, and it
    should not feel harsh. Tell me if it does.
31. If you have a corner LED wall: put **IM Anamorphic > Corner Room Box** on it, set **Screen** to Outside corner,
    and stand where the audience stands. Move **Corner at**, **Viewer distance** and **Viewer height** until the room
    looks deep. Tell me the numbers that work.

## What to send me

- Any plugin that closed Arena, with the log lines.
- The GPU ms from step 28.
- Whether the transition style list shows (step 25).
- Whether the countdown keeps time (step 21).
- Any look that looks wrong, broken, or not good enough for a show, with its plugin and Style name.
